class_name Antarmuka
extends CanvasLayer
## Pengatur layar: HUD, pesan, dialog, dan jendela. Waktu permainan berhenti selama ada jendela.

signal keluar                     ## kembali ke layar judul
signal tidur(tempat: String)

## Kelompok menu utama: nama, ikon, lalu halaman-halamannya
const MENU := [["Diri", "tas", ["tas", "lemari", "statistik", "capaian"]], ["Misi", "misi", ["misi", "kerja"]], ["Dunia", "peta", ["peta", "warga", "dramok", "kalender"]], ["Kebun", "kebun", ["kebun", "pasar", "dex"]], ["Usaha", "usaha", ["usaha", "kas", "pekerja", "dokumen"]], ["Garasi", "kendaraan", ["kendaraan"]], ["Atur", "atur", ["atur"]]]
const TITIPAN := 77               ## penanda klik yang diteruskan dari jari kedua

var world: World
var root := Control.new()
var hud: Hud
var touch: Sentuh
var stack: Array = []             ## Layar atau Dialog yang terbuka
var _toasts := VBoxContainer.new()
var _turn: Putar                  ## penutup layar saat ponsel dipegang tegak
var _queue: Array = []            ## layar yang menunggu giliran, misalnya temuan mutasi
var _tikus := -1                  ## jari yang dijadikan tetikus tiruan oleh mesin
var _titip := -1                  ## jari lain yang klik-nya diteruskan sendiri, misalnya saat analog masih dipegang
var _ketik := false
var _ketik_usai := -10000
var _angkat_web := 0.0
var _dasar := Vector2.ZERO
var _angkat := 0.0                ## antarmuka digeser naik supaya kolom tulisan tidak tertutup papan ketik


func _init() -> void:
	layer = 5
	root.theme = Kit.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)


func _ready() -> void:
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	_toasts.add_theme_constant_override("separation", 3)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toasts)
	get_viewport().size_changed.connect(fit)
	Settings.berubah.connect(fit)
	fit()


func fit() -> void:
	if Settings.mengetik():              # papan ketik sedang terbuka: susunan layar dibiarkan, cukup digeser
		return
	var area := _safe_area()
	# ukuran antarmuka dari pengaturan, dibatasi supaya jendela tetap muat di layar kecil
	var k: float = minf(Settings.values.skala_ui * float(Settings.dasar) / Settings.pixel_scale, minf(area.size.x / 342.0, area.size.y / 270.0))
	k = maxf(k, 0.5)
	root.scale = Vector2(k, k)
	root.position = area.position
	_dasar = area.position
	root.size = area.size / k
	var tall := root.size.y > root.size.x
	Kit.sempit = root.size.x < (440.0 if tall else 510.0)
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ask_to_turn(tall and Settings.use_touch())
	_tata_toast()


## Permainan ini untuk layar mendatar. Di Android arahnya dikunci oleh sistem; di peramban ponsel pemain diminta memutar layar.
func _ask_to_turn(on: bool) -> void:
	if on == (_turn != null):
		return
	if on:
		_turn = Putar.new()
		add_child(_turn)
	else:
		_turn.queue_free()
		_turn = null
	_sync()


## Bagian layar yang tidak tertutup lekuk kamera, dalam satuan antarmuka.
func _safe_area() -> Rect2:
	var full := get_viewport().get_visible_rect()
	if not OS.has_feature("mobile"):
		return full
	var win := Vector2(get_window().size)
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if win.x < 2.0 or safe.size.x < win.x * 0.5 or safe.size.y < win.y * 0.5:
		return full
	var k := full.size / win
	return Rect2(safe.position * k, safe.size * k).intersection(full)


## Pasang HUD untuk dunia yang baru dibuat.
func attach(w: World) -> void:
	world = w
	hud = Hud.new(self)
	root.add_child(hud)
	root.move_child(hud, 0)
	touch = Sentuh.new(self)
	root.add_child(touch)
	root.move_child(touch, 1)
	if w.sinema != null: w.sinema.berubah.connect(_sync)


func detach() -> void:
	world = null
	if touch != null:
		touch.lepas()
	for n in [hud, touch]:
		if n != null:
			n.queue_free()
	hud = null
	touch = null
	for l in stack:
		l.queue_free()
	stack.clear()
	_queue.clear()
	for c in _toasts.get_children():
		c.queue_free()


func busy() -> bool:
	return not stack.is_empty()


func _sync() -> void:
	var open := busy()
	Game.paused = open or world == null or _turn != null
	if world != null:
		if open and world.sinema != null: world.sinema.usai()
		world.control = not open and _turn == null and not (world.sinema != null and world.sinema.aktif)
	if hud != null:
		hud.visible = not open or stack[-1] is Dialog
		hud.quiet = open
	_tata_toast()
	if touch != null:
		touch.refresh()


func open(l: Control) -> void:
	root.add_child(l)
	root.move_child(_toasts, -1)
	stack.append(l)
	_sync()
	if not Settings.use_touch() and l.has_method("grab_first"):
		l.grab_first.call_deferred()


func window(pages: Array, at := 0, size := Vector2(560, 318), grup: Array = []) -> Layar:
	var l := Layar.new(self, pages, at, size, grup)
	open(l)
	return l


func closed(l: Control) -> void:
	stack.erase(l)
	_pudar(l)
	if stack.is_empty() and not _queue.is_empty():
		open(_queue.pop_front())
	else:
		_sync()
	if world != null and stack.is_empty():
		world.sync_world()


## Jendela yang ditutup memudar sebentar. Selama itu tidak bisa disentuh.
func _pudar(l: Control) -> void:
	if not Settings.values.goyang or get_tree().root.has_meta("tes") or not l.is_inside_tree():
		l.queue_free()
		return
	for c in l.find_children("*", "Control", true, false) + [l]:
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		(c as Control).focus_mode = Control.FOCUS_NONE
	l.process_mode = Node.PROCESS_MODE_DISABLED
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.11)
	tw.tween_callback(l.queue_free)


## Tampilkan sekarang kalau kosong, atau setelah layar yang terbuka ditutup.
func later(l: Control) -> void:
	if stack.is_empty():
		open(l)
	else:
		_queue.append(l)


func toast(text: String, ico := "cek") -> void:
	for c in _toasts.get_children():
		if c.get_meta("teks", "") == text:
			c.set_meta("sisa", 2.6)
			return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box("gelap", [6], [9, 4, 11, 5]))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := Kit.row(6)
	p.add_child(h)
	h.add_child(Kit.icon(ico if Art.has("ikon/" + ico) else "cek"))
	var l := Kit.label(text, 12, Kit.CREAM)
	var lebar := l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	var r := _ruang_toast()
	var maks := minf(root.size.x * 0.56, r.y - r.x - 54.0)
	if lebar > maks:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = clampf(lebar * 0.56, maks * 0.7, maks)      # dua baris yang kira-kira sama panjang
	h.add_child(l)
	p.set_meta("teks", text)
	p.set_meta("sisa", 2.0 + text.length() * 0.035)
	_toasts.add_child(p)
	Kit.pop.call_deferred(p)
	if _toasts.get_child_count() > 3:
		_toasts.get_child(0).queue_free()
	_tata_toast()


## Ruang mendatar untuk pemberitahuan. Terlalu sempit di layar tegak, jadi di sana memakai seluruh lebar.
func _ruang_toast() -> Vector2:
	var r := Vector2(8, root.size.x - 8)
	if hud != null and hud.visible and root.size.x > root.size.y and (not busy() or stack[-1] is Dialog):
		var q := hud.sela() + Vector2(4, -4)
		if q.y - q.x > 220.0:
			r = q
	return r


## Pemberitahuan tampil di bawah jam. Saat jendela terbuka cukup yang terbaru, menempel di tepi atas layar supaya judul jendelanya tetap terbaca.
func _tata_toast() -> void:
	var jendela: bool = busy() and not stack[-1] is Dialog
	var r := _ruang_toast()
	_toasts.offset_left = r.x
	_toasts.offset_right = r.y - root.size.x
	_toasts.offset_top = 2 if jendela else (168 if root.size.y > root.size.x else 44)
	var akhir := _toasts.get_child_count() - 1
	for c in _toasts.get_children():
		c.visible = not jendela or c.get_index() == akhir


# ---------------------------------------------------------------- sentuhan dan papan ketik
func _input(e: InputEvent) -> void:
	if e.device == TITIPAN:
		return
	if touch != null and world != null and touch.terima(e):
		get_viewport().set_input_as_handled()
		if e is InputEventScreenTouch and not e.pressed and e.index == _tikus:
			_tikus = -1
		elif e is InputEventScreenTouch and e.pressed and _tikus < 0:
			_tikus = e.index
		return
	# mesin hanya menirukan tetikus untuk jari pertama. Jari lain diteruskan di sini, jadi semua tombol tetap bisa disentuh
	if e is InputEventScreenTouch:
		if e.pressed and _tikus < 0:
			_tikus = e.index
		elif e.pressed and _titip < 0 and e.index != _tikus:
			_titip = e.index
			_kirim_klik(e.position, true)
		elif not e.pressed and e.index == _tikus:
			_tikus = -1
		elif not e.pressed and e.index == _titip:
			_titip = -1
			_kirim_klik(e.position, false)
	elif e is InputEventScreenDrag and e.index == _titip:
		var m := InputEventMouseMotion.new()
		m.device = TITIPAN
		m.position = e.position
		m.global_position = e.position
		m.relative = e.relative
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input.call_deferred(m, true)


func _kirim_klik(p: Vector2, pressed: bool) -> void:
	var m := InputEventMouseButton.new()
	m.device = TITIPAN
	m.position = p
	m.global_position = p
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = pressed
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	get_viewport().push_input.call_deferred(m, true)


## Tutup papan ketik saja, tanpa menutup jendela. Kembali true kalau memang sedang (atau baru saja) terbuka.
func tutup_ketik() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit or f is TextEdit:
		f.release_focus()
		DisplayServer.virtual_keyboard_hide()
		return true
	return Time.get_ticks_msec() - _ketik_usai < 450


func _jaga_ketik() -> void:
	var on := Settings.mengetik()
	if on:
		var full := get_viewport().get_visible_rect().size
		var win := Vector2(get_window().size)
		var kb := float(DisplayServer.virtual_keyboard_get_height()) if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) and not OS.has_feature("web") else 0.0
		if OS.has_feature("web") and Engine.get_process_frames() % 12 == 0:
			_angkat_web = float(JavaScriptBridge.eval("window.visualViewport ? Math.max(0, (innerHeight - visualViewport.height) * devicePixelRatio) : 0"))
		kb = maxf(kb, _angkat_web)
		var room := full.y - kb * full.y / maxf(1.0, win.y)
		var f: Control = get_viewport().gui_get_focus_owner()
		var low := f.get_global_rect().end.y + _angkat + 10.0
		_angkat = clampf(low - room, 0.0, full.y * 0.7)
		root.position.y = _dasar.y - roundf(_angkat)
	elif _ketik:
		_ketik_usai = Time.get_ticks_msec()
		_angkat = 0.0
		_angkat_web = 0.0
		Settings.apply_display()
		fit()
	_ketik = on


func _notification(what: int) -> void:
	# aplikasi ditinggalkan: tidak boleh ada tombol yang tertinggal. Papan ketik terbuka tidak termasuk
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and not _ketik and is_inside_tree():
		_tikus = -1
		_titip = -1
		if touch != null:
			touch.lepas()
		else:
			Kendali.lepas()


func _process(delta: float) -> void:
	Kendali.jaga()
	_jaga_ketik()
	for c in _toasts.get_children():
		var left: float = c.get_meta("sisa") - delta
		c.set_meta("sisa", left)
		if left < 0.34: c.modulate.a = clampf(left * 3.0, 0.0, 1.0)
		if left <= 0.0:
			c.queue_free()


## Pertanyaan ya atau tidak.
func confirm(text: String, yes: String, cb: Callable) -> void:
	open(Tanya.new(self, text, yes, cb))


# ---------------------------------------------------------------- menu utama permainan
func menu(tab := "tas") -> void:
	if world == null or busy():
		return
	Sfx.play("buka", 0.7)
	var isi := {}
	var pages := []
	var grup := []
	for g in MENU:
		grup.append([Db.t(g[0]), g[1], g[2].size()])
		for k in g[2]:
			isi[k] = pages.size()
			pages.append(_halaman(k))
	Latihan.tanda(world.sim.s, "menu:" + tab)
	window(pages, isi.get(tab, 0), Vector2(612, 340), grup)


func _halaman(k: String) -> Halaman:
	return {"tas": HalTas, "lemari": HalLemari, "misi": HalMisi, "kerja": HalKerja, "peta": HalPeta, "kalender": HalKalender, "warga": HalWarga, "dramok": HalDramok, "kebun": HalKebun, "pasar": HalPasar, "dex": HalDex, "kendaraan": HalKendaraan, "usaha": HalUsaha, "kas": HalKas, "pekerja": HalPekerja, "dokumen": HalDokumen, "statistik": HalStatistik, "capaian": HalCapaian, "atur": HalAtur}[k].new()


## Handphone bisa dibuka kapan saja saat tidak ada jendela lain. `app` langsung membuka satu aplikasi.
func ponsel(app := "") -> void:
	if world == null or busy():
		return
	Sfx.play("buka", 0.6)
	Latihan.tanda(world.sim.s, "hp")
	open(Ponsel.new(self, app))


## Menu jeda: tombol Esc di PC, tombol kembali di Android.
func jeda() -> void:
	if world == null or busy():
		return
	Sfx.play("buka", 0.7)
	window([HalJeda.new()], 0, Vector2(430, 330))


func panduan() -> void:
	window([HalPanduan.new()], 0, Vector2(470, 340))


func _unhandled_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo():
		return
	if world != null and world.control:
		Kendali.catat(e)
	if busy():
		var top: Control = stack[-1]
		if e.is_action("menu") or e.is_action("ui_cancel"):
			if top is Ponsel:
				top.kembali()
			elif top.has_method("close"):
				top.close()
			get_viewport().set_input_as_handled()
		elif top is Ponsel and e.is_action("hp"):
			top.close()
			get_viewport().set_input_as_handled()
		elif top is Layar and e is InputEventKey:
			if e.physical_keycode == KEY_Q: top.next_tab(-1)
			elif e.physical_keycode == KEY_E: top.next_tab(1)
			for a in ["tas", "peta", "misi", "dex"]:
				if e.is_action(a) and top.can_close:
					top.close()
					get_viewport().set_input_as_handled()
		return
	if world == null:
		return
	for a in {"tas": "tas", "peta": "peta", "misi": "misi", "dex": "dex", "menu": "jeda", "hp": "hp"}:
		if e.is_action(a):
			if a == "menu": jeda()
			elif a == "hp": ponsel()
			else: menu(a)
			get_viewport().set_input_as_handled()
			return
	if e.is_action("interaksi"):
		world.interact()
	elif e.is_action("aksi"):
		world.act()
	elif e.is_action("alat"):
		cycle_tool(1)
	elif e.is_action("kendaraan"):
		world.toggle_vehicle()
	elif e is InputEventKey and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_8:
		set_tool(Sim.TOOL_ORDER[e.physical_keycode - KEY_1])


func set_tool(t: String) -> void:
	world.tool = t
	Sfx.play("klik", 0.5)
	hud.refresh_tools()


func cycle_tool(d: int) -> void:
	set_tool(Sim.TOOL_ORDER[posmod(Sim.TOOL_ORDER.find(world.tool) + d, Sim.TOOL_ORDER.size())])
