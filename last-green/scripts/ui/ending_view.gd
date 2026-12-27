class_name EndingView
extends Control
## Penutup cerita: kalimat epilog yang bergantung pada pilihan pemain, kredit, lalu ringkasan perjalanan.

var _t := 0.0
var _bg: TextureRect
var _text: Label
var _lines: Array[String] = []
var _i := -1
var _hold := 0.0
var _done := false
var _first := false  ## pertama kali tamat: tingkat Kepunahan baru terbuka


## Kalimat epilog menurut apa yang benar-benar dilakukan pemain.
static func lines() -> Array[String]:
	var out: Array[String] = []
	out.append("akhir.lepas" if Game.flag("pilih_lepas") else "akhir.jaga")
	out.append("akhir.raka_jujur" if Game.flag("jujur_raka") else "akhir.raka")
	if Game.flag("kursi_dibuat"):
		out.append("akhir.kursi")
	if Game.flag("laras_selamat"):
		out.append("akhir.warga")
	if Game.flag("kebun_tumbuh"):
		out.append("akhir.kebun")
	out.append("akhir.mira")
	out.append("akhir.terakhir")
	return out


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Sound.music("musik_akhir")
	_first = not Settings.value("finished")
	if _first:
		Settings.put("finished", true)
	_bg = TextureRect.new()
	_bg.texture = load("res://assets/ui/latar/cg_akhir.png")
	_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.modulate = Color(0.0, 0.0, 0.0)
	add_child(_bg)
	create_tween().tween_property(_bg, "modulate", Color(0.62, 0.62, 0.7), 3.0)
	_text = UiKit.outlined(UiKit.label("", 15, UiKit.CREAM, true), 6)
	_text.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_text.offset_left = 90
	_text.offset_right = -90
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.modulate.a = 0.0
	add_child(_text)
	_lines = lines()
	_next()


func _next() -> void:
	_i += 1
	if _i >= _lines.size():
		_summary()
		return
	_text.text = UiKit.fill_name(tr(_lines[_i]))
	_text.modulate.a = 0.0
	_hold = 3.0 + _text.text.length() * 0.045


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_hold -= delta
	_text.modulate.a = move_toward(_text.modulate.a, 1.0 if _hold > 0.8 else 0.0, delta * 1.3)
	if _hold <= 0.0:
		_next()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_tap()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("attack"):
		_tap()


func _tap() -> void:
	if not _done and _text.modulate.a > 0.6:
		_hold = minf(_hold, 0.5)


func _summary() -> void:
	_done = true
	_text.visible = false
	create_tween().tween_property(_bg, "modulate", Color(0.42, 0.42, 0.5), 1.5)
	var v := UiKit.hbox(22)
	v.set_anchors_and_offsets_preset(PRESET_CENTER)
	v.grow_horizontal = GROW_DIRECTION_BOTH
	v.grow_vertical = GROW_DIRECTION_BOTH
	add_child(v)
	var left := UiKit.vbox(6)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(left)
	var right := UiKit.vbox(8)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.custom_minimum_size = Vector2(270, 0)
	v.add_child(right)
	var logo := UiKit.icon(load("res://assets/ui/logo.png"), 60)
	logo.custom_minimum_size = Vector2(260, 64)
	left.add_child(logo)
	for row: Array in [["akhir.terima_kasih", 12, UiKit.CREAM], ["ui.kredit_isi", 10, UiKit.DIM]]:
		var l := UiKit.outlined(UiKit.label(tr(row[0]), row[1], row[2], true))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(280, 0)
		left.add_child(l)
	right.add_child(ChapterEnd.table())
	Game.set_flag(&"akhir_dilihat")
	SaveGame.request_autosave()
	if _first:
		var n := UiKit.outlined(UiKit.label(tr("akhir.terbuka"), 12, UiKit.AMBER))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		right.add_child(n)
	var h := UiKit.hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_child(h)
	var b := UiKit.button(tr("ui.terus_jelajah"), func() -> void:
		Sound.music(Router.world.level.music, Router.world.level.combat_music)
		queue_free(), true)
	h.add_child(b)
	h.add_child(UiKit.button(tr("ui.ke_judul"), func() -> void:
		SaveGame.save(SaveGame.AUTO)
		Router.to_title()))
	v.modulate.a = 0.0
	create_tween().tween_property(v, "modulate:a", 1.0, 1.2)
	UiKit.focus(b)
