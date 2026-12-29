class_name Player
extends CharacterBody2D
## Pemain: menyatukan sprite, tabrakan, masukan, dan mesin keadaan. Aturan tiap gerakan ada di keadaan masing-masing.

signal died

const WALK := 78.0
const RUN := 142.0
const ACCEL := 900.0
const FRICTION := 1150.0
const DIRS := ["s", "se", "e", "ne", "n", "nw", "w", "sw"]
const BUFFER := 0.16

var facing := 0
var aim := Vector2.DOWN
var invulnerable := 0.0
var control := true  ## mati saat dialog atau cutscene
var state: PlayerState
var sensor: Area2D
var hitbox: Hitbox
var target: Interactable
var regen_wait := 0.0
var slow := 0.0  ## sisa detik kaki terjerat
var counter := 0.0  ## sisa detik balasan setelah menghindar sempurna
var abyss: Abyss
var _states: Dictionary = {}
var _buffer: Dictionary = {}
var _step_frame := -1
var _look_time := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow


func _ready() -> void:
	abyss = Abyss.new()
	abyss.p = self
	add_child(abyss)
	for n: PlayerState in $States.get_children():
		n.p = self
		_states[String(n.name).to_lower()] = n
	add_child(Hurtbox.create("pemain", self, 11.0, Vector2(0, -16)))
	hitbox = Hitbox.create("pemain")
	hitbox.landed.connect(_on_landed)
	add_child(hitbox)
	sensor = $Sensor
	shadow.texture = Fx.FRAMES.get_frame_texture("shadow_m", 0)
	change("idle")
	Events.player_spawned.emit(self)


func change(to: String, arg: Dictionary = {}) -> void:
	if state:
		state.exit()
	state = _states[to]
	state.enter(arg)


func state_name() -> String:
	return String(state.name).to_lower()


# ---------------------------------------------------------------- masukan
func _unhandled_input(event: InputEvent) -> void:
	for a: String in ["attack", "heavy", "dodge", "interact", "gadget"]:
		if event.is_action_pressed(a):
			press(a)
	for i in 3:
		if event.is_action_pressed("quick_%d" % (i + 1)):
			use_quick(i)


## Dipakai tombol sentuh dan keyboard. Tekanan disimpan sebentar supaya tetap terbaca di ujung animasi.
func press(action: String) -> void:
	if abyss.resist(action):
		return
	_buffer[action] = BUFFER


func take_press(action: String) -> bool:
	if control and float(_buffer.get(action, 0.0)) > 0.0:
		_buffer[action] = 0.0
		return true
	return false


func move_input() -> Vector2:
	if not control:
		return Vector2.ZERO
	var v := TouchControls.vector if TouchControls.vector != Vector2.ZERO else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return v.limit_length(1.0)


func wants_run() -> bool:
	return move_input().length() > 0.72 and not Input.is_action_pressed("walk")


# ---------------------------------------------------------------- gerak
func face(v: Vector2) -> void:
	if v.length_squared() < 0.0001:
		return
	aim = v.normalized()
	# 0 = selatan, lalu berlawanan arah jarum jam: tenggara, timur, timur laut, ...
	facing = posmod(roundi((PI / 2.0 - v.angle()) / (PI / 4.0)), 8)


func dir_vector() -> Vector2:
	return Vector2.from_angle(PI / 2.0 - facing * PI / 4.0)


func play(anim: String, speed := 1.0, from_start := true) -> void:
	var full := "%s_%s" % [anim, DIRS[facing]]
	if not sprite.sprite_frames.has_animation(full):  # wujud ABYSS tidak punya semua gerakan manusia
		full = "idle_%s" % DIRS[facing]
	if sprite.animation == full and not from_start:
		sprite.speed_scale = speed
		if not sprite.is_playing():
			sprite.play(full)
		return
	var keep := not from_start and String(sprite.animation).begins_with(anim + "_")
	var f := sprite.frame
	var fp := sprite.frame_progress
	sprite.play(full, speed)
	if keep:
		sprite.set_frame_and_progress(f, fp)
	else:
		_step_frame = -1


func accelerate(goal: Vector2, delta: float) -> void:
	velocity = velocity.move_toward(goal, (ACCEL if goal != Vector2.ZERO else FRICTION) * delta)


func spend(amount: float) -> bool:
	if Game.stamina < minf(amount, 6.0):
		Events.toast.emit(tr("ui.stamina_habis"), &"i_petir")
		return false
	Game.stamina = maxf(Game.stamina - amount, 0.0)
	regen_wait = 0.55
	return true


func _physics_process(delta: float) -> void:
	for k: String in _buffer:
		_buffer[k] = float(_buffer[k]) - delta
	invulnerable = maxf(invulnerable - delta, 0.0)
	slow = maxf(slow - delta, 0.0)
	counter = maxf(counter - delta, 0.0)
	regen_wait -= delta
	var fast := velocity.length() > WALK * 1.25
	Game.tick_survival(delta, fast)
	if regen_wait <= 0.0:
		Game.stamina = minf(Game.stamina + Game.stamina_regen() * delta, Game.stamina_cap())
	abyss.tick(delta)
	state.tick(delta)
	move_and_slide()
	_steps()
	_look_time -= delta
	if _look_time <= 0.0:
		_look_time = 0.1
		_find_target()
	sprite.self_modulate.a = 1.0 if invulnerable <= 0.0 or state_name() in ["dodge", "rift", "shift", "surge", "frenzy"] or fmod(invulnerable, 0.14) > 0.05 else 0.45


func _steps() -> void:
	var anim := String(sprite.animation)
	if not (anim.begins_with("walk") or anim.begins_with("run")) or velocity.length() < 20.0:
		return
	var f := sprite.frame
	if f != _step_frame and (f == 0 or f == 4):
		var running_now := anim.begins_with("run")
		var ground := Router.world.level.surface_at(global_position) if Router.world and Router.world.level else "beton"
		Sound.step(ground, -9.0 if running_now else -15.0)
		if running_now:
			Fx.spawn("dust_s", global_position - velocity.normalized() * 6.0)
			make_noise(global_position, 105.0, &"langkah")
		else:
			make_noise(global_position, 34.0, &"langkah")
	_step_frame = f


# ---------------------------------------------------------------- interaksi
func _find_target() -> void:
	sensor.position = dir_vector() * 13.0 + Vector2(0, -4)
	var best: Interactable = null
	var best_score := INF
	if control and not Router.busy:
		for a in sensor.get_overlapping_areas():
			var i := a as Interactable
			if i == null or not i.can_interact():
				continue
			var to := i.focus_point() - global_position
			var score := to.length() - dir_vector().dot(to.normalized()) * 14.0 - i.rank * 30.0
			if score < best_score:
				best_score = score
				best = i
	if best != target:
		if is_instance_valid(target):
			target.set_focus(false)
		target = best
		if target:
			target.set_focus(true)
		Events.interact_target_changed.emit(target)


func use_quick(i: int) -> void:
	if not control:
		return
	if abyss.on:
		AbyssActions.quick(self, i)
	elif state_name() in ["idle", "move"]:
		use_item(Game.quick[i])


func use_item(id: StringName) -> void:
	if id == &"":
		return
	if abyss.on:
		Events.toast.emit(tr("ui.kembali_dulu"), &"i_abyss")
		return
	if DB.item(id).category == ItemData.Category.GADGET:
		Game.gadget = id
		Events.inventory_changed.emit()
		press("gadget")
	elif Game.can_use(id):
		change("use", {"item": id})
	else:
		Events.toast.emit(tr("ui.belum_perlu"), &"")


## Suara dari pemain. Hujan dan guntur meredamnya; keahlian "langkah ringan" juga.
func make_noise(at: Vector2, radius: float, kind: StringName) -> void:
	var r := radius * Weather.hearing_factor()
	if kind == &"langkah" and Game.skill("langkah_ringan"):
		r *= 0.7
	Game.noise = clampf(maxf(Game.noise, r / 190.0), 0.0, 1.0)
	Events.noise.emit(at, r, kind)


# ---------------------------------------------------------------- terluka
func take_hit(info: Dictionary) -> bool:
	if invulnerable > 0.0 and state_name() == "dodge" and counter <= 0.0 and info.get("source") is Node:
		# Menghindar tepat waktu: sekejap gerak lambat dan pukulan berikutnya lebih keras.
		counter = 1.8 if Game.skill("langkah_balas") else 1.1
		Fx.spawn("glint", global_position + Vector2(0, -20))
		Sound.play("hindar")
		Fx.hit_stop(0.09)
		Settings.vibrate(25, 0.4)
	if invulnerable > 0.0 or state_name() == "dead" or not control:
		return false
	var k := abyss.absorb(info)
	if k <= 0.0:
		return false
	var dealt := Game.hurt(float(info.damage) * k)
	Sound.play("pemain_kena")
	Settings.vibrate(60)
	Events.shake.emit(0.42 if info.get("heavy", false) else 0.28)
	Events.flash.emit(Color(0.85, 0.16, 0.2, 0.2))
	Fx.spawn("hit", global_position + Vector2(0, -18))
	if Game.health <= 0.0:
		abyss.put(false)
		change("dead", info)
	elif state_name() == "frenzy" or (abyss.on and not info.get("heavy", false) and state_name() in ["rend", "lash", "surge"]):
		invulnerable = 0.45  # zirah ABYSS: pukulan ringan tidak memutus serangan
	else:
		change("hurt", info)
	return dealt > 0.0


func _on_landed(h: Hurtbox) -> void:
	var heavy: bool = hitbox.info.get("heavy", false)
	Fx.hit_stop(0.085 if heavy else 0.045)
	Events.shake.emit(0.34 if heavy else 0.16)
	Settings.vibrate(35 if heavy else 18, 0.35)
	make_noise(h.global_position, 150.0, &"pukul")
	if hitbox.info.get("abyss", false):
		Fx.spawn("abs_kena", h.global_position + Vector2(0, -14))
		Sound.play("abs_kena", -3.0)
		Game.energy = minf(Game.energy + 1.2, Game.ENERGY_MAX)
		return
	Game.use_weapon(0.9 if heavy else 0.5)
	if Game.skill("arus_balik") and h.receiver is Robot and (h.receiver as Robot).state_name() == "disabled":
		Game.stamina = minf(Game.stamina + 6.0, Game.stamina_cap())
	if Game.skill("demi_mereka") and Game.health < 45.0:
		Game.health = minf(Game.health + 1.5, 45.0)
