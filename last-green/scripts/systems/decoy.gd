class_name Decoy
extends Node2D
## Umpan suara: dilempar, lalu berbunyi berkala dan menarik robot.

var _life := 6.0
var _beep := 0.55


func setup(from: Vector2, dir: Vector2, d: ItemData) -> void:
	_life = d.duration
	global_position = from
	var s := Sprite2D.new()
	s.texture = d.icon
	s.scale = Vector2(0.75, 0.75)
	s.position = Vector2(0, -16)
	add_child(s)
	var goal := from + dir * 96.0
	var q := PhysicsRayQueryParameters2D.create(from, goal, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		goal = hit.position - dir * 10.0
	Sound.play("ayun1", -6.0)
	var t := create_tween().set_parallel()
	t.tween_property(self, "global_position", goal, 0.42)
	t.tween_property(s, "position:y", -34.0, 0.21).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.chain().tween_property(s, "position:y", -6.0, 0.21).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _physics_process(delta: float) -> void:
	_life -= delta
	_beep -= delta
	if _beep <= 0.0:
		_beep = 0.85
		Fx.spawn("ping", global_position, 0.0, true)
		Sound.play_at("umpan", global_position, -3.0)
		Events.noise.emit(global_position, 250.0, &"umpan")
	if _life <= 0.0:
		Fx.spawn("hit", global_position + Vector2(0, -6))
		queue_free()
