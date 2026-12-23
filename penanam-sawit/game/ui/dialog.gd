class_name Dialog
extends Control
## Percakapan dengan potret, teks yang mengetik, dan pilihan.

var ui: Antarmuka
var who := ""
var speaker := ""
var role := ""
var bond := -1.0
var raut := "biasa"               ## biasa, senang, cemas
var lines: Array = []
var options: Array = []           ## [teks, Callable, ikon, jenis]
var _i := 0
var _shown := 0.0
var _text: Label
var _opts: HFlowContainer
var _panel := PanelContainer.new()
var _blip := 0.0


func _init(u: Antarmuka, who_: String, lines_: Array, options_: Array = []) -> void:
	ui = u
	who = who_
	lines = lines_
	options = options_
	var d := Db.get_def("npc", who)
	speaker = d.get("nama", "")
	role = d.get("peran", "")


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	add_child(_panel)
	var h := Kit.row(9)
	_panel.add_child(h)
	if Art.has("potret/%s/biasa" % who):
		var f := Kit.card("kartu", 4)
		f.size_flags_horizontal = SIZE_SHRINK_BEGIN
		f.size_flags_vertical = SIZE_SHRINK_BEGIN
		f.add_child(Kit.picture("potret/%s/%s" % [who, raut], 1.0))
		h.add_child(f)
	var v := Kit.col(3)
	h.add_child(v)
	var top: Container = Kit.flow(6) if Kit.sempit else Kit.row(8)
	v.add_child(top)
	top.add_child(Kit.title(speaker, 17, Kit.GREEN))
	if role != "":
		var rl := Kit.label(role, 11, Kit.SOFT)
		rl.size_flags_vertical = SIZE_SHRINK_CENTER
		top.add_child(rl)
	if not Kit.sempit:
		top.add_child(Kit.spacer())
	if bond >= 0.0:
		top.add_child(Kit.icon("hati", 0.7))
		top.add_child(Kit.bar(bond, 100, "merah", 50, 9))
		top.add_child(Kit.label(NpcLogic.bond_name(bond), 11, Kit.SOFT))
	_text = Kit.label("", 13, Kit.INK, true)
	_text.custom_minimum_size = Vector2(100, 50)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	v.add_child(_text)
	_opts = Kit.flow(5)
	_opts.alignment = FlowContainer.ALIGNMENT_END
	v.add_child(_opts)
	gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _next())
	resized.connect(_fit)
	_panel.minimum_size_changed.connect(_fit)
	_start()
	_fit.call_deferred()


func _fit() -> void:
	_panel.size = Vector2(minf(560, size.x - 12), 0)
	_panel.reset_size()
	_panel.size.x = minf(560, size.x - 12)
	_panel.position = Vector2((size.x - _panel.size.x) * 0.5, size.y - _panel.size.y - 8).round()


func _start() -> void:
	_text.text = lines[_i]
	_text.visible_characters = 0
	_shown = 0.0
	for c in _opts.get_children():
		_opts.remove_child(c)
		c.queue_free()
	_opts.custom_minimum_size.y = 31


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
	if _i < lines.size() - 1:
		_opts.add_child(Kit.button(Db.t("Lanjut"), _next, "Hijau"))
	else:
		for o in options:
			_opts.add_child(Kit.button(o[0], _choose.bind(o[1]), o[3] if o.size() > 3 else "Krem", o[2] if o.size() > 2 else ""))
		_opts.add_child(Kit.button(Db.t("Selesai") if options.is_empty() else Db.t("Dadah"), close, "Hijau"))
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
	if e.is_action_pressed("interaksi") and ui.stack[-1] == self:
		get_viewport().set_input_as_handled()
		_next()


func _choose(cb: Callable) -> void:
	ui.closed(self)
	cb.call()


func close() -> void:
	ui.closed(self)
