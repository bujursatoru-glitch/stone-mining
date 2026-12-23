class_name WorldGrid
extends RefCounted
## Jenis permukaan, tabrakan, dan pencarian jalan. Tubuh berupa kotak kecil di kaki yang meluncur di sepanjang dinding.
## Permukaan disimpan per sel 16 px di map.json: a aspal, b beton atau papan, t jalan tanah, l lumpur, s setapak, u rusak,
## y halaman, r rumput, k kebun, h hutan, p sawah, i pasir, w air, x tebing.

## Peta boleh mulai dari koordinat negatif: titik (0, 0) tetap sudut lama supaya simpanan lama berlaku.

const T := 32
const CELL := 16
const AIR := 119                 ## "w"
const TEBING := 120              ## "x"

var w: int
var h: int
var bounds: Rect2
var astar := AStarGrid2D.new()
var _nx: int
var _ny: int
var _ox: int                     ## sel paling kiri
var _oy: int
var _muka := PackedByteArray()
var _solid := {}                 ## Vector2i(ember 64 px) -> Array[Rect2]
var _open: Array[Rect2] = []     ## bagian air yang bisa dilewati: dermaga dan jembatan


func _init() -> void:
	var m: Dictionary = Db.map
	w = int(m.w)
	h = int(m.h)
	_nx = w * 2
	_ny = h * 2
	_ox = int(m.x0) * 2
	_oy = int(m.y0) * 2
	bounds = Rect2(m.x0 * T + 4, m.y0 * T + 40, w * T - 8, h * T - 48)
	for row: String in m.muka:
		_muka.append_array(row.to_ascii_buffer())
	for d in m.dermaga:
		_open.append(Rect2(d[0] * T, d[1] * T, T, T))
	for r in m.buka:
		_open.append(Rect2(r[0], r[1], r[2], r[3]))
	astar.region = Rect2i(_ox, _oy, _nx, _ny)
	astar.cell_size = Vector2(CELL, CELL)
	astar.offset = Vector2(CELL, CELL) * 0.5
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	astar.fill_weight_scale_region(astar.region, 1.7)
	# persegi siap pakai dari alat peta: air dan tebing, lalu jalan dan halaman
	for r in m.buntu:
		astar.fill_solid_region(Rect2i(r[0], r[1], r[2], r[3]), true)
	for r in m.jalur:
		astar.fill_weight_scale_region(Rect2i(r[0], r[1], r[2], r[3]), 1.0)
	for r in m.padat:
		var q := Rect2(r[0], r[1], r[2], r[3])
		add_solid(q)
		_mark(q)
	for r in _open:
		refresh_path(r.grow(18))


static func _jalan(c: int) -> bool:
	return c in [97, 98, 116, 108, 115, 117, 121]


## Sel yang tersentuh kotak ini, dipotong pada batas peta.
func _sel(r: Rect2) -> Rect2i:
	var a := Vector2i((r.position / CELL).floor()).clamp(astar.region.position, astar.region.end)
	var b := (Vector2i((r.end / CELL).floor()) + Vector2i.ONE).clamp(astar.region.position, astar.region.end)
	return Rect2i(a, b - a)


## Tandai sel jalur yang tertutup satu benda padat, tanpa memeriksa ulang benda lain.
func _mark(r: Rect2) -> void:
	var q := r.grow_individual(7, 5, 7, 5)
	var a := Vector2i(((q.position - Vector2(8, 8)) / CELL).ceil()).clamp(astar.region.position, astar.region.end)
	var b := (Vector2i(((q.end - Vector2(8, 8)) / CELL).ceil())).clamp(astar.region.position, astar.region.end)
	if b.x > a.x and b.y > a.y:
		astar.fill_solid_region(Rect2i(a, b - a), true)


static func bridge_rect() -> Rect2:
	var b: Dictionary = Db.map.jembatan
	return Rect2(b.x0 * T, b.y0 * T, (b.x1 - b.x0 + 1) * T, (b.y1 - b.y0 + 1) * T)


func open_bridge() -> void:
	var r := bridge_rect()
	_open.append(r.grow_individual(0, -6, 0, -4))
	refresh_path(r.grow(40))


static func _ember(r: Rect2) -> Rect2i:
	var a := Vector2i((r.position / 64.0).floor())
	return Rect2i(a, Vector2i((r.end / 64.0).floor()) - a + Vector2i.ONE)


func add_solid(r: Rect2) -> void:
	var e := _ember(r)
	for by in range(e.position.y, e.end.y):
		for bx in range(e.position.x, e.end.x):
			var k := Vector2i(bx, by)
			if not _solid.has(k):
				_solid[k] = []
			_solid[k].append(r)


func remove_solid(r: Rect2) -> void:
	var e := _ember(r)
	for by in range(e.position.y, e.end.y):
		for bx in range(e.position.x, e.end.x):
			var k := Vector2i(bx, by)
			if _solid.has(k):
				_solid[k].erase(r)


func refresh_path(r: Rect2) -> void:
	var e := _sel(r)
	for cy in range(e.position.y, e.end.y):
		for cx in range(e.position.x, e.end.x):
			var p := Vector2(cx * CELL + 8, cy * CELL + 8)
			var id := Vector2i(cx, cy)
			var hit := blocked(p, Vector2(7, 5))
			astar.set_point_solid(id, hit)
			if not hit:
				astar.set_point_weight_scale(id, 1.0 if on_road(p) else 1.7)


func _kode(p: Vector2) -> int:
	var x := floori(p.x / 16.0) - _ox
	var y := floori(p.y / 16.0) - _oy
	if x < 0 or y < 0 or x >= _nx or y >= _ny:
		return TEBING
	return _muka[y * _nx + x]


## Huruf jenis permukaan di bawah titik ini. Jembatan dan dermaga dihitung beton.
func surface(p: Vector2) -> String:
	var c := _kode(p)
	if c == AIR and is_bridge(p):
		return "b"
	return char(c)


func on_road(p: Vector2) -> bool:
	return _jalan(_kode(p)) or is_bridge(p)


func is_bridge(p: Vector2) -> bool:
	for r in _open:
		if r.has_point(p):
			return true
	return false


func is_water(p: Vector2) -> bool:
	return _kode(p) == AIR and not is_bridge(p)


func _wall(p: Vector2) -> bool:
	var c := _kode(p)
	return c == TEBING or (c == AIR and not is_bridge(p))


## Apakah tubuh berukuran 2 x half tidak muat di sini. `air` untuk perahu: yang boleh hanya sungai.
func blocked(p: Vector2, half: Vector2, air := false) -> bool:
	var box := Rect2(p - half, half * 2.0)
	if not bounds.encloses(box):
		return true
	for by in range(floori(box.position.y / 64.0), floori(box.end.y / 64.0) + 1):
		for bx in range(floori(box.position.x / 64.0), floori(box.end.x / 64.0) + 1):
			for r: Rect2 in _solid.get(Vector2i(bx, by), []):
				if r.intersects(box):
					return true
	var b := Vector2(box.end.x, box.position.y)
	var c := Vector2(box.position.x, box.end.y)
	if air:
		return _kode(box.position) != AIR or _kode(box.end) != AIR or _kode(b) != AIR or _kode(c) != AIR
	return _wall(box.position) or _wall(box.end) or _wall(b) or _wall(c)


## Geser dengan meluncur di dinding. Langkah panjang dipecah supaya tidak menembus benda tipis.
func slide(p: Vector2, half: Vector2, motion: Vector2, air := false) -> Vector2:
	var n := int(ceil(maxf(absf(motion.x), absf(motion.y)) / 4.0))
	var step := motion / maxf(1.0, n)
	for i in n:
		var moved := false
		if step.x != 0.0 and not blocked(p + Vector2(step.x, 0), half, air):
			p.x += step.x
			moved = true
		if step.y != 0.0 and not blocked(p + Vector2(0, step.y), half, air):
			p.y += step.y
			moved = true
		if not moved:
			# lolos dari sudut: coba bergeser sedikit ke samping
			for side in [3.0, -3.0]:
				var q := p + (Vector2(step.x, side) if absf(step.x) > absf(step.y) else Vector2(side, step.y))
				if not blocked(q, half, air):
					p = q
					moved = true
					break
		if not moved:
			break
	return p


## Titik bebas terdekat. Dipakai saat memuat simpanan, naik kendaraan, dan pohon baru tumbuh di kaki pemain.
func unstuck(p: Vector2, half: Vector2, air := false) -> Vector2:
	p = p.clamp(bounds.position + half, bounds.end - half)
	if not blocked(p, half, air):
		return p
	for ring in range(1, 90):
		var r := ring * 6.0
		for i in 16:
			var q := p + Vector2.from_angle(TAU * i / 16.0) * r
			if not blocked(q, half, air):
				return q
	if air:
		return Vector2(Db.map.tambat[0][0], Db.map.tambat[0][1])
	return Vector2(Db.map.tempat.rumah[0], Db.map.tempat.rumah[1])


func _cell(p: Vector2) -> Vector2i:
	var c := Vector2i((p / CELL).floor()).clamp(astar.region.position, astar.region.end - Vector2i.ONE)
	if not astar.is_point_solid(c):
		return c
	for ring in range(1, 9):
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) == ring:
					var q := c + Vector2i(dx, dy)
					if astar.is_in_boundsv(q) and not astar.is_point_solid(q):
						return q
	return c


func path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := astar.get_point_path(_cell(a), _cell(b), true)
	if pts.is_empty():
		return pts
	# buang titik lurus supaya gerak tidak patah-patah
	var out := PackedVector2Array()
	for i in pts.size():
		if i > 0 and i < pts.size() - 1 and (pts[i] - pts[i - 1]).is_equal_approx(pts[i + 1] - pts[i]):
			continue
		out.append(pts[i])
	if out.size() > 1:
		out.remove_at(0)
	return out
