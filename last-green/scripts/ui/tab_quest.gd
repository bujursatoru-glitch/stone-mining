class_name TabQuest
extends HBoxContainer
## Buku misi: misi berjalan, misi selesai, dan catatan yang sudah ditemukan.

var _detail: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var list := UiKit.vbox(3)
	add_child(UiKit.scroll(list))
	var card := UiKit.box("kartu")
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.3
	add_child(card)
	_detail = UiKit.vbox(5)
	card.add_child(UiKit.scroll(_detail))
	list.add_child(UiKit.label(tr("ui.misi_aktif"), 12, UiKit.AMBER))
	var first := &""
	for id: StringName in Game.quests.active:
		if first == &"" or id == Game.quests.tracked:
			first = id
		list.add_child(_entry(tr("misi.%s" % id), _show_quest.bind(id), &"i_misi" if Game.quests.is_main(id) else &"i_buku"))
	if Game.quests.active.is_empty():
		list.add_child(UiKit.label(tr("ui.kosong"), 11, UiKit.DIM))
	if not Game.quests.done.is_empty():
		list.add_child(UiKit.label(tr("ui.misi_beres"), 12, UiKit.GREEN))
		for id in Game.quests.done:
			list.add_child(_entry(tr("misi.%s" % id), _show_quest.bind(id), &"i_misi"))
	var notes: Array = Game.flags.get("catatan", [])
	if not notes.is_empty():
		list.add_child(UiKit.label(tr("ui.catatan"), 12, UiKit.CREAM))
		for n: String in notes:
			list.add_child(_entry(tr("catatan.%s.judul" % n), _show_note.bind(n), &"i_buku"))
	if first != &"":
		_show_quest(first)


func _entry(text: String, action: Callable, icon: StringName) -> Button:
	var b := UiKit.button(text, action, false, DB.ui_icon(icon))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	return b


func _show_quest(id: StringName) -> void:
	UiKit.clear(_detail)
	var done := Game.quests.done.has(id)
	_detail.add_child(UiKit.label(tr("misi.%s" % id), 15, UiKit.AMBER, true))
	_detail.add_child(UiKit.label(tr("misi.%s.ringkas" % id), 11, UiKit.CREAM, true))
	var steps: Array = Game.quests.quest(id).steps
	var at := steps.size() if done else int(Game.quests.active.get(id, 0))
	for i in mini(at + 1, steps.size()):
		var ok := i < at
		_detail.add_child(UiKit.label(("• " if not ok else "✓ ") + tr("misi.%s.%s" % [id, steps[i].id]), 12, UiKit.DIM if ok else UiKit.CREAM, true))
	if not done:
		for row: Array in Game.quests.progress(id):
			var key := "item.%s" % row[0] if DB.item(StringName(str(row[0]))) else str(row[0])
			_detail.add_child(UiKit.label("    %s %d/%d" % [tr(key), row[1], row[2]], 11, UiKit.GREEN if row[1] >= row[2] else UiKit.DIM))
		var b := UiKit.button(tr("ui.dilacak") if Game.quests.tracked == id else tr("ui.lacak"), func() -> void:
			Game.quests.tracked = id
			Events.inventory_changed.emit()
			_show_quest(id), true)
		b.disabled = Game.quests.tracked == id
		_detail.add_child(b)


func _show_note(n: String) -> void:
	UiKit.clear(_detail)
	_detail.add_child(UiKit.label(tr("catatan.%s.judul" % n), 14, UiKit.AMBER, true))
	_detail.add_child(UiKit.label(UiKit.fill_name(tr("catatan.%s.isi" % n)), 12, UiKit.CREAM, true))
