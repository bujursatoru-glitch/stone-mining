class_name Motif
extends Control
## Pita ukiran sulur Kalimantan, diulang sepanjang lebar kontrol tanpa skala pecahan.

var terang := 1.0


func _init(k := 1.0) -> void:
	terang = k
	custom_minimum_size = Vector2(16, 8)
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true


func _draw() -> void:
	var t := Art.tex("ui/motif")
	var n := int(size.x / 16.0)
	var x0 := roundf((size.x - n * 16.0) * 0.5)
	for i in n:
		draw_texture_rect(t, Rect2(x0 + i * 16, 0, 16, 8), false, Color(1, 1, 1, terang))
