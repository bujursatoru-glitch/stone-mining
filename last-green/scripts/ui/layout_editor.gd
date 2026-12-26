class_name LayoutEditor
extends Control
## Memindahkan tombol sentuh: seret ke tempat yang nyaman, dibatasi agar tidak keluar layar.

var _drag := ""
var _touch: TouchControls


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.1, 0.15, 0.94)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	_touch = TouchControls.new()
	_touch.set_process_input(false)
	add_child(_touch)
	var v := UiKit.vbox(6)
	v.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	v.grow_horizontal = GROW_DIRECTION_BOTH
	v.offset_top = 60
	var l := UiKit.label(tr("ui.seret_tombol"), 13)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var h := UiKit.hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(UiKit.button(tr("ui.semula"), func() -> void:
		Settings.put("layout", {})
		queue_redraw()))
	h.add_child(UiKit.button(tr("ui.selesai"), func() -> void:
		Settings.save()
		queue_free(), true))
	v.add_child(h)
	add_child(v)


func _process(_d: float) -> void:
	queue_redraw()
	_touch.queue_redraw()


func _draw() -> void:
	for id: String in TouchControls.LAYOUT:
		draw_arc(_touch.center(id), _touch.radius(id) + 4.0, 0, TAU, 32, UiKit.AMBER if id == _drag else Color(1, 1, 1, 0.25), 1.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = ""
		if event.pressed:
			for id: String in TouchControls.LAYOUT:
				if _touch.center(id).distance_to(event.position) < _touch.radius(id) + 8.0:
					_drag = id
	elif event is InputEventMouseMotion and _drag != "":
		var r := _touch.radius(_drag)
		var p: Vector2 = event.position.clamp(Vector2(r, r), size - Vector2(r, r))
		var row: Array = TouchControls.LAYOUT[_drag]
		var corner: Vector2 = row[0]
		var off := p - size * corner
		if _drag != "stick" and corner.y > 0.5:
			off /= _touch.button_scale()
		var all: Dictionary = (Settings.value("layout") as Dictionary).duplicate()
		all[_drag] = [off.x, off.y]
		Settings.put("layout", all, false)
