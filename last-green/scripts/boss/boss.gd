class_name Boss
extends CharacterBody2D
## Dasar semua bos: kesehatan, fase, zirah, urutan pola, tanda bahaya, dan kematian. Pola serangannya ada di scripts/boss/patterns/.
## Tiap bos punya syarat arena sendiri untuk membuka celah; tanpa itu pukulan hampir tidak terasa.

const DIRS := ["s", "se", "e", "ne", "n", "nw", "w", "sw"]

@export var kind := "brute"
@export var base_hp := 620.0
@export var one_side := false
@export var body := 24.0
## Sisa kesehatan (0..1) tempat fase berikutnya dimulai.
@export var phase_at: Array[float] = [0.5]
## Pengali kerusakan saat zirah tertutup: pukulan ringan, pukulan kuat.
@export var armor := Vector2(0.34, 0.5)
@export var open_factor := 1.75
@export var family := "helix"

var title_key := ""
var frames: SpriteFrames
var health := 1.0
var max_health := 1.0
var phase := 1
var facing := 0
var awake := false
var dead := false
var exposed := false
var veiled := false  ## di bawah tanah atau berpindah: tidak bisa dipukul
var arena := Rect2()
var home := Vector2.ZERO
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
var _marks: Array[Telegraph] = []

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow


func _ready() -> void:
	title_key = "musuh." + kind
	frames = sprite.sprite_frames
	home = position
	max_health = base_hp * [0.7, 1.0, 1.15, 1.25][Game.difficulty]
	health = max_health
	sprite.material = sprite.material.duplicate()
	shadow.texture = Fx.FRAMES.get_frame_texture("shadow_l", 0)
	telegraph = _new_telegraph()
	hitbox = Hitbox.create("robot")
	add_child(hitbox)
	add_child(Hurtbox.create("robot", self, body + 1.0, Vector2(0, -20)))
	add_to_group("robot")
	_shader("eye", Robot.CALM[family])
	_shader("off", 1.0)
	setup()
	_asleep()


## Persiapan khusus tiap bos (benda arena, dan sebagainya).
func setup() -> void:
	pass


## Gambar sebelum bangun: roboh dan padam.
func _asleep() -> void:
	play("disabled")
	sprite.stop()
	sprite.frame = sprite.sprite_frames.get_frame_count(sprite.animation) - 1


func _new_telegraph() -> Telegraph:
	var t := Telegraph.new()
	t.top_level = true
	add_child(t)
	return t


## Tanda bahaya tambahan dari kolam kecil, supaya banyak lingkaran bisa tampil bersamaan tanpa membuat node baru terus-menerus.
func mark() -> Telegraph:
	for m in _marks:
		if not m.visible:
			return m
	var n := _new_telegraph()
	n.visible = false
	_marks.append(n)
	return n


# ---------------------------------------------------------------- antarmuka yang sama dengan Robot
func is_targetable() -> bool:
	return awake and not dead and not veiled


func aim_radius() -> float:
	return body


func threat() -> float:
	return 1.0 if awake and not dead else 0.0


func emp(time: float) -> void:
	if not awake or dead or _emp_wait > 0.0:
		return
	if family == "mutan":
		Events.toast.emit(tr("ui.kebal_emp"), &"")
		return
	_emp_wait = 9.0
	run("stun", {"time": time * 0.8})


func burn(damage: float, _time: float) -> void:
	if awake and not dead and family == "mutan":
		take_hit({"damage": damage, "from": global_position + Vector2(0, 20), "knockback": 0.0, "heavy": true})


func prey() -> Player:
	return Router.world.player


# ---------------------------------------------------------------- gambar
func look_dir() -> Vector2:
	return Vector2.from_angle(PI / 2.0 - facing * PI / 4.0)


func face(v: Vector2) -> void:
	if v.length_squared() > 0.01 and not one_side:
		facing = posmod(roundi((PI / 2.0 - v.angle()) / (PI / 4.0)), 8)


func play(anim: String, speed := 1.0, restart := false) -> void:
	var full := "%s_%s" % [anim, DIRS[facing]]
	if not frames.has_animation(full):
		full = "idle_" + String(DIRS[facing])
	if sprite.animation == full and not restart:
		sprite.speed_scale = speed
		if not sprite.is_playing() and frames.get_animation_loop(full):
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
	facing = 0
	play("idle")
	Sound.play("bos_raung" if family == "helix" else "lolong", 2.0)
	Events.shake.emit(0.8)


func start() -> void:
	awake = true
	Game.know(kind)
	Events.boss_started.emit(self)
	Events.boss_health.emit(1.0, 1)
	run(rest())


func run(id: String, arg: Dictionary = {}) -> void:
	if pattern:
		pattern.exit()
	telegraph.stop()
	pattern_name = id
	if not _patterns.has(id):
		var n: BossPattern = (load("res://scripts/boss/patterns/%s.gd" % id) as GDScript).new()
		n.b = self
		n.name = id.capitalize()
		add_child(n)
		_patterns[id] = n
	pattern = _patterns[id]
	pattern.arg = arg
	_t = 0.0
	pattern.enter()


## Pola jeda di antara serangan.
func rest() -> String:
	return "stalk"


## Urutan serangan tiap fase. Tidak acak supaya bisa dipelajari.
func turns() -> Array:
	return ["slam"]


## Kesempatan mengganti serangan menurut keadaan (jarak pemain, dan sebagainya).
func choose(want: String) -> String:
	return want


func next_pattern() -> void:
	if pattern_name != rest():
		run(rest())
		return
	if _queue.is_empty():
		_queue.assign(turns())
	run(choose(_queue.pop_front()))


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
	ambient(delta)


## Bahaya arena yang berjalan di belakang pola (lantai listrik, awan spora).
func ambient(_delta: float) -> void:
	pass


## Melukai pemain bila berdiri di dalam lingkaran lantai.
func blast(at: Vector2, radius: float, damage: float, knock := 150.0, heavy := false) -> bool:
	if not Telegraph.inside(prey().global_position - at, radius):
		return false
	return prey().take_hit({"damage": damage, "knockback": knock, "from": at, "heavy": heavy, "source": self})


func in_arena(p: Vector2, margin := 24.0) -> Vector2:
	return p.clamp(arena.position + Vector2(margin, margin), arena.end - Vector2(margin, margin))


## Pengali tambahan saat ada perisai arena (relai, spora, kelopak). 1 = tanpa perisai.
func guard() -> float:
	return 1.0


func take_hit(info: Dictionary) -> bool:
	if dead or not awake or veiled:
		return false
	var heavy: bool = info.get("heavy", false)
	var k := open_factor if exposed else (armor.y if heavy else armor.x) * guard()
	health = maxf(health - float(info.damage) * k * (1.0 if info.get("abyss", false) else Game.weapon_match(family)), 0.0)
	if phase <= phase_at.size():  # satu fase tidak bisa dilompati oleh pukulan besar
		health = maxf(health, max_health * phase_at[phase - 1] - 1.0)
	_flash = 1.0 if exposed else 0.45
	var at: Vector2 = global_position + (info.from - global_position).normalized() * 18.0 + Vector2(0, -22)
	if exposed or k > 0.6:
		Fx.spawn("hit_big", at)
		Sound.play("kena_kuat" if family == "helix" else "kena_daging%d" % randi_range(1, 2))
		if family != "helix":
			Fx.spawn("getah", at)
		if Game.weapon == &"tongkat_kejut" and not info.get("abyss", false):
			Fx.spawn("zap", at)
	else:
		Fx.spawn("hit", at)
		Sound.play("tangkis")
	Events.boss_health.emit(health / max_health, phase)
	if health <= 0.0:
		_die()
	elif phase <= phase_at.size() and health < max_health * phase_at[phase - 1]:
		phase += 1
		_queue.clear()
		Events.boss_health.emit(health / max_health, phase)
		on_phase()
	return true


## Pergantian fase: raungan lalu perubahan arena.
func on_phase() -> void:
	run("surge")


## Bala bantuan yang dipanggil saat fase berganti.
func brood() -> Array[String]:
	return ["crawler", "crawler"]


func cleanup() -> void:
	pass


func _die() -> void:
	dead = true
	exposed = false
	velocity = Vector2.ZERO
	if pattern:
		pattern.exit()
	telegraph.stop()
	for m in _marks:
		m.stop()
	for c in get_tree().get_nodes_in_group("awan_spora"):
		c.queue_free()
	cleanup()
	var organic := family != "helix"
	Engine.time_scale = 0.35
	await get_tree().create_timer(0.7, true, false, true).timeout
	Engine.time_scale = 1.0
	if not is_inside_tree():
		return
	play("disabled", 0.7, true)
	for i in 6:
		Fx.spawn("spora" if organic and i % 2 == 0 else "boom", global_position + Vector2(randf_range(-28, 28), randf_range(-46, 0)))
		Sound.play("mutan_mati" if organic else "meledak", -3.0)
		Events.shake.emit(0.5)
		await get_tree().create_timer(0.26, false).timeout
	_shader("off", 1.0)
	Game.gain_xp(150)
	Events.boss_ended.emit(true)
