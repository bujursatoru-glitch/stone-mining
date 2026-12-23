class_name Bola
extends Node2D
## Bola anak-anak di lapangan: menggelinding, memantul, dan bisa ditendang siapa saja, termasuk pemain.

signal gol(at: Vector2)

const LUAR := 14.0

var area: Rect2
var grid: WorldGrid
var fx: Fx
var pos := Vector2.ZERO
var laju := Vector2.ZERO
var z := 0.0
var vz := 0.0
var ramai := 1.5                   ## detik sebelum bolanya dibawa pulang kalau tidak ada yang bermain
var body := Sprite2D.new()
var _putar := 0.0
var _gawang: Array = []            ## [Rect2, titik tengah]
var _jeda := 0.0


func _init(a: Rect2, g: WorldGrid) -> void:
	area = a
	grid = g
	add_child(body)
	Art.put(body, "obj/bola/0")
	for b in Db.map.benda:
		if b[0] in ["gawang_kiri", "gawang_kanan"] and a.grow(30).has_point(Vector2(b[1], b[2])):
			_gawang.append([Rect2(b[1] - 12, b[2] - 26, 24, 46), Vector2(b[1], b[2])])


## Ke mana sebaiknya bola ditendang: gawang lawan, atau tengah lapangan kalau tidak ada gawang.
func sasaran(n: Warga) -> Vector2:
	if _gawang.size() == 2 and n.slot % 5 != 4:
		return _gawang[n.slot % 2][1] + Vector2(0, randf_range(-10, 10))
	return area.get_center() + Vector2(cos(n.slot * 2.4), sin(n.slot * 1.7)) * area.size * 0.32


func sepak(v: Vector2, naik := 0.0) -> void:
	laju = v
	vz = naik
	Sfx.play("bola", 0.35)


## Kembali false kalau bolanya sudah tidak dipakai.
func tick(delta: float, near: Rect2, pemain: Pemain) -> bool:
	ramai -= delta
	_jeda -= delta
	visible = near.has_point(pos)
	if ramai <= 0.0:
		return false
	if visible and pemain.visible and pemain.vehicle == "" and z < 16.0 and pos.distance_to(pemain.pos) < 13.0 and _jeda <= 0.0:
		_jeda = 0.35
		var dorong := maxf(pemain.speed_now * 1.9, 90.0)
		sepak((pemain.facing() * 0.8 + (pos - pemain.pos).normalized() * 0.35).normalized() * dorong, 60.0 if pemain.speed_now > 100.0 else 12.0)
	z += vz * delta
	vz -= 320.0 * delta
	if z <= 0.0:
		z = 0.0
		vz = -vz * 0.45 if vz < -40.0 else 0.0
	var step := laju * delta
	if step.length_squared() > 0.0:
		var q := pos + step
		if not area.has_point(q):
			if q.x < area.position.x or q.x > area.end.x: laju.x = -laju.x * 0.6
			if q.y < area.position.y or q.y > area.end.y: laju.y = -laju.y * 0.6
			q = q.clamp(area.position, area.end)
		if z < 18.0 and grid.blocked(q, Vector2(3, 3)):
			if not grid.blocked(Vector2(pos.x, q.y), Vector2(3, 3)): laju.x = -laju.x * 0.55
			else: laju.y = -laju.y * 0.55
			q = pos
		_putar += step.length() * 0.11
		pos = q
		if z < 24.0 and _jeda <= 0.0:
			for g in _gawang:
				if (g[0] as Rect2).has_point(pos):
					_jeda = 2.0
					gol.emit(pos)
					laju = (area.get_center() - pos).normalized() * 90.0
					vz = 40.0
	laju = laju.move_toward(Vector2.ZERO, delta * (70.0 if z <= 0.0 else 12.0))
	position = pos.round()
	Art.put(body, "obj/bola/%d" % (int(_putar) % 4))
	body.position.y = -roundf(z)
	return true
