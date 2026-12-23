class_name Antarmuka
extends CanvasLayer
## Pengatur layar: HUD, pesan, dialog, dan jendela. Waktu permainan berhenti selama ada jendela.

signal keluar                     ## kembali ke layar judul
signal tidur

var world: World
var root := Control.new()
var hud: Hud
var touch: Sentuh
var stack: Array = []             ## Layar atau Dialog yang terbuka
var _toasts := VBoxContainer.new()
var _turn: Putar                  ## penutup layar saat ponsel dipegang tegak
var _queue: Array = []            ## layar yang menunggu giliran, misalnya temuan mutasi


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
	var area := _safe_area()
	# ukuran antarmuka dari pengaturan, dibatasi supaya jendela tetap muat di layar kecil
	var k: float = minf(Settings.values.skala_ui, minf(area.size.x / 342.0, area.size.y / 270.0))
	k = maxf(k, 0.5)
	root.scale = Vector2(k, k)
	root.position = area.position
	root.size = area.size / k
	var tall := root.size.y > root.size.x
	Kit.sempit = root.size.x < (440.0 if tall else 510.0)
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ask_to_turn(tall and Settings.use_touch())
	_toasts.offset_top = 168 if tall else 44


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


func detach() -> void:
	world = null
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
		world.control = not open and _turn == null
	if hud != null:
		hud.visible = not open or stack[-1] is Dialog
		hud.quiet = open
	if touch != null:
		touch.refresh()
	Kendali.stick = Vector2.ZERO


func open(l: Control) -> void:
	root.add_child(l)
	root.move_child(_toasts, -1)
	stack.append(l)
	_sync()
	if not Settings.use_touch() and l.has_method("grab_first"):
		l.grab_first.call_deferred()


func window(pages: Array, at := 0, size := Vector2(560, 318)) -> Layar:
	var l := Layar.new(self, pages, at, size)
	open(l)
	return l


func closed(l: Control) -> void:
	stack.erase(l)
	l.queue_free()
	if stack.is_empty() and not _queue.is_empty():
		open(_queue.pop_front())
	else:
		_sync()
	if world != null and stack.is_empty():
		world.sync_world()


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
	if l.get_minimum_size().x > root.size.x * 0.62:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = root.size.x * 0.62
	h.add_child(l)
	p.set_meta("teks", text)
	p.set_meta("sisa", 2.0 + text.length() * 0.035)
	_toasts.add_child(p)
	Kit.pop.call_deferred(p)
	if _toasts.get_child_count() > 3:
		_toasts.get_child(0).queue_free()


func _process(delta: float) -> void:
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
	var pages := [HalTas.new(), HalMisi.new(), HalPeta.new(), HalKebun.new(), HalPasar.new(), HalDex.new(), HalKendaraan.new(), HalUsaha.new(), HalPekerja.new(), HalDokumen.new(), HalStatistik.new(), HalCapaian.new(), HalAtur.new()]
	var at := {"tas": 0, "misi": 1, "peta": 2, "kebun": 3, "pasar": 4, "dex": 5, "kendaraan": 6, "usaha": 7, "pekerja": 8, "dokumen": 9, "statistik": 10, "capaian": 11, "atur": 12}
	window(pages, at.get(tab, 0), Vector2(612, 340))


func _unhandled_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo():
		return
	if busy():
		var top: Control = stack[-1]
		if e.is_action("menu") or e.is_action("ui_cancel"):
			if top.has_method("close"):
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
	for a in {"tas": "tas", "peta": "peta", "misi": "misi", "dex": "dex", "menu": "atur"}:
		if e.is_action(a):
			menu({"menu": "atur"}.get(a, a))
			get_viewport().set_input_as_handled()
			return
	if e.is_action("interaksi"):
		world.interact()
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
