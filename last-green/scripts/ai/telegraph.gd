class_name Telegraph
extends Node2D
## Tanda bahaya di lantai sebelum serangan mendarat: lingkaran, kerucut, atau jalur. Warnanya terisi sampai serangan jatuh.

const EDGE := Color(1.0, 0.35, 0.28, 0.95)
const FILL := Color(0.93, 0.2, 0.22, 0.34)
const BACK := Color(0.75, 0.12, 0.2, 0.16)
const SQUASH := 0.62

var _kind := ""
var _time := 0.0
var _len := 1.0
var _size := Vector2.ZERO
var _angle := 0.0


func _ready() -> void:
	z_index = -8
	set_process(false)


func circle(at: Vector2, radius: float, time: float) -> void:
	_start("circle", at, Vector2(radius, radius), 0.0, time)


func cone(at: Vector2, radius: float, half_angle: float, dir: float, time: float) -> void:
	_start("cone", at, Vector2(radius, half_angle), dir, time)


func line(at: Vector2, length: float, width: float, dir: float, time: float) -> void:
	_start("line", at, Vector2(length, width), dir, time)


## Memindahkan bidikan tanpa mengulang hitungan.
func aim(at: Vector2, angle: float) -> void:
	global_position = at
	_angle = angle


## Apakah selisih posisi ini ada di dalam lingkaran lantai (yang tampak gepeng dari atas)?
static func inside(to: Vector2, radius: float) -> bool:
	return Vector2(to.x, to.y / SQUASH).length() < radius + 5.0


func _start(kind: String, at: Vector2, size: Vector2, angle: float, time: float) -> void:
	_kind = kind
	global_position = at
	_size = size
	_angle = angle
	_len = time
	_time = 0.0
	visible = true
	set_process(true)
	queue_redraw()


func stop() -> void:
	_kind = ""
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time > _len + 0.12:
		stop()


func _oval(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(Vector2(cos(a), sin(a) * SQUASH) * radius)
	return pts


func _wedge(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in 15:
		var v := Vector2.from_angle(_angle + lerpf(-_size.y, _size.y, i / 14.0)) * radius
		pts.append(Vector2(v.x, v.y * 0.8))
	return pts


func _bar(length: float) -> PackedVector2Array:
	var d := Vector2.from_angle(_angle)
	var n := d.orthogonal() * _size.y / 2.0
	return PackedVector2Array([n, n + d * length, -n + d * length, -n])


func _draw() -> void:
	if _kind == "":
		return
	var k := clampf(_time / _len, 0.02, 1.0)
	var full: PackedVector2Array
	var part: PackedVector2Array
	match _kind:
		"circle":
			full = _oval(_size.x)
			part = _oval(_size.x * k)
		"cone":
			full = _wedge(_size.x)
			part = _wedge(_size.x * k)
		_:
			full = _bar(_size.x)
			part = _bar(_size.x * k)
	var edge := EDGE if k < 1.0 else Color(1, 0.95, 0.85)
	edge.a *= 0.6 + 0.4 * absf(sin(_time * 14.0))
	draw_colored_polygon(full, BACK)
	draw_colored_polygon(part, FILL)
	full.append(full[0])
	draw_polyline(full, edge, 1.5)
