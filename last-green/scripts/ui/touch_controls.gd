class_name TouchControls
extends Control
## Joystick dan tombol sentuh. Menangani beberapa jari sekaligus; juga menerima klik tetikus di komputer.

signal tapped(id: String)

static var vector := Vector2.ZERO
static var abyss := false  ## tombol ABYSS sedang ditekan
static var guard := false  ## tombol perisai sedang ditekan

const STICK_R := 46.0
## id -> [jangkar sudut (0 kiri / 1 kanan, 0 atas / 1 bawah), jarak dari sudut, jari-jari]
const LAYOUT := {
	"stick": [Vector2(0, 1), Vector2(84, -82), 58.0],
	"attack": [Vector2(1, 1), Vector2(-62, -62), 31.0],
	"heavy": [Vector2(1, 1), Vector2(-124, -40), 25.0],
	"dodge": [Vector2(1, 1), Vector2(-112, -98), 25.0],
	"interact": [Vector2(1, 1), Vector2(-52, -126), 25.0],
	"gadget": [Vector2(1, 1), Vector2(-164, -86), 25.0],
	"abyss": [Vector2(1, 1), Vector2(-172, -142), 25.0],
	"quick_1": [Vector2(1, 1), Vector2(-226, -24), 17.0],
	"quick_2": [Vector2(1, 1), Vector2(-262, -24), 17.0],
	"quick_3": [Vector2(1, 1), Vector2(-298, -24), 17.0],
	"pause": [Vector2(1, 0), Vector2(-22, 22), 18.0],
	"map": [Vector2(1, 0), Vector2(-62, 22), 18.0],
	"bag": [Vector2(1, 0), Vector2(-102, 22), 18.0],
}
const ART := {"attack": "b_serang", "heavy": "b_kuat", "dodge": "b_hindar", "interact": "b_aksi", "gadget": "b_alat", "abyss": "b_abyss"}
## Arti tombol yang sama dalam wujud ABYSS.
const ART_BEAST := {"attack": "b_sabet", "heavy": "b_cambuk", "dodge": "b_rift", "interact": "b_aksi", "gadget": "b_perisai", "abyss": "b_abyss"}
const QUICK_BEAST := ["b_indra", "b_ledak"]
const SMALL := {"pause": "i_jeda", "map": "i_peta", "bag": "i_tas"}
const ACTION_BUTTONS: Array[String] = ["attack", "heavy", "dodge", "interact", "gadget", "abyss"]

var enabled := true:
	set(v):
		enabled = v
		if not v:
			release_all()
		queue_redraw()
var show_combat := true
var _fingers: Dictionary = {}  ## indeks jari -> id
var _stick_center := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _safe := Vector4(6, 6, 6, 6)
var _want := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_safe = UiKit.safe_margins(self)
	resized.connect(func() -> void:
		_safe = UiKit.safe_margins(self)
		queue_redraw())
	Events.settings_changed.connect(queue_redraw)
	Events.inventory_changed.connect(queue_redraw)
	Events.abyss_changed.connect(func(_on: bool) -> void: queue_redraw())
	Events.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: queue_redraw())
	Events.abyss_challenge.connect(func(a: String, _t: float) -> void:
		_want = a
		queue_redraw())
	Events.interact_target_changed.connect(func(_t: Interactable) -> void: queue_redraw())


func _exit_tree() -> void:
	release_all()


func _process(_delta: float) -> void:
	if _want != "" or (enabled and Game.has_abyss() and Engine.get_process_frames() % 12 == 0):
		queue_redraw()  # cincin tenaga dan tanda tombol tantangan


func center(id: String) -> Vector2:
	var row: Array = LAYOUT[id]
	var custom: Dictionary = Settings.value("layout")
	var off: Vector2 = row[1]
	if custom.has(id):
		off = Vector2(custom[id][0], custom[id][1])
	var corner: Vector2 = row[0]
	var base := Vector2(lerpf(_safe.x - 6.0, size.x - _safe.z + 6.0, corner.x), lerpf(_safe.y - 6.0, size.y - _safe.w + 6.0, corner.y))
	return base + off * (button_scale() if id != "stick" and corner.y > 0.5 else 1.0)


func button_scale() -> float:
	return float(Settings.value("ui_scale"))


func radius(id: String) -> float:
	return float(LAYOUT[id][2]) * button_scale()


func visible_id(id: String) -> bool:
	if id == "quick_3" and _beast():
		return false
	if SMALL.has(id) or id.begins_with("quick"):
		return true
	if id == "abyss" and not Game.has_abyss():
		return false
	return Settings.touch_visible()


func _beast() -> bool:
	return Router.world != null and Router.world.player != null and Router.world.player.abyss != null and Router.world.player.abyss.on


func _at(p: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id: String in LAYOUT:
		if id == "stick" or not visible_id(id):
			continue
		var d := center(id).distance_to(p) - radius(id)
		if d < 9.0 and d < best_d:
			best_d = d
			best = id
	return best


func _input(event: InputEvent) -> void:
	if not enabled or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag and _fingers.get(event.index, "") == "stick":
		_stick_pos = event.position
		_update_stick()


func _press(index: int, p: Vector2) -> void:
	var id := _at(p)
	if id == "" and Settings.touch_visible() and p.x < size.x * 0.42 and p.y > size.y * 0.3:
		id = "stick"
		_stick_center = p if Settings.value("stick_floating") else center("stick")
		_stick_center = _stick_center.clamp(Vector2(STICK_R + 8, STICK_R + 8), size - Vector2(STICK_R + 8, STICK_R + 8))
		_stick_pos = p
		_fingers[index] = id
		_update_stick()
		return
	if id == "":
		return
	_fingers[index] = id
	_sync_holds()
	Settings.vibrate(12, 0.25)
	tapped.emit(id)
	get_viewport().set_input_as_handled()
	queue_redraw()


func _release(index: int) -> void:
	if _fingers.get(index, "") == "stick":
		vector = Vector2.ZERO
	_fingers.erase(index)
	_sync_holds()
	queue_redraw()


func _sync_holds() -> void:
	abyss = is_held("abyss")
	guard = is_held("gadget")


func release_all() -> void:
	_fingers.clear()
	abyss = false
	guard = false
	vector = Vector2.ZERO


func _update_stick() -> void:
	var v := (_stick_pos - _stick_center) / STICK_R * float(Settings.value("stick_sensitivity"))
	vector = Vector2.ZERO if v.length() < 0.18 else v.limit_length(1.0)
	queue_redraw()


func is_held(id: String) -> bool:
	return id in _fingers.values()


# ---------------------------------------------------------------- gambar
func _tex(id: String, at: Vector2, k: float, tint := Color.WHITE) -> void:
	var t := DB.ui_icon(id)
	if t:
		var s := t.get_size() * k
		draw_texture_rect(t, Rect2((at - s / 2.0).round(), s), false, tint)


func _draw() -> void:
	if not enabled:
		return
	var a := float(Settings.value("button_opacity"))
	var tint := Color(1, 1, 1, a)
	var k := button_scale()
	if Settings.touch_visible():
		var held := is_held("stick")
		var c := _stick_center if held else center("stick")
		_tex("stik", c, 1.0, Color(1, 1, 1, a * (1.0 if held else 0.7)))
		_tex("stik_knob", c + (vector * STICK_R if held else Vector2.ZERO), 1.0, tint)
		var beast := _beast()
		for id in ACTION_BUTTONS:
			if not visible_id(id):
				continue
			var on := true
			if id == "interact":
				on = Router.world != null and Router.world.player != null and is_instance_valid(Router.world.player.target)
			elif beast or id == "abyss":
				on = Game.energy > 9.0 or beast
			elif id == "gadget":
				on = Game.gadget != &""
			elif id != "dodge":
				on = Game.weapon != &""
			var t := Color(1, 1, 1, a * (1.0 if on else 0.42))
			_tex((ART_BEAST if beast else ART)[id] + ("_tekan" if is_held(id) else ""), center(id), k, t)
			if id == "abyss":
				_ring(center(id), radius(id) + 3.0, Game.energy / Game.ENERGY_MAX, a)
			if id == "gadget" and on and not beast:
				var ic := DB.item(Game.gadget).icon
				draw_texture_rect(ic, Rect2(center(id) - Vector2(12, 12) * k, Vector2(24, 24) * k), false, t)
				_count(Game.bag.count(Game.gadget), center(id) + Vector2(13, 17) * k)
	for id: String in SMALL:
		_tex("b_kecil" + ("_tekan" if is_held(id) else ""), center(id), k, tint)
		_tex(SMALL[id], center(id), k, tint)
	for i in 3:
		var id := "quick_%d" % (i + 1)
		var c := center(id)
		if _beast():
			if i < 2:
				_tex(QUICK_BEAST[i] + ("_tekan" if is_held(id) else ""), c, k * 0.72, tint)
			continue
		_tex("b_kecil" + ("_tekan" if is_held(id) else ""), c, k, tint)
		var it: StringName = Game.quick[i]
		if it != &"" and DB.item(it):
			var n := Game.bag.count(it)
			draw_texture_rect(DB.item(it).icon, Rect2(c - Vector2(11, 11) * k, Vector2(22, 22) * k), false, Color(1, 1, 1, a if n > 0 else a * 0.35))
			_count(n, c + Vector2(8, 15) * k)
		elif not Settings.touch_visible():
			draw_string(get_theme_default_font(), c + Vector2(-3, 4), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(UiKit.DIM, a))


	if _want != "" and Settings.touch_visible():
		var c := center(_want)
		var pulse := 1.0 + 0.16 * sin(Time.get_ticks_msec() * 0.02)
		for w in 3:
			draw_arc(c, (radius(_want) + 6.0 + w * 3.0) * pulse, 0.0, TAU, 32, Color(1.0, 0.25 + w * 0.2, 0.25, 1.0 - w * 0.25), 2.0)


## Cincin tenaga ABYSS di sekeliling tombolnya.
func _ring(c: Vector2, r: float, v: float, a: float) -> void:
	draw_arc(c, r, 0.0, TAU, 40, Color(0.07, 0.05, 0.09, a), 4.0)
	draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * clampf(v, 0.0, 1.0), 40, Color(0.92, 0.2, 0.25, a), 2.0)


func _count(n: int, at: Vector2) -> void:
	var f := get_theme_default_font()
	draw_string_outline(f, at, str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(10), 4, UiKit.INK)
	draw_string(f, at, str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(10), UiKit.CREAM)
