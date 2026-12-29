class_name Tendril
extends Node2D
## Sulur hitam yang melesat dari Sam ke sasaran lalu ditarik kembali. Digambar langsung, tanpa gambar tambahan.

var from: Node2D
var goal: Vector2
var chase: Node2D  ## bila diisi, ujung sulur mengikuti benda ini
var life := 0.42
var _t := 0.0
var _bend := 1.0


static func shoot(who: Node2D, to: Vector2, follow: Node2D = null, time := 0.42) -> Tendril:
	var t := Tendril.new()
	t.from = who
	t.goal = to
	t.chase = follow
	t.life = time
	t._bend = 1.0 if randf() < 0.5 else -1.0
	Fx.current.add_child(t)
	return t


func _process(delta: float) -> void:
	_t += delta
	if _t >= life or not is_instance_valid(from):
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var a := from.global_position + Vector2(0, -18)
	var b := (chase.global_position + Vector2(0, -10)) if is_instance_valid(chase) and chase.is_visible_in_tree() else goal
	var k := clampf(_t / 0.09, 0.0, 1.0) if _t < life * 0.6 else 1.0 - clampf((_t - life * 0.6) / (life * 0.4), 0.0, 1.0)
	b = a.lerp(b, k)
	var side := (b - a).orthogonal().normalized() * _bend
	var n := maxi(int(a.distance_to(b) / 5.0), 3)
	var pts: Array[Vector2] = []
	for i in n + 1:
		var u := float(i) / n
		pts.append((a.lerp(b, u) + side * sin(u * PI) * 11.0 * (1.0 - k * 0.6) + side * sin(u * 11.0 + _t * 26.0) * 2.0 * u).round())
	for i in pts.size():
		draw_circle(pts[i], lerpf(5.0, 2.6, float(i) / n) + 1.0, Color("7a1420"))
	for i in pts.size():
		draw_circle(pts[i], lerpf(5.0, 2.6, float(i) / n), Color("0b0910"))
	var d := (b - a).normalized()
	draw_colored_polygon(PackedVector2Array([b + d * 10.0, b + d.orthogonal() * 4.0, b - d.orthogonal() * 4.0]), Color("f3e9d2"))
