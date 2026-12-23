class_name Batang
extends Control
## Batang nilai dengan bingkai pixel.

var value := 0.0:
	set(v):
		if v != value:
			value = v
			queue_redraw()
var max_value := 100.0:
	set(v):
		if v != max_value:
			max_value = v
			queue_redraw()
var color := "hijau":
	set(v):
		if v != color:
			color = v
			queue_redraw()

static var _under: StyleBoxTexture
static var _fill := {}


func _init(v: float, m: float, c: String, sz: Vector2) -> void:
	value = v
	max_value = m
	color = c
	custom_minimum_size = sz
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	if _under == null:
		_under = Kit.box("bar_bg", [3], [0])
	if not _fill.has(color):
		_fill[color] = Kit.box("bar_" + color, [2], [0])
	draw_style_box(_under, Rect2(Vector2.ZERO, size))
	var w := (size.x - 4.0) * clampf(value / maxf(0.001, max_value), 0.0, 1.0)
	if w >= 1.0:
		draw_style_box(_fill[color], Rect2(2, 2, maxf(4.0, roundf(w)), size.y - 4.0))
