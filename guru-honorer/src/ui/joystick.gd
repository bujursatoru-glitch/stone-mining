class_name Joystick
extends Control
## Joystick mengambang: muncul di tempat ibu jari menyentuh separuh layar gerak.
var nilai := Vector2.ZERO
var _jari := -1
var _o := Vector2.ZERO
var _p := Vector2.ZERO
var kidal := false
const R := 74.0
func _ready() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree(): lepas(); return
	if e is InputEventScreenTouch or e is InputEventScreenDrag: e = e.xformed_by(get_global_transform_with_canvas().affine_inverse())
	if e is InputEventScreenTouch:
		var daerah: bool = e.position.x > size.x * .58 if kidal else e.position.x < size.x * .42
		if e.pressed and _jari < 0 and daerah and e.position.y > size.y * .28: _jari = e.index; _o = e.position; _p = _o; get_viewport().set_input_as_handled(); queue_redraw()
		elif not e.pressed and e.index == _jari: lepas()
	elif e is InputEventScreenDrag and e.index == _jari:
		_p = e.position; var d := _p - _o
		if d.length() > R * 1.6: _o = _p - d.normalized() * R * 1.6
		nilai = ((_p - _o) / R).limit_length(1); get_viewport().set_input_as_handled(); queue_redraw()
func punya(i: int) -> bool: return i == _jari
func lepas() -> void: if _jari >= 0 or nilai != Vector2.ZERO: _jari = -1; nilai = Vector2.ZERO; queue_redraw()
func _draw() -> void:
	var o := _o if _jari >= 0 else Vector2(size.x * (.86 if kidal else .125), size.y * .76); var a := 1.0 if _jari >= 0 else .45
	Ui.gambar_bundar(self, o, R, Color(.05, .08, .07, .32 * a))
	Ui.gambar_bundar(self, o, R, Color(1, 1, 1, .30 * a), true)
	Ui.gambar_bundar(self, o + nilai * R * .8, 30, Color(Ui.KERTAS, .75 * a))
