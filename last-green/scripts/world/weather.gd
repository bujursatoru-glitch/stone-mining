class_name Weather
extends Node2D
## Cuaca luar ruang: cerah, kabut, hujan, badai. Mengubah tampilan DAN aturan: kabut memendekkan pandangan musuh dan pemain,
## hujan meredam suara langkah, badai menyamarkan suara keras tepat saat guntur.

enum Kind { CLEAR, FOG, RAIN, STORM }

const SIGHT := [1.0, 0.68, 0.85, 0.75]
const HEARING := [1.0, 1.0, 0.65, 0.5]
const DROPS := [36, 80, 140]
const LENGTH := Vector2(150.0, 280.0)  ## lama satu cuaca, detik

static var kind := Kind.CLEAR
static var left := 150.0
static var thunder := 0.0  ## sisa detik suara tertutup guntur
static var forced := -1  ## cuaca dari area (misalnya adegan bos); -1 = bebas

var _drops := PackedVector2Array()
var _seed := PackedFloat32Array()
var _drops_corner := Vector2.ZERO
var _fog: Array[Sprite2D] = []
var _alpha := 0.0
var _rain := 0.0
var _strike := 8.0
var _sound: AudioStreamPlayer
var _add := CanvasItemMaterial.new()


static func to_data() -> Array:
	return [int(kind), left]


static func from_data(d: Variant) -> void:
	kind = Kind.CLEAR
	left = 150.0
	if d is Array and d.size() == 2:
		kind = clampi(int(d[0]), 0, 3) as Kind
		left = float(d[1])


static func outdoor() -> bool:
	return Router.world != null and Router.world.level != null and not Router.world.level.indoor


static func now() -> int:
	return (forced if forced >= 0 else int(kind)) if outdoor() else Kind.CLEAR


static func sight_factor() -> float:
	return SIGHT[now()]


## Seberapa jauh suara pemain terdengar.
static func hearing_factor() -> float:
	return 0.25 if thunder > 0.0 else HEARING[now()]


static func roll() -> void:
	var before := kind
	var odds: Array = [[0.62, 0.16, 0.18, 0.04], [0.45, 0.24, 0.22, 0.09], [0.32, 0.28, 0.24, 0.16], [0.25, 0.28, 0.25, 0.22]][Game.difficulty]
	var x := randf()
	for i in 4:
		x -= odds[i]
		if x <= 0.0:
			kind = i as Kind
			break
	left = randf_range(LENGTH.x, LENGTH.y)
	if kind != before and outdoor():
		Events.toast.emit(TranslationServer.translate("cuaca.%d" % kind), &"")


func _ready() -> void:
	z_index = 7
	for i in 3:
		var s := Sprite2D.new()
		s.texture = load("res://assets/vfx/kabut.png")
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, 900, 520)
		s.centered = false
		s.modulate = Color(0.78, 0.86, 0.9, 0.0)
		add_child(s)
		_fog.append(s)
	_sound = AudioStreamPlayer.new()
	_sound.bus = "SFX"
	_sound.stream = load("res://assets/audio/suasana/suasana_hujan.ogg")
	if _sound.stream is AudioStreamOggVorbis:
		(_sound.stream as AudioStreamOggVorbis).loop = true
	_sound.volume_db = -60.0
	add_child(_sound)
	_resize()
	Events.settings_changed.connect(_resize)
	Events.level_ready.connect(func(l: Level) -> void:
		forced = l.weather
		_alpha = 1.0 if now() == Kind.FOG else 0.0
		_rain = 1.0 if now() >= Kind.RAIN else 0.0)


func _resize() -> void:
	var n: int = DROPS[clampi(Settings.effects(), 0, 2)]
	_seed.resize(n * 3)
	for i in _seed.size():
		_seed[i] = randf()
	_drops.resize(n * 2)


func _process(delta: float) -> void:
	thunder = maxf(thunder - delta, 0.0)
	if Router.world == null or Router.world.level == null:
		return
	if outdoor() and not Router.world.in_danger():
		left -= delta
		if left <= 0.0:
			roll()
	var k := now()
	_alpha = move_toward(_alpha, 1.0 if k == Kind.FOG else (0.35 if k >= Kind.RAIN else 0.0), delta * 0.25)
	_rain = move_toward(_rain, 1.0 if k >= Kind.RAIN else 0.0, delta * 0.4)
	if k == Kind.STORM:
		_strike -= delta
		if _strike <= 0.0:
			_strike = randf_range(9.0, 19.0)
			_lightning()
	var cam := Router.world.camera.get_screen_center_position()
	var view := Vector2(Router.world.viewport.size)
	var corner := (cam - view / 2.0).round()
	_drops_corner = corner
	var t := Time.get_ticks_msec() * 0.001
	var layers := 1 if Settings.effects() == Settings.Graphics.LOW else 3
	for i in 3:
		var s := _fog[i]
		s.visible = _alpha > 0.01 and i < layers
		if s.visible:
			s.global_position = corner - Vector2(4, 4)
			s.region_rect = Rect2((cam * (0.9 + i * 0.12) + Vector2(t * (9.0 + 7.0 * i), t * 2.0 * i)).round(), view + Vector2(8, 8))
			s.modulate.a = _alpha * [0.55, 0.32, 0.22][i]
	if _rain > 0.01:
		Sound.loud(_sound, linear_to_db(_rain * (0.5 if k != Kind.STORM else 0.8)) - 8.0)
		if not _sound.playing:
			_sound.play()
		global_position = Vector2.ZERO
		var fall := Vector2(-46.0, 330.0)
		var n := _seed.size() / 3
		for i in n:
			var sp := 0.8 + _seed[i * 3 + 2] * 0.5
			var p := Vector2(fposmod(_seed[i * 3] * view.x + fall.x * sp * t - corner.x, view.x), fposmod(_seed[i * 3 + 1] * view.y + fall.y * sp * t - corner.y, view.y))
			_drops[i * 2] = corner + p
			_drops[i * 2 + 1] = corner + p + Vector2(-1.6, 11.0) * sp
	elif _sound.playing:
		_sound.stop()
	queue_redraw()


func _draw() -> void:
	if _rain > 0.01:
		var dark := _rain * (0.3 if now() == Kind.STORM else 0.18)
		draw_rect(Rect2(_drops_corner, Router.world.viewport.size), Color(0.03, 0.05, 0.13, dark))
		draw_multiline(_drops, Color(0.76, 0.88, 1.0, 0.5 * _rain), 1.0)


func _lightning() -> void:
	Events.flash.emit(Color(0.85, 0.92, 1.0, 0.4))
	thunder = 2.6
	Sound.play("guntur", -3.0)
	if _rain > 0.3 and Router.world.player:
		var at := Router.world.player.global_position + Vector2.from_angle(randf() * TAU) * randf_range(120.0, 220.0)
		if Router.world.level.grid.is_free(at):
			Fx.spawn("zap", at + Vector2(0, -8), 0.0, false, Color.WHITE, 1.6)
