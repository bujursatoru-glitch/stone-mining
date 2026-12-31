class_name Galon
extends Node2D
## Galon kosong yang bisa dibanting: memantul, menggelinding, berbunyi, dan bisa ikut tertendang pemain.

signal ditendang

const LUAR := Vector2(5, 4)

var grid: WorldGrid
var pos := Vector2.ZERO
var laju := Vector2.ZERO
var z := 0.0
var vz := 0.0
var umur := 14.0                   ## detik sebelum galonnya memudar dan dibereskan
var pantul := 0                    ## sudah memantul berapa kali
var body := Sprite2D.new()
var suara := Callable()            ## suara(nama, titik, keras)
var _putar := 0.0
var _tegak := false
var _bayang := Sprite2D.new()
var _jeda := 0.0


func _init(g: WorldGrid, at: Vector2, tegak := false) -> void:
	grid = g
	pos = at
	position = at.round()
	_tegak = tegak
	add_child(_bayang)
	add_child(body)
	Art.put(_bayang, "duo/galon/rebah")
	_bayang.modulate = Color(0, 0, 0, 0.22)
	_bayang.scale = Vector2(0.8, 0.35)
	_gambar()


## Dilempar dengan kecepatan `v` di tanah dan `naik` ke atas.
func lempar(v: Vector2, naik: float, dari := 0.0) -> void:
	_tegak = false
	laju = v
	vz = naik
	z = maxf(z, dari)


func diam() -> bool:
	return z <= 0.0 and laju.length_squared() < 4.0


## Kembali false kalau sudah boleh dibuang.
func tick(delta: float, pemain: Pemain) -> bool:
	umur -= delta
	_jeda -= delta
	if umur <= 0.0: return false
	modulate.a = clampf(umur, 0.0, 1.0)
	if pemain != null and pemain.visible and pemain.vehicle == "" and z < 12.0 and _jeda <= 0.0 and pos.distance_to(pemain.pos) < 13.0 and pemain.speed_now > 20.0:
		_jeda = 0.5
		umur = maxf(umur, 6.0)
		lempar((pemain.facing() * 0.8 + (pos - pemain.pos).normalized() * 0.3).normalized() * maxf(80.0, pemain.speed_now * 1.3), 70.0)
		_bunyi("galon_pantul", 0.6)
		ditendang.emit()
	if z > 0.0 or vz > 0.0:
		z += vz * delta
		vz -= 420.0 * delta
		if z <= 0.0:
			z = 0.0
			pantul += 1
			_bunyi("galon_pantul", clampf(-vz / 200.0, 0.15, 1.0))
			vz = -vz * 0.52 if vz < -60.0 else 0.0
			laju *= 0.82
	if laju.length_squared() > 1.0:
		var q := pos + laju * delta
		if grid.blocked(q, LUAR):
			if not grid.blocked(Vector2(pos.x, q.y), LUAR): laju.x = -laju.x * 0.5
			else: laju.y = -laju.y * 0.5
			if laju.length() > 50.0: _bunyi("galon_pantul", 0.4)
			q = pos
		_putar += (q - pos).length() * 0.12 + (delta * 7.0 if z > 0.0 else 0.0)
		pos = q
	laju = laju.move_toward(Vector2.ZERO, delta * (46.0 if z <= 0.0 else 8.0))
	position = pos.round()
	_gambar()
	return true


func _gambar() -> void:
	Art.put(body, "duo/galon/tegak" if _tegak else ("duo/galon/rebah" if diam() else "duo/galon/putar/%d" % (int(_putar) % 8)))
	body.position.y = -roundf(z) - (0.0 if _tegak or diam() else 7.0)
	_bayang.visible = z > 3.0


func _bunyi(n: String, keras: float) -> void:
	if suara.is_valid(): suara.call(n, pos, keras)
