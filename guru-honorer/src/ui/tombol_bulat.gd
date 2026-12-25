class_name TombolBulat
extends Control
## Tombol sentuh bundar untuk HUD ponsel; bekerja dengan banyak jari sekaligus.
signal ditekan
var ikon := ""
var teks := ""
var tahan := false        # true = perilaku tekan-tahan
var aktif := false
var tonjol := false
var _jari := -1
func _init(i := "", t := "", d := 84) -> void: ikon = i; teks = t; custom_minimum_size = Vector2(d, d); size = custom_minimum_size; mouse_filter = Control.MOUSE_FILTER_IGNORE; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
func _ready() -> void: var k := Ui.Ikon.new(ikon, int(size.x * .42), Ui.TINTA if tonjol else Ui.KERTAS); k.name = "I"; add_child(k); k.position = (size - k.size) / 2 - Vector2(0, 8 if teks else 0)
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): _jari = -1; aktif = false; return
	if e is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed and _jari < 0 and p.distance_to(size / 2) < size.x * .56: _jari = e.index; aktif = true; queue_redraw(); ditekan.emit(); get_viewport().set_input_as_handled()
		elif not e.pressed and e.index == _jari: _jari = -1; aktif = false; queue_redraw()
func _draw() -> void:
	var r := size.x / 2
	var c := Ui.KUNYIT if tonjol else Color(.05, .08, .07, .55)
	Ui.gambar_bundar(self, size / 2, r, Color(c, .95 if tonjol else (.8 if aktif else .5)))
	Ui.gambar_bundar(self, size / 2, r, Color(1, 1, 1, .5 if aktif else .22), true)
	if teks: var f := Ui.huruf("Jakarta-SemiBold"); var w := f.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x; draw_string(f, Vector2(r - w / 2, size.y * .84), teks, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Ui.TINTA if tonjol else Ui.KERTAS)
