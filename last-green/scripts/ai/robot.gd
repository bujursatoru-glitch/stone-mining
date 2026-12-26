class_name Robot
extends CharacterBody2D
## Robot pemburu. Perilaku diatur mesin keadaan; angka-angkanya dari RobotData; cara menyerang dari RobotAttack.

const EYES := {"patrol": Color(0.21, 0.77, 0.79), "warn": Color(1.0, 0.66, 0.18), "hunt": Color(0.95, 0.24, 0.27)}
const DIRS := ["s", "se", "e", "ne", "n", "nw", "w", "sw"]

@export var data: RobotData

var uid := ""
var health := 1.0
var stun := 0.0
var facing := 0
var home := Vector2.ZERO
var route := PackedVector2Array()
var state: RobotState
var senses: RobotSenses
var telegraph: Telegraph
var hitbox: Hitbox
var hurtbox: Hurtbox
var attack_kit: RobotAttack
var dead := false
var knock := Vector2.ZERO
var path := PackedVector2Array()
var _path_i := 0
var _repath := 0.0
var _path_goal := Vector2.INF
var _states: Dictionary = {}
var _flash := 0.0
var _bar := 0.0
var _hum := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow
@onready var emote: Sprite2D = $Emote


func _ready() -> void:
	sprite.sprite_frames = data.frames
	sprite.material = sprite.material.duplicate()
	(($Shape as CollisionShape2D).shape as CircleShape2D).radius = data.body_radius
	shadow.texture = Fx.FRAMES.get_frame_texture("shadow_s" if data.id == &"drone" else "shadow_m", 0)
	senses = RobotSenses.new()
	senses.r = self
	add_child(senses)
	telegraph = Telegraph.new()
	telegraph.top_level = true
	add_child(telegraph)
	hitbox = Hitbox.create("robot")
	add_child(hitbox)
	hurtbox = Hurtbox.create("robot", self, data.body_radius + 5.0, Vector2(0, -22 if data.flying else -9))
	add_child(hurtbox)
	attack_kit = RobotAttack.make(data.id)
	attack_kit.r = self
	for s: RobotState in $States.get_children():
		s.r = self
		_states[String(s.name).to_lower()] = s
	Events.noise.connect(_on_noise)
	add_to_group("robot")


## Dipanggil kolam robot setiap kali robot ini dipakai lagi.
func deploy(at: Vector2, points: PackedVector2Array, id: String) -> void:
	uid = id
	home = at
	global_position = at
	route = points
	health = data.health
	stun = 0.0
	dead = false
	knock = Vector2.ZERO
	velocity = Vector2.ZERO
	visible = true
	sprite.modulate = Color.WHITE
	shadow.visible = true
	emote.visible = false
	process_mode = Node.PROCESS_MODE_INHERIT
	facing = randi() % 8
	senses.reset()
	_shader("off", 0.0)
	change("patrol")


func retire() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	telegraph.stop()
	hitbox.deactivate()
	global_position = Vector2(-4000, -4000)


func change(to: String, arg: Dictionary = {}) -> void:
	if state:
		state.exit()
	state = _states[to]
	state.enter(arg)
	_shader("swap", 1.0)
	_shader("eye", EYES["hunt"] if hunting() else (EYES["warn"] if to in ["investigate", "alert"] else EYES["patrol"]))


func state_name() -> String:
	return String(state.name).to_lower() if state else ""


## Sedang memburu pemain?
func hunting() -> bool:
	return state_name() in ["alert", "chase", "attack", "recover"]


func is_targetable() -> bool:
	return not dead and visible


func aim_radius() -> float:
	return data.body_radius


func prey() -> Player:
	return Router.world.player if Router.world else null


func near_player(d: float) -> bool:
	var p := prey()
	return p != null and p.global_position.distance_squared_to(global_position) < d * d


func threat() -> float:
	if dead or not visible:
		return 0.0
	return 1.0 if hunting() else (0.35 if state_name() == "investigate" else 0.0)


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
		if not sprite.is_playing() and sprite.sprite_frames.get_animation_loop(full):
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


func show_emote(id: String, time := 0.9) -> void:
	emote.texture = Fx.FRAMES.get_frame_texture(id, 0)
	emote.visible = true
	emote.position.y = -56.0
	emote.scale = Vector2.ONE
	var t := create_tween()
	t.tween_property(emote, "position:y", -62.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(time)
	t.tween_callback(func() -> void: emote.visible = false)


# ---------------------------------------------------------------- gerak
func stop_moving(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)


## Berjalan ke tujuan lewat peta jalan. Mengembalikan true bila sudah sampai.
func go_to(goal: Vector2, speed: float, delta: float, near := 10.0) -> bool:
	var d := global_position.distance_to(goal)
	if d <= near:
		stop_moving(delta)
		return true
	var grid := Router.world.level.grid
	_repath -= delta
	if _repath <= 0.0 or _path_goal.distance_to(goal) > 40.0:
		_repath = 0.45 + randf() * 0.2
		_path_goal = goal
		if grid.clear_line(global_position, goal):
			path = PackedVector2Array([goal])
		else:
			path = grid.path(global_position, goal)
		_path_i = 0
	var next := goal
	while _path_i < path.size() and global_position.distance_to(path[_path_i]) < 9.0:
		_path_i += 1
	if _path_i < path.size():
		next = path[_path_i]
	elif path.size() > 0 and d > near + 16.0:
		stop_moving(delta)  # tujuan tidak terjangkau; berhenti di titik terdekat
		return true
	var dir := (next - global_position).normalized() + _separation()
	velocity = velocity.move_toward(dir.limit_length(1.0) * speed, 620.0 * delta)
	face(velocity)
	return false


## Dorongan kecil supaya robot tidak bertumpuk.
func _separation() -> Vector2:
	var out := Vector2.ZERO
	for o: Node2D in get_tree().get_nodes_in_group("robot"):
		if o != self and o.visible:
			var v := global_position - o.global_position
			var d := v.length()
			if d < 26.0 and d > 0.1:
				out += v / d * (1.0 - d / 26.0) * 0.8
	return out


func _physics_process(delta: float) -> void:
	if Router.world == null or Router.world.level == null:
		return
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 7.0, 0.0)
		_shader("flash", _flash)
	if _bar > 0.0:
		_bar -= delta
		queue_redraw()
	stun = maxf(stun - delta * 0.16, 0.0)
	if not dead:
		senses.tick(delta)
	state.tick(delta)
	if process_mode == PROCESS_MODE_DISABLED:  # baru saja dikembalikan ke kolam
		return
	velocity += knock
	knock = Vector2.ZERO
	move_and_slide()
	if data.flying and not dead:
		_hum -= delta
		sprite.position.y = sin(Time.get_ticks_msec() * 0.004 + home.x) * 2.0


# ---------------------------------------------------------------- pendengaran
func _on_noise(at: Vector2, radius: float, kind: StringName) -> void:
	if dead or not visible or state == null or state_name() == "disabled":
		return
	var d := global_position.distance_to(at)
	if d > radius * data.hearing * (1.0 if kind == &"umpan" else Game.enemy_sense_factor()):
		return
	if kind == &"alarm":
		if not hunting():
			senses.last_seen = at
			senses.awareness = 1.0
			change("alert")
	elif not hunting() or (kind == &"umpan" and senses.since_seen > 0.6):
		change("investigate", {"at": at, "heard": true})


# ---------------------------------------------------------------- terluka
func take_hit(info: Dictionary) -> bool:
	if dead:
		return false
	var from: Vector2 = info.from
	var dmg: float = info.damage
	var sneak := not hunting() and state_name() != "disabled"
	if sneak:
		dmg *= 2.0
	elif state_name() == "disabled":
		dmg *= 1.35
	health -= dmg
	stun += float(info.get("stun", 0.0)) * (1.0 - data.stun_resist)
	_flash = 1.0
	_bar = 3.0
	_shader("flash", 1.0)
	var heavy: bool = info.get("heavy", false)
	knock = (global_position - from).normalized() * float(info.knockback) * (1.0 - data.knockback_resist)
	var at := hurtbox.global_position + Vector2(0, -8 if not data.flying else -22)
	Fx.spawn("hit_big" if heavy or sneak else "hit", at)
	Sound.play("kena_kuat" if heavy else "kena%d" % randi_range(1, 2))
	if Game.weapon == &"tongkat_kejut":
		Fx.spawn("zap", at)
		Sound.play("setrum", -8.0)
	if sneak:
		Events.toast.emit(tr("ui.serangan_senyap"), &"")
	if health <= 0.0:
		change("disabled", {"destroyed": true})
	elif stun >= 1.0:
		stun = 0.0
		change("disabled", {"time": 1.7})
	elif state_name() in ["patrol", "investigate", "return"]:
		senses.awareness = 1.0
		senses.last_seen = from
		change("alert", {"quick": true})
	elif heavy and state_name() == "attack" and not attack_kit.committed:
		change("recover", {"time": 0.5})
	return true


func emp(time: float) -> void:
	if not dead:
		_flash = 1.0
		change("disabled", {"time": time * (1.0 - data.stun_resist * 0.5)})


func drop_loot() -> void:
	var drops := data.loot.duplicate()
	for id: StringName in data.extra_loot:
		if randf() < data.extra_loot[id]:
			drops[id] = int(drops.get(id, 0)) + 1
	for id: StringName in drops:
		Router.world.drop_item(id, drops[id], global_position)


func _draw() -> void:
	if _bar <= 0.0 or dead:
		return
	var y := -58.0 if data.flying else (-52.0 if data.id == &"sentinel" else -34.0)
	draw_rect(Rect2(-13, y, 26, 5), Color(0.07, 0.08, 0.11))
	draw_rect(Rect2(-12, y + 1, 24, 3), Color(0.24, 0.10, 0.14))
	draw_rect(Rect2(-12, y + 1, 24.0 * clampf(health / data.health, 0.0, 1.0), 3), Color(0.89, 0.27, 0.27))
