class_name Flare
extends Node2D
## Suar: dilempar, menyala panas beberapa detik. Membakar mutan di dekatnya, membongkar samaran, dan menakuti Hollow Grazer.

var _life := 5.0
var _radius := 74.0
var _tick := 0.45
var _light: Sprite2D
var _burned: Dictionary = {}


func setup(from: Vector2, dir: Vector2, d: ItemData) -> void:
	_life = d.duration
	_radius = d.radius
	global_position = from
	var goal := from + dir * 84.0
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, goal, 1))
	if not hit.is_empty():
		goal = hit.position - dir * 10.0
	_light = Sprite2D.new()
	_light.texture = Fx.FRAMES.get_frame_texture("glow_warm", 0)
	_light.scale = Vector2.ONE * 1.6
	_light.modulate = Color(1.6, 0.9, 0.6)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = m
	add_child(_light)
	Sound.play("suar")
	create_tween().tween_property(self, "global_position", goal, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_life -= delta
	_tick -= delta
	_light.scale = Vector2.ONE * (1.5 + 0.18 * sin(_life * 31.0))
	queue_redraw()
	if _tick <= 0.0:
		_tick = 0.5
		Fx.spawn("hit", global_position + Vector2(randf_range(-4, 4), -6))
		for r: Node2D in get_tree().get_nodes_in_group("robot"):
			if r.has_method("burn") and r.visible and not _burned.has(r) and Telegraph.inside(r.global_position - global_position, _radius):
				_burned[r] = true
				r.burn(16.0, 1.6)
	if _life <= 0.0:
		queue_free()


func _draw() -> void:
	for i in 3:
		var h := 6.0 + 4.0 * sin(_life * 23.0 + i * 2.0)
		draw_line(Vector2(i * 2 - 2, 0), Vector2(i * 2 - 2, -h), [Color(1.0, 0.45, 0.25), Color(1.0, 0.95, 0.75), Color(1.0, 0.7, 0.3)][i], 2.0)
