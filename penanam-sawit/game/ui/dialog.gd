class_name Dialog
extends Control
## Percakapan dengan potret, teks yang mengetik, dan pilihan.

var ui: Antarmuka
var who := ""
var wajah := ""                   ## nama potret
var speaker := ""
var role := ""
var bond := -1.0
var raut := "biasa"               ## biasa, senang, cemas
var lines: Array = []             ## teks, atau [orang, teks, raut] kalau yang bicara berganti. Orang "" adalah pemain sendiri
var options: Array = []           ## [teks, Callable, ikon, jenis]
var boleh_pergi := true           ## false: pemain harus memilih salah satu
var _i := 0
var _shown := 0.0
var _text: Label
var _wajah: TextureRect
var _judul: Label
var _jabatan: Label
var _opts: GridContainer
var _nama := PanelContainer.new()
var _panel := PanelContainer.new()
var _blip := 0.0


func _init(u: Antarmuka, who_: String, lines_: Array, options_: Array = []) -> void:
	ui = u
	who = who_
	lines = lines_
	options = options_
	var d := Db.orang(who)
	speaker = d.get("nama", "")
	role = NpcLogic.jabatan(d)
	wajah = Db.rupa(who) if who != "" else ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", Kit.box("panel", [12], [13, 15, 13, 13]))
	add_child(_panel)
	var h := Kit.row(10)
	_panel.add_child(h)
	if Art.has("potret/%s/biasa" % wajah):
		var f := PanelContainer.new()
		f.add_theme_stylebox_override("panel", Kit.box("bingkai", [4], [3]))
		f.size_flags_horizontal = SIZE_SHRINK_BEGIN
		f.size_flags_vertical = SIZE_SHRINK_BEGIN
		f.mouse_filter = MOUSE_FILTER_IGNORE
		_wajah = Kit.picture("potret/%s/%s" % [wajah, raut], 1.0)
		f.add_child(_wajah)
		h.add_child(f)
	var v := Kit.col(5)
	h.add_child(v)
	if role != "" or bond >= 0.0:
		var top := Kit.row(6)
		v.add_child(top)
		var r := Kit.label(role, 11, Kit.SOFT)
		_jabatan = r
		r.size_flags_horizontal = SIZE_EXPAND_FILL
		r.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		r.clip_text = true
		r.resized.connect(func(): Kit.muat(r, r.size.x, [11, 10, 9]))
		top.add_child(r)
		if bond >= 0.0:
			top.add_child(Kit.icon("hati", 0.7))
			top.add_child(Kit.bar(bond, 100, "merah", 50, 9))
			if not Kit.sempit:
				top.add_child(Kit.label(NpcLogic.bond_name(bond), 11, Kit.SOFT))
	_text = Kit.label("", 13, Kit.INK, true)
	_text.custom_minimum_size = Vector2(100, 50)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	v.add_child(_text)
	_opts = GridContainer.new()
	_opts.add_theme_constant_override("h_separation", 5)
	_opts.add_theme_constant_override("v_separation", 4)
	_opts.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_child(_opts)
	# papan nama menumpang di tepi atas kotak
	_nama.add_theme_stylebox_override("panel", Kit.box("nama", [5], [12, 3, 12, 5]))
	_nama.mouse_filter = MOUSE_FILTER_IGNORE
	_judul = Kit.title(speaker, 16, Color("ffe3a0"))
	_nama.add_child(_judul)
	_nama.visible = speaker != ""
	add_child(_nama)
	gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _next())
	resized.connect(_fit)
	_panel.minimum_size_changed.connect(_fit)
	_start()
	_fit.call_deferred()


func _fit() -> void:
	_panel.size = Vector2(minf(580, size.x - 12), 0)
	_panel.reset_size()
	_panel.size.x = minf(580, size.x - 12)
	_panel.position = Vector2((size.x - _panel.size.x) * 0.5, size.y - _panel.size.y - 8).round()
	_nama.reset_size()
	_nama.position = _panel.position + Vector2(18, -15)


func _start() -> void:
	var l: Variant = lines[_i]
	_text.text = l if l is String else l[1]
	if l is Array or who != "":
		_ganti_orang(who if l is String else l[0], l[2] if l is Array and l.size() > 2 else raut)
	_text.visible_characters = 0
	_shown = 0.0
	for c in _opts.get_children():
		_opts.remove_child(c)
		c.queue_free()
	_opts.custom_minimum_size.y = 31


## Orang lain menyambung bicara: potret, nama, dan pekerjaannya ikut berganti.
func _ganti_orang(id: String, raut_: String) -> void:
	var d := Db.orang(id)
	var nama: String = Game.sim.s.player_name if id == "" else d.get("nama", "")
	if nama == "":
		return
	if _wajah != null and Art.has("potret/%s/%s" % [Db.rupa(id), raut_]):
		_wajah.texture = Art.tex("potret/%s/%s" % [Db.rupa(id), raut_])
	if _judul.text == nama:
		return
	_judul.text = nama
	if _jabatan != null:
		_jabatan.text = Db.t("Kamu") if id == "" else NpcLogic.jabatan(d)
	_fit.call_deferred()


func _process(delta: float) -> void:
	var n: int = _text.text.length()
	if _text.visible_characters < n and _text.visible_characters >= 0:
		_shown += delta * 62.0
		_blip -= delta
		if _blip <= 0.0:
			_blip = 0.075
			Sfx.play("ketik", 0.3, 0.2)
		_text.visible_characters = mini(n, int(_shown))
		if _text.visible_characters >= n:
			_finish_line()


func _finish_line() -> void:
	_text.visible_characters = -1
	if _opts.get_child_count() > 0:
		return
	if _i < lines.size() - 1 or options.is_empty():
		_opts.columns = 1
		var go := Kit.button(Db.t("Lanjut") if _i < lines.size() - 1 else Db.t("Selesai"), _next, "Hijau")
		go.size_flags_horizontal = SIZE_SHRINK_END | SIZE_EXPAND
		_opts.add_child(go)
	else:
		var list := options.duplicate()
		if boleh_pergi:
			list.append([Db.t("Dadah"), Callable(), "keluar"])
		_opts.columns = 1 if list.size() < 4 or Kit.sempit else 2
		for i in list.size():
			var o: Array = list[i]
			var b := Kit.button(o[0], _choose.bind(o[1]), "Pilihan", o[2] if o.size() > 2 else "bicara")
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size.x = 120
			if o.size() > 3 and o[3] == "Emas":
				b.add_theme_color_override("font_color", Kit.GOLD)
			if not Settings.use_touch() and i < 9:
				var n := Kit.label(str(i + 1), 10, Kit.SOFT)
				n.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
				n.position = Vector2(-12, 1)
				b.add_child(n)
			_opts.add_child(b)
	if not Settings.use_touch():
		grab_first()
	_fit.call_deferred()


func grab_first() -> void:
	if _opts.get_child_count() > 0:
		(_opts.get_child(0) as Button).grab_focus()


func _next() -> void:
	if _text.visible_characters >= 0:
		_finish_line()
	elif _i < lines.size() - 1:
		_i += 1
		_start()
	elif options.is_empty():
		close()
	else:
		var f := get_viewport().gui_get_focus_owner()
		if f is Button and _opts.is_ancestor_of(f):
			f.pressed.emit()


func _unhandled_input(e: InputEvent) -> void:
	if ui.stack.is_empty() or ui.stack[-1] != self:
		return
	if e.is_action_pressed("interaksi"):
		get_viewport().set_input_as_handled()
		_next()
	elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9 and _text.visible_characters < 0 and _i == lines.size() - 1:
		var n: int = e.physical_keycode - KEY_1
		if n < _opts.get_child_count():
			get_viewport().set_input_as_handled()
			(_opts.get_child(n) as Button).pressed.emit()


func _choose(cb: Callable) -> void:
	ui.closed(self)
	if cb.is_valid():
		cb.call()


func close() -> void:
	if boleh_pergi or options.is_empty():
		ui.closed(self)
