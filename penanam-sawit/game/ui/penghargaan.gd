class_name Penghargaan
extends Control
## Malam penghargaan nasional. Panitianya fiksi.

var ui: Antarmuka
var _t := 0.0
var _i := 0
var _lines: Array = []
var _text: Label
var _btn: Button
var _stage := Control.new()


func _init(u: Antarmuka) -> void:
	ui = u


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	Sfx.music("penghargaan")
	var s := Game.sim.s
	_lines = [Db.t("Balai Desa Sotek belum pernah seramai ini. Lampu dinyalakan semua, termasuk yang biasanya dihemat Pak Kades."),
		Db.t("Panitia Penghargaan Perkebunan Nasional membuka map merah: \"%s, dikelola oleh %s.\"") % [s.farm_name, s.player_name],
		Db.t("\"Lima pohon warisan. Hari ini %d pohon, %s tandan terjual, %d pohon sempadan menjaga sungai.\"") % [s.palms.size(), Fmt.kg(s.stat("jual_kg")), s.bank.size()],
		Db.t("Pak Tani bertepuk tangan paling keras. Bu Sari menangis dan menyalahkan bawang goreng."),
		Db.t("Trofi itu berat. Lebih berat dari satu tandan Giant, kata Pak Joko, yang bersikeras menimbangnya."),
		Db.t("%s, Legenda Perkebunan Indonesia.") % s.player_name]
	add_child(_stage)
	_stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	_stage.draw.connect(_draw_stage)
	var p := PanelContainer.new()
	add_child(p)
	p.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	var v := Kit.col(6)
	p.add_child(v)
	_text = Kit.label("", 14, Kit.INK, true)
	_text.custom_minimum_size.y = 42
	v.add_child(_text)
	_btn = Kit.button(Db.t("Lanjut"), _next, "Emas")
	_btn.size_flags_horizontal = SIZE_SHRINK_END
	v.add_child(_btn)
	resized.connect(func(): _place(p))
	_place.call_deferred(p)
	_text.text = _lines[0]


func _place(p: Control) -> void:
	p.reset_size()
	p.size.x = minf(560, size.x - 12)
	p.position = Vector2((size.x - p.size.x) * 0.5, size.y - p.size.y - 8).round()


func grab_first() -> void:
	_btn.grab_focus()


func _next() -> void:
	_i += 1
	if _i == 3:
		Sfx.play("temuan")
	if _i < _lines.size():
		_text.text = _lines[_i]
		if _i == _lines.size() - 1:
			_btn.text = Db.t("Kembali ke kebun")
	else:
		Game.sim.receive_award()
		ui.closed(self)
		ui.toast(Db.t("Kebunmu tetap berjalan. Mainkan selama kamu mau."), "mahkota")


func _process(d: float) -> void:
	_t += d
	_stage.queue_redraw()


func _draw_stage() -> void:
	var z := _stage.size
	_stage.draw_rect(Rect2(Vector2.ZERO, z), Color("16252c"))
	for i in 7:
		var x := z.x * (i + 0.5) / 7.0
		_stage.draw_rect(Rect2(x - z.x / 15.0, 0, z.x / 7.5, z.y * 0.62), Color("7d2430") if i % 2 == 0 else Color("6a1c28"))
	_stage.draw_rect(Rect2(0, z.y * 0.6, z.x, z.y), Color("6b4326"))
	for i in 20:
		_stage.draw_rect(Rect2(z.x * i / 20.0, z.y * 0.6, 1, z.y), Color("55341c"))
	var c := Vector2(z.x * 0.5, z.y * 0.6)
	for k in [-1.0, 1.0]:
		_stage.draw_colored_polygon(PackedVector2Array([Vector2(c.x + k * z.x * 0.3, 0), c + Vector2(-60, 14), c + Vector2(60, 14)]), Color(1, 0.92, 0.65, 0.13))
	var who := ["pak_tani", "bu_sari", "pak_joko", "rina", "andi", "petani", "pak_kades", "bu_maya", "dimas", "pak_rahmat", "pak_budi"]
	for i in who.size():
		var me: bool = who[i] == "petani"
		var x := c.x + (i - 5) * minf(46.0, z.x / 12.0)
		var hop := absf(sin(_t * 5.0 + i * 1.3)) * (6.0 if _i >= 3 else 0.0)
		_blit("%s/diam/d/%d" % [who[i], int(_t * 2.0 + i) % 4], Vector2(x, c.y + (22 if me else 6) - hop), 1.5 if me else 1.15)
	if _i >= 4:
		var src := Art.rect("ikon/piala")
		_stage.draw_texture_rect_region(Art.sheet("ikon/piala"), Rect2(c + Vector2(-24, -110 - absf(sin(_t * 2.0)) * 5.0), Vector2(48, 48)), src)
	if _i >= 3:
		for i in 60:
			var k := fposmod(_t * (0.18 + (i % 7) * 0.03) + i * 0.171, 1.0)
			_stage.draw_rect(Rect2(Vector2(fposmod(i * 97.0 + sin(_t + i) * 14.0, z.x), k * z.y * 0.8).round(), Vector2(3, 4)), [Color("ffd84d"), Color("e24d38"), Color("8fce41"), Color("7ab6e6"), Color("fff3d6")][i % 5])


func _blit(n: String, at: Vector2, k: float) -> void:
	var r: Array = Art.rec[n]
	_stage.draw_texture_rect_region(Art.sheets[int(r[0])], Rect2((at + Vector2(r[5], r[6]) * k).round(), Vector2(r[3], r[4]) * k), Rect2(r[1], r[2], r[3], r[4]))


func close() -> void:
	_next()
