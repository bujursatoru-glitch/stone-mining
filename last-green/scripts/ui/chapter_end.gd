class_name ChapterEnd
extends Control
## Penutup Bab 1: ringkasan perjalanan, lalu bebas menjelajah atau kembali ke judul.


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/latar/cg_metro.png")
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.09, 0.55)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var v := UiKit.vbox(7)
	v.set_anchors_and_offsets_preset(PRESET_CENTER)
	v.grow_horizontal = GROW_DIRECTION_BOTH
	v.grow_vertical = GROW_DIRECTION_BOTH
	add_child(v)
	for row: Array in [["ui.bab1_tamat", 26, UiKit.CREAM], ["ui.bab1_sub", 13, UiKit.GREEN]]:
		var l := UiKit.outlined(UiKit.label(tr(row[0]), row[1], row[2]))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var p := UiKit.box("panel")
	v.add_child(p)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	p.add_child(g)
	var sides := Game.quests.done.filter(func(q: StringName) -> bool: return not Game.quests.is_main(q)).size()
	for row: Array in [["ui.waktu", UiKit.time_text(Game.play_time)], ["ui.robot_hancur", str(Game.stats.robot)], ["ui.wadah_digeledah", str(Game.stats.wadah)], ["ui.barang_dirakit", str(Game.stats.rakit)], ["ui.misi_sampingan", "%d/3" % sides], ["ui.catatan", "%d/%d" % [(Game.flags.get("catatan", []) as Array).size(), 8]]]:
		g.add_child(UiKit.label(tr(row[0]), 12, UiKit.DIM))
		var r := UiKit.label(row[1], 12)
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.size_flags_horizontal = SIZE_EXPAND_FILL
		g.add_child(r)
	var t := UiKit.outlined(UiKit.label(tr("ui.bersambung"), 12, UiKit.CREAM, true))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size = Vector2(380, 0)
	v.add_child(t)
	var b := UiKit.button(tr("ui.terus_jelajah"), queue_free, true)
	v.add_child(b)
	v.add_child(UiKit.button(tr("ui.ke_judul"), func() -> void:
		SaveGame.save(SaveGame.AUTO)
		Router.to_title()))
	b.grab_focus.call_deferred()
