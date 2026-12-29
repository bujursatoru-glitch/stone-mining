class_name Robot
extends CharacterBody2D
## Musuh di dunia: robot HELIX, mutan, maupun hibrida. Perilaku diatur mesin keadaan; angka-angkanya dari RobotData;
## watak dan cara menyerang dari RobotAttack (scripts/ai/kits/).

const EYES := {"patrol": Color(0.21, 0.77, 0.79), "warn": Color(1.0, 0.66, 0.18), "hunt": Color(0.95, 0.24, 0.27)}
const CALM := {"helix": Color(0.21, 0.77, 0.79), "mutan": Color(0.62, 0.86, 0.34), "hibrida": Color(0.78, 0.52, 0.95)}
const STUCK_TIME := 0.7
const FAR_AWAY := 430.0
const DIRS := ["s", "se", "e", "ne", "n", "nw", "w", "sw"]

@export var data: RobotData

var uid := ""
var _told := false  ## petunjuk kebal sudah ditampilkan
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
var veiled := false  ## menyamar atau di langit-langit: tidak bisa dibidik
var slow := 0.0  ## sisa detik gerak terhambat
var _stuck := 0.0
var _stuck_at := Vector2.INF
var _tries := 0
var _far := 0.0
var _jolt := 0.0  ## reaksi kena pukul: badan tersentak sesaat
var _emote_tween: Tween
var _fled := false  ## sudah pernah mundur
var _called := 0.0  ## jeda sebelum boleh memanggil lagi

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow
@onready var emote: Sprite2D = $Emote


func _ready() -> void:
	sprite.sprite_frames = data.frames
	sprite.material = sprite.material.duplicate()
	(($Shape as CollisionShape2D).shape as CircleShape2D).radius = data.body_radius
	shadow.texture = Fx.FRAMES.get_frame_texture("shadow_" + data.shadow, 0)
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
	veiled = false
	slow = 0.0
	_fled = false
	_called = randf_range(0.0, 5.0)
	_bar = 0.0
	_reset_path()
	visible = true
	sprite.modulate = Color.WHITE
	shadow.visible = true
	emote.visible = false
	process_mode = Node.PROCESS_MODE_INHERIT
	sprite.position = Vector2.ZERO
	facing = randi() % 8
	sprite.visible = true
	shadow.scale = Vector2.ONE
	senses.reset()
	_shader("off", 0.0)
	_shader("flash", 0.0)
	attack_kit.on_deploy()
	change(attack_kit.first_state())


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
	_reset_path()
	state.enter(arg)
	_shader("swap", 1.0)
	_shader("eye", EYES["hunt"] if hunting() else (EYES["warn"] if to in ["investigate", "alert", "search", "retreat"] else CALM[data.family]))


func state_name() -> String:
	return String(state.name).to_lower() if state else ""


## Sedang memburu pemain?
func hunting() -> bool:
	return state_name() in ["alert", "chase", "attack", "recover", "surround", "call"]


func is_targetable() -> bool:
	return not dead and visible and not veiled


func aim_radius() -> float:
	return data.body_radius


func prey() -> Player:
	return Router.world.player if Router.world else null


func near_player(d: float) -> bool:
	var p := prey()
	return p != null and p.global_position.distance_squared_to(global_position) < d * d


func threat() -> float:
	if dead or not visible or veiled:
		return 0.0
	return 1.0 if hunting() else (0.35 if state_name() in ["investigate", "search", "retreat"] else 0.0)


# ---------------------------------------------------------------- gambar
func look_dir() -> Vector2:
	return Vector2.from_angle(PI / 2.0 - facing * PI / 4.0)


func face(v: Vector2) -> void:
	if v.length_squared() > 0.01:
		facing = posmod(roundi((PI / 2.0 - v.angle()) / (PI / 4.0)), 8)


func play(anim: String, speed := 1.0, restart := false) -> void:
	var dir: String = "s" if data.one_side else DIRS[facing]
	var full := "%s_%s" % [anim, dir]
	if not sprite.sprite_frames.has_animation(full):
		full = "idle_" + dir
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
	emote.position.y = -data.tall - 6.0
	emote.scale = Vector2.ONE
	if _emote_tween:
		_emote_tween.kill()
	_emote_tween = create_tween()
	_emote_tween.tween_property(emote, "position:y", -data.tall - 12.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_emote_tween.tween_interval(time)
	_emote_tween.tween_callback(func() -> void: emote.visible = false)


# ---------------------------------------------------------------- gerak
func stop_moving(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)


func _reset_path() -> void:
	path.clear()
	_path_i = 0
	_repath = 0.0
	_path_goal = Vector2.INF
	_stuck = 0.0
	_stuck_at = Vector2.INF
	_tries = 0


## Tersangkut: badan nyaris tidak berpindah padahal sedang berusaha jalan. Pertama cari jalan lain, lalu menyerah.
func _check_stuck(delta: float) -> bool:
	_stuck += delta
	if _stuck < STUCK_TIME:
		return false
	var moved := global_position.distance_to(_stuck_at) if _stuck_at.is_finite() else INF
	_stuck = 0.0
	_stuck_at = global_position
	if moved > 5.0:
		_tries = 0
		return false
	_tries += 1
	_repath = 0.0
	velocity = Vector2.from_angle(randf() * TAU) * data.patrol_speed * 2.0
	return _tries >= 4


## Berjalan ke tujuan lewat peta jalan. Mengembalikan true bila sudah sampai, tidak terjangkau, atau menyerah karena tersangkut.
func go_to(goal: Vector2, speed: float, delta: float, near := 10.0) -> bool:
	var d := global_position.distance_to(goal)
	if d <= near:
		stop_moving(delta)
		return true
	if _check_stuck(delta):
		_reset_path()
		stop_moving(delta)
		return true
	if slow > 0.0:
		speed *= 0.5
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
	# Musuh yang jauh dan tenang cukup dihitung 8 kali per detik; layar tidak menampilkannya.
	if not dead and not hunting() and _bar <= 0.0 and not near_player(FAR_AWAY):
		_far += delta
		if _far < 0.125:
			return
		delta = _far
	_far = 0.0
	stun = maxf(stun - delta * 0.16, 0.0)
	_called = maxf(_called - delta, 0.0)
	slow = maxf(slow - delta, 0.0)
	if not dead:
		senses.tick(delta)
		attack_kit.passive(delta)
	state.tick(delta)
	if process_mode == PROCESS_MODE_DISABLED:  # baru saja dikembalikan ke kolam
		return
	velocity += knock
	knock = Vector2.ZERO
	if delta > 0.1:
		global_position += velocity * delta  # jalannya sudah mengikuti peta, jadi aman tanpa fisika
	else:
		move_and_slide()
	var lift := sin(Time.get_ticks_msec() * 0.004 + home.x) * 2.0 if data.flying and not dead else 0.0
	if _jolt > 0.0:
		_jolt = maxf(_jolt - delta, 0.0)
	sprite.position = Vector2(sin(_jolt * 90.0) * _jolt * 16.0, lift)


# ---------------------------------------------------------------- pendengaran
func _on_noise(at: Vector2, radius: float, kind: StringName) -> void:
	if dead or not visible or state == null or state_name() == "disabled":
		return
	var d := global_position.distance_to(at)
	if d > radius * data.hearing * (1.0 if kind == &"umpan" else Game.enemy_sense_factor()):
		return
	if attack_kit.on_noise(at, radius, kind):
		return
	if kind == &"alarm":
		# Alarm HELIX hanya dimengerti mesin; mutan hanya mendengarnya sebagai suara keras.
		if hunting():
			return
		if data.family == "mutan":
			change("investigate", {"at": at, "heard": true})
			return
		senses.last_seen = at
		senses.since_seen = 0.6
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
	var factor := attack_kit.hit_factor(info)
	if factor < 0.2:
		_deflect(info, factor)
		return false
	var fit: float = 1.0 if info.get("abyss", false) else Game.weapon_match(data.family)
	dmg *= factor * fit
	var sneak := not hunting() and state_name() != "disabled"
	if sneak:
		dmg *= 2.0
	elif state_name() == "disabled":
		dmg *= 1.35
	health -= dmg
	stun += float(info.get("stun", 0.0)) * (1.0 - data.stun_resist) * fit
	_flash = 1.0
	_bar = 3.0
	_jolt = 0.2
	_shader("flash", 1.0)
	var heavy: bool = info.get("heavy", false)
	knock = (global_position - from).normalized() * float(info.knockback) * (1.0 - data.knockback_resist)
	var at := hurtbox.global_position + Vector2(0, -8 if not data.flying else -22)
	Fx.spawn("hit_big" if heavy or sneak or factor > 1.2 else "hit", at)
	if data.family == "helix":
		Sound.play("kena_kuat" if heavy else "kena%d" % randi_range(1, 2))
	else:
		Sound.play("kena_daging%d" % randi_range(1, 2), 2.0 if heavy else 0.0)
		Fx.spawn("getah", at)
	attack_kit.on_hit(info)
	if Game.weapon == &"tongkat_kejut" and not info.get("abyss", false):
		Fx.spawn("zap", at)
		Sound.play("setrum", -8.0)
	if sneak:
		Events.toast.emit(tr("ui.serangan_senyap"), &"")
	if health <= 0.0:
		change("disabled", {"destroyed": true})
	elif stun >= 1.0:
		stun = 0.0
		change("disabled", {"time": 1.7})
	elif state_name() in ["patrol", "investigate", "return", "search"]:
		senses.awareness = 1.0
		senses.last_seen = from
		change("alert", {"quick": true})
	elif state_name() == "call":
		change("recover", {"time": 0.5})
	elif _should_flee():
		_fled = true
		change("retreat")
	elif heavy and state_name() == "attack" and not attack_kit.committed:
		change("recover", {"time": 0.5})
	return true


## Musuh biasa yang terluka parah mundur sekali. Yang besar dan yang tidak bisa bergerak tidak.
func _should_flee() -> bool:
	return not _fled and not data.elite and data.patrol_speed > 0.0 and health < data.health * 0.3 and data.health > 25.0 and state_name() in ["chase", "surround", "recover"] and Game.difficulty > Game.Difficulty.STORY


## Boleh memanggil kawan: sendirian, baru melihat pemain, dan ada kawan yang belum tahu.
func may_call() -> bool:
	return _called <= 0.0 and data.patrol_speed > 0.0 and not data.elite and data.health > 20.0 and not near_player(80.0) and Router.world.robots.idle_near(self, 430.0) > 0 and Router.world.robots.hunters() <= 1


func called() -> void:
	_called = 16.0


## Pukulan mengenai perisai atau zirah.
func _deflect(info: Dictionary, factor: float) -> void:
	health = maxf(health - float(info.damage) * factor, 1.0)
	_flash = 0.35
	_bar = 3.0
	Fx.spawn("hit", global_position + (info.from - global_position).normalized() * (data.body_radius + 4.0) + Vector2(0, -14))
	Sound.play("tangkis")
	if ("relays" in attack_kit or "nests" in attack_kit) and not _told:
		_told = true
		Events.toast.emit(tr("ui.kebal_pelindung"), &"i_perisai")
	attack_kit.on_hit(info)
	if state_name() in ["patrol", "investigate", "return", "search"]:
		senses.awareness = 1.0
		senses.last_seen = info.from
		change("alert", {"quick": true})


## Pulsa listrik: mesin lumpuh, hibrida tersendat, mutan tidak terpengaruh.
func emp(time: float) -> void:
	if dead:
		return
	if data.family == "mutan":
		Events.toast.emit(tr("ui.kebal_emp"), &"")
		return
	_flash = 1.0
	veiled = false
	change("disabled", {"time": time * (1.0 - data.stun_resist * 0.5) * (0.7 if data.family == "hibrida" else 1.0)})


## Panas dan cahaya suar: menyakiti jaringan hidup, tidak berarti bagi mesin.
func burn(damage: float, time: float) -> void:
	if dead or data.family == "helix":
		return
	var k := 1.0 if data.family == "mutan" else 0.6
	veiled = false
	health -= damage * k
	_flash = 1.0
	_bar = 3.0
	if health <= 0.0:
		change("disabled", {"destroyed": true})
	else:
		change("disabled", {"time": time * k})


func heal(amount: float) -> void:
	health = minf(health + amount, data.health)
	_bar = 2.0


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
	var y := -data.tall
	var half := 22.0 if data.elite else 13.0
	draw_rect(Rect2(-half, y, half * 2.0, 5), Color(0.07, 0.08, 0.11))
	draw_rect(Rect2(1.0 - half, y + 1, half * 2.0 - 2.0, 3), Color(0.24, 0.10, 0.14))
	draw_rect(Rect2(1.0 - half, y + 1, (half * 2.0 - 2.0) * clampf(health / data.health, 0.0, 1.0), 3), Color(0.89, 0.27, 0.27))
