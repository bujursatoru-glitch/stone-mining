class_name ChapterEnd
extends Control
## Penutup bab: ringkasan perjalanan, lalu bebas menjelajah atau kembali ke judul.

const CARDS := {
	"bab1": ["cg_metro", "ui.bab1_tamat", "ui.bab1_sub", "ui.bersambung"],
	"bab2": ["cg_ibu", "ui.bab2_tamat", "ui.bab2_sub", "ui.bersambung_3"],
	"bab3": ["cg_taman", "ui.bab3_tamat", "ui.bab3_sub", "ui.bersambung_4"],
	"bab4": ["cg_malam", "ui.bab4_tamat", "ui.bab4_sub", "ui.bersambung_5"],
}

var _id := "bab1"


func _init(id := "bab1") -> void:
	_id = id


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/latar/%s.png" % CARDS[_id][0])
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
	for row: Array in [[CARDS[_id][1], 26, UiKit.CREAM], [CARDS[_id][2], 13, UiKit.GREEN]]:
		var l := UiKit.outlined(UiKit.label(tr(row[0]), row[1], row[2]))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	v.add_child(table())
	var t := UiKit.outlined(UiKit.label(tr(CARDS[_id][3]), 12, UiKit.CREAM, true))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size = Vector2(380, 0)
	v.add_child(t)
	var b := UiKit.button(tr("ui.terus_jelajah"), queue_free, true)
	v.add_child(b)
	v.add_child(UiKit.button(tr("ui.ke_judul"), func() -> void:
		SaveGame.save(SaveGame.AUTO)
		Router.to_title()))
	b.grab_focus.call_deferred()


## Tabel ringkasan perjalanan; dipakai juga oleh layar tamat.
static func table() -> PanelContainer:
	var p := UiKit.box("panel")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 40)
	p.add_child(g)
	var sides := Game.quests.done.filter(func(q: StringName) -> bool: return not Game.quests.is_main(q)).size()
	for row: Array in [["ui.waktu", UiKit.time_text(Game.play_time)], ["ui.robot_hancur", str(Game.stats.robot)], ["ui.wadah_digeledah", str(Game.stats.wadah)], ["ui.barang_dirakit", str(Game.stats.rakit)], ["ui.misi_sampingan", "%d/%d" % [sides, DB.quests.values().filter(func(q: Dictionary) -> bool: return q.get("type", "") != "main").size()]], ["ui.catatan", str((Game.flags.get("catatan", []) as Array).size())]]:
		g.add_child(UiKit.label(TranslationServer.translate(row[0]), 12, UiKit.DIM))
		var r := UiKit.label(row[1], 12)
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.size_flags_horizontal = SIZE_EXPAND_FILL
		g.add_child(r)
	return p
