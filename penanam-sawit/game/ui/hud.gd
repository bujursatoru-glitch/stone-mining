class_name Hud
extends Control
## Uang, waktu, cuaca, energi, misi aktif, peta kecil, dan deretan alat. Menempel di tepi supaya kebun tetap terlihat.

const TOOL_ICON := {"auto": "auto", "cangkul": "cangkul", "sabit": "sabit", "gembor": "gembor", "tabur": "pupuk", "semprot": "semprot", "egrek": "egrek", "periksa": "periksa"}
const TOOL_NAME := {"auto": "Otomatis", "cangkul": "Cangkul", "sabit": "Sabit", "gembor": "Gembor", "tabur": "Pupuk", "semprot": "Semprot", "egrek": "Egrek", "periksa": "Periksa"}

var ui: Antarmuka
var quiet := false
var _date := Label.new()
var _clock := Label.new()
var _money := Label.new()
var _weather := TextureRect.new()
var _energy: Batang
var _level := Label.new()
var _xp: Batang
var _load := Label.new()
var _quest := PanelContainer.new()
var _quest_title := Label.new()
var _quest_steps := VBoxContainer.new()
var _prompt := PanelContainer.new()
var _prompt_icon := TextureRect.new()
var _prompt_text := Label.new()
var _prompt_key := Label.new()
var _tools := HBoxContainer.new()
var _area := Label.new()
var _area_t := 0.0
var _last_area := ""
var _mini: Control
var _arrow: Control
var _menu := HBoxContainer.new()
var _shown_money := -1.0
var _tick := 0.0
var _quest_key := ""
var _box: PanelContainer


func _init(u: Antarmuka) -> void:
	ui = u
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	var box := _dark([8, 5, 9, 6])
	box.position = Vector2(6, 6)
	add_child(box)
	_box = box
	var v := Kit.col(3)
	box.add_child(v)
	var h := Kit.row(5)
	v.add_child(h)
	_weather = Kit.icon("w_cerah", 0.8)
	h.add_child(_weather)
	_date = Kit.label("", 11, Kit.MIST)
	_clock = Kit.strong("", 15, Kit.CREAM)
	h.add_child(_clock)
	h.add_child(_date)
	var m := Kit.row(5)
	v.add_child(m)
	m.add_child(Kit.icon("koin", 0.8))
	_money = Kit.strong("", 15, Color("ffd76a"))
	m.add_child(_money)
	var e := Kit.row(5)
	v.add_child(e)
	e.add_child(Kit.icon("energi", 0.8))
	_energy = Kit.bar(100, 100, "hijau", 76, 10)
	e.add_child(_energy)
	_load = Kit.label("", 11, Kit.MIST)
	e.add_child(_load)
	var x := Kit.row(5)
	v.add_child(x)
	x.add_child(Kit.icon("bintang", 0.8))
	_xp = Kit.bar(0, 1, "ungu", 76, 8)
	x.add_child(_xp)
	_level = Kit.label("", 11, Kit.MIST)
	x.add_child(_level)

	_quest.add_theme_stylebox_override("panel", Kit.box("gelap", [6], [8, 4, 8, 5]))
	_quest.mouse_filter = MOUSE_FILTER_STOP
	_quest.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_quest.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: ui.menu("misi"))
	add_child(_quest)
	var qv := Kit.col(1)
	_quest.add_child(qv)
	_quest_title = Kit.strong("", 11, Color("ffd76a"))
	_quest_title.clip_text = true
	_quest_title.custom_minimum_size.x = 148
	qv.add_child(_quest_title)
	_quest_steps.add_theme_constant_override("separation", 0)
	qv.add_child(_quest_steps)

	_prompt.add_theme_stylebox_override("panel", Kit.box("gelap", [6], [8, 4, 10, 5]))
	_prompt.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_prompt)
	var ph := Kit.row(6)
	_prompt.add_child(ph)
	_prompt_key = Kit.strong("E", 12, Color("1d2b2a"))
	var kc := Kit.card("tombol_krem", 5)
	kc.size_flags_horizontal = SIZE_SHRINK_CENTER
	kc.mouse_filter = MOUSE_FILTER_IGNORE
	kc.add_child(_prompt_key)
	ph.add_child(kc)
	_prompt_icon = Kit.icon("cek", 0.8)
	ph.add_child(_prompt_icon)
	_prompt_text = Kit.strong("", 12, Kit.CREAM)
	ph.add_child(_prompt_text)

	_tools.add_theme_constant_override("separation", 2)
	add_child(_tools)
	for i in Sim.TOOL_ORDER.size():
		var t: String = Sim.TOOL_ORDER[i]
		var b := Kit.button("", ui.set_tool.bind(t), "Tab", TOOL_ICON[t])
		b.tooltip_text = "%s (%d)" % [Db.t(TOOL_NAME[t]), i + 1]
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(33, 31)
		_tools.add_child(b)

	_menu.add_theme_constant_override("separation", 3)
	add_child(_menu)
	for d in [["tas", "tas"], ["misi", "misi"], ["peta", "peta"], ["dex", "dex"], ["atur", "menu"]]:
		var b := Kit.button("", ui.menu.bind(d[0]), "Tab", d[0])
		b.focus_mode = FOCUS_NONE
		b.tooltip_text = Db.t(Settings.ACTIONS[d[1]][0])
		b.custom_minimum_size = Vector2(34, 32)
		_menu.add_child(b)

	_mini = Peta.new(ui, true)
	_mini.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: ui.menu("peta"))
	add_child(_mini)
	_arrow = Panah.new(ui)
	add_child(_arrow)
	move_child(_arrow, 0)
	_area = Kit.outline(Kit.title("", 20, Kit.CREAM))
	_area.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_area)
	resized.connect(_layout)
	_box.resized.connect(_layout)
	Settings.berubah.connect(_layout)
	refresh_tools()
	refresh()
	_layout.call_deferred()


func _dark(pad: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box("gelap", [6], pad))
	p.mouse_filter = MOUSE_FILTER_IGNORE
	return p


func _layout() -> void:
	var touch := Settings.use_touch()
	var tall := size.y > size.x
	_menu.reset_size()
	_mini.size = Vector2(98, 62)
	if tall:
		_menu.position = Vector2(6, _box.position.y + _box.size.y + 4)
		_mini.position = Vector2(size.x - 104, 6)
		_quest.position = Vector2(size.x - _quest.size.x - 6, 74 if size.x - _quest.size.x - 12 > _menu.size.x else _menu.position.y + 38)
	else:
		_menu.position = Vector2(size.x - _menu.size.x - 6, 6)
		_mini.position = Vector2(size.x - 104, 42)
		_quest.position = Vector2(size.x - _quest.size.x - 6, 108)
	_tools.visible = not touch
	_tools.reset_size()
	_tools.position = Vector2(((size.x - _tools.size.x) * 0.5), size.y - _tools.size.y - 6).round()
	_area.position = Vector2(0, size.y * (0.26 if not tall else 0.3))
	_area.size.x = size.x
	_prompt_key.get_parent().visible = not touch
	_prompt_key.text = Settings.key_name("interaksi")


func refresh_tools() -> void:
	for i in _tools.get_child_count():
		(_tools.get_child(i) as Button).theme_type_variation = "TabAktif" if Sim.TOOL_ORDER[i] == ui.world.tool else "Tab"
	if ui.touch != null:
		ui.touch.refresh()


func refresh() -> void:
	var s := ui.world.sim.s
	_clock.text = Fmt.clock(s.hour)
	_date.text = Db.t("%s, tahun %d") % [s.date_text(), s.year()]
	_weather.texture = Art.icon(Db.weather.jenis[s.weather].ikon)
	_energy.max_value = s.max_energy()
	_energy.value = s.energy
	_energy.color = Kit.bar_color(s.energy)
	_load.text = "%s/%d kg" % [Fmt.num(s.bag.total_kg()), int(s.capacity())]
	_load.add_theme_color_override("font_color", Color("ff9d7a") if s.bag.total_kg() > s.capacity() * 0.95 else Kit.MIST)
	_level.text = "Level %d" % s.level
	_xp.max_value = Sim.xp_need(s.level)
	_xp.value = s.xp
	_refresh_quest(s)


func _refresh_quest(s: GameState) -> void:
	var id := s.tracked
	_quest.visible = id != "" and Db.has_def("quest", id) and not quiet
	if not _quest.visible:
		return
	var def := Db.get_def("quest", id)
	var key := id
	var lines := []
	if s.quests.get(id, {}).get("st", "") == "aktif" and Quests.ready_to_finish(s, id):
		lines.append([Db.t("Temui ") + Db.get_def("npc", def.pemberi).nama, true])
	else:
		for i in def.langkah.size():
			var p := Quests.progress(s, id, i)
			var many: bool = p[1] > 1.0
			if p[0] >= p[1] and size.y > size.x:
				continue                                # layar tegak: hanya langkah yang belum selesai
			lines.append([def.langkah[i].teks + (" (%s/%s)" % [Fmt.num(p[0]), Fmt.num(p[1])] if many else ""), p[0] >= p[1]])
	for l in lines: key += l[0] + str(l[1])
	if key == _quest_key:
		return
	_quest_key = key
	_quest_title.text = def.judul
	for c in _quest_steps.get_children():
		_quest_steps.remove_child(c)
		c.queue_free()
	for l in lines:
		var t := Kit.label(l[0], 11, Color("a9d38a") if l[1] else Kit.CREAM, true)
		t.custom_minimum_size.x = 148
		_quest_steps.add_child(t)
	_quest.reset_size()
	_layout.call_deferred()


func _process(delta: float) -> void:
	if ui.world == null:
		return
	var s := ui.world.sim.s
	if _shown_money < 0.0:
		_shown_money = s.money
	_shown_money = lerpf(_shown_money, s.money, 1.0 - exp(-delta * 9.0)) if absf(_shown_money - s.money) > 60.0 else float(s.money)
	_money.text = Fmt.rp(_shown_money)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.2
		refresh()
	var t: Dictionary = ui.world.target
	_prompt.visible = not t.is_empty() and not quiet
	if _prompt.visible:
		_prompt_text.text = t.teks
		_prompt_icon.texture = Art.icon(t.ikon)
		_prompt.reset_size()
		_prompt.position = Vector2((size.x - _prompt.size.x) * 0.5, size.y - _prompt.size.y - (44 if _tools.visible else 12)).round()
		if not _tools.visible and size.y > size.x:
			_prompt.position.y = roundf(size.y * 0.5 + 58)
	var where := ui.world.area()
	if where != _last_area:
		_last_area = where
		_area.text = where
		_area_t = 2.6
	_area_t = maxf(0.0, _area_t - delta)
	_area.modulate.a = clampf(minf(_area_t * 1.6, (2.6 - _area_t) * 4.0), 0.0, 1.0)
	_menu.visible = not quiet
	_mini.visible = not quiet
	_arrow.visible = not quiet


## Panah kecil di tepi layar ke tujuan misi yang dilacak.
class Panah extends Control:
	var ui: Antarmuka

	func _init(u: Antarmuka) -> void:
		ui = u
		set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if ui.world == null:
			return
		var g := Tujuan.of(ui.world)
		if g == Vector2.INF:
			return
		var k := ui.root.scale.x
		var p := (g - ui.world.view.position) / k
		var bob := absf(sin(Time.get_ticks_msec() / 260.0)) * 4.0
		if Rect2(Vector2(20, 60), size - Vector2(40, 110)).has_point(p):
			var q := p + Vector2(0, -52 - bob)
			_tri(q, Vector2.DOWN)
			return
		var c := size * 0.5
		var d := (p - c).normalized()
		var e := size * 0.5 - Vector2(26, 60)
		var m := minf(e.x / maxf(0.001, absf(d.x)), e.y / maxf(0.001, absf(d.y)))
		_tri(c + d * (m - bob), d)

	func _tri(at: Vector2, d: Vector2) -> void:
		var n := d.orthogonal()
		draw_colored_polygon(PackedVector2Array([at + d * 11, at - d * 6 + n * 10, at - d * 6 - n * 10]), Color("12211f"))
		draw_colored_polygon(PackedVector2Array([at + d * 8, at - d * 4 + n * 7, at - d * 4 - n * 7]), Color("ffd84d"))
