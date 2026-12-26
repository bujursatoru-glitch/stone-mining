class_name Fx
extends Node2D
## Efek visual dengan kolam sprite: tidak ada node baru dibuat saat pertarungan.

const FRAMES := preload("res://assets/vfx/efek.tres")
const SPEED := {"slash1": 24, "slash2": 24, "thrust": 26, "slam": 20, "hit": 24, "hit_big": 22, "zap": 22, "dust": 14, "dust_s": 16, "smoke": 11, "boom": 15, "emp": 17, "shock": 15, "ping": 12, "glint": 10, "sparkle_g": 10, "heal": 9, "stun": 12, "crack": 1}

static var current: Fx

var _free: Array[AnimatedSprite2D] = []
var _numbers: Array[Label] = []


func _enter_tree() -> void:
	current = self


func _ready() -> void:
	z_index = 6
	for i in 26:
		_free.append(_make())


func _make() -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = FRAMES
	s.visible = false
	add_child(s)
	s.animation_finished.connect(func() -> void:
		s.visible = false
		s.stop()
		_free.append(s))
	return s


## Memutar satu efek. on_ground menaruhnya di bawah karakter.
static func spawn(anim: String, at: Vector2, rot := 0.0, on_ground := false, tint := Color.WHITE, size := 1.0, flip := false) -> void:
	if current == null or not is_instance_valid(current):
		return
	if anim in ["dust_s", "smoke"] and Settings.effects() == Settings.Graphics.LOW and randf() < 0.5:
		return
	var s: AnimatedSprite2D = current._free.pop_back() if not current._free.is_empty() else null
	if s == null:
		return
	s.global_position = at.round()
	s.rotation = rot
	s.scale = Vector2.ONE * size
	s.flip_v = flip
	s.modulate = tint
	s.z_index = -9 if on_ground else 0
	s.visible = true
	s.speed_scale = 1.0
	s.play(anim)


## Bekas retakan yang memudar.
static func crack(at: Vector2) -> void:
	if current == null:
		return
	var s := Sprite2D.new()
	s.texture = FRAMES.get_frame_texture("crack", 0)
	s.global_position = at.round()
	s.z_index = -10
	current.add_child(s)
	var t := s.create_tween()
	t.tween_interval(2.6)
	t.tween_property(s, "modulate:a", 0.0, 1.4)
	t.tween_callback(s.queue_free)


## Hentian sesaat ketika pukulan kena. Mengikuti pengaturan "kilat & guncangan".
static func hit_stop(sec: float) -> void:
	if current == null or Engine.time_scale < 0.9:
		return
	Engine.time_scale = 0.06
	await current.get_tree().create_timer(sec, true, false, true).timeout
	Engine.time_scale = 1.0
