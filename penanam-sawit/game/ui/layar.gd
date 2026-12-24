class_name Layar
extends Control
## Jendela berbingkai kayu: kepala gelap berukir, tombol tutup, isi yang bisa digulung.
## Lebih dari satu halaman memakai tab di atas isi; menu utama mengelompokkannya di rel kiri.

var ui: Antarmuka
var pages: Array = []             ## Halaman, dibuat saat pertama dibuka
var grup: Array = []              ## [[nama, ikon, jumlah halaman], ...] berurutan, kosong kalau tanpa rel
var index := 0
var want := Vector2(560, 318)
var can_close := true
var on_close := Callable()
var jaga := Callable()            ## ditanya sebelum menutup; kembali false berarti jendela tetap terbuka
var _panel := PanelContainer.new()
var _head: Label
var _head_icon: TextureRect
var _money: Label
var _dompet: PanelContainer
var _scroll := ScrollContainer.new()
var _foot := HFlowContainer.new()
var _rail: Container
var _rail_box := MarginContainer.new()
var _tabs := HFlowContainer.new()
var _split: BoxContainer
var _closed := false
var _pad := MarginContainer.new()
var _page: Halaman
var _narrow := Kit.sempit


func _init(u: Antarmuka, pages_: Array, at := 0, size_ := Vector2(560, 318), grup_: Array = []) -> void:
	ui = u
	pages = pages_
	index = at
	want = size_
	grup = grup_


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.05, 0.58)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		if can_close and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not ui.tutup_ketik(): close())
	add_child(dim)
	_panel.add_theme_stylebox_override("panel", Kit.box("panel", [12], [7, 7, 7, 9]))
	add_child(_panel)
	var v := Kit.col(0)
	_panel.add_child(v)
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", Kit.box("kepala", [3, 2, 3, 4], [8, 3, 5, 6]))
	v.add_child(top)
	var h := Kit.row(7)
	top.add_child(h)
	_head_icon = Kit.icon("tas")
	_head = Kit.title("", 18, Color("ffe3a0"))
	_head.clip_text = true
	_head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_head.size_flags_horizontal = SIZE_EXPAND_FILL
	h.resized.connect(_muat_judul)
	h.add_child(_head_icon)
	h.add_child(_head)
	if Game.sim != null:
		_dompet = PanelContainer.new()
		_dompet.add_theme_stylebox_override("panel", Kit.box("gelap", [6], [8, 3, 9, 4]))
		_dompet.size_flags_vertical = SIZE_SHRINK_CENTER
		_dompet.mouse_filter = MOUSE_FILTER_IGNORE
		var ph := Kit.row(5)
		_dompet.add_child(ph)
		ph.add_child(Kit.icon("koin", 0.7))
		_money = Kit.strong("", 13, Color("ffd76a"))
		ph.add_child(_money)
		h.add_child(_dompet)
	if can_close:
		var x := Kit.button("", close, "Merah", "tutup")
		x.tooltip_text = Db.t("Tutup")
		h.add_child(x)
	var trim := PanelContainer.new()
	trim.add_theme_stylebox_override("panel", Kit.box("kepala", [3, 2, 3, 4], [4, 1, 4, 3]))
	trim.mouse_filter = MOUSE_FILTER_IGNORE
	trim.add_child(Motif.new(0.85))
	v.add_child(trim)
	var body := MarginContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	for m in ["left", "right", "top", "bottom"]:
		body.add_theme_constant_override("margin_" + m, 6)
	v.add_child(body)
	_split = BoxContainer.new()
	_split.add_theme_constant_override("separation", 8)
	body.add_child(_split)
	if not grup.is_empty():
		_split.add_child(_rail_box)
	else:
		_rail_box.free()
	var inner := Kit.col(5)
	inner.size_flags_vertical = SIZE_EXPAND_FILL
	_split.add_child(inner)
	_tabs.add_theme_constant_override("h_separation", 3)
	_tabs.add_theme_constant_override("v_separation", 3)
	inner.add_child(_tabs)
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	inner.add_child(_scroll)
	_foot.alignment = FlowContainer.ALIGNMENT_CENTER
	_foot.add_theme_constant_override("h_separation", 6)
	_foot.add_theme_constant_override("v_separation", 4)
	inner.add_child(_foot)
	_pad.add_theme_constant_override("margin_right", 6)
	_pad.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(_pad)
	resized.connect(_fit)
	if want.y < 300.0:
		_pad.minimum_size_changed.connect(func(): _fit.call_deferred())
	show_page(index)
	_fit.call_deferred()
	Kit.pop.call_deferred(_panel)


func _fit() -> void:
	var room := size - Vector2(12, 10)
	if _narrow != Kit.sempit:
		_narrow = Kit.sempit
		pages[index].ulang()
	_panel.custom_minimum_size = Vector2.ZERO
	# di layar lebar jendela besar ikut melebar supaya isinya tidak perlu banyak digulung
	var w := minf(maxf(want.x, room.x * 0.86) if want.x >= 540.0 else want.x, minf(room.x, 720.0))
	# jendela kecil setinggi isinya, supaya tombol utamanya tidak pernah tersembunyi di bawah gulungan
	var tinggi := maxf(want.y, room.y * 0.9) if want.y >= 300.0 else maxf(want.y, _pad.get_combined_minimum_size().y + (130.0 if _foot.visible else 84.0))
	_panel.size = Vector2(w, minf(tinggi, minf(room.y, 460.0)) if size.x > size.y else minf(maxf(want.y, 520.0), room.y))
	_panel.position = ((size - _panel.size) * 0.5).round()
	_build_tabs()


## Judul yang panjang dikecilkan sedikit. Kalau tetap tidak muat, kotak uangnya yang mengalah.
func _muat_judul() -> void:
	var h := _head.get_parent() as BoxContainer
	if h.size.x < 60.0 or _head.text == "":
		return
	for dompet in ([true, false] if _dompet != null else [false]):
		if _dompet != null:
			_dompet.visible = dompet
		var ruang := h.size.x
		for c: Control in h.get_children():
			if c != _head and c.visible:
				ruang -= c.get_combined_minimum_size().x + 7.0
		if Kit.muat(_head, ruang, [Kit.big(18), Kit.big(16), Kit.big(14), Kit.big(13)]):
			return


## Kelompok halaman yang memuat halaman ke-i: [urutan kelompok, halaman pertama, jumlah].
func _kelompok(i: int) -> Array:
	var at := 0
	for g in grup.size():
		if i < at + int(grup[g][2]):
			return [g, at, int(grup[g][2])]
		at += int(grup[g][2])
	return [0, 0, pages.size()]


func _build_tabs() -> void:
	if pages.size() < 2:
		_tabs.visible = false
		return
	var wide := size.x > size.y
	var k := _kelompok(index)
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	_tabs.visible = k[2] > 1
	for i in range(k[1], k[1] + k[2]):
		var p: Halaman = pages[i]
		var on := i == index
		var b := Kit.button(p.tab if p.tab != "" else p.judul, show_page.bind(i), "TabAktif" if on else "Tab")
		b.icon = Art.tex("ikon_k/" + p.ikon)
		b.tooltip_text = p.judul
		b.custom_minimum_size = Vector2(0, 27)
		_tabs.add_child(b)
	if grup.is_empty():
		return
	_split.vertical = not wide
	for c in _rail_box.get_children():
		_rail_box.remove_child(c)
		c.queue_free()
	_rail = VBoxContainer.new() if wide else HFlowContainer.new()
	for s in ["separation", "h_separation", "v_separation"]:
		_rail.add_theme_constant_override(s, 3)
	_rail_box.add_child(_rail)
	var tall := clampf(floorf((_panel.size.y - 86.0) / grup.size()) - 3.0, 22.0, 46.0)
	var at := 0
	for g in grup.size():
		var on: bool = g == k[0]
		var b := Kit.button("", show_page.bind(at), "GrupAktif" if on else "Grup")
		at += int(grup[g][2])
		b.tooltip_text = grup[g][0]
		b.custom_minimum_size = Vector2(62 if tall >= 28.0 else 40, tall) if wide else Vector2(40, 34)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", -3)
		v.mouse_filter = MOUSE_FILTER_IGNORE
		var ic := Kit.icon(grup[g][1], 1.0 if tall >= 38.0 else 0.7)
		ic.size_flags_horizontal = SIZE_SHRINK_CENTER
		v.add_child(ic)
		if wide and tall >= 28.0:
			var l := Kit.strong(grup[g][0], 9, Kit.INK if on else Kit.CREAM)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.clip_text = true
			v.add_child(l)
		b.add_child(v)
		_rail.add_child(b)


func show_page(i: int) -> void:
	var fresh := _page != null and i != index
	index = i
	if _page != null:
		_pad.remove_child(_page)
	var p: Halaman = pages[i]
	_page = p
	_pad.add_child(p)
	p.pasang(ui)
	_scroll.scroll_vertical = 0
	for c in _foot.get_children():
		_foot.remove_child(c)
		c.queue_free()
	_foot.visible = not p.kaki.is_empty()
	for k in p.kaki:
		var b := Kit.button(k[0], k[1], k[2], k[3], k[4] if k.size() > 4 else "")
		b.custom_minimum_size.x = 150 if Kit.sempit else 170
		_foot.add_child(b)
	_head.text = p.judul
	_muat_judul()
	_head_icon.texture = Art.icon(p.ikon)
	if pages.size() > 1 and is_node_ready():
		_build_tabs.call_deferred()
	if fresh and Settings.values.goyang:
		_pad.modulate.a = 0.0
		_pad.create_tween().tween_property(_pad, "modulate:a", 1.0, 0.12)


func _process(_d: float) -> void:
	if _money != null and Game.sim != null and _money.text != Fmt.rp(Game.sim.s.money):
		_money.text = Fmt.rp(Game.sim.s.money)
		_muat_judul()
	if _head.text != pages[index].judul:
		_head.text = pages[index].judul
		_muat_judul()


func grab_first() -> void:
	var b := _scroll.find_children("*", "Button", true, false).filter(func(x): return not x.disabled and x.focus_mode != FOCUS_NONE)
	var at := index - int(_kelompok(index)[1])
	if pages.size() > 1 and _tabs.visible and at < _tabs.get_child_count():
		(_tabs.get_child(at) as Button).grab_focus()
	elif not b.is_empty():
		b[0].grab_focus()
	elif _foot.get_child_count() > 0:
		(_foot.get_child(0) as Button).grab_focus()
	await get_tree().process_frame
	if is_instance_valid(self) and not _closed:
		_scroll.scroll_vertical = 0


func next_tab(d: int) -> void:
	if pages.size() > 1:
		Sfx.play("klik", 0.6)
		show_page(posmod(index + d, pages.size()))


func close() -> void:
	if _closed or not can_close or (jaga.is_valid() and not jaga.call()):
		return
	_closed = true
	ui.closed(self)
	if on_close.is_valid():
		on_close.call()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for p in pages:
			if is_instance_valid(p) and p.get_parent() == null:
				p.free()
