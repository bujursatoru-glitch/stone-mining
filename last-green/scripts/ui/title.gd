extends Control
## Layar judul: latar kota berlapis yang bergerak pelan, daun berterbangan, dan menu utama.

const SPEED := [0.0, 2.0, 5.0, 10.0, 18.0]

var _layers: Array[TextureRect] = []
var _t := 0.0
var _menu: VBoxContainer
var _panel: PanelContainer
var _leaves: Array = []
var _leaf_tex: Array[Texture2D] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Sound.music("musik_judul")
	Sound.ambience("suasana_kota")
	for i in 5:
		var t := TextureRect.new()
		t.texture = load("res://assets/ui/latar/judul_%d.png" % i)
		t.stretch_mode = TextureRect.STRETCH_TILE
		t.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		t.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(t)
		_layers.append(t)
	for i in 4:
		_leaf_tex.append(Fx.FRAMES.get_frame_texture("leaf", i))
	for i in 16 if Settings.effects() > 0 else 7:
		_leaves.append([randf() * 900.0, randf() * 360.0, randf_range(14, 34), randf() * 9.0])
	var over := LeafLayer.new()
	over.owner_ref = self
	over.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	over.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(over)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/logo.png")
	logo.position = Vector2(26, 34)
	logo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(logo)
	var sub := UiKit.outlined(UiKit.label(tr("ui.anak_judul"), 14, UiKit.CREAM))
	sub.position = Vector2(42, 122)
	sub.name = "Sub"
	add_child(sub)
	_menu = UiKit.vbox(5)
	_menu.position = Vector2(40, 156)
	_menu.custom_minimum_size = Vector2(190, 0)
	add_child(_menu)
	var ver := UiKit.outlined(UiKit.label("v%s" % ProjectSettings.get_setting("application/config/version"), 10, UiKit.DIM))
	ver.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	ver.grow_horizontal = GROW_DIRECTION_BEGIN
	ver.grow_vertical = GROW_DIRECTION_BEGIN
	ver.offset_right = -8
	ver.offset_bottom = -4
	add_child(ver)
	# Wadah penuh layar menjaga panel tetap menempel di kanan, berapa pun ukuran isinya.
	var hold := MarginContainer.new()
	hold.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hold.mouse_filter = MOUSE_FILTER_IGNORE
	hold.add_theme_constant_override("margin_right", 18)
	add_child(hold)
	_panel = UiKit.box("dialog")
	_panel.size_flags_horizontal = SIZE_SHRINK_END
	_panel.size_flags_vertical = SIZE_SHRINK_CENTER
	_panel.visible = false
	hold.add_child(_panel)
	_main()
	Events.settings_changed.connect(func() -> void:
		(get_node("Sub") as Label).text = tr("ui.anak_judul")
		_main())


func _main() -> void:
	UiKit.clear(_menu)
	var last := SaveGame.latest()
	if last >= 0:
		_menu.add_child(UiKit.button(tr("ui.lanjutkan"), func() -> void: Router.load_slot(last), true, DB.ui_icon(&"i_main")))
	_menu.add_child(UiKit.button(tr("ui.main_baru"), _new_game, last < 0, DB.ui_icon(&"i_misi")))
	if last >= 0:
		_menu.add_child(UiKit.button(tr("ui.muat"), _load, false, DB.ui_icon(&"i_simpan")))
	_menu.add_child(UiKit.button(tr("ui.setelan"), _settings, false, DB.ui_icon(&"i_gir")))
	_menu.add_child(UiKit.button(tr("ui.kredit"), _credits, false, DB.ui_icon(&"i_buku")))
	if not OS.has_feature("web"):
		_menu.add_child(UiKit.button(tr("ui.keluar"), get_tree().quit, false, DB.ui_icon(&"i_silang")))
	if not Settings.touch_visible():
		(_menu.get_child(0) as Button).grab_focus.call_deferred()


func _open(title: String, width: float) -> VBoxContainer:
	UiKit.clear(_panel)
	_panel.visible = true
	_panel.custom_minimum_size = Vector2(width, 0)
	var v := UiKit.vbox(7)
	_panel.add_child(v)
	var h := UiKit.hbox(6)
	var l := UiKit.label(title, 16, UiKit.AMBER)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	var x := UiKit.button("", _close, false, DB.ui_icon(&"i_silang"))
	x.custom_minimum_size = Vector2(32, 26)
	h.add_child(x)
	v.add_child(h)
	return v


func _close() -> void:
	UiKit.clear(_panel)
	_panel.visible = false


func _new_game() -> void:
	var v := _open(tr("ui.main_baru"), 320)
	v.add_child(UiKit.label(tr("ui.nama_tokoh"), 12))
	var e := LineEdit.new()
	e.text = "Sena"
	e.max_length = 12
	e.add_theme_font_size_override("font_size", UiKit.fs(14))
	v.add_child(e)
	v.add_child(UiKit.label(tr("ui.kesulitan"), 12))
	var info := UiKit.label(tr("ui.sulit_info_1"), 11, UiKit.DIM, true)
	info.custom_minimum_size = Vector2(290, 32)
	var pick := {"v": 1}
	var h := UiKit.hbox(4)
	var bs: Array[Button] = []
	for i in 4:
		var b := UiKit.button(tr("ui.sulit_%d" % i), func() -> void:
			pick.v = i
			info.text = tr("ui.sulit_info_%d" % i)
			for k in 4:
				bs[k].set_pressed_no_signal(k == i))
		b.toggle_mode = true
		b.set_pressed_no_signal(i == 1)
		b.disabled = i == 3 and not Settings.value("finished")
		b.add_theme_font_size_override("font_size", UiKit.fs(11))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		bs.append(b)
		h.add_child(b)
	v.add_child(h)
	v.add_child(info)
	if not Settings.value("finished"):
		v.add_child(UiKit.label(tr("ui.sulit_kunci"), 10, UiKit.DIM, true))
	if not SaveGame.peek(SaveGame.AUTO).is_empty():
		v.add_child(UiKit.label(tr("ui.ganti_otomatis"), 11, UiKit.AMBER, true))
	v.add_child(UiKit.button(tr("ui.mulai"), func() -> void: Router.start_new(e.text, pick.v), true, DB.ui_icon(&"i_main")))


func _load() -> void:
	var v := _open(tr("ui.muat"), 320)
	var l := SaveList.new(false)
	v.add_child(l)
	l.chosen.connect(func(s: int) -> void: Router.load_slot(s))


func _settings() -> void:
	var v := _open(tr("ui.setelan"), 372)
	var s := SettingsPanel.new()
	s.custom_minimum_size = Vector2(0, 236)
	v.add_child(s)


func _credits() -> void:
	var v := _open(tr("ui.kredit"), 330)
	v.add_child(UiKit.label(tr("ui.kredit_isi"), 11, UiKit.CREAM, true))


func _process(delta: float) -> void:
	_t += delta
	var view := size
	for i in _layers.size():
		var w := 800.0
		var off := fmod(_t * float(SPEED[i]), w)
		_layers[i].position = Vector2(-roundf(off), view.y - 360.0)
		_layers[i].size = Vector2(view.x + w, 360.0)
	for l: Array in _leaves:
		l[0] = fposmod(l[0] - l[2] * delta, view.x + 40.0)
		l[1] = fposmod(l[1] + (l[2] * 0.42 + sin(_t * 2.0 + l[3]) * 9.0) * delta, view.y + 20.0)


class LeafLayer extends Control:
	var owner_ref: Control

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		for l: Array in owner_ref._leaves:
			draw_texture(owner_ref._leaf_tex[int(owner_ref._t * 5.0 + l[3]) % 4], Vector2(l[0] - 20.0, l[1] - 10.0).round())
