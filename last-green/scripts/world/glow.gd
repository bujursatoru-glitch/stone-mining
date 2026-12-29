@tool
class_name Glow
extends Sprite2D
## Cahaya palsu: tempelan aditif, jauh lebih murah dari Light2D di ponsel kelas bawah.

const TEX := {"warm": "glow_warm", "cyan": "glow_cyan", "red": "glow_red", "green": "glow_green"}

@export_enum("warm", "cyan", "red", "green") var kind: String = "warm":
	set(v):
		kind = v
		_apply()
@export var strength := 1.0
@export var flicker := 0.0
## Hanya menyala ketika hari gelap (diatur Level).
@export var night_only := false
## Hanya menyala bila syarat Game.test ini benar.
@export var condition := ""

var _t := randf() * 10.0
var _night := 1.0
var _on := true
var _out := 0.0  ## sisa detik padam karena dayanya dimakan


func _ready() -> void:
	_apply()
	if Engine.is_editor_hint():
		set_process(false)
		return
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	add_to_group("cahaya")
	Events.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _refresh())
	_refresh()


func _refresh() -> void:
	if not is_inside_tree():
		return
	_on = condition == "" or Game.test(condition)
	visible = _on and _out <= 0.0
	set_process((_on and flicker > 0.0) or _out > 0.0)
	_paint(1.0)


func _apply() -> void:
	if not is_inside_tree():
		return
	var f: SpriteFrames = load("res://assets/vfx/efek.tres") if ResourceLoader.exists("res://assets/vfx/efek.tres") else null
	if f:
		texture = f.get_frame_texture(TEX[kind], 0)


func set_night(v: float) -> void:
	_night = v
	_paint(1.0)


func _paint(k: float) -> void:
	modulate.a = strength * k * (_night if night_only else lerpf(0.55, 1.0, _night))


func lit() -> bool:
	return visible and _out <= 0.0 and modulate.a > 0.08


## Lampu padam sementara. Kegelapan mendadak menarik perhatian yang berjaga di dekatnya.
func put_out(time: float) -> void:
	_out = time
	_refresh()
	Events.noise.emit(global_position, 120.0, &"lampu")


func relight() -> void:
	_out = 0.0
	_refresh()


func _process(delta: float) -> void:
	if _out > 0.0:
		_out -= delta
		if _out <= 0.0:
			relight()
		return
	_t += delta * 7.0
	var n := sin(_t) * 0.5 + sin(_t * 2.7) * 0.3 + sin(_t * 6.1) * 0.2
	_paint(1.0 - flicker * (0.5 + 0.5 * n))
