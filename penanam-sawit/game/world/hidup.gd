class_name Hidup
extends Node2D
## Ayam, kupu-kupu, dan kunang-kunang. Hanya hiasan, tidak disimpan.

var chickens: Array = []
var flies: Array = []             ## kupu-kupu siang, kunang-kunang malam
var _t := 0.0


func setup(sorted: Node2D) -> void:
	for at in [Vector2(1890, 1150), Vector2(1934, 1168), Vector2(1880, 1190), Vector2(790, 1160)]:
		var sp := Art.sprite("obj/ayam0")
		sp.position = at
		sorted.add_child(sp)
		chickens.append({"sp": sp, "home": at, "to": at, "w": randf_range(1.0, 4.0)})
	for i in 14:
		flies.append({"p": Vector2.ZERO, "a": randf() * TAU, "s": randf_range(0.7, 1.3), "c": Color([ "ffd84d", "f4f1e4", "ff9d5c", "9ad7f2"][i % 4])})


func tick(delta: float, view: Rect2, night: float, grid: WorldGrid, wet: bool) -> void:
	_t += delta
	for c in chickens:
		var sp: Sprite2D = c.sp
		if not view.grow(60).has_point(sp.position):
			continue
		c.w -= delta
		if c.w <= 0.0:
			if sp.position.distance_to(c.to) < 2.0:
				c.w = randf_range(0.8, 3.5)
				var q: Vector2 = c.home + Vector2(randf_range(-40, 40), randf_range(-20, 24))
				if not grid.blocked(q, Vector2(6, 4)):
					c.to = q
			else:
				var d: Vector2 = (c.to - sp.position).normalized()
				sp.position += d * 34.0 * delta
				sp.scale.x = -1.0 if d.x < 0.0 else 1.0
		var peck: bool = c.w > 0.0 and fposmod(_t * 2.0 + c.home.x, 3.0) < 1.0
		Art.put(sp, "obj/ayam1" if peck else "obj/ayam0")
	for f in flies:
		if not view.grow(40).has_point(f.p):
			f.p = Vector2(randf_range(view.position.x, view.end.x), randf_range(view.position.y, view.end.y))
		f.a += delta * randf_range(-3.0, 3.0)
		f.p += Vector2(cos(f.a), sin(f.a) * 0.7) * (22.0 if night < 0.5 else 9.0) * f.s * delta
	visible = not wet
	if visible:
		queue_redraw()


func _draw() -> void:
	var night := modulate.v < 0.5
	for i in flies.size():
		var f: Dictionary = flies[i]
		if i % 2 == 0 and not night:
			var open := 2.0 if sin(_t * 16.0 * f.s + i) > 0.0 else 1.0
			draw_rect(Rect2((f.p - Vector2(open, 1)).round(), Vector2(open, 2)), f.c)
			draw_rect(Rect2((f.p + Vector2(1, -1)).round(), Vector2(open, 2)), f.c)
			draw_rect(Rect2(f.p.round(), Vector2(1, 2)), Color("3a2d28"))


## Titik cahaya kunang-kunang untuk peta cahaya.
func glow_points() -> Array:
	var out := []
	for i in flies.size():
		var k := maxf(0.0, sin(_t * 1.7 * flies[i].s + i * 1.9))
		if k > 0.2:
			out.append([flies[i].p, k])
	return out
