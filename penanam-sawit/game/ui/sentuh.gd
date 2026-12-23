class_name Sentuh
extends Control
## Joystick kiri dan tombol kanan untuk layar sentuh. Ukurannya mengikuti pengaturan.

var ui: Antarmuka
var _finger := -1
var _base := Vector2.ZERO
var _knob := Vector2.ZERO
var _act := {}                     ## nama tombol -> Rect2
var _down := {}                    ## jari -> nama tombol
var _picker := HFlowContainer.new()
var _swallow := false


func _init(u: Antarmuka) -> void:
	ui = u
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	_picker.visible = false
	_picker.add_theme_constant_override("h_separation", 4)
	_picker.add_theme_constant_override("v_separation", 4)
	add_child(_picker)
	for t in Sim.TOOL_ORDER:
		var b := Kit.button(Db.t(Hud.TOOL_NAME[t]), _pick.bind(t), "Tab", Hud.TOOL_ICON[t])
		b.custom_minimum_size = Vector2(92, 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_picker.add_child(b)
	resized.connect(refresh)
	Settings.berubah.connect(refresh)
	refresh()


func _k() -> float:
	return Settings.values.skala_tombol


func refresh() -> void:
	visible = Settings.use_touch() and not ui.busy()
	if not visible:
		_finger = -1
		_down.clear()
		_picker.visible = false
		Kendali.stick = Vector2.ZERO
	var k := _k()
	var r := 34.0 * k
	var c := Vector2(size.x - 48 * k, size.y - 52 * k)
	_act = {"aksi": Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)}
	var small := 23.0 * k
	for d in [["alat", Vector2(-70, 14)], ["kendaraan", Vector2(-58, -44)], ["tas", Vector2(2, -68)]]:
		_act[d[0]] = Rect2(c + d[1] * k - Vector2(small, small), Vector2(small, small) * 2.0)
	_base = Vector2(70 * k, size.y - 70 * k)
	_picker.size = Vector2(200, 160)
	_picker.position = Vector2(size.x - 210, size.y - 168 - 110 * k)
	queue_redraw()


func _pick(t: String) -> void:
	_picker.visible = false
	ui.set_tool(t)


func _input(e: InputEvent) -> void:
	if not visible or ui.world == null:
		return
	var used := false
	if e is InputEventScreenTouch:
		used = _touch(e.index, _local(e.position), e.pressed)
	elif e is InputEventScreenDrag:
		used = _drag(e.index, _local(e.position))
	elif e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		# Godot mengirim klik tiruan sebelum sentuhan aslinya: telan kalau jatuh di kontrol ini
		if e is InputEventMouseButton:
			if e.pressed:
				_swallow = _owns(_local(e.position))
			used = _swallow
			if not e.pressed:
				_swallow = false
		else:
			used = _swallow
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		used = _touch(99, _local(e.position), e.pressed)
	elif e is InputEventMouseMotion:
		used = _drag(99, _local(e.position))
	if used:
		get_viewport().set_input_as_handled()
		queue_redraw()


func _joy_zone(p: Vector2) -> bool:
	return p.x < size.x * 0.4 and p.y > size.y * 0.45


func _button_at(p: Vector2) -> String:
	if _picker.visible and _picker.get_rect().has_point(p):
		return ""
	for n in _act:
		if _act[n].grow(5).has_point(p):
			return n
	return ""


func _owns(p: Vector2) -> bool:
	return _button_at(p) != "" or (_joy_zone(p) and not (_picker.visible and _picker.get_rect().has_point(p)))


func _touch(i: int, p: Vector2, pressed: bool) -> bool:
	if pressed:
		var n := _button_at(p)
		if n != "":
			_down[i] = n
			_press(n)
			return true
		if _finger < 0 and _owns(p):
			_finger = i
			_base = Vector2(maxf(p.x, 48 * _k()), minf(p.y, size.y - 48 * _k()))
			_knob = Vector2.ZERO
			return true
		return false
	if i == _finger:
		_finger = -1
		_knob = Vector2.ZERO
		Kendali.stick = Vector2.ZERO
		refresh()
		return true
	if _down.has(i):
		_down.erase(i)
		return true
	return false


func _drag(i: int, p: Vector2) -> bool:
	if i != _finger:
		return false
	_knob = ((p - _base) / (42.0 * _k())).limit_length(1.0)
	Kendali.stick = _knob if _knob.length() > 0.18 else Vector2.ZERO
	return true


func _local(p: Vector2) -> Vector2:
	return (p - ui.root.position) / ui.root.scale.x


func _press(n: String) -> void:
	Settings.vibrate(12)
	match n:
		"aksi": ui.world.interact()
		"alat":
			_picker.visible = not _picker.visible
			Sfx.play("klik", 0.6)
		"kendaraan": ui.world.toggle_vehicle()
		"tas": ui.menu("tas")


func _process(_d: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if ui.world == null:
		return
	var k := _k()
	var pad := Vector2(96, 96) * k
	draw_texture_rect(Art.tex("ui/joy_alas"), Rect2(_base - pad * 0.5, pad), false, Color(1, 1, 1, 0.75 if _finger >= 0 else 0.45))
	var kn := Vector2(44, 44) * k
	draw_texture_rect(Art.tex("ui/joy_knop"), Rect2(_base + _knob * 34.0 * k - kn * 0.5, kn), false, Color(1, 1, 1, 0.95 if _finger >= 0 else 0.7))
	var t: Dictionary = ui.world.target
	for n in _act:
		var r: Rect2 = _act[n]
		var held := _down.values().has(n)
		var main: bool = n == "aksi"
		draw_texture_rect(Art.tex("ui/btn_emas" if main and not t.is_empty() else "ui/btn_bulat"), r.grow(-2 if held else 0), false, Color(1, 1, 1, 0.92))
		var ic := ""
		match n:
			"aksi": ic = t.get("ikon", "bicara") if not t.is_empty() else "periksa"
			"alat": ic = Hud.TOOL_ICON[ui.world.tool]
			"kendaraan": ic = "kendaraan"
			"tas": ic = "tas"
		var sz := Vector2(24, 24) * (1.7 if main else 1.15) * k
		draw_texture_rect(Art.icon(ic), Rect2(r.get_center() - sz * 0.5, sz), false, Color(1, 1, 1, 1.0 if not main or not t.is_empty() else 0.5))
