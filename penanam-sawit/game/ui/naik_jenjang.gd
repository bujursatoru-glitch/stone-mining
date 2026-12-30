class_name NaikJenjang
extends Control
## Perayaan saat karier naik satu jenjang.

var ui: Antarmuka
var at := 0
var _t := 0.0


func _init(u: Antarmuka, i: int) -> void:
	ui = u
	at = i


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	Sfx.play("naik_level")
	var c: Dictionary = Db.career[at]
	var p := PanelContainer.new()
	add_child(p)
	var v := Kit.col(5)
	p.add_child(v)
	var h := Kit.row(12)
	v.add_child(h)
	h.add_child(Kit.framed(Setelan.rupa(), "senang", 80))
	var w := Kit.col(2)
	h.add_child(w)
	w.add_child(Kit.strong(Db.t("Jenjang %d dari %d") % [at + 1, Db.career.size()], 11, Kit.SOFT))
	w.add_child(Kit.title(c.nama, 24, Kit.GREEN))
	w.add_child(Kit.label(c.teks, 12, Kit.INK, true))
	var n := Karier.unlock_names(c)
	if not n.is_empty():
		v.add_child(Kit.item(Kit.icon("kunci"), Db.t("Terbuka"), ", ".join(n)))
	if int(c.get("hadiah", 0)) > 0:
		v.add_child(Kit.item(Kit.icon("koin"), Db.t("Hadiah %s") % Fmt.rp(c.hadiah), Db.t("Dari kelompok tani, untuk modal berikutnya.")))
	var b := Kit.button(Db.t("Lanjutkan"), close, "Emas", "cek")
	b.size_flags_horizontal = SIZE_SHRINK_END
	v.add_child(b)
	p.custom_minimum_size.x = minf(420.0, size.x - 20.0)
	await get_tree().process_frame
	if is_instance_valid(p):
		p.reset_size()
		p.position = ((size - p.size) * 0.5).round()
		Kit.pop(p)


func grab_first() -> void:
	(find_children("*", "Button", true, false)[0] as Button).grab_focus()


func _process(d: float) -> void:
	_t += d
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.05, 0.72))
	var c := size * 0.5
	for i in 12:
		var a := TAU * i / 12.0 + _t * 0.1
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * size.x, c + Vector2.from_angle(a + 0.22) * size.x]), Color(0.86, 0.69, 0.29, 0.1))
	for i in 30:
		var k := fposmod(_t * (0.16 + (i % 4) * 0.04) + i * 0.17, 1.0)
		var p := Vector2(fposmod(i * 97.3 + sin(_t + i) * 14.0, size.x), k * (size.y + 20.0) - 10.0)
		draw_rect(Rect2(p.round(), Vector2(3, 4)), [Color("ffd84d"), Color("7dbd97"), Color("e58f75")][i % 3])


func close() -> void:
	ui.closed(self)
