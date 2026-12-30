class_name Fx
extends Node2D
## Partikel, teks melayang, dan benda jatuh. Satu node, satu atlas, jumlahnya dibatasi.

const MAX := 260

var _p: Array = []
var _text: Array = []
var _font: Font = preload("res://fonts/tebal.woff2")


func add(img: String, at: Vector2, vel: Vector2, life: float, color := Color.WHITE, grav := 0.0, scale_ := 1.0, floor_ := INF) -> void:
	if life > 0.9 and randf() > [0.4, 0.75, 1.0][Settings.rinci("vfx")]:       # partikel hiasan dikurangi di perangkat lemah
		return
	if _p.size() >= [90, 170, MAX][Settings.rinci("vfx")]:
		_p.pop_front()
	_p.append({"src": Art.rect(img), "tex": Art.sheet(img), "p": at, "v": vel, "l": life, "m": life, "c": color, "g": grav, "s": scale_, "f": floor_})


func burst(img: String, at: Vector2, n: int, color := Color.WHITE, speed := 50.0, life := 0.7, grav := 90.0, scale_ := 1.0) -> void:
	for i in n:
		var a := randf() * TAU
		add(img, at + Vector2(randf_range(-4, 4), randf_range(-4, 4)), Vector2(cos(a), sin(a) * 0.7 - 0.6) * speed * randf_range(0.4, 1.0), life * randf_range(0.6, 1.0), color, grav, scale_)


func dust(at: Vector2) -> void:
	add("ui/debu", at + Vector2(randf_range(-4, 4), 0), Vector2(randf_range(-8, 8), -8), 0.45, Color(1, 1, 1, 0.55), 0.0, 0.8)


## Teks melayang di dunia.
func say(t: String, at: Vector2, color := Color("fff3d6"), life := 1.5) -> void:
	for e in _text:
		if e.p.distance_to(at) < 14.0:
			e.p.y -= 13.0
	_text.append({"t": t, "p": at, "l": life, "m": life, "c": color})
	if _text.size() > 12:
		_text.pop_front()


func _process(delta: float) -> void:
	if _p.is_empty() and _text.is_empty():
		return
	for i in range(_p.size() - 1, -1, -1):
		var e: Dictionary = _p[i]
		e.l -= delta
		if e.l <= 0.0:
			_p.remove_at(i)
			continue
		e.v.y += e.g * delta
		e.p += e.v * delta
		if e.p.y > e.f and e.v.y > 0.0:
			e.p.y = e.f
			e.v = Vector2(e.v.x * 0.5, -e.v.y * 0.38 if e.v.y > 24.0 else 0.0)
	for i in range(_text.size() - 1, -1, -1):
		var e: Dictionary = _text[i]
		e.l -= delta
		e.p.y -= delta * (30.0 if e.l > e.m - 0.4 else (9.0 if e.m < 2.0 else 1.0))
		if e.l <= 0.0:
			_text.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for e in _p:
		var src: Rect2 = e.src
		var size: Vector2 = src.size * e.s
		var c: Color = e.c
		c.a *= clampf(e.l / e.m * 2.2, 0.0, 1.0)
		draw_texture_rect_region(e.tex, Rect2((e.p - size * 0.5).round(), size), src, c)
	for e in _text:
		var a := clampf(e.l * 2.5, 0.0, 1.0)
		var w := _font.get_string_size(e.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var at: Vector2 = e.p - Vector2(w * 0.5, 0)
		draw_string_outline(_font, at, e.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0.07, 0.13, 0.13, a))
		var c: Color = e.c
		c.a = a
		draw_string(_font, at, e.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c)
