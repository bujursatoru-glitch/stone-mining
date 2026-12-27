class_name HomeView
extends Control
## Papan rencana rumah aman: enam peningkatan, bahannya, dan manfaatnya. Perabotnya muncul di Laundry begitu dibangun.

var _sel := ""
var _list: VBoxContainer
var _detail: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.1, 0.62)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var p := UiKit.box("dialog")
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(520, 270)
	add_child(p)
	var v := UiKit.vbox(6)
	p.add_child(v)
	var h := UiKit.hbox(6)
	v.add_child(h)
	var t := UiKit.label("%s  %d/%d" % [tr("ui.rumah_aman"), HomeUpgrades.count(), HomeUpgrades.TABLE.size()], 16, UiKit.AMBER)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(t)
	var x := UiKit.button("", queue_free, false, DB.ui_icon(&"i_silang"))
	x.custom_minimum_size = Vector2(34, 26)
	h.add_child(x)
	var row := UiKit.hbox(10)
	row.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(row)
	_list = UiKit.vbox(3)
	var s := UiKit.scroll(_list)
	row.add_child(s)
	var card := UiKit.box("kartu")
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.15
	row.add_child(card)
	_detail = UiKit.vbox(5)
	card.add_child(_detail)
	for id: String in HomeUpgrades.TABLE:
		if _sel == "" and HomeUpgrades.open(id) and not HomeUpgrades.has(id):
			_sel = id
	if _sel == "":
		_sel = HomeUpgrades.TABLE.keys()[0]
	_fill()


func _fill() -> void:
	UiKit.clear(_list)
	for id: String in HomeUpgrades.TABLE:
		var have := HomeUpgrades.has(id)
		var b := UiKit.button(tr(id), func() -> void:
			_sel = id
			_fill(), false, DB.ui_icon(HomeUpgrades.TABLE[id][2]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.set_pressed_no_signal(id == _sel)
		b.add_theme_color_override("font_color", UiKit.GREEN if have else (UiKit.CREAM if HomeUpgrades.open(id) else UiKit.DIM))
		_list.add_child(b)
	UiKit.clear(_detail)
	_detail.add_child(UiKit.label(tr(_sel), 14, UiKit.CREAM, true))
	_detail.add_child(UiKit.label(tr(_sel + ".info"), 11, UiKit.DIM, true))
	if HomeUpgrades.has(_sel):
		_detail.add_child(UiKit.label(tr("ui.sudah_dibangun"), 12, UiKit.GREEN))
		return
	var ok := HomeUpgrades.open(_sel)
	for id: String in HomeUpgrades.needs(_sel):
		var need := int(HomeUpgrades.needs(_sel)[id])
		var have := Game.bag.count(StringName(id))
		var r := UiKit.hbox(6)
		r.add_child(UiKit.icon(DB.item(StringName(id)).icon, 22))
		var l := UiKit.label(DB.item(StringName(id)).display_name(), 12)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		r.add_child(l)
		r.add_child(UiKit.label("%d/%d" % [have, need], 12, UiKit.GREEN if have >= need else UiKit.RED))
		_detail.add_child(r)
		ok = ok and have >= need
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	_detail.add_child(gap)
	if not HomeUpgrades.open(_sel):
		_detail.add_child(UiKit.label(tr("ui.belum_waktunya"), 11, UiKit.RED, true))
	var b := UiKit.button(tr("ui.bangun"), func() -> void:
		if HomeUpgrades.build(_sel):
			Events.toast.emit(tr(_sel), &"i_rumah")
			SaveGame.request_autosave()
		_fill(), true, DB.ui_icon(&"i_rakit"))
	b.disabled = not ok
	_detail.add_child(b)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		queue_free()
