class_name Tubuh
extends Control
## Tiga batang kecil di papan keadaan: kenyang, air, dan bersih. Berdenyut kemerahan kalau ada yang perlu diurus.

const LEBAR := 24.0

var _n := [100.0, 100.0, 100.0]


func _init() -> void:
	custom_minimum_size = Vector2(116, 11)
	mouse_filter = MOUSE_FILTER_IGNORE


func isi(k: float, a: float, b: float) -> void:
	var l := [snappedf(k, 2.0), snappedf(a, 2.0), snappedf(b, 2.0)]
	if l != _n:
		_n = l
		queue_redraw()


func _draw() -> void:
	for i in 3:
		var x := i * (LEBAR + 15.0)
		var g: Texture2D = Art.icon(["makan", "haus", "bersih"][i])
		draw_texture_rect(g, Rect2(x, 0, 11, 11), false)
		var c: Color = [Color("e0a04a"), Color("5fb4d8"), Color("7cc49a")][i]
		if _n[i] < 22.0: c = Color("e0563c")
		draw_rect(Rect2(x + 12, 3, LEBAR, 6), Color("120f14"))
		draw_rect(Rect2(x + 13, 4, LEBAR - 2.0, 4), Color("3a3038"))
		draw_rect(Rect2(x + 13, 4, roundf((LEBAR - 2.0) * _n[i] / 100.0), 4), c)
		draw_rect(Rect2(x + 13, 4, roundf((LEBAR - 2.0) * _n[i] / 100.0), 1), c.lightened(0.35))
