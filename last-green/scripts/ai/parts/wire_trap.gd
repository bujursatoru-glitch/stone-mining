class_name WireTrap
extends Node2D
## Jerat kawat Wire Weaver: aktif sebentar setelah dipasang, lalu menahan dan membunyikan alarm bila terinjak.
## Berguling di atasnya memutus jerat tanpa luka.

const ARM := 0.8
const RADIUS := 17.0

static var live: Array[WireTrap] = []

var _t := 0.0
var _life := 16.0
var _damage := 6.0


static func put(at: Vector2, damage: float) -> void:
	for i in range(live.size() - 1, -1, -1):
		if not is_instance_valid(live[i]):
			live.remove_at(i)
	if live.size() >= 4:
		live[0]._snap()
		live.pop_front()
	var n := WireTrap.new()
	n._damage = damage
	n.position = at
	n.z_index = -8
	Router.world.level.add_child(n)
	live.append(n)


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t > _life:
		queue_free()
		return
	var p := Router.world.player
	if _t > ARM and p and Telegraph.inside(p.global_position - global_position, RADIUS - 5.0):
		if p.invulnerable <= 0.0:
			p.take_hit({"damage": _damage, "knockback": 10.0, "from": global_position + Vector2(0, 1), "heavy": false, "source": self})
			p.slow = 1.8
			Events.noise.emit(global_position, 260.0, &"alarm")
			Sound.play_at("jerat", global_position)
		_snap()


func _snap() -> void:
	Fx.spawn("zap", global_position)
	queue_free()


func _draw() -> void:
	var on := _t > ARM
	var c := Color(1.0, 0.42, 0.32) if on else Color(1.0, 0.8, 0.4)
	c.a = (0.55 + 0.35 * sin(_t * (9.0 if on else 20.0))) * clampf(_life - _t, 0.0, 1.0)
	var pts := PackedVector2Array()
	for i in 9:
		var a := TAU * i / 8.0 + 0.2
		pts.append(Vector2(cos(a), sin(a) * Telegraph.SQUASH) * RADIUS * minf(_t * 3.0, 1.0))
	draw_polyline(pts, c, 1.0)
	for i in 4:
		draw_line(pts[i], pts[i + 4], Color(0.8, 0.86, 0.92, c.a * 0.8), 1.0)
	for i in range(0, 8, 2):
		draw_rect(Rect2(pts[i] - Vector2(1, 2), Vector2(3, 3)), Color(0.16, 0.17, 0.22))
		draw_rect(Rect2(pts[i] - Vector2(0, 1), Vector2.ONE), c)
