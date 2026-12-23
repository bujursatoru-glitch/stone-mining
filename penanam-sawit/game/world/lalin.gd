class_name Lalin
extends Node
## Lalu lintas warga: truk TBS, motor, sepeda, dan perahu yang mondar-mandir di rutenya. Melaju di lajur kiri,
## memberi jalan pada pemain dan pada kendaraan di depannya, dan pulang saat malam.

var cars: Array = []
var grid: WorldGrid
var horn := 0.0


func setup(sorted: Node2D, g: WorldGrid, bridge_open: bool) -> void:
	grid = g
	for d in Db.traffic:
		var line: PackedVector2Array = _line(d)
		if line.size() < 2:
			continue
		var k := Kendaraan.new(d.varian, line[0])
		sorted.add_child(k)
		var c := {"def": d, "node": k, "line": line, "len": _length(line), "at": 0.0, "dir": 1, "v": 0.0, "wait": 0.0, "out": false, "ang": 0.0, "pas": 0.0}
		c.at = c.len * d.mulai
		c.dir = 1 if cars.size() % 2 == 0 else -1
		cars.append(c)
		_place(c, true)
	limit(bridge_open)


static func _line(d: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if d.rute == "sungai":
		for i in Db.map.sungai.size():
			out.append(Vector2(Db.map.sungai[i][0], i * 64.0 + 40.0))
		return out
	for p in Db.map.rute[d.rute][int(d.i)]:
		out.append(Vector2(p[0], p[1]))
	return out


static func _length(l: PackedVector2Array) -> float:
	var n := 0.0
	for i in range(1, l.size()):
		n += l[i].distance_to(l[i - 1])
	return n


## Jembatan yang belum diperbaiki memotong jalan utama: kendaraan berbalik di tepi barat.
func limit(bridge_open: bool) -> void:
	for c in cars:
		c.len = _length(c.line)
		if c.def.rute == "utama" and not bridge_open:
			var stop: float = Db.map.jembatan.x0 * 32.0 - 150.0
			var n := 0.0
			for i in range(1, c.line.size()):
				if c.line[i].x > stop:
					break
				n += c.line[i].distance_to(c.line[i - 1])
			c.len = n
			c.at = minf(c.at, n)


static func _point(l: PackedVector2Array, s: float) -> Array:
	for i in range(1, l.size()):
		var d := l[i].distance_to(l[i - 1])
		if s <= d or i == l.size() - 1:
			return [l[i - 1].lerp(l[i], clampf(s / maxf(1.0, d), 0.0, 1.0)), (l[i] - l[i - 1]).normalized()]
		s -= d
	return [l[0], Vector2.RIGHT]


func _place(c: Dictionary, snap: bool, delta := 0.0) -> void:
	var r := _point(c.line, c.at)
	var d: Vector2 = r[1] * c.dir
	var lane := 13.0 if c.def.rute in ["utama", "aspal"] else (0.0 if c.def.rute == "sungai" else 7.0)
	var want := d.angle()
	c.ang = want if snap else rotate_toward(c.ang, want, delta * 2.6)
	# lajur kiri terhadap arah laju
	var goal: Vector2 = r[0] + Vector2(d.y, -d.x) * lane
	var k: Kendaraan = c.node
	k.pos = goal if snap else k.pos.lerp(goal, 1.0 - exp(-delta * 5.0))
	if snap:
		k.position = k.pos.round()
	k.arah16 = posmod(int(round((PI * 0.5 - c.ang) / (PI / 8.0))), 16)
	if snap:
		k.show_frame()


func tick(delta: float, s: GameState, view: Rect2, player: Vector2, wide: float) -> void:
	horn = maxf(0.0, horn - delta)
	var near := view.grow(150)
	var bad := s.weather in ["deras", "petir"]
	for c in cars:
		var d: Dictionary = c.def
		var k: Kendaraan = c.node
		var on: bool = s.hour >= d.jam[0] and s.hour < d.jam[1] and not (bad and d.varian.begins_with("sepeda"))
		var seen := near.has_point(k.pos)
		if not on and not seen:
			c.out = true
		elif on and c.out and not near.has_point(_point(c.line, c.at)[0]):
			c.out = false
		k.visible = seen and not c.out
		if c.out:
			continue
		if c.wait > 0.0:
			c.wait -= delta
			c.v = 0.0
			if c.wait <= 0.0:
				c.dir = -c.dir
		else:
			var top: float = d.laju * (0.72 if bad else 1.0) * (0.75 + 0.25 * Db.ground(grid.surface(k.pos)).laju)
			if c.get("dorong", 0.0) > 0.0:
				c.dorong -= delta
				top *= 1.35
			var ahead := Vector2.from_angle(c.ang)
			var gap := _gap(k.pos, ahead, player, 26.0 + wide)
			for o in cars:
				if o != c and not o.out and o.node.pos.distance_squared_to(k.pos) < 26000.0 and ahead.dot(Vector2.from_angle(o.ang)) > -0.2:
					gap = minf(gap, _gap(k.pos, ahead, o.node.pos, 16.0))
			if gap < 95.0:
				top *= clampf((gap - 46.0) / 50.0, 0.0, 1.0)
				if seen and top <= 0.0 and horn <= 0.0 and gap == _gap(k.pos, ahead, player, 26.0 + wide) and d.suara != "":
					horn = 4.0
					Sfx.play("klakson", 0.5)
			c.v = move_toward(c.v, top, delta * (90.0 if top > c.v else 260.0))
			c.at += c.v * delta * c.dir
			if c.at <= 0.0 or c.at >= c.len:
				c.at = clampf(c.at, 0.0, c.len)
				c.wait = randf_range(1.5, 4.5)
		_place(c, false, delta)
		if seen:
			k.position = k.pos.round()
			k.roll(delta, c.v * delta, Db.ground(grid.surface(k.pos)).kasar)


## Klakson pemain: kendaraan di dekatnya memberi jalan dengan melaju lebih cepat sebentar.
func klakson(at: Vector2) -> void:
	for c in cars:
		if not c.out and c.node.pos.distance_to(at) < 180.0:
			c["dorong"] = 2.5


## Jarak ke benda di depan pada lajur yang sama, INF kalau tidak menghalangi.
static func _gap(at: Vector2, dir: Vector2, other: Vector2, wide: float) -> float:
	var to := other - at
	var f := to.dot(dir)
	return f if f > 0.0 and absf(to.dot(dir.orthogonal())) < wide else INF


## Kendaraan bermesin terdekat, untuk suara.
func loudest(ear: Vector2) -> Dictionary:
	var best := {}
	var top := 320.0
	for c in cars:
		if c.out or c.def.suara == "":
			continue
		var d: float = c.node.pos.distance_to(ear)
		if d < top:
			top = d
			best = {"suara": c.def.suara, "kuat": 1.0 - d / 320.0, "laju": c.v / 150.0}
	return best


## Gambar lampu lalu lintas saat ini: 1 hijau, 0 merah. `tegak` menghadap jalan utara-selatan.
static func lampu(t: float, tegak: bool) -> int:
	return int(hijau(t, tegak) == 2)


## 2 hijau, 1 kuning, 0 merah. Satu putaran 24 detik, kedua arah tidak pernah hijau bersamaan.
static func hijau(t: float, tegak: bool) -> int:
	var f := fmod(t + (12.0 if tegak else 0.0), 24.0)
	return 2 if f < 9.0 else (1 if f < 10.8 else 0)
