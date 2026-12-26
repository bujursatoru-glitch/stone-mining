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
	left.add_child(UiKit.label(tr(["ui.rakit_lapangan", "ui.meja_kerja", "ui.dapur"][station]), 13, UiKit.AMBER))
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
	for r: RecipeData in rows:
		var ok := _usable(r) and Game.bag.has_all(r.ingredients)
		var b := UiKit.button(DB.item(r.result).display_name() + (" x%d" % r.amount if r.amount > 1 else ""), func() -> void:
			_sel = r.id
			_fill(), false, DB.item(r.result).icon)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.set_pressed_no_signal(r.id == _sel)
		b.add_theme_color_override("font_color", UiKit.CREAM if ok else UiKit.DIM)
		_list.add_child(b)
	_show()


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
	if not _usable(r):
		_detail.add_child(UiKit.label(tr(["", "ui.butuh_meja", "ui.butuh_dapur"][r.station]), 11, UiKit.RED, true))
	var b := UiKit.button(tr("ui.masak") if r.station == RecipeData.Station.KITCHEN else tr("ui.rakit"), _craft.bind(r), true, DB.ui_icon(&"i_rakit"))
	b.disabled = not (_usable(r) and Game.bag.has_all(r.ingredients))
	_detail.add_child(b)


func _craft(r: RecipeData) -> void:
	if Crafting.craft(r, station):
		Sound.play("rakit")
	_fill()
