class_name AdeganTidur
extends Control
## Kamar pemain di malam hari: napas pelan di balik sarung, bulan lewat di jendela, lalu fajar. Ketuk untuk melewati.

signal usai

const LUAS := Vector2(320, 180)
const KIRI := 70.0                 ## gambar kamar lebih lebar ke kiri dan kanan untuk layar ponsel
const JENDELA := Rect2(172, 14, 80, 70)

var lama := 4.2
var hujan := false
var _t := 0.0
var _done := false
var _glow := Control.new()


func _init(wet: bool, seconds := 4.2) -> void:
	hujan = wet
	lama = seconds
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP


func _ready() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	_glow.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_glow.mouse_filter = MOUSE_FILTER_IGNORE
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


func _process(d: float) -> void:
	_t += d
	queue_redraw()
	_glow.queue_redraw()
	if _t >= lama and not _done:
		_finish()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and _t > 0.5 and not _done:
		_finish()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_pressed() and _t > 0.5 and not _done and not e is InputEventMouse:
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	_done = true
	usai.emit()


func _scale() -> float:
	return maxf(1.0, floorf(minf(size.x / LUAS.x, size.y / LUAS.y) + 0.02))


func _from() -> Vector2:
	return ((size - LUAS * _scale()) * 0.5).round()


## 0 tengah malam, 1 matahari sudah terbit.
func _dawn() -> float:
	return smoothstep(lama * 0.55, lama * 0.95, _t)


func _draw() -> void:
	var k := _scale()
	var o := _from()
	draw_rect(Rect2(Vector2.ZERO, size), Color("0d0a09"))
	draw_set_transform(o, 0.0, Vector2(k, k))
	var dawn := _dawn()
	var top := Color("141d3a").lerp(Color("7fb0c8"), dawn)
	var low := Color("2b3a63").lerp(Color("f4c08a"), dawn)
	if hujan:
		top = top.lerp(Color("5a6670"), 0.5 * dawn + 0.2)
		low = low.lerp(Color("8a949a"), 0.6 * dawn + 0.2)
	for i in 14:
		draw_rect(Rect2(JENDELA.position + Vector2(0, i * 5), Vector2(JENDELA.size.x, 5)), top.lerp(low, i / 13.0))
	if not hujan:
		for i in 16:
			var p := JENDELA.position + Vector2((i * 37) % 78 + 1, (i * 23) % 44 + 3)
			draw_rect(Rect2(p, Vector2.ONE), Color(1, 1, 0.9, (1.0 - dawn) * (0.5 + 0.5 * sin(_t * 3.0 + i * 1.7))))
		var m := JENDELA.position + Vector2(lerpf(12, 62, clampf(_t / lama, 0.0, 1.0)), 24.0 - 14.0 * sin(PI * clampf(_t / lama, 0.0, 1.0)))
		draw_circle(m.round(), 6.0, Color(0.95, 0.95, 0.85, 1.0 - dawn))
		draw_circle((m + Vector2(3, -2)).round(), 5.0, Color(top, 1.0 - dawn))
	# siluet pucuk pohon dan sawit di luar jendela
	var hill := Color("0f1a24").lerp(Color("4b7a55"), dawn)
	var near := Color("0a131b").lerp(Color("365f45"), dawn)
	draw_rect(Rect2(JENDELA.position.x, JENDELA.end.y - 13, JENDELA.size.x, 13), hill)
	for i in 9:
		draw_circle(JENDELA.position + Vector2(3 + i * 10, 58 - absf(sin(i * 2.3)) * 5.0).round(), 7.0, hill)
	for e: Vector2 in [Vector2(21, 38), Vector2(63, 44)]:
		var top_: Vector2 = JENDELA.position + e
		draw_rect(Rect2(top_, Vector2(2, 70 - e.y)), near)
		for j in 7:
			var r := PI + j * PI / 6.0
			var mid := top_ + Vector2(cos(r) * 7.0, sin(r) * 6.0)
			draw_polyline(PackedVector2Array([top_, mid.round(), (mid + Vector2(cos(r) * 5.0, 4.0)).round()]), near, 2.0)
	draw_rect(Rect2(JENDELA.position.x, JENDELA.end.y - 5, JENDELA.size.x, 5), near)
	if hujan:
		for i in 26:
			var y := fposmod(_t * 190.0 + i * 31.0, 74.0)
			draw_rect(Rect2(JENDELA.position + Vector2((i * 29) % 80, minf(y, 64.0)), Vector2(1, 6)), Color(0.75, 0.85, 0.95, 0.55))
	var light := Color(0.47, 0.48, 0.70).lerp(Color(1.0, 0.96, 0.88), dawn)
	_put("tidur/kamar", light, -KIRI)
	_put("tidur/orang/%d" % (int(_t * 1.7) % 4), light, 0.0)
	# huruf Z naik dari bantal
	for i in 3:
		var q := fposmod(_t * 0.42 + i / 3.0, 1.0)
		var a := sin(q * PI) * (1.0 - dawn)
		var at := Vector2(104 + sin(q * 5.0 + i) * 4.0 + q * 14.0, 70 - q * 34.0).round()
		var s := 3 + int(q * 4.0)
		var c := Color(0.86, 0.92, 1.0, a)
		draw_rect(Rect2(at, Vector2(s, 1)), c)
		draw_rect(Rect2(at + Vector2(0, s - 1), Vector2(s, 1)), c)
		for j in range(1, s - 1):
			draw_rect(Rect2(at + Vector2(s - 1 - j, j), Vector2.ONE), c)
	draw_set_transform(Vector2.ZERO)
	var wide := minf(size.x, (LUAS.x + KIRI * 2.0) * k)
	var edge := (size.x - wide) * 0.5
	for i in 12:     # tepi gelap yang memudar
		draw_rect(Rect2(edge + i * 3 * k, 0, 3 * k, size.y), Color(0.05, 0.04, 0.035, 0.6 - i * 0.05))
		draw_rect(Rect2(edge + wide - (i + 1) * 3 * k, 0, 3 * k, size.y), Color(0.05, 0.04, 0.035, 0.6 - i * 0.05))


func _put(n: String, tint: Color, x: float) -> void:
	var r := Art.rect(n)
	draw_texture_rect_region(Art.sheet(n), Rect2(Art.offset(n) + Vector2(x, 0), r.size), r, tint)


## Cahaya lampu minyak yang bergoyang, lalu sinar pagi yang masuk dari jendela.
func _draw_glow() -> void:
	var k := _scale()
	var dawn := _dawn()
	_glow.draw_set_transform(_from(), 0.0, Vector2(k, k))
	var tex := Art.tex("ui/cahaya")
	var r := 128.0 + sin(_t * 9.0) * 3.0 + sin(_t * 23.0) * 1.5
	_glow.draw_texture_rect(tex, Rect2(Vector2(303, 49) - Vector2(r, r) * 0.5, Vector2(r, r)), false, Color(1.0, 0.62, 0.28, 0.5 * (1.0 - dawn * 0.8)))
	if not hujan and dawn > 0.0:
		_glow.draw_colored_polygon(PackedVector2Array([Vector2(172, 84), Vector2(252, 84), Vector2(196, 172), Vector2(84, 172)]), Color(1.0, 0.78, 0.45, 0.16 * dawn))
