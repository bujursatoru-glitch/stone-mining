class_name WorldGrid
extends RefCounted
## Tabrakan dan pencarian jalan. Tubuh berupa kotak kecil di kaki yang meluncur di sepanjang dinding.

const T := 32
const CELL := 16

var w: int
var h: int
var bounds: Rect2
var astar := AStarGrid2D.new()
var _solid := {}                 ## Vector2i(ember 64 px) -> Array[Rect2]
var _air: Array = []
var _jalan: Array = []
var _open: Array[Rect2] = []     ## bagian air yang bisa dilewati: dermaga dan jembatan


func _init() -> void:
	var m: Dictionary = Db.map
	w = m.w
	h = m.h
	bounds = Rect2(4, 40, w * T - 8, h * T - 48)
	_air = m.medan.air
	_jalan = [m.medan.jalan, m.medan.bata]
	for r in m.padat:
		add_solid(Rect2(r[0], r[1], r[2], r[3]))
	for d in m.dermaga:
		_open.append(Rect2(d[0] * T, d[1] * T, T, T))
	var region := Rect2i(0, 0, w * T / CELL, h * T / CELL)
	astar.region = region
	astar.cell_size = Vector2(CELL, CELL)
	astar.offset = Vector2(CELL, CELL) * 0.5
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	refresh_path(Rect2(0, 0, w * T, h * T))


static func bridge_rect() -> Rect2:
	var b: Dictionary = Db.map.jembatan
	return Rect2(b.x0 * T, b.y0 * T, (b.x1 - b.x0 + 1) * T, (b.y1 - b.y0 + 1) * T)


func open_bridge() -> void:
	var r := bridge_rect()
	_open.append(r.grow_individual(0, -6, 0, -4))
	refresh_path(r.grow(40))


func add_solid(r: Rect2) -> void:
	for by in range(int(r.position.y) >> 6, (int(r.end.y) >> 6) + 1):
		for bx in range(int(r.position.x) >> 6, (int(r.end.x) >> 6) + 1):
			var k := Vector2i(bx, by)
			if not _solid.has(k):
				_solid[k] = []
			_solid[k].append(r)


func remove_solid(r: Rect2) -> void:
	for k in _solid:
		_solid[k].erase(r)


func refresh_path(r: Rect2) -> void:
	for cy in range(maxi(0, int(r.position.y) / CELL), mini(h * T / CELL, int(r.end.y) / CELL + 1)):
		for cx in range(maxi(0, int(r.position.x) / CELL), mini(w * T / CELL, int(r.end.x) / CELL + 1)):
			var p := Vector2(cx * CELL + 8, cy * CELL + 8)
			var id := Vector2i(cx, cy)
			var hit := blocked(p, Vector2(7, 5))
			astar.set_point_solid(id, hit)
			if not hit:
				astar.set_point_weight_scale(id, 1.0 if on_road(p) else 1.7)


func _bit(rows: Array, x: int, y: int) -> int:
	if y < 0 or y >= rows.size() or x < 0 or x >= (rows[y] as String).length():
		return 0
	return 1 if (rows[y] as String).unicode_at(x) == 49 else 0


func _level(rows: Array, p: Vector2) -> float:
	var g := p / T
	var x := int(floorf(g.x))
	var y := int(floorf(g.y))
	var f := g - Vector2(x, y)
	return lerpf(lerpf(_bit(rows, x, y), _bit(rows, x + 1, y), f.x), lerpf(_bit(rows, x, y + 1), _bit(rows, x + 1, y + 1), f.x), f.y)


func on_road(p: Vector2) -> bool:
	return _level(_jalan[0], p) > 0.4 or _level(_jalan[1], p) > 0.4 or is_bridge(p)


func is_bridge(p: Vector2) -> bool:
	return _open.any(func(r): return r.has_point(p))


func is_water(p: Vector2) -> bool:
	return _level(_air, p) > 0.42 and not is_bridge(p)


func blocked(p: Vector2, half: Vector2) -> bool:
	var box := Rect2(p - half, half * 2.0)
	if not bounds.encloses(box):
		return true
	for by in range(int(box.position.y) >> 6, (int(box.end.y) >> 6) + 1):
		for bx in range(int(box.position.x) >> 6, (int(box.end.x) >> 6) + 1):
			for r: Rect2 in _solid.get(Vector2i(bx, by), []):
				if r.intersects(box):
					return true
	return is_water(box.position) or is_water(box.end) or is_water(Vector2(box.end.x, box.position.y)) or is_water(Vector2(box.position.x, box.end.y))


## Geser dengan meluncur di dinding. Langkah panjang dipecah supaya tidak menembus benda tipis.
func slide(p: Vector2, half: Vector2, motion: Vector2) -> Vector2:
	var n := int(ceil(maxf(absf(motion.x), absf(motion.y)) / 4.0))
	var step := motion / maxf(1.0, n)
	for i in n:
		var moved := false
		if step.x != 0.0 and not blocked(p + Vector2(step.x, 0), half):
			p.x += step.x
			moved = true
		if step.y != 0.0 and not blocked(p + Vector2(0, step.y), half):
			p.y += step.y
			moved = true
		if not moved:
			# lolos dari sudut: coba bergeser sedikit ke samping
			for side in [3.0, -3.0]:
				var q := p + (Vector2(step.x, side) if absf(step.x) > absf(step.y) else Vector2(side, step.y))
				if not blocked(q, half):
					p = q
					moved = true
					break
		if not moved:
			break
	return p


## Titik bebas terdekat. Dipakai saat memuat simpanan, naik kendaraan, dan pohon baru tumbuh di kaki pemain.
func unstuck(p: Vector2, half: Vector2) -> Vector2:
	p = p.clamp(bounds.position + half, bounds.end - half)
	if not blocked(p, half):
		return p
	for ring in range(1, 60):
		var r := ring * 6.0
		for i in 16:
			var q := p + Vector2.from_angle(TAU * i / 16.0) * r
			if not blocked(q, half):
				return q
	return Vector2(Db.map.tempat.rumah[0], Db.map.tempat.rumah[1])


func _cell(p: Vector2) -> Vector2i:
	var c := Vector2i((p / CELL).floor()).clamp(Vector2i.ZERO, astar.region.size - Vector2i.ONE)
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
