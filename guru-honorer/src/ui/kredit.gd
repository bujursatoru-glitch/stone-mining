class_name LayarKredit
extends Control
## Kredit bergulir seperti di akhir film. Bisa digeser dengan jari atau roda tetikus.

signal selesai
const LAJU := 42.0
var _v := Ui.vbox(6)
var _y := 0.0
var _tahan := 0.0
var _seret := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	var bg := ColorRect.new()
	bg.color = Color(.018, .028, .025, .90)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	_v.set_anchors_preset(PRESET_CENTER_TOP)
	_v.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_v)
	_baris("Aku Seorang", 26, Ui.KUNYIT, "Lora-Italic")
	_baris("Guru Honorer", 58, Ui.KERTAS, "Lora-SemiBold")
	_v.add_child(Ui.jarak(70))
	for x: Array in Game.baca_json("res://data/kredit.json").bagian:
		_baris(x[0], 15, Ui.KUNYIT, "Jakarta-SemiBold")
		for t: String in x[1]: _baris(t, 22 if t.length() < 44 else 17, Ui.KERTAS if t.length() < 44 else Ui.REDUP, "Lora-SemiBold" if t.length() < 44 else "Jakarta-Regular")
		_v.add_child(Ui.jarak(38))
	_y = size.y * .60
	add_child(Ui.kabut(Vector2(0, 0), Vector2(0, .20), .95))
	add_child(Ui.kabut(Vector2(0, 1), Vector2(0, .82), .95))
	var b := Ui.tombol_ikon("kiri", func(): selesai.emit(), 48)
	b.position = Vector2(64, 30)
	add_child(b)
	resized.connect(_tempat)
	_tempat()

func _baris(t: String, s: int, c: Color, f: String) -> void:
	var l := Ui.label(t, s, c, f, true)
	l.custom_minimum_size.x = 720
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_v.add_child(l)

func _tempat() -> void: _v.position = Vector2((size.x - _v.size.x) * .5, _y)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT: _seret = e.pressed
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _dorong(60.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -60.0)
	elif e is InputEventMouseMotion and _seret: _dorong(e.relative.y)

func _dorong(d: float) -> void:
	_y = clampf(_y + d, -_v.size.y, size.y * .7)
	_tahan = 1.6

func _process(d: float) -> void:
	_tahan -= d
	if _tahan <= 0 and not _seret: _y -= LAJU * d
	if _y < -_v.size.y: _y = size.y
	_tempat()
