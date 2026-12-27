class_name SettingsPanel
extends VBoxContainer
## Isi pengaturan; dipakai di menu judul dan menu jeda.

const PAGES := ["ui.set_umum", "ui.set_audio", "ui.set_kontrol", "ui.set_akses"]

var _page := 0
var _tabs: HBoxContainer
var _list: VBoxContainer
var _waiting := ""


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	size_flags_vertical = SIZE_EXPAND_FILL
	_tabs = UiKit.hbox(3)
	add_child(_tabs)
	_list = UiKit.vbox(6)
	add_child(UiKit.scroll(_list))
	_fill()


func _fill() -> void:
	UiKit.clear(_tabs)
	for i in PAGES.size():
		var b := UiKit.button(tr(PAGES[i]), func() -> void:
			_page = i
			_fill())
		b.toggle_mode = true
		b.set_pressed_no_signal(i == _page)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", UiKit.fs(11))
		_tabs.add_child(b)
	UiKit.clear(_list)
	match _page:
		0:
			_choice("ui.bahasa", "language", [["id", "Bahasa Indonesia"], ["en", "English"]])
			_choice("ui.grafik", "graphics", [[0, tr("ui.rendah")], [1, tr("ui.sedang")], [2, tr("ui.tinggi")]])
			_toggle("ui.grafik_otomatis", "auto_graphics")
			_choice("ui.fps", "fps", [[30, "30"], [60, "60"]])
			_toggle("ui.penanda", "quest_marker")
			_toggle("ui.info_kinerja", "perf_info")
			_slider("ui.kecepatan_teks", "text_speed", 0.5, 2.5, 0.25)
			_list.add_child(UiKit.button(tr("ui.atur_ulang"), func() -> void:
				Settings.reset()
				_fill()))
		1:
			for row: Array in [["ui.vol_utama", "vol_master"], ["ui.vol_musik", "vol_music"], ["ui.vol_sfx", "vol_sfx"], ["ui.vol_suara", "vol_voice"]]:
				_slider(row[0], row[1], 0.0, 1.0, 0.05)
		2:
			_choice("ui.tombol_sentuh", "show_touch", [[0, tr("ui.otomatis")], [1, tr("ui.tampil")], [2, tr("ui.sembunyi")]])
			_slider("ui.sens_stik", "stick_sensitivity", 0.6, 1.8, 0.1)
			_toggle("ui.stik_bebas", "stick_floating")
			_slider("ui.pudar_tombol", "button_opacity", 0.2, 1.0, 0.05)
			_toggle("ui.getar", "vibration")
			_list.add_child(UiKit.button(tr("ui.atur_letak"), func() -> void:
				var e := LayoutEditor.new()
				_top().add_child(e)))
			if not OS.has_feature("mobile"):
				_list.add_child(UiKit.label(tr("ui.papan_ketik"), 12, UiKit.AMBER))
				for a in Settings.REMAPPABLE:
					var h := _row(tr("aksi." + a))
					h.add_child(UiKit.button("..." if _waiting == a else Settings.key_name(a), func() -> void:
						_waiting = a
						_fill()))
		3:
			_slider("ui.ukuran_teks", "text_scale", 0.85, 1.4, 0.05)
			_slider("ui.ukuran_ui", "ui_scale", 0.8, 1.3, 0.05)
			_slider("ui.guncangan", "shake", 0.0, 1.0, 0.1)
			_slider("ui.kilat", "flash", 0.0, 1.0, 0.1)


func _top() -> Node:
	var n: Node = self
	while n.get_parent() and not n.get_parent() is CanvasLayer and n.get_parent() != get_tree().root:
		n = n.get_parent()
	return n


func _row(title: String) -> HBoxContainer:
	var h := UiKit.hbox(8)
	var l := UiKit.label(title, 12)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	_list.add_child(h)
	return h


func _choice(title: String, key: String, options: Array) -> void:
	var h := _row(tr(title))
	for o: Array in options:
		var b := UiKit.button(o[1], func() -> void:
			Settings.put(key, o[0])
			_fill())
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(46, 26)
		b.add_theme_font_size_override("font_size", UiKit.fs(11))
		b.set_pressed_no_signal(Settings.value(key) == o[0])
		h.add_child(b)


func _toggle(title: String, key: String) -> void:
	var h := _row(tr(title))
	var c := CheckButton.new()
	c.button_pressed = Settings.value(key)
	c.toggled.connect(func(on: bool) -> void:
		Sound.play("ui_ok")
		Settings.put(key, on))
	h.add_child(c)


func _slider(title: String, key: String, lo: float, hi: float, step: float) -> void:
	var h := _row(tr(title))
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = Settings.value(key)
	s.custom_minimum_size = Vector2(150, 24)
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	var v := UiKit.label("%d%%" % roundi(s.value * 100), 11, UiKit.DIM)
	v.custom_minimum_size = Vector2(36, 0)
	s.value_changed.connect(func(x: float) -> void:
		v.text = "%d%%" % roundi(x * 100)
		Settings.put(key, x, false))
	s.drag_ended.connect(func(_c: bool) -> void:
		Settings.save()
		Sound.play("ui_ok"))
	h.add_child(s)
	h.add_child(v)


func _input(event: InputEvent) -> void:
	if _waiting != "" and event is InputEventKey and event.pressed:
		if event.physical_keycode != KEY_ESCAPE:
			Settings.rebind(_waiting, event.physical_keycode)
		_waiting = ""
		get_viewport().set_input_as_handled()
		_fill()
