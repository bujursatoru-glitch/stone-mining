class_name Joystick
extends Control
## Joystick mengambang: muncul di tempat ibu jari menyentuh separuh layar gerak.
var nilai := Vector2.ZERO
var _jari := -1
var _o := Vector2.ZERO
var _p := Vector2.ZERO
var kidal := false
const R := 74.0
func _ready() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree(): lepas(); return
	if e is InputEventScreenTouch:
		var kiri: bool = e.position.x < size.x * .42
		if e.pressed and _jari < 0 and kiri != kidal and e.position.y > size.y * .28: _jari = e.index; _o = e.position; _p = _o; get_viewport().set_input_as_handled(); queue_redraw()
		elif not e.pressed and e.index == _jari: lepas()
	elif e is InputEventScreenDrag and e.index == _jari:
		_p = e.position; var d := _p - _o
		if d.length() > R * 1.6: _o = _p - d.normalized() * R * 1.6
		nilai = ((_p - _o) / R).limit_length(1); get_viewport().set_input_as_handled(); queue_redraw()
func punya(i: int) -> bool: return i == _jari
func lepas() -> void: if _jari >= 0 or nilai != Vector2.ZERO: _jari = -1; nilai = Vector2.ZERO; queue_redraw()
func _draw() -> void:
	var o := _o if _jari >= 0 else Vector2(size.x * (.86 if kidal else .125), size.y * .76); var a := 1.0 if _jari >= 0 else .45
	draw_circle(o, R, Color(.05, .08, .07, .32 * a), true, -1, true); draw_arc(o, R, 0, TAU, 56, Color(1, 1, 1, .30 * a), 2, true); draw_circle(o + nilai * R * .8, 30, Color(Ui.KERTAS, .75 * a), true, -1, true)
