class_name NoteView
extends Control
## Lembar catatan yang dibaca di dunia.

var _id := ""


func _init(id := "") -> void:
	_id = id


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
	p.custom_minimum_size = Vector2(380, 200)
	add_child(p)
	var v := UiKit.vbox(8)
	p.add_child(v)
	v.add_child(UiKit.label(tr("catatan.%s.judul" % _id), 16, UiKit.AMBER, true))
	var t := UiKit.label(UiKit.fill_name(tr("catatan.%s.isi" % _id)), 13, UiKit.CREAM, true)
	t.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(t)
	var b := UiKit.button(tr("ui.tutup"), queue_free, true)
	b.size_flags_horizontal = SIZE_SHRINK_END
	b.custom_minimum_size.x = 100
	v.add_child(b)
	b.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		queue_free()
