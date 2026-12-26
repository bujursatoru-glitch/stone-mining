class_name GameOver
extends Control
## Layar kalah: lanjut dari simpanan terakhir tanpa hukuman tambahan.


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.09, 0.03, 0.06, 0.0)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.86, 0.8)
	var v := UiKit.vbox(8)
	v.set_anchors_and_offsets_preset(PRESET_CENTER)
	v.grow_horizontal = GROW_DIRECTION_BOTH
	v.grow_vertical = GROW_DIRECTION_BOTH
	add_child(v)
	var t := UiKit.label(tr("ui.kalah"), 26, UiKit.RED)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var tip := UiKit.label(tr("ui.saran_%d" % (Game.stats.jatuh % 4 + 1)), 12, UiKit.CREAM, true)
	tip.custom_minimum_size = Vector2(320, 0)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tip)
	var b := UiKit.button(tr("ui.coba_lagi"), func() -> void:
		if SaveGame.latest() >= 0:
			Router.load_slot(SaveGame.latest(), true)
		else:
			Router.to_title(), true, DB.ui_icon(&"i_main"))
	v.add_child(b)
	v.add_child(UiKit.button(tr("ui.ke_judul"), Router.to_title, false, DB.ui_icon(&"i_rumah")))
	b.grab_focus.call_deferred()
