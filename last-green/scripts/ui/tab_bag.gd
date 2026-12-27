class_name TabBag
extends HBoxContainer
## Tas: kisi barang per kategori, rincian, perbandingan senjata, pakai, pasang ke slot cepat, buang.

const CATS := [["ui.kat_semua", []], ["ui.kat_makan", [1, 2]], ["ui.kat_bahan", [0]], ["ui.kat_alat", [3, 4, 5, 6]], ["ui.kat_cerita", [7]]]

var _cat := 0
var _sel: StringName
var _grid: GridContainer
var _detail: VBoxContainer
var _head: Label
var _cat_row: HBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var left := UiKit.vbox(5)
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.55
	add_child(left)
	_cat_row = UiKit.hbox(3)
	left.add_child(_cat_row)
	for i in CATS.size():
		var b := UiKit.button(tr(CATS[i][0]), func() -> void:
			_cat = i
			_fill())
		b.toggle_mode = true
		b.custom_minimum_size.y = 24
		b.add_theme_font_size_override("font_size", UiKit.fs(11))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		_cat_row.add_child(b)
	_head = UiKit.label("", 11, UiKit.DIM)
	left.add_child(_head)
	_grid = GridContainer.new()
	_grid.columns = 8
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	left.add_child(UiKit.scroll(_grid))
	var card := UiKit.box("kartu")
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(196, 0)
	add_child(card)
	_detail = UiKit.vbox(4)
	card.add_child(UiKit.scroll(_detail))
	_fill()


func _fill() -> void:
	for i in _cat_row.get_child_count():
		(_cat_row.get_child(i) as Button).set_pressed_no_signal(i == _cat)
	UiKit.clear(_grid)
	_head.text = tr("ui.isi_tas") % [Game.bag.used(), Game.bag.capacity]
	var shown := 0
	var found := false
	for s in Game.bag.slots:
		var allow: Array = CATS[_cat][1]
		if not allow.is_empty() and not int(DB.item(s.id).category) in allow:
			continue
		var slot := ItemSlot.new(s.id, s.n)
		slot.set_pressed_no_signal(s.id == _sel)
		found = found or s.id == _sel
		slot.pressed.connect(_select.bind(s.id))
		_grid.add_child(slot)
		shown += 1
	if _cat == 0:
		for i in range(shown, Game.bag.capacity):
			_grid.add_child(ItemSlot.new())
	if not found:
		_sel = Game.bag.slots[0].id if _cat == 0 and not Game.bag.slots.is_empty() else &""
	_show()


func _select(id: StringName) -> void:
	_sel = id
	Sound.play("ui_geser")
	_fill()


func _show() -> void:
	UiKit.clear(_detail)
	var d := DB.item(_sel)
	if d == null:
		_detail.add_child(UiKit.label(tr("ui.pilih_barang"), 12, UiKit.DIM, true))
		_equipment()
		return
	var h := UiKit.hbox(8)
	h.add_child(UiKit.icon(d.icon, 48))
	var v := UiKit.vbox(0)
	v.add_child(UiKit.label(d.display_name(), 14, UiKit.CREAM, true))
	v.add_child(UiKit.label(tr("ui.punya") % Game.bag.count(_sel), 11, UiKit.DIM))
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(v)
	_detail.add_child(h)
	_detail.add_child(UiKit.label(d.description(), 11, UiKit.CREAM, true))
	for row: Array in [["ui.efek_hp", d.health, UiKit.RED], ["ui.efek_lapar", d.hunger, UiKit.AMBER], ["ui.efek_haus", d.thirst, Color("a8ecf5")], ["ui.efek_stamina", d.stamina, UiKit.GREEN]]:
		if row[1] != 0.0:
			_detail.add_child(UiKit.label("%s %+d" % [tr(row[0]), int(row[1])], 11, row[2]))
	if d.cleanse > 0.0:
		_detail.add_child(UiKit.label("%s -%d" % [tr("ui.paparan"), int(d.cleanse)], 11, UiKit.GREEN))
	if d.effect != &"":
		_detail.add_child(UiKit.label("%s (%ds)" % [tr("ui.efek_" + d.effect), int(d.effect_time)], 11, UiKit.DIM))
	if d.category == ItemData.Category.WEAPON:
		var cur := DB.item(Game.weapon)
		var diff := int(d.damage - (cur.damage if cur else 0.0))
		_detail.add_child(UiKit.label("%s %d%s" % [tr("ui.serangan"), int(d.damage), "" if d.id == Game.weapon else "  (%+d)" % diff], 11, UiKit.GREEN if diff >= 0 else UiKit.RED))
		_detail.add_child(UiKit.label("%s %d%%" % [tr("ui.setrum"), int(d.stun * 100)], 11, UiKit.DIM))
		var w := int(Game.wear.get(String(d.id), 0.0))
		_detail.add_child(UiKit.label("%s %d%%" % [tr("ui.keausan"), w], 11, UiKit.DIM if w < 50 else (UiKit.AMBER if w < 100 else UiKit.RED)))
	if d.is_usable():
		var b := UiKit.button(tr("ui.pakai"), _use, true)
		b.disabled = not Game.can_use(_sel)
		_detail.add_child(b)
	elif d.category == ItemData.Category.WEAPON:
		var b := UiKit.button(tr("ui.terpasang") if Game.weapon == _sel else tr("ui.pasang"), func() -> void:
			Game.weapon = _sel
			Events.inventory_changed.emit()
			_fill(), true)
		b.disabled = Game.weapon == _sel
		_detail.add_child(b)
	elif d.category == ItemData.Category.GADGET:
		var b := UiKit.button(tr("ui.terpasang") if Game.gadget == _sel else tr("ui.pasang"), func() -> void:
			Game.gadget = _sel
			Events.inventory_changed.emit()
			_fill(), true)
		b.disabled = Game.gadget == _sel
		_detail.add_child(b)
	if d.is_usable():
		_detail.add_child(UiKit.label(tr("ui.slot_cepat"), 10, UiKit.DIM))
		var q := UiKit.hbox(4)
		for i in 3:
			var on := Game.quick[i] == _sel
			var b := UiKit.button(str(i + 1), func() -> void:
				for k in 3:
					if Game.quick[k] == _sel:
						Game.quick[k] = &""
				if not on:
					Game.quick[i] = _sel
				Events.inventory_changed.emit()
				_fill())
			b.toggle_mode = true
			b.set_pressed_no_signal(on)
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			q.add_child(b)
		_detail.add_child(q)
	if d.category != ItemData.Category.STORY and d.category != ItemData.Category.WEAPON:
		_detail.add_child(UiKit.button(tr("ui.buang"), func() -> void:
			var p := Router.world.player.global_position
			Game.bag.remove(_sel, 1)
			Router.world.drop_item(_sel, 1, p + Router.world.player.dir_vector() * 46.0)
			_fill()))


func _equipment() -> void:
	for row: Array in [["ui.senjata", Game.weapon], ["ui.pelindung", Game.armor], ["ui.gagang", Game.grip], ["ui.alat", Game.gadget]]:
		var d := DB.item(row[1])
		_detail.add_child(UiKit.label("%s: %s" % [tr(row[0]), d.display_name() if d else "-"], 11, UiKit.CREAM if d else UiKit.DIM, true))


func _use() -> void:
	var d := DB.item(_sel)
	if Game.use_item(_sel):
		Sound.play("minum" if d.thirst > d.hunger else ("pulih" if d.health > 0.0 else "makan"))
	_fill()
