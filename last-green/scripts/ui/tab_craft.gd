class_name TabCraft
extends HBoxContainer
## Rakitan: daftar resep, bahan yang dibutuhkan dan dimiliki, serta hasilnya sebelum dirakit.

var station: int
var _sel: StringName
var _list: VBoxContainer
var _detail: VBoxContainer


func _init(station_ := 0) -> void:
	station = station_


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var left := UiKit.vbox(4)
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(left)
	left.add_child(UiKit.label(tr(["ui.rakit_lapangan", "ui.meja_kerja", "ui.dapur", "ui.meja_riset"][station]), 13, UiKit.AMBER))
	_list = UiKit.vbox(3)
	left.add_child(UiKit.scroll(_list))
	var card := UiKit.box("kartu")
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(card)
	_detail = UiKit.vbox(5)
	card.add_child(_detail)
	_fill()


func _usable(r: RecipeData) -> bool:
	return r.station == RecipeData.Station.FIELD or r.station == station


func _fill() -> void:
	UiKit.clear(_list)
	var rows: Array = DB.recipes.values().filter(func(r: RecipeData) -> bool: return r.unlock_flag == &"" or Game.flag(String(r.unlock_flag)))
	rows.sort_custom(func(a: RecipeData, b: RecipeData) -> bool:
		if _usable(a) != _usable(b):
			return _usable(a)
		return a.station > b.station if a.station != b.station else String(a.id) < String(b.id))
	if _sel == &"" and not rows.is_empty():
		_sel = rows[0].id
	if station == RecipeData.Station.WORKBENCH:
		_repairs()
	for r: RecipeData in rows:
		var ok := Crafting.reason(r, station).is_empty()
		var b := UiKit.button(DB.item(r.result).display_name() + (" x%d" % r.amount if r.amount > 1 else ""), func() -> void:
			_sel = r.id
			_fill(), false, DB.item(r.result).icon)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.set_pressed_no_signal(r.id == _sel)
		b.add_theme_color_override("font_color", UiKit.CREAM if ok else UiKit.DIM)
		_list.add_child(b)
	_show()


## Senjata aus bisa diperbaiki di meja kerja.
func _repairs() -> void:
	for id: StringName in Game.WEAPONS:
		var w := float(Game.wear.get(String(id), 0.0))
		if w < 5.0 or Game.bag.count(id) == 0:
			continue
		var need := PackedStringArray()
		for k: StringName in Game.repair_cost():
			need.append("%d %s" % [Game.repair_cost()[k], DB.item(k).display_name()])
		var b := UiKit.button("%s  %d%%  (%s)" % [tr("ui.perbaiki") % DB.item(id).display_name(), int(w), ", ".join(need)], func() -> void:
			if Game.repair(id):
				Sound.play("rakit")
			_fill(), true, DB.item(id).icon)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not Game.bag.has_all(Game.repair_cost())
		b.add_theme_font_size_override("font_size", UiKit.fs(11))
		_list.add_child(b)


func _show() -> void:
	UiKit.clear(_detail)
	var r: RecipeData = DB.recipes.get(_sel)
	if r == null:
		return
	var d := DB.item(r.result)
	var h := UiKit.hbox(8)
	h.add_child(UiKit.icon(d.icon, 48))
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_child(UiKit.label(d.display_name() + (" x%d" % r.amount if r.amount > 1 else ""), 14, UiKit.CREAM, true))
	v.add_child(UiKit.label(tr("ui.punya") % Game.bag.count(r.result), 11, UiKit.DIM))
	h.add_child(v)
	_detail.add_child(h)
	_detail.add_child(UiKit.label(d.description(), 11, UiKit.CREAM, true))
	_detail.add_child(UiKit.label(tr("ui.bahan"), 11, UiKit.AMBER))
	for id: StringName in r.ingredients:
		var row := UiKit.hbox(6)
		var have := Game.bag.count(id)
		var need: int = r.ingredients[id]
		row.add_child(UiKit.icon(DB.item(id).icon, 24))
		var l := UiKit.label(DB.item(id).display_name(), 12)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UiKit.label("%d/%d" % [have, need], 12, UiKit.GREEN if have >= need else UiKit.RED))
		_detail.add_child(row)
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	_detail.add_child(gap)
	var why := Crafting.reason(r, station)
	if not why.is_empty():
		_detail.add_child(UiKit.label(tr(why[0]) % why[1] if why[1] != "" else tr(why[0]), 11, UiKit.RED, true))
	var b := UiKit.button(tr("ui.masak") if r.station == RecipeData.Station.KITCHEN else tr("ui.rakit"), _craft.bind(r), true, DB.ui_icon(&"i_rakit"))
	b.disabled = not why.is_empty()
	_detail.add_child(b)


func _craft(r: RecipeData) -> void:
	if Crafting.craft(r, station):
		Sound.play("rakit")
	_fill()
