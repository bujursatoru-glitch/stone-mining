class_name Hud
extends Control
## Uang, waktu, cuaca, energi, misi aktif, peta kecil, dan deretan alat. Menempel di tepi supaya kebun tetap terlihat.

const TOOL_ICON := {"auto": "auto", "cangkul": "cangkul", "sabit": "sabit", "gembor": "gembor", "tabur": "pupuk", "semprot": "semprot", "egrek": "egrek", "periksa": "periksa"}
const TOOL_NAME := {"auto": "Otomatis", "cangkul": "Cangkul", "sabit": "Sabit", "gembor": "Gembor", "tabur": "Pupuk", "semprot": "Semprot", "egrek": "Egrek", "periksa": "Periksa"}

var ui: Antarmuka
var quiet := false
var _box: PanelContainer            ## potret, uang, energi, muatan
var _face: TextureRect
var _mood: Label
var _tubuh: Tubuh
var _money: Label
var _energy: Batang
var _level: Label
var _xp: Batang
var _load: Label
var _load_bar: Batang
var _time: PanelContainer           ## papan jam, tanggal, cuaca
var _clock: Label
var _date: Label
var _weather: TextureRect
var _sun: Control
var _quest := PanelContainer.new()
var _quest_title: Label
var _quest_icon: TextureRect
var _quest_steps := VBoxContainer.new()
var _prompt := PanelContainer.new()
var _prompt_icon: TextureRect
var _prompt_text: Label
var _prompt_key: Label
var _tools := HBoxContainer.new()
var _susunan := ""
var _ride: PanelContainer           ## papan kendaraan: laju, bahan bakar, kondisi
var _ride_name: Label
var _ride_speed: Label
var _ride_fuel: Batang
var _ride_state: Batang
var _choice: Button                 ## keputusan yang menunggu
var _panen: Button                  ## banyaknya pohon siap panen; diketuk: tunjukkan yang terdekat
var _area := PanelContainer.new()
var _area_text: Label
var _area_t := 0.0
var takarir := Takarir.new()
var _last_area := ""
var _mini: Control
var _mini_frame := Panel.new()
var _arrow: Control
var _prompt2 := PanelContainer.new()  ## tombol aksi, bila sasarannya berbeda dengan tombol interaksi
var _prompt2_icon: TextureRect
var _prompt2_text: Label
var _prompt2_key: Label
var _menu := HBoxContainer.new()
var _pesan: Ponsel.Lencana          ## banyaknya pesan yang belum dibaca
var _shown_money := -1.0
var _choice_was := false
var _tick := 0.0
var _quest_key := ""
var _quest_id := ""                ## kejadian yang sedang ditampilkan di papan misi
var _raut := ""


func _init(u: Antarmuka) -> void:
	ui = u
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	_build_status()
	_build_time()
	_build_quest()
	_build_ride()

	for p in [_prompt, _prompt2]:
		p.add_theme_stylebox_override("panel", Kit.box("gelap", [6], [8, 4, 10, 5]))
		p.mouse_filter = MOUSE_FILTER_IGNORE
		p.visible = false
		add_child(p)
		var ph := Kit.row(6)
		p.add_child(ph)
		var key := Kit.strong("E", 12, Kit.INK)
		var kc := Kit.card("tombol_krem", 5)
		kc.size_flags_horizontal = SIZE_SHRINK_CENTER
		kc.mouse_filter = MOUSE_FILTER_IGNORE
		kc.add_child(key)
		ph.add_child(kc)
		var ic := Kit.icon("cek")
		ph.add_child(ic)
		var tx := Kit.strong("", 12, Kit.CREAM)
		ph.add_child(tx)
		if p == _prompt:
			_prompt_key = key
			_prompt_icon = ic
			_prompt_text = tx
		else:
			_prompt2_key = key
			_prompt2_icon = ic
			_prompt2_text = tx

	_tools.add_theme_constant_override("separation", 2)
	add_child(_tools)
	for i in Sim.TOOL_ORDER.size():
		var t: String = Sim.TOOL_ORDER[i]
		var b := Kit.button("", ui.set_tool.bind(t), "Tab", TOOL_ICON[t])
		b.tooltip_text = "%s (%d)" % [Db.t(TOOL_NAME[t]), i + 1]
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(35, 34)
		_tools.add_child(b)

	_menu.add_theme_constant_override("separation", 3)
	add_child(_menu)
	for d in [["tas", "tas"], ["hp", "hp"], ["misi", "misi"], ["atur", "menu"]]:
		var b := Kit.button("", ui.jeda if d[1] == "menu" else (ui.ponsel if d[1] == "hp" else ui.menu.bind(d[0])), "Tab", d[0])
		b.focus_mode = FOCUS_NONE
		b.tooltip_text = Db.t(Settings.ACTIONS[d[1]][0])
		b.custom_minimum_size = Vector2(36, 34)
		_menu.add_child(b)
		if d[1] == "hp":
			_pesan = Ponsel.Lencana.new(0)
			_pesan.position = Vector2(23, -4)
			b.add_child(_pesan)

	_mini_frame.add_theme_stylebox_override("panel", Kit.box("bingkai", [4], [0]))
	_mini_frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_mini_frame)
	_mini = Peta.new(ui, true)
	_mini.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: ui.menu("peta"))
	add_child(_mini)
	_choice = Kit.button("", func(): ui.world.minta.emit("putusan", ""), "Emas", "putusan")
	_choice.focus_mode = FOCUS_NONE
	_choice.tooltip_text = Db.t("Keputusan menunggu")
	add_child(_choice)
	_panen = Kit.button("0", ke_panen, "Emas", "siap_panen")
	_panen.focus_mode = FOCUS_NONE
	_panen.tooltip_text = Db.t("Pohon siap panen. Ketuk untuk ditunjukkan yang terdekat.")
	add_child(_panen)
	_arrow = Panah.new(ui)
	add_child(_arrow)
	move_child(_arrow, 0)
	_area.add_theme_stylebox_override("panel", Kit.box("pita", [15, 4, 15, 7], [24, 2, 24, 6]))
	_area.mouse_filter = MOUSE_FILTER_IGNORE
	_area_text = Kit.title("", 16, Kit.CREAM)
	_area.add_child(_area_text)
	add_child(_area)
	add_child(takarir)
	ui.world.takarir_baru.connect(takarir.ucap)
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


## Setelannya baru diganti: potretnya ikut berganti.
func wajah() -> void:
	_face.texture = Kit.face_tex(Setelan.rupa(), "biasa" if _raut == "" else _raut, 40)


## Potret pemain dengan raut sesuai keadaannya, uang, energi, dan muatan tas.
func _build_status() -> void:
	_box = _dark([5, 5, 9, 6])
	_box.position = Vector2(6, 6)
	add_child(_box)
	var h := Kit.row(7)
	_box.add_child(h)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 2)
	left.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(left)
	var f := Kit.framed(Setelan.rupa(), "biasa", 40)
	_face = f.get_child(0)
	f.mouse_filter = MOUSE_FILTER_STOP                 # foto wajah: jalan pintas ke lemari dan gaya
	f.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	f.tooltip_text = Db.t("Lemari dan gaya")
	f.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not ui.busy(): ui.window([HalLemari.new("gaya")], 0, Vector2(600, 340)))
	left.add_child(f)
	_xp = Kit.bar(0, 1, "ungu", 46, 6)
	left.add_child(_xp)
	var v := Kit.col(1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var m := Kit.row(5)
	v.add_child(m)
	m.add_child(Kit.icon("koin", 0.7))
	_money = Kit.strong("", 15, Color("ffd76a"))
	m.add_child(_money)
	var e := Kit.row(5)
	v.add_child(e)
	e.add_child(Kit.icon("energi", 0.7))
	_energy = Kit.bar(100, 100, "hijau", 64, 9)
	e.add_child(_energy)
	_mood = Kit.label("", 10, Kit.MIST)
	e.add_child(_mood)
	_tubuh = Tubuh.new()
	v.add_child(_tubuh)
	var l := Kit.row(5)
	v.add_child(l)
	l.add_child(Kit.icon("tas", 0.7))
	_load_bar = Kit.bar(0, 1, "kuning", 64, 9)
	l.add_child(_load_bar)
	_load = Kit.label("", 10, Kit.MIST)
	l.add_child(_load)
	_level = Kit.outline(Kit.strong("", 10, Color("ffe9a8")), Color("1b1412"), 4)
	var over := Control.new()
	over.mouse_filter = MOUSE_FILTER_IGNORE
	f.add_child(over)
	over.add_child(_level)
	_level.position = Vector2(1, 27)


func _build_time() -> void:
	_time = _dark([8, 3, 10, 4])
	add_child(_time)
	var h := Kit.row(6)
	_time.add_child(h)
	_sun = Matahari.new(ui)
	h.add_child(_sun)
	_clock = Kit.strong("", 16, Kit.CREAM)
	h.add_child(_clock)
	_weather = Kit.icon("w_cerah")
	h.add_child(_weather)
	_date = Kit.label("", 10, Kit.MIST)
	h.add_child(_date)


func _build_quest() -> void:
	_quest.add_theme_stylebox_override("panel", Kit.box("gelap", [6], [8, 4, 8, 5]))
	_quest.mouse_filter = MOUSE_FILTER_STOP
	_quest.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_quest.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: _buka_misi())
	add_child(_quest)
	var qv := Kit.col(1)
	_quest.add_child(qv)
	var qh := Kit.row(4)
	qv.add_child(qh)
	_quest_icon = Kit.icon("misi", 0.7)
	qh.add_child(_quest_icon)
	_quest_title = Kit.strong("", 11, Color("ffd76a"), true)
	_quest_title.custom_minimum_size.x = 142
	qh.add_child(_quest_title)
	_quest_steps.add_theme_constant_override("separation", 0)
	qv.add_child(_quest_steps)


func _build_ride() -> void:
	_ride = _dark([8, 4, 10, 5])
	add_child(_ride)
	var v := Kit.col(1)
	_ride.add_child(v)
	var h := Kit.row(8)
	v.add_child(h)
	_ride_name = Kit.strong("", 11, Color("ffd76a"))
	h.add_child(_ride_name)
	h.add_child(Kit.spacer())
	_ride_speed = Kit.strong("", 13, Kit.CREAM)
	h.add_child(_ride_speed)
	var g := Kit.row(5)
	v.add_child(g)
	g.add_child(Kit.icon("bbm", 0.7))
	_ride_fuel = Kit.bar(1, 1, "biru", 54, 8)
	g.add_child(_ride_fuel)
	g.add_child(Kit.icon("kit_servis", 0.7))
	_ride_state = Kit.bar(1, 1, "hijau", 54, 8)
	g.add_child(_ride_state)


## Susunan untuk layar mendatar: keadaan di kiri atas, jam di tengah, menu dan peta di kanan atas.
## Sisi kiri bawah dan kanan bawah dibiarkan kosong untuk joystick dan tombol sentuh.
func _layout() -> void:
	if _time == null or _mini == null:
		return
	var touch := Settings.use_touch()
	var tall := size.y > size.x
	(_menu.get_child(0) as Control).visible = not touch     # di layar sentuh tas ada di dekat ibu jari
	for p in [_menu, _box, _time, _ride, _choice, _panen]:
		p.reset_size()
	_mini.size = Vector2(98, 62)
	if tall:
		_time.position = Vector2(6, _box.position.y + _box.size.y + 4)
		_menu.position = Vector2(6, _time.position.y + _time.size.y + 4)
		_mini.position = Vector2(size.x - 107, 9)
		_quest.position = Vector2(size.x - _quest.size.x - 6, _menu.position.y + 40)
	else:
		_menu.position = Vector2(size.x - _menu.size.x - 6, 6)
		_mini.position = Vector2(size.x - 107, 47)
		var gap := Vector2(_box.position.x + _box.size.x + 6, _menu.position.x - 6)
		_date.visible = true
		_time.reset_size()
		if _time.size.x > gap.y - gap.x:
			_date.visible = false
			_time.reset_size()
		if _time.size.x > gap.y - gap.x:
			_time.position = Vector2(_mini.position.x - _time.size.x - 8, 44)
		else:
			_time.position = Vector2(clampf((size.x - _time.size.x) * 0.5, gap.x, gap.y - _time.size.x), 6).round()
		_quest.position = Vector2(6, _box.position.y + _box.size.y + 4)
	_mini_frame.position = _mini.position - Vector2(3, 3)
	_mini_frame.size = _mini.size + Vector2(6, 6)
	_choice.position = Vector2(size.x - _choice.size.x - 6, _mini.position.y + _mini.size.y + 7)
	_panen.position = Vector2(size.x - _panen.size.x - (_choice.size.x + 10.0 if _choice.visible else 6.0), _choice.position.y)
	_tools.visible = not touch and (ui.world == null or ui.world.tumpang.m == null)
	_tools.reset_size()
	_tools.position = Vector2(((size.x - _tools.size.x) * 0.5), size.y - _tools.size.y - 6).round()
	var crowd := _tools.visible and not tall and 6.0 + _ride.size.x > _tools.position.x - 4.0       # layar sempit: papan naik di atas deretan alat
	_ride.position = Vector2((size.x - _ride.size.x) * 0.5 if touch or tall else 6.0, size.y - _ride.size.y - (46 if crowd or tall and _tools.visible else 6)).round()
	_place_area()
	_prompt_key.get_parent().visible = not touch
	_prompt_key.text = Settings.key_name("interaksi")
	_prompt2_key.get_parent().visible = not touch
	_prompt2_key.text = Db.t("Spasi") if Settings.key_of("aksi") == KEY_SPACE else Settings.key_name("aksi")


## Titik ini tertutup bagian HUD yang bisa disentuh, jadi analog tidak boleh merebutnya.
func menutupi(p: Vector2) -> bool:
	for c: Control in [_quest, _menu, _mini, _choice, _panen]:
		if c.is_visible_in_tree() and c.get_rect().has_point(p):
			return true
	return false


## Letak satu tombol di layar menurut perangkatnya. Kosong kalau tombolnya tidak sedang tampil.
func letak_tombol(nama: String) -> Rect2:
	if nama == "" or quiet:
		return Rect2()
	if ui.touch != null and ui.touch.visible:
		if nama == "analog": return ui.touch.letak_analog()
		if ui.touch.letak(nama).size.x > 0.0: return ui.touch.letak(nama)
	var i := ["tas", "hp", "misi", "menu"].find(nama)
	if i < 0 or not (_menu.get_child(i) as Control).is_visible_in_tree():
		return Rect2()
	return Rect2(_menu.position + (_menu.get_child(i) as Control).position, (_menu.get_child(i) as Control).size)


func _place_area() -> void:
	_area.reset_size()
	_area.position = Vector2((size.x - _area.size.x) * 0.5, 44 if size.x >= size.y else size.y * 0.3).round()


func refresh_tools() -> void:
	for i in _tools.get_child_count():
		(_tools.get_child(i) as Button).theme_type_variation = "TabAktif" if Sim.TOOL_ORDER[i] == ui.world.tool else "Tab"
	if ui.touch != null:
		ui.touch.refresh()


func refresh() -> void:
	var s := ui.world.sim.s
	_clock.text = Fmt.clock(s.hour)
	_date.text = "%s, %s\n%s" % [s.weekday_name(), s.date_text(), Db.t("Tahun %d") % s.year()]
	_weather.texture = Art.icon(WeatherLogic.ikon(s))
	_energy.max_value = s.max_energy()
	_energy.value = s.energy
	_energy.color = Kit.bar_color(s.energy / s.max_energy() * 100.0)
	var c := s.condition()
	_mood.text = {"segar": Db.t("Segar"), "lelah": Db.t("Lelah"), "letih": Db.t("Letih"), "kuyup": Db.t("Kuyup"), "sakit": Db.t("Sakit"), "lapar": Db.t("Lapar"), "haus": Db.t("Haus"), "kotor": Db.t("Kotor")}[c]
	_mood.add_theme_color_override("font_color", {"segar": Color("a9d38a"), "lelah": Color("ffd76a"), "letih": Color("ff9d7a"), "kuyup": Color("9fd0ea"), "sakit": Color("ff8f8f"), "lapar": Color("ffc07a"), "haus": Color("8fd4f0"), "kotor": Color("d9b48a")}[c])
	_tubuh.isi(Badan.nilai(s, "k"), Badan.nilai(s, "a"), minf(Badan.nilai(s, "b"), Badan.nilai(s, "j")))
	var kantuk := Istirahat.kantuk(s)
	if kantuk > 0 and c != "letih":
		_mood.text = Db.t("Mengantuk") if kantuk == 1 else Db.t("Sangat mengantuk")
		_mood.add_theme_color_override("font_color", Color("c9b6ff"))
	var raut := "biasa" if c == "segar" and kantuk == 0 else "cemas"
	if raut != _raut:
		_raut = raut
		_face.texture = Kit.face_tex(Setelan.rupa(), raut, 40)
	var kg := s.bag.total_kg()
	_load_bar.max_value = s.capacity()
	_load_bar.value = kg
	_load_bar.color = "merah" if kg > s.capacity() * 0.95 else "kuning"
	_load.text = "%s/%d kg" % [Fmt.num(kg), int(s.capacity())]
	_level.text = "Lv %d" % s.level
	_xp.max_value = Sim.xp_need(s.level)
	_xp.value = s.xp
	_choice.visible = not quiet and not s.putusan.is_empty()
	_choice.text = str(s.putusan.size())
	var siap := s.palms.values().filter(func(p: Palm) -> bool: return p.is_ripe()).size()
	_panen.visible = not quiet and siap > 0
	if _panen.text != str(siap) or _choice.visible != _choice_was:
		_panen.text = str(siap)
		_choice_was = _choice.visible
		_layout.call_deferred()
	var baru := Hp.belum_dibaca(s)
	_pesan.visible = baru > 0
	if _pesan.n != baru:
		_pesan.n = baru
		_pesan.queue_redraw()
	var ikut := ui.world.tumpang if ui.world.tumpang.m != null else null
	_ride.visible = not quiet and (s.active_vehicle != "" or ikut != null)
	_ride_fuel.get_parent().visible = ikut == null
	if _ride.visible and ikut != null:
		_ride_name.text = Db.t("%s ke %s") % [ikut.naik_apa(), Tumpangan.sebut(ikut.tujuan)]
	elif _ride.visible:
		var def := Db.get_def("vehicle", s.active_vehicle)
		var v: Dictionary = s.vehicles[s.active_vehicle]
		_ride_name.text = def.nama
		_ride_fuel.visible = def.tangki > 0
		_ride_fuel.get_parent().get_child(0).visible = def.tangki > 0
		_ride_fuel.max_value = maxf(1.0, def.tangki)
		_ride_fuel.value = v.bbm
		_ride_fuel.color = "biru" if v.bbm > def.tangki * 0.2 else "merah"
		_ride_state.max_value = 100.0
		_ride_state.value = v.kondisi
		_ride_state.color = Kit.bar_color(v.kondisi)
	var susunan := "%s|%s|%s" % [_ride.visible, ikut != null, _ride_name.text]
	if susunan != _susunan:                            # papan kendaraan berganti isi: tata ulang seketika
		_susunan = susunan
		_layout.call_deferred()
	_refresh_quest(s)


## Tandai pohon matang yang terdekat di peta dan panah penunjuk.
func ke_panen() -> void:
	var q := Tujuan._palm(ui.world, "panen")
	if q == Vector2.INF: return
	Sfx.play("klik", 0.7)
	if q.distance_to(ui.world.player.pos) < 100.0:
		ui.toast(Db.t("Pohonnya ada di dekatmu"), "siap_panen")
		return
	ui.world.sim.s.penanda = "@%d,%d" % [int(q.x), int(q.y)]
	ui.toast(Db.t("Ikuti panah biru ke pohon yang siap panen"), "siap_panen")


## Papan misi diketuk: buka halaman yang sedang ditampilkannya.
func _buka_misi() -> void:
	if _quest_id != "" and ui.world != null:
		ui.world.minta.emit("kejadian", _quest_id)
	elif ui.world != null and Tugas.ada(ui.world.sim.s) and Tugas.dari(ui.world.sim.s, "cerita") == "":
		ui.menu("kerja")
	else:
		ui.menu("misi")


## Tepi kanan panel kiri dan tepi kiri peta kecil: pemberitahuan tampil di antaranya supaya tidak menutupi keduanya.
func sela() -> Vector2:
	var a := _box.position.x + _box.size.x if _box.visible else 0.0
	if _quest.visible:
		a = maxf(a, _quest.position.x + _quest.size.x)
	var b := size.x
	for c in [_mini, _menu]:
		if c.visible: b = minf(b, c.position.x)
	return Vector2(a, b)


func _refresh_quest(s: GameState) -> void:
	if Tugas.ada(s):
		_quest_id = Tugas.dari(s, "kejadian")
		_quest.visible = not quiet
		var papan := Tugas.papan(s)
		if papan.size() > 3:                              # langkah yang sudah lewat cukup satu
			papan = papan.slice(clampi(int(s.tugas.i) - 1, 0, papan.size() - 3), clampi(int(s.tugas.i) - 1, 0, papan.size() - 3) + 3)
		_tulis_misi(s.tugas.judul, s.tugas.ikon, papan)
		return
	var gawat := Kejadian.di_dekat(s, ui.world.player.pos)
	_quest_id = ""
	if not gawat.is_empty():
		_quest.visible = not quiet
		_quest_id = gawat.id
		_tulis_misi(Kejadian.nama(gawat), Kejadian.jenis(gawat).ikon, Kejadian.papan(s, gawat).slice(0, 3))
		return
	var id := s.tracked
	if Lacak.aktif(s, id):
		var u := Lacak.isi(s, id)
		_quest.visible = not quiet
		_tulis_misi(u.judul, u.ikon, u.papan.slice(0, 3))
		return
	_quest.visible = id != "" and Db.has_def("quest", id) and not quiet
	if not _quest.visible:
		return
	var def := Db.get_def("quest", id)
	var lines := []
	if s.quests.get(id, {}).get("st", "") == "aktif" and Quests.ready_to_finish(s, id):
		lines.append([Db.t("Temui ") + Db.get_def("npc", def.pemberi).nama, true])
	else:
		for i in def.langkah.size():
			var p := Quests.progress(s, id, i)
			var many: bool = p[1] > 1.0
			if p[0] >= p[1] and def.langkah.size() > 2:
				continue                                # misi panjang: hanya langkah yang belum selesai
			lines.append([def.langkah[i].teks + (" (%s/%s)" % [Fmt.num(p[0]), Fmt.num(p[1])] if many else ""), p[0] >= p[1]])
	_tulis_misi(def.judul, "misi", lines)


## Judul dan langkah di papan misi: [[teks, selesai], ...]. Disusun ulang hanya kalau isinya berubah.
func _tulis_misi(judul_: String, ikon_: String, lines: Array) -> void:
	var key := judul_
	for l in lines: key += l[0] + str(l[1])
	if key == _quest_key:
		return
	_quest_key = key
	_quest_title.text = judul_
	_quest_icon.texture = Art.tex("ikon_k/" + ikon_)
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
	modulate.a = move_toward(modulate.a, 0.0 if ui.world.sinema.aktif else 1.0, delta * 4.0)
	var s := ui.world.sim.s
	if _shown_money < 0.0:
		_shown_money = s.money
	_shown_money = lerpf(_shown_money, s.money, 1.0 - exp(-delta * 9.0)) if absf(_shown_money - s.money) > 60.0 else float(s.money)
	_money.text = Fmt.rp(_shown_money)
	if _ride.visible:
		_ride_speed.text = Db.t("%d km/jam") % int(ui.world.player.speed_now / 12.0 * 3.6)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.2
		Latihan.detak(ui.world.sim)
		refresh()
	var t: Dictionary = ui.world.target
	_prompt.visible = not t.is_empty() and not quiet
	if _prompt.visible:
		_prompt_text.text = t.teks
		_prompt_icon.texture = Art.icon(t.ikon)
		_prompt.reset_size()
		var under := 46.0 if _tools.visible else (_ride.size.y + 12.0 if _ride.visible else 12.0)
		_prompt.position = Vector2((size.x - _prompt.size.x) * 0.5, size.y - _prompt.size.y - under).round()
		if not _tools.visible and size.y > size.x:
			_prompt.position.y = roundf(size.y * 0.5 + 58)
	var g: Dictionary = ui.world.garapan
	_prompt2.visible = _prompt.visible and not g.is_empty() and (g.id != t.id or g.jenis != t.jenis)
	if _prompt2.visible:
		_prompt2_text.text = g.teks
		_prompt2_icon.texture = Art.icon(g.ikon)
		_prompt2.reset_size()
		_prompt2.position = Vector2((size.x - _prompt2.size.x) * 0.5, _prompt.position.y - _prompt2.size.y - 3).round()
	var where := ui.world.area()
	if where != _last_area:
		_last_area = where
		_area_text.text = where
		_area_t = 2.6
		_place_area()
	_area_t = maxf(0.0, _area_t - delta)
	_area.modulate.a = clampf(minf(_area_t * 1.6, (2.6 - _area_t) * 4.0), 0.0, 1.0)
	_menu.visible = not quiet
	_mini.visible = not quiet
	_mini_frame.visible = not quiet
	_time.visible = not quiet
	if quiet:
		_ride.visible = false
		_choice.visible = false
	_arrow.visible = not quiet
	var atas := size.y - (46.0 if _tools.visible else 12.0)
	for c: Control in [_ride, _prompt, _prompt2]:
		if c.visible: atas = minf(atas, c.position.y)
	takarir.atur(delta, size, atas, ui.touch if ui.touch != null and ui.touch.visible else null, quiet)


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
		_tunjuk(Tujuan.of(ui.world), Color("ffd84d"))
		_tunjuk(Tujuan.penanda(ui.world), Color("7fd4f2"))
		if Latihan.aktif(ui.world.sim.s) and ui.world.sim.s.tracked == "latihan":
			_sorot(ui.hud.letak_tombol(Latihan.kini(ui.world.sim.s).tunjuk))

	## Bingkai berdenyut di sekeliling tombol yang dibicarakan langkah latihan.
	func _sorot(r: Rect2) -> void:
		if r.size.x <= 0.0:
			return
		var k := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
		draw_rect(r.grow(3.0 + 3.0 * k), Color(1.0, 0.85, 0.3, 0.55 + 0.45 * k), false, 2.0)

	func _tunjuk(g: Vector2, warna: Color) -> void:
		if g == Vector2.INF:
			return
		var k := ui.root.scale.x
		var p := (g - ui.world.view.position) / k
		var bob := absf(sin(Time.get_ticks_msec() / 260.0)) * 4.0
		if Rect2(Vector2(20, 60), size - Vector2(40, 110)).has_point(p):
			var q := p + Vector2(0, -52 - bob)
			_tri(q, Vector2.DOWN, warna)
			return
		var c := size * 0.5
		var d := (p - c).normalized()
		var e := size * 0.5 - Vector2(26, 60)
		var m := minf(e.x / maxf(0.001, absf(d.x)), e.y / maxf(0.001, absf(d.y)))
		_tri(c + d * (m - bob), d, warna)

	func _tri(at: Vector2, d: Vector2, warna: Color) -> void:
		var n := d.orthogonal()
		draw_colored_polygon(PackedVector2Array([at + d * 11, at - d * 6 + n * 10, at - d * 6 - n * 10]), Color("12211f"))
		draw_colored_polygon(PackedVector2Array([at + d * 8, at - d * 4 + n * 7, at - d * 4 - n * 7]), warna)


## Busur kecil yang menunjukkan letak matahari atau bulan.
class Matahari extends Control:
	var ui: Antarmuka

	func _init(u: Antarmuka) -> void:
		ui = u
		custom_minimum_size = Vector2(34, 18)
		size_flags_vertical = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		if Engine.get_process_frames() % 30 == 0:
			queue_redraw()

	func _draw() -> void:
		if ui.world == null:
			return
		var h := ui.world.sim.s.hour
		var day := h >= 6.0 and h < 18.0
		var k := (h - 6.0) / 12.0 if day else fposmod(h - 18.0, 24.0) / 12.0
		for i in 9:
			var a := PI * (1.0 + i / 8.0)
			draw_rect(Rect2((Vector2(17, 17) + Vector2(cos(a) * 15.0, sin(a) * 13.0)).round(), Vector2.ONE), Color("7d5e49"))
		var at := PI * (1.0 + clampf(k, 0.0, 1.0))
		var p := (Vector2(17, 17) + Vector2(cos(at) * 15.0, sin(at) * 13.0)).round()
		draw_rect(Rect2(p - Vector2(3, 2), Vector2(6, 4)), Color("ffd84d") if day else Color("dfe8f2"))
		draw_rect(Rect2(p - Vector2(2, 3), Vector2(4, 6)), Color("ffd84d") if day else Color("dfe8f2"))
		if not day:
			draw_rect(Rect2(p + Vector2(0, -2), Vector2(3, 3)), Color("2a1f1a"))
		draw_rect(Rect2(0, 17, 34, 1), Color("b98a2e"))
