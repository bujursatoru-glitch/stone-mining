class_name Putar
extends Control
## Ajakan memutar ponsel ke posisi mendatar. Menutup seluruh layar dan menahan waktu permainan.

var _t := 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Kit.theme()


func _ready() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(v)
	var gap := Control.new()
	gap.custom_minimum_size.y = 120
	v.add_child(gap)
	for l in [Kit.title(Db.t("Putar ponselmu"), 22, Color("ffd76a")), Kit.label(Db.t("Permainan ini dimainkan mendatar."), 13, Kit.CREAM)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)


func _process(d: float) -> void:
	_t += d
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("1b1412"))
	var k := clampf(fposmod(_t, 2.6) - 0.5, 0.0, 1.0)
	draw_set_transform(Vector2(size.x * 0.5, size.y * 0.5 - 60.0).round(), -PI * 0.5 * smoothstep(0.0, 1.0, k))
	draw_style_box(Kit.box("gelap", [6], [0]), Rect2(-28, -48, 56, 96))
	draw_rect(Rect2(-21, -38, 42, 72), Color("3a8064"))
	draw_rect(Rect2(-21, 14, 42, 20), Color("8a5a35"))
	draw_set_transform(Vector2.ZERO)
