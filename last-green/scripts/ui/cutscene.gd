extends Control
## Prolog "Hari Terakhir": gambar latar bergerak pelan dengan narasi. Bisa dilewati.

## [latar, kunci teks, efek]
const PAGES := [
	["cg_kota", "prolog.1", ""], ["cg_kota", "prolog.2", ""], ["cg_kota", "prolog.3", ""],
	["cg_padam", "prolog.4", "padam"], ["cg_padam", "prolog.5", ""], ["cg_padam", "prolog.6", ""],
	["cg_hijau", "prolog.7", ""], ["cg_hijau", "prolog.8", ""], ["cg_hijau", "prolog.9", "tunas"],
]

var _i := -1
var _bg: TextureRect
var _old: TextureRect
var _sprout: TextureRect
var _text: Label
var _arrow: TextureRect
var _chars := 0.0
var _t := 0.0
var _leaving := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Sound.music("musik_cerita")
	Sound.ambience("suasana_kota")
	_old = _layer()
	_bg = _layer()
	_sprout = TextureRect.new()
	_sprout.texture = load("res://assets/ui/latar/cg_tunas.png")
	_sprout.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_sprout.offset_left = -211 * 1.5
	_sprout.offset_right = 211 * 1.5
	_sprout.offset_top = -111 * 1.5 - 74
	_sprout.offset_bottom = -74
	_sprout.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprout.modulate.a = 0.0
	add_child(_sprout)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color("0b0c14")
		bar.set_anchors_and_offsets_preset(PRESET_TOP_WIDE if top else PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = 34
		else:
			bar.offset_top = -78
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(bar)
	_text = UiKit.label("", 14, UiKit.CREAM, true)
	_text.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_text.offset_left = 70
	_text.offset_right = -70
	_text.offset_top = -72
	_text.offset_bottom = -6
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_text)
	_arrow = UiKit.icon(load(UiKit.PANEL % "lanjut"), 9)
	_arrow.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_arrow)
	var s := UiKit.button(tr("ui.lewati"), _finish)
	s.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	s.grow_horizontal = GROW_DIRECTION_BEGIN
	s.offset_right = -10
	s.offset_top = 3
	s.focus_mode = FOCUS_NONE
	add_child(s)
	_next()


func _layer() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(t)
	return t


func _next() -> void:
	_i += 1
	if _i >= PAGES.size():
		_finish()
		return
	var row: Array = PAGES[_i]
	var tex: Texture2D = load("res://assets/ui/latar/%s.png" % row[0])
	if _bg.texture != tex:
		_old.texture = _bg.texture
		_bg.texture = tex
		_bg.modulate.a = 0.0
		create_tween().tween_property(_bg, "modulate:a", 1.0, 0.25 if row[2] == "padam" else 1.1)
	if row[2] == "padam":
		Sound.play("daya_nyala", -2.0)
		Sound.play("bos_pusing")
	if row[2] == "tunas":
		Sound.play("ambil_penting", -6.0)
	create_tween().tween_property(_sprout, "modulate:a", 1.0 if row[2] == "tunas" else 0.0, 0.8)
	_text.text = UiKit.fill_name(tr(row[1]))
	_text.visible_characters = 0
	_chars = 0.0


func _process(delta: float) -> void:
	_t += delta
	var k := maxf(size.x / 800.0, size.y / 360.0) * 1.08
	var s := Vector2(800, 360) * k
	var pan := Vector2((size.x - s.x) * (0.5 + 0.5 * sin(_t * 0.07)), (size.y - s.y) * 0.5)
	for t: TextureRect in [_old, _bg]:
		t.size = s
		t.position = pan
	if _text.visible_characters < _text.text.length():
		_chars += delta * 38.0 * float(Settings.value("text_speed"))
		_text.visible_characters = mini(int(_chars), _text.text.length())
	_arrow.visible = _text.visible_characters >= _text.text.length()
	_arrow.position = Vector2(size.x - 52.0, size.y - 24.0 + roundf(sin(_t * 6.0) * 1.5))


func _tap() -> void:
	if _text.visible_characters < _text.text.length():
		_chars = 9999.0
		_text.visible_characters = _text.text.length()
	else:
		Sound.play("ui_geser", -8.0)
		_next()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_tap()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("attack"):
		_tap()
	elif event.is_action_pressed("pause"):
		_finish()


func _finish() -> void:
	if not _leaving:
		_leaving = true
		Router.enter_game()
