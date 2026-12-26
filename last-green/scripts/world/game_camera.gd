class_name GameCamera
extends Camera2D
## Kamera mengikuti pemain dengan sedikit pandangan ke depan, dibatasi tepi area, dengan guncangan yang bisa dimatikan.

const LOOK := 26.0

var target: Node2D
var focus := Vector2.INF  ## titik khusus (cutscene, bos)
var focus_weight := 0.0
var _look := Vector2.ZERO
var _trauma := 0.0
var _t := 0.0
var _pos := Vector2.ZERO


func _ready() -> void:
	Events.shake.connect(func(s: float) -> void: _trauma = minf(_trauma + s * float(Settings.value("shake")), 1.0))
	process_physics_priority = 50


func snap() -> void:
	if target:
		_look = Vector2.ZERO
		_pos = target.global_position - Vector2(0, 18)
		_place()


func set_bounds(r: Rect2, view: Vector2) -> void:
	# Area yang lebih kecil dari layar diletakkan di tengah.
	var c := r.get_center()
	limit_left = int(r.position.x if r.size.x > view.x else c.x - view.x / 2.0)
	limit_right = int(r.end.x if r.size.x > view.x else c.x + view.x / 2.0)
	limit_top = int(r.position.y if r.size.y > view.y else c.y - view.y / 2.0)
	limit_bottom = int(r.end.y if r.size.y > view.y else c.y + view.y / 2.0)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var vel: Vector2 = target.velocity if target is CharacterBody2D else Vector2.ZERO
	_look = _look.lerp(vel.normalized() * LOOK * clampf(vel.length() / 150.0, 0.0, 1.0), 1.0 - exp(-2.6 * delta))
	var goal := target.global_position - Vector2(0, 18) + _look
	if focus.is_finite() and focus_weight > 0.0:
		goal = goal.lerp(focus, focus_weight)
		_pos = _pos.lerp(goal, 1.0 - exp(-4.0 * delta))
	else:
		_pos = _pos.lerp(goal, 1.0 - exp(-14.0 * delta))
	_t += delta * 34.0
	_trauma = maxf(_trauma - delta * 1.9, 0.0)
	_place()


func _place() -> void:
	var s := _trauma * _trauma
	global_position = _pos.round() + (Vector2(sin(_t * 1.7) + sin(_t * 0.9), cos(_t * 1.3) + sin(_t * 2.1)) * 4.0 * s).round()
