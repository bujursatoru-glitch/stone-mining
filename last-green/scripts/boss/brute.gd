class_name Brute
extends CharacterBody2D
## Mini-boss B-07 "Penjaga Gerbang". Zirah depannya tebal; celahnya muncul saat ia menabrak dinding atau terkena EMP.

const FRAMES := preload("res://assets/enemies/brute.tres")
const DIRS := ["s", "se", "e", "ne", "n", "nw", "w", "sw"]
const BASE_HP := 620.0

var health := BASE_HP
var max_health := BASE_HP
var phase := 1
var facing := 0
var awake := false
var dead := false
var exposed := false
var arena := Rect2()
var telegraph: Telegraph
var hitbox: Hitbox
var pattern: BossPattern
var pattern_name := ""
var hit_wall := false
var _t := 0.0
var _flash := 0.0
var _queue: Array[String] = []
var _patterns: Dictionary = {}
var _emp_wait := 0.0
var _shock := 4.0
var _shock_marks: Array[Telegraph] = []

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow


func _ready() -> void:
	max_health = BASE_HP * [0.7, 1.0, 1.15, 1.25][Game.difficulty]
	health = max_health
	sprite.sprite_frames = FRAMES
	sprite.material = sprite.material.duplicate()
	shadow.texture = Fx.FRAMES.get_frame_texture("shadow_l", 0)
	telegraph = _new_telegraph()
	for i in 3:
		_shock_marks.append(_new_telegraph())
	hitbox = Hitbox.create("robot")
	add_child(hitbox)
	add_child(Hurtbox.create("robot", self, 25.0, Vector2(0, -20)))
	for n: BossPattern in $Patterns.get_children():
		n.b = self
		_patterns[String(n.name).to_lower()] = n
	add_to_group("robot")
	_shader("eye", Color(0.21, 0.77, 0.79))
	_shader("off", 1.0)
	play("disabled")
	sprite.stop()
	sprite.frame = 3


func _new_telegraph() -> Telegraph:
	var t := Telegraph.new()
	t.top_level = true
	add_child(t)
	return t


# ---------------------------------------------------------------- antarmuka yang sama dengan Robot
func is_targetable() -> bool:
	return awake and not dead


func aim_radius() -> float:
	return 24.0


func threat() -> float:
	return 1.0 if awake and not dead else 0.0


func emp(time: float) -> void:
	if awake and not dead and _emp_wait <= 0.0:
		_emp_wait = 9.0
		run("stun", {"time": time * 0.8})


func prey() -> Player:
	return Router.world.player


# ---------------------------------------------------------------- gambar
func look_dir() -> Vector2:
	return Vector2.from_angle(PI / 2.0 - facing * PI / 4.0)


func face(v: Vector2) -> void:
	if v.length_squared() > 0.01:
		facing = posmod(roundi((PI / 2.0 - v.angle()) / (PI / 4.0)), 8)


func play(anim: String, speed := 1.0, restart := false) -> void:
	var full := "%s_%s" % [anim, DIRS[facing]]
	if sprite.animation == full and not restart:
		sprite.speed_scale = speed
		if not sprite.is_playing() and FRAMES.get_animation_loop(full):
			sprite.play(full, speed)
		return
	var keep := not restart and String(sprite.animation).begins_with(anim + "_")
	var f := sprite.frame
	var fp := sprite.frame_progress
	sprite.play(full, speed)
	if keep:
		sprite.set_frame_and_progress(f, fp)


func _shader(key: String, v: Variant) -> void:
	(sprite.material as ShaderMaterial).set_shader_parameter(key, v)


# ---------------------------------------------------------------- alur pertarungan
func wake() -> void:
	_shader("off", 0.0)
	_shader("swap", 1.0)
	_shader("eye", Color(0.95, 0.24, 0.27))
	face(Vector2.DOWN)
	play("idle")
	Sound.play("bos_raung")
	Events.shake.emit(0.8)


func start() -> void:
	awake = true
	Events.boss_started.emit(self)
	Events.boss_health.emit(1.0, 1)
	run("stalk")


func run(id: String, arg: Dictionary = {}) -> void:
	if pattern:
		pattern.exit()
	telegraph.stop()
	pattern_name = id
	pattern = _patterns[id]
	pattern.set_meta("arg", arg)
	_t = 0.0
	pattern.enter()


## Giliran pola: tidak acak penuh supaya bisa dipelajari, tapi menyesuaikan jarak pemain.
func next_pattern() -> void:
	if pattern_name != "stalk":
		run("stalk")
		return
	if _queue.is_empty():
		_queue.assign(["slam", "charge", "sweep", "charge"] if phase == 1 else ["slam", "charge", "sweep", "slam", "charge"])
	var want: String = _queue.pop_front()
	var d := global_position.distance_to(prey().global_position)
	if want in ["slam", "sweep"] and d > 130.0:
		_queue.push_front(want)
		want = "charge"
	run(want)


func _physics_process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 7.0, 0.0)
		_shader("flash", _flash)
	if not awake or dead:
		return
	_emp_wait -= delta
	_t += delta
	if Game.health <= 0.0:
		velocity = Vector2.ZERO
		play("idle")
		return
	if pattern.tick(_t, delta):
		next_pattern()
	var before := velocity
	move_and_slide()
	hit_wall = get_slide_collision_count() > 0 and before.length() > 120.0 and get_real_velocity().length() < before.length() * 0.45
	if phase == 2:
		_electric_floor(delta)


## Fase 2: lantai arena mengalirkan listrik di beberapa titik, selalu ditandai lebih dulu.
func _electric_floor(delta: float) -> void:
	_shock -= delta
	if _shock > 0.0:
		return
	_shock = 5.2
	for i in _shock_marks.size():
		var p := prey().global_position + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(60, 120))
		p = p.clamp(arena.position + Vector2(24, 24), arena.end - Vector2(24, 24))
		_shock_marks[i].circle(p, 30.0, 1.15)
	await get_tree().create_timer(1.15, false, true).timeout
	if dead or not is_inside_tree():
		return
	Sound.play("setrum")
	for m in _shock_marks:
		Fx.spawn("stun", m.global_position + Vector2(0, -8))
		Fx.spawn("ping", m.global_position, 0.0, true, Color(0.6, 1, 1), 0.7)
		var to := prey().global_position - m.global_position
		if Vector2(to.x, to.y / Telegraph.SQUASH).length() < 34.0:
			prey().take_hit({"damage": 9.0, "knockback": 90.0, "from": m.global_position, "heavy": false})


func take_hit(info: Dictionary) -> bool:
	if dead or not awake:
		return false
	var heavy: bool = info.get("heavy", false)
	var k := 1.75 if exposed else (0.5 if heavy else 0.34)
	health = maxf(health - float(info.damage) * k, 0.0)
	_flash = 1.0 if exposed else 0.45
	var at: Vector2 = global_position + (info.from - global_position).normalized() * 18.0 + Vector2(0, -22)
	if exposed:
		Fx.spawn("hit_big", at)
		Sound.play("kena_kuat")
		if Game.weapon == &"tongkat_kejut":
			Fx.spawn("zap", at)
	else:
		Fx.spawn("hit", at)
		Sound.play("tangkis")
	Events.boss_health.emit(health / max_health, phase)
	if health <= 0.0:
		_die()
	elif phase == 1 and health < max_health * 0.5:
		phase = 2
		_queue.clear()
		Events.boss_health.emit(health / max_health, phase)
		run("surge")
	return true


func _die() -> void:
	dead = true
	exposed = false
	velocity = Vector2.ZERO
	if pattern:
		pattern.exit()
	telegraph.stop()
	for m in _shock_marks:
		m.stop()
	Engine.time_scale = 0.35
	await get_tree().create_timer(0.7, true, false, true).timeout
	Engine.time_scale = 1.0
	play("disabled", 0.7, true)
	for i in 6:
		Fx.spawn("boom", global_position + Vector2(randf_range(-28, 28), randf_range(-46, 0)))
		Sound.play("meledak", -3.0)
		Events.shake.emit(0.5)
		await get_tree().create_timer(0.26, false).timeout
	_shader("off", 1.0)
	Events.boss_ended.emit(true)
