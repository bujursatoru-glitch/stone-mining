class_name DialogueBox
extends Control
## Mode visual novel: potret, nama, teks mengetik, pilihan. Alurnya dibaca dari data/dialogue/*.json.
##
## Satu dialog = daftar baris. Baris bisa berisi: who, e (ekspresi), t (kunci teks), choices, label, goto, if, set, give, bg, sfx.

signal finished(id: String)

const EXPR := ["neutral", "happy", "worried", "angry", "sad", "surprised", "determined"]
const VOICE := {"player": "bicara_player", "mira": "bicara_mira", "raka": "bicara_raka", "helix": "bicara_helix", "ibu": "bicara_ibu", "ibu_holo": "bicara_ibu", "laras": "bicara_laras", "jaya": "bicara_jaya"}

var active := false
var _id := ""
var _rows: Array = []
var _i := 0
var _chars := 0.0
var _full := 0
var _blip := 0.0
var _who := ""
var _choosing := false
var _dim: ColorRect
var _bg: TextureRect
var _left: TextureRect
var _right: TextureRect
var _panel: PanelContainer
var _name_box: PanelContainer
var _name: Label
var _text: Label
var _next: TextureRect
var _choices: VBoxContainer
var _skip: Button
var _tween: Tween
var _after := ""
var _go: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.06, 0.1, 0.5)
	_dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dim.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_dim)
	_bg = TextureRect.new()
	_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_bg)
	_left = _portrait(false)
	_right = _portrait(true)
	_panel = UiKit.box("dialog")
	_panel.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_panel.offset_left = 24
	_panel.offset_right = -24
	_panel.offset_top = -92
	_panel.offset_bottom = -8
	_panel.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_panel)
	_text = UiKit.label("", 14, UiKit.CREAM, true)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text.add_theme_constant_override("line_spacing", 2)
	_panel.add_child(_text)
	_name_box = UiKit.box("nama")
	_name = UiKit.label("", 13)
	_name_box.add_child(_name)
	_name_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_name_box)
	_next = UiKit.icon(load(UiKit.PANEL % "lanjut"), 9)
	_next.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	_next.offset_left = -50
	_next.offset_top = -26
	_next.offset_right = -41
	_next.offset_bottom = -17
	add_child(_next)
	_choices = UiKit.vbox(5)
	_choices.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)  # di atas kotak teks, tidak menutupi wajah
	_choices.grow_horizontal = GROW_DIRECTION_BOTH
	_choices.grow_vertical = GROW_DIRECTION_BEGIN
	_choices.offset_top = -100
	_choices.offset_bottom = -100
	add_child(_choices)
	_skip = UiKit.button(tr("ui.lewati"), skip)
	_skip.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_skip.grow_horizontal = GROW_DIRECTION_BEGIN
	_skip.offset_right = -10
	_skip.offset_top = 8
	_skip.focus_mode = FOCUS_NONE
	add_child(_skip)


func _portrait(right: bool) -> TextureRect:
	var t := TextureRect.new()
	t.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT if right else PRESET_BOTTOM_LEFT)
	t.offset_top = -86 - 264
	t.offset_bottom = -86
	if right:
		t.offset_left = -254
		t.offset_right = -26
	else:
		t.offset_left = 26
		t.offset_right = 254
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.modulate.a = 0.0
	add_child(t)
	return t


## from: baris tempat meneruskan dialog yang terputus karena aplikasi ditutup; -1 = dari awal.
func start(id: String, from := -1) -> void:
	if active or not DB.dialogues.has(id):
		if not DB.dialogues.has(id):
			push_warning("Dialog tidak ada: " + id)
		return
	active = true
	_id = id
	_rows = DB.dialogues[id]
	_i = -1
	_after = ""
	_go = []
	_who = ""
	_choosing = false
	_bg.texture = null
	_left.texture = null
	_right.texture = null
	_left.modulate.a = 0.0
	_right.modulate.a = 0.0
	UiKit.clear(_choices)
	_skip.visible = _seen().has(id)
	_skip.text = tr("ui.lewati")
	_text.text = ""
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.16)
	Sound.duck(true)
	Events.dialogue_started.emit()
	if from > 0:
		_i = mini(from, _rows.size()) - 1
		for k in _i + 1:
			if _rows[k].has("bg"):
				_bg.texture = load("res://assets/ui/latar/%s.png" % _rows[k].bg) if _rows[k].bg != "" else null
	_advance()


func _seen() -> Dictionary:
	return Game.flags.get_or_add("bicara", {})


func _jump(label: String) -> void:
	for k in _rows.size():
		if _rows[k].get("label", "") == label:
			_i = k - 1
			return
	_i = _rows.size()


func _advance() -> void:
	while true:
		_i += 1
		if _i >= _rows.size():
			_end()
			return
		var row: Dictionary = _rows[_i]
		if row.has("if") and not Game.test(row["if"]):
			continue
		_effects(row)
		if row.has("bg"):
			_bg.texture = load("res://assets/ui/latar/%s.png" % row.bg) if row.bg != "" else null
		if row.has("t") or row.has("choices"):
			Game.talk = [_id, _i]
		if row.has("t"):
			_say(row)
			return
		if row.has("choices"):
			_ask(row.choices)
			return
		if row.has("goto"):
			_jump(row["goto"])


func _effects(row: Dictionary) -> void:
	for f: String in row.get("set", {}):
		Game.set_flag(StringName(f), row.set[f])
	for it: String in row.get("give", {}):
		Game.give(StringName(it), int(row.give[it]), false, true)
	for it: String in row.get("take", {}):
		Game.bag.remove(StringName(it), int(row.take[it]))
	for q: String in row.get("quest", []):
		Game.quests.start(StringName(q))
	if row.has("heal"):  # jeda cerita: luka pertarungan tidak dibawa ke adegan berikutnya
		Game.health = maxf(Game.health, float(row.heal))
	if row.has("sfx"):
		Sound.play(row.sfx)
	if row.has("open"):
		_after = row.open
	if row.has("go"):
		_go = row.go
	if row.has("shake"):
		Events.shake.emit(float(row.shake))


func _say(row: Dictionary) -> void:
	_who = row.get("who", "")
	_text.text = UiKit.fill_name(tr(row.t))
	_chars = 0.0
	_full = _text.text.length()
	_text.visible_characters = 0
	_next.visible = false
	_name_box.visible = _who != ""
	_name.text = Game.player_name if _who == "player" else tr("nama." + _who)
	_name_box.reset_size()
	var right := _who != "player"
	_name_box.position = Vector2(size.x - 40 - _name_box.size.x if right else 40.0, size.y - 92 - _name_box.size.y + 6)
	_show_portrait(row.get("e", "neutral"))


func _show_portrait(expr: String) -> void:
	var slot := _left if _who == "player" else _right
	var other := _right if _who == "player" else _left
	var path := "res://assets/characters/potret_%s.png" % _who
	if _who != "" and ResourceLoader.exists(path):
		var a := AtlasTexture.new()
		a.atlas = load(path)
		var col := EXPR.find(expr)
		if _who == "helix":
			col = 1 if expr == "angry" else 0
		a.region = Rect2(maxi(col, 0) * 152, 0, 152, 176)
		slot.texture = a
	else:
		slot = null
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	if slot:
		_tween.tween_property(slot, "modulate", Color.WHITE, 0.14)
	if other.texture:
		_tween.tween_property(other, "modulate", Color(0.42, 0.46, 0.56, 1.0), 0.14)
	else:
		_tween.tween_property(other, "modulate:a", 0.0, 0.1)


func _ask(list: Array) -> void:
	_choosing = true
	_next.visible = false
	UiKit.clear(_choices)
	var first: Button = null
	for c: Dictionary in list:
		if c.has("if") and not Game.test(c["if"]):
			continue
		var b := UiKit.button(UiKit.fill_name(tr(c.t)), _choose.bind(c))
		b.custom_minimum_size = Vector2(320, 32)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_choices.add_child(b)
		if first == null:
			first = b
	if first and not Settings.touch_visible():
		UiKit.focus(first)


func _choose(c: Dictionary) -> void:
	if not _choosing:
		return
	_choosing = false
	UiKit.clear(_choices)
	_effects(c)
	if c.has("goto"):
		_jump(c["goto"])
	_advance()


## Melewati sampai pilihan berikutnya atau akhir; hanya tersedia untuk dialog yang sudah pernah selesai.
func skip() -> void:
	while active and not _choosing:
		_advance()


func _end() -> void:
	active = false
	visible = false
	Game.talk = []
	_seen()[_id] = true
	Sound.duck(false)
	finished.emit(_id)
	Events.dialogue_finished.emit(StringName(_id))
	if _after != "":
		var p := _after.split(":")
		_after = ""
		Events.open_screen.emit(StringName(p[0]), p[1] if p.size() > 1 else null)
	if _go.size() == 2:
		Router.go_level(_go[0], _go[1])


func _process(delta: float) -> void:
	if not active or _choosing:
		return
	if _text.visible_characters < _full:
		_chars += delta * 46.0 * float(Settings.value("text_speed"))
		_text.visible_characters = mini(int(_chars), _full)
		_blip -= delta
		if _blip <= 0.0 and _who != "":
			_blip = 0.075
			Sound.play(VOICE.get(_who, "bicara_lain"), -8.0, 0.08, "Voice")
	else:
		_next.visible = true
		_next.position.y = size.y - 26 + roundf(sin(Time.get_ticks_msec() * 0.008) * 1.5)


func press() -> void:
	if not active or _choosing:
		return
	if _text.visible_characters < _full:
		_chars = _full
		_text.visible_characters = _full
	else:
		Sound.play("ui_geser", -6.0)
		_advance()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		press()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if active and not _choosing and (event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept")):
		press()
		get_viewport().set_input_as_handled()
