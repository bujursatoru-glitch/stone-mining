class_name Layar
extends Control
## Jendela: judul, tombol tutup, isi yang bisa digulung, dan tab bila lebih dari satu halaman.

var ui: Antarmuka
var pages: Array = []             ## Halaman, dibuat saat pertama dibuka
var index := 0
var want := Vector2(560, 318)
var can_close := true
var on_close := Callable()
var _panel := PanelContainer.new()
var _head: Label
var _head_icon: TextureRect
var _money: Label
var _scroll := ScrollContainer.new()
var _tabs: Container
var _tab_scroll := ScrollContainer.new()
var _split: BoxContainer
var _closed := false
var _pad := MarginContainer.new()
var _page: Halaman
var _narrow := Kit.sempit


func _init(u: Antarmuka, pages_: Array, at := 0, size_ := Vector2(560, 318)) -> void:
	ui = u
	pages = pages_
	index = at
	want = size_


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.09, 0.09, 0.5)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		if can_close and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: close())
	add_child(dim)
	add_child(_panel)
	var v := Kit.col(6)
	_panel.add_child(v)
	var h := Kit.row(6)
	v.add_child(h)
	_head_icon = Kit.icon("tas")
	_head = Kit.title("", 19)
	_head.clip_text = true
	_head.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(_head_icon)
	h.add_child(_head)
	if Game.sim != null:
		h.add_child(Kit.icon("koin", 0.75))
		_money = Kit.strong("", 13, Kit.GOLD)
		h.add_child(_money)
	if can_close:
		var x := Kit.button("", close, "Merah", "tutup")
		x.tooltip_text = Db.t("Tutup")
		h.add_child(x)
	_split = BoxContainer.new()
	_split.size_flags_vertical = SIZE_EXPAND_FILL
	_split.add_theme_constant_override("separation", 6)
	v.add_child(_split)
	if pages.size() > 1:
		_split.add_child(_tab_scroll)
	else:
		_tab_scroll.free()
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_split.add_child(_scroll)
	_pad.add_theme_constant_override("margin_right", 5)
	_pad.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.add_child(_pad)
	resized.connect(_fit)
	show_page(index)
	_fit.call_deferred()


func _fit() -> void:
	var room := size - Vector2(12, 10)
	if _narrow != Kit.sempit:
		_narrow = Kit.sempit
		pages[index].ulang()
	_panel.custom_minimum_size = Vector2.ZERO
	_panel.size = Vector2(minf(want.x, room.x), minf(want.y if size.x > size.y else maxf(want.y, 520.0), room.y))
	_panel.position = ((size - _panel.size) * 0.5).round()
	if pages.size() > 1:
		_build_tabs()


func _build_tabs() -> void:
	var wide := size.x > size.y
	for c in _tab_scroll.get_children():
		_tab_scroll.remove_child(c)
		c.queue_free()
	_split.vertical = not wide
	_tabs = VBoxContainer.new() if wide else HFlowContainer.new()
	for k in ["separation", "h_separation", "v_separation"]:
		_tabs.add_theme_constant_override(k, 3)
	_tabs.size_flags_horizontal = SIZE_EXPAND_FILL
	_tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if wide else ScrollContainer.SCROLL_MODE_DISABLED
	_tab_scroll.custom_minimum_size = Vector2(104, 0) if wide else Vector2.ZERO
	_tab_scroll.add_child(_tabs)
	for i in pages.size():
		var b := Kit.button(pages[i].judul if wide else "", show_page.bind(i), "TabAktif" if i == index else "Tab", pages[i].ikon)
		b.tooltip_text = pages[i].judul
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(101, 31) if wide else Vector2(37, 32)
		_tabs.add_child(b)


func show_page(i: int) -> void:
	index = i
	if _page != null:
		_pad.remove_child(_page)
	var p: Halaman = pages[i]
	_page = p
	_pad.add_child(p)
	p.pasang(ui)
	_scroll.scroll_vertical = 0
	_head.text = p.judul
	_head_icon.texture = Art.icon(p.ikon)
	if pages.size() > 1 and _tabs != null:
		_build_tabs.call_deferred()


func _process(_d: float) -> void:
	if _money != null and Game.sim != null:
		_money.text = Fmt.rp(Game.sim.s.money)
	if _head.text != pages[index].judul:
		_head.text = pages[index].judul


func grab_first() -> void:
	var b := _scroll.find_children("*", "Button", true, false).filter(func(x): return not x.disabled and x.focus_mode != FOCUS_NONE)
	if pages.size() > 1 and _tabs != null and index < _tabs.get_child_count():
		(_tabs.get_child(index) as Button).grab_focus()
	elif not b.is_empty():
		b[0].grab_focus()
	await get_tree().process_frame
	if is_instance_valid(self) and not _closed:
		_scroll.scroll_vertical = 0


func next_tab(d: int) -> void:
	if pages.size() > 1:
		Sfx.play("klik", 0.6)
		show_page(posmod(index + d, pages.size()))


func close() -> void:
	if _closed or not can_close:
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
