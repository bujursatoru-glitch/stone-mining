class_name Temuan
extends Control
## Kartu besar saat jenis mutasi pertama kali dipanen.

var ui: Antarmuka
var ids: Array
var _t := 0.0


func _init(u: Antarmuka, ids_: Array) -> void:
	ui = u
	ids = ids_


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	Sfx.play("temuan")
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(v)
	var m := Db.get_def("mut", ids[0])
	for e in [[Kit.outline(Kit.title(Db.t("Masuk SAWITDEX"), 16, Kit.CREAM)), 0], [Kit.picture("sawit/produktif/%s/2" % m.id, 1.6), 0], [Kit.outline(Kit.title(m.nama, 34, Color(m.warna).lightened(0.35)), Color("12211f"), 8), 0],
		[Kit.outline(Kit.strong(Db.t("%s, nilai jual %s") % [m.rarity, Fmt.times(m.kali)], 14, Kit.CREAM)), 0], [Kit.outline(Kit.label(m.teks, 13, Kit.CREAM)), 0]]:
		var c: Control = e[0]
		c.size_flags_horizontal = SIZE_SHRINK_CENTER
		if c is Label:
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if c.get_minimum_size().x > size.x - 30:
				c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				c.custom_minimum_size.x = size.x - 40
		v.add_child(c)
	var b := Kit.button(Db.t("Mantap"), close, "Emas", "cek")
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(b)
	v.pivot_offset = size * 0.5
	v.scale = Vector2(0.7, 0.7)
	create_tween().tween_property(v, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func grab_first() -> void:
	(find_children("*", "Button", true, false)[0] as Button).grab_focus()


func _process(d: float) -> void:
	_t += d
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.08, 0.08, 0.78))
	var c := size * Vector2(0.5, 0.42)
	var col := Color(Db.get_def("mut", ids[0]).warna)
	var r := size.length()
	for i in 14:
		var a := TAU * i / 14.0 + _t * 0.12
		col.a = 0.13 + 0.05 * sin(_t * 2.0 + i)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * r, c + Vector2.from_angle(a + 0.2) * r]), col)
	for i in 26:
		var k := fposmod(_t * (0.25 + (i % 5) * 0.05) + i * 0.137, 1.0)
		var p := c + Vector2.from_angle(i * 2.4) * k * 240.0
		draw_texture_rect_region(Art.sheet("ui/kilau"), Rect2(p.round() - Vector2(4, 4), Vector2(7, 7)), Art.rect("ui/kilau"), Color(1, 1, 0.85, 1.0 - k))


func close() -> void:
	ui.closed(self)
	ids.pop_front()
	if not ids.is_empty():
		ui.later(Temuan.new(ui, ids))
