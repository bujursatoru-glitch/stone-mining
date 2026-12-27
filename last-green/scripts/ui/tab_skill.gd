class_name TabSkill
extends VBoxContainer
## Pohon keahlian: lima cabang, tiga tingkat. Poin didapat dari naik tingkat.

var _sel := ""
var _grid: HBoxContainer
var _detail: HBoxContainer
var _head: HBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_head = UiKit.hbox(10)
	add_child(_head)
	_grid = UiKit.hbox(6)
	_grid.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(_grid)
	var card := UiKit.box("kartu")
	card.custom_minimum_size = Vector2(0, 62)
	add_child(card)
	_detail = UiKit.hbox(10)
	card.add_child(_detail)
	_sel = SkillTree.BRANCHES["penyintas"][0]
	for b: String in SkillTree.BRANCHES:
		for id: String in SkillTree.BRANCHES[b]:
			if SkillTree.can_learn(id):
				_sel = id
				break
	_fill()


func _fill() -> void:
	UiKit.clear(_head)
	_head.add_child(UiKit.label(tr("ui.tingkat") % Game.level, 13, UiKit.AMBER))
	var bar := Hud.StatusBar.new("jingga", 120.0)
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.put(Game.xp, SkillTree.cost(Game.level))
	_head.add_child(bar)
	_head.add_child(UiKit.label("%d/%d" % [Game.xp, SkillTree.cost(Game.level)], 11, UiKit.DIM))
	var gap := Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	_head.add_child(gap)
	_head.add_child(UiKit.icon(DB.ui_icon(&"i_bintang"), 16))
	_head.add_child(UiKit.label(tr("ui.poin") % Game.points, 13, UiKit.GREEN if Game.points > 0 else UiKit.DIM))
	UiKit.clear(_grid)
	for b: String in SkillTree.BRANCHES:
		var v := UiKit.vbox(3)
		v.size_flags_horizontal = SIZE_EXPAND_FILL
		_grid.add_child(v)
		var h := UiKit.hbox(4)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(UiKit.icon(DB.ui_icon(SkillTree.ICONS[b]), 16))
		h.add_child(UiKit.label(tr("cabang." + b), 12, UiKit.AMBER))
		v.add_child(h)
		for id: String in SkillTree.BRANCHES[b]:
			var have := Game.skill(id)
			var can := SkillTree.can_learn(id)
			var btn := UiKit.button(tr("keahlian." + id), _pick.bind(id), false, DB.ui_icon(&"i_bintang") if have else null)
			btn.add_theme_font_size_override("font_size", UiKit.fs(11))
			btn.toggle_mode = true
			btn.set_pressed_no_signal(id == _sel)
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.size_flags_vertical = SIZE_EXPAND_FILL
			btn.size_flags_horizontal = SIZE_EXPAND_FILL
			btn.add_theme_color_override("font_color", UiKit.GREEN if have else (UiKit.CREAM if can else UiKit.DIM))
			v.add_child(btn)
	_show()


func _pick(id: String) -> void:
	_sel = id
	_fill()


func _show() -> void:
	UiKit.clear(_detail)
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_child(UiKit.label(tr("keahlian." + _sel), 13, UiKit.CREAM))
	v.add_child(UiKit.label(tr("keahlian.%s.info" % _sel), 11, UiKit.DIM, true))
	_detail.add_child(v)
	var have := Game.skill(_sel)
	var b := UiKit.button(tr("ui.dikuasai") if have else tr("ui.pelajari"), func() -> void:
		if SkillTree.learn(_sel):
			Sound.play("misi_selesai", -4.0)
		_fill(), true)
	b.disabled = not SkillTree.can_learn(_sel)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.custom_minimum_size.x = 104
	_detail.add_child(b)
