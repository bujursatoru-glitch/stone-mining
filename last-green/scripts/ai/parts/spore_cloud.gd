class_name SporeCloud
extends Node2D
## Awan spora sementara dari mutan yang pecah. Menambah paparan, tidak menghabisi.

var _life := 5.0
var _r := 34.0
var _t := 0.0


static func put(at: Vector2, radius := 34.0, life := 5.0, quiet := false) -> void:
	var n := SporeCloud.new()
	n._r = radius
	n._life = life
	n.position = at
	n.z_index = 4
	n.add_to_group("awan_spora")
	Router.world.level.add_child(n)
	if not quiet:
		Fx.spawn("spora", at + Vector2(0, -8), 0.0, false, Color.WHITE, radius / 24.0)
		Sound.play_at("spora", at, -4.0)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t > _life:
		queue_free()
		return
	var p := Router.world.player
	if p and Telegraph.inside(p.global_position - global_position, _r):
		Game.exposure = minf(Game.exposure + 22.0 * delta * (0.35 if Game.flag("punya_masker") else 1.0), 100.0)
	queue_redraw()


func _draw() -> void:
	var a := clampf(_life - _t, 0.0, 1.0) * clampf(_t * 3.0, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, Telegraph.SQUASH))
	draw_circle(Vector2.ZERO, _r, Color(0.62, 0.8, 0.3, 0.16 * a))
	draw_arc(Vector2.ZERO, _r, 0.0, TAU, 28, Color(0.78, 0.92, 0.42, 0.4 * a), 1.0)
	draw_set_transform(Vector2.ZERO)
	for i in 14:
		var g := i * 2.399 + _t * 0.4
		var q := Vector2(cos(g), sin(g) * 0.6) * _r * sqrt((i + 0.5) / 14.0) - Vector2(0, fmod(_t * 12.0 + i * 5.0, 18.0))
		draw_rect(Rect2(q.round(), Vector2(2, 2) if i % 3 == 0 else Vector2.ONE), Color(0.86, 1.0, 0.5, a * 0.8))
