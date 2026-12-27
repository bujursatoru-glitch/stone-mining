class_name MenuScreen
extends Control
## Menu dalam permainan dengan tab: tas, rakit, keahlian, misi, peta, sistem.

signal closed

const TABS := [["bag", "i_tas", "ui.tab_tas"], ["craft", "i_rakit", "ui.tab_rakit"], ["skill", "i_bintang", "ui.tab_keahlian"], ["quest", "i_misi", "ui.tab_misi"], ["map", "i_peta", "ui.tab_peta"], ["system", "i_gir", "ui.tab_sistem"]]

var station := RecipeData.Station.FIELD
var _tab := ""
var _body: MarginContainer
var _buttons: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.1, 0.72)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var m := UiKit.safe_margins(self)
	var v := UiKit.vbox(4)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.offset_left = m.x + 4
	v.offset_right = -m.z - 4
	v.offset_top = m.y
	v.offset_bottom = -m.w
	add_child(v)
	var bar := UiKit.hbox(4)
	v.add_child(bar)
	for t: Array in TABS:
		var b := UiKit.button(tr(t[2]), show_tab.bind(t[0]), false, DB.ui_icon(t[1]))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.clip_text = true
		bar.add_child(b)
		_buttons[t[0]] = [b, t[2]]
	var x := UiKit.button("", close, false, DB.ui_icon(&"i_silang"))
	x.custom_minimum_size = Vector2(38, 28)
	bar.add_child(x)
	var p := UiKit.box("panel")
	p.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(p)
	_body = MarginContainer.new()
	p.add_child(_body)
	Events.settings_changed.connect(func() -> void:
		for id: String in _buttons:
			(_buttons[id][0] as Button).text = tr(_buttons[id][1])
			(_buttons[id][0] as Button).add_theme_font_size_override("font_size", UiKit.fs(13)))


func open(tab: String, arg: Variant = null) -> void:
	station = arg if arg is int else RecipeData.Station.FIELD
	visible = true
	show_tab(tab)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.12)


func show_tab(tab: String) -> void:
	_tab = tab
	for id: String in _buttons:
		(_buttons[id][0] as Button).set_pressed_no_signal(id == tab)
	UiKit.clear(_body)
	match tab:
		"bag": _body.add_child(TabBag.new())
		"craft": _body.add_child(TabCraft.new(station))
		"skill": _body.add_child(TabSkill.new())
		"quest": _body.add_child(TabQuest.new())
		"map": _body.add_child(TabMap.new())
		"system": _body.add_child(TabSystem.new(self))


func close() -> void:
	if not visible:
		return
	visible = false
	UiKit.clear(_body)
	Sound.play("ui_batal")
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("bag") or event.is_action_pressed("map") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
