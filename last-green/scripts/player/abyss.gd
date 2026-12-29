class_name Abyss
extends Node
## Wujud ABYSS milik Sam: tenaga, Instability, tantangan kendali (Override), kehilangan kendali (Blackout), dan indra pemangsa.
## Gerakannya sendiri ada di scripts/player/states/ (shift, rend, lash, rift, ward, surge, frenzy).

const RIM := preload("res://shaders/abyss.gdshader")
const HUMAN := preload("res://assets/characters/player.tres")
const BEAST := preload("res://assets/characters/abyss.tres")
const HUMAN_AT := Vector2(-48, -62)
const BEAST_AT := Vector2(-64, -84)
const DRAIN := 3.0
const HOLD := 0.35  ## menahan tombol selama ini dalam wujud manusia = cambuk sebagian
const COST := {"rend": 1.0, "lash": 8.0, "rift": 8.0, "ward": 9.0, "sense": 12.0, "overdrive": 6.0, "partial": 9.0}
const STRAIN := {"rend": 0.3, "lash": 1.3, "rift": 1.0, "ward": 0.7, "sense": 1.6, "overdrive": 16.0, "partial": 1.4}
const CHALLENGE := ["attack", "dodge", "interact"]
const CHALLENGE_TIME := [3.2, 2.6, 2.2, 1.9]

var _rim := ShaderMaterial.new()
var p: Player
var on := false
var sense := 0.0  ## sisa detik Predator Sense
var overdrive := 0.0
var ward := 0.0  ## sisa detik Abyss Guard aktif
var ward_age := 0.0
var want := ""  ## tombol yang harus ditekan saat ABYSS mencoba mengambil alih
var want_time := 0.0
var _next := 11.0  ## detik sampai percobaan berikutnya
var _warn := 0.0
var _held := -1.0
var _ghost := 0.0
var _whisper := 8.0
var _marks := 0.0


func _ready() -> void:
	name = "Abyss"
	Events.robot_destroyed.connect(_on_kill)
	Events.dialogue_started.connect(func() -> void:
		if on or p.state_name() in ["shift", "frenzy"]:
			put(false)
			p.change("idle"))


static func unlocked() -> bool:
	return Game.has_abyss()


## Mengganti gambar dan badan seketika (tanpa animasi).
func put(beast: bool) -> void:
	if beast == on:
		return
	on = beast
	_rim.shader = RIM
	p.sprite.sprite_frames = BEAST if on else HUMAN
	p.sprite.material = _rim if on else null
	p.sprite.offset = BEAST_AT if on else HUMAN_AT
	p.sprite.self_modulate = Color.WHITE
	p.shadow.texture = Fx.FRAMES.get_frame_texture("shadow_l" if on else "shadow_m", 0)
	p.shadow.scale = Vector2(0.72, 0.72) if on else Vector2.ONE
	if on:
		Game.stats.wujud += 1
	else:
		overdrive = 0.0
		ward = 0.0
		p.sprite.modulate = Color.WHITE
		_stop_challenge()
	p.play("idle")
	Events.abyss_changed.emit(on)


## Membayar tenaga untuk satu kekuatan. false bila tidak cukup.
func pay(skill: String) -> bool:
	var c: float = COST[skill]
	if Game.energy < c:
		Events.toast.emit(tr("ui.tenaga_habis"), &"i_abyss")
		Sound.play("ui_gagal", -6.0)
		return false
	Game.energy -= c
	Game.destabilize(STRAIN[skill])
	return true


func damage() -> float:
	return Game.abyss_damage() * (1.6 if overdrive > 0.0 else 1.0)


func speed() -> float:
	return (1.18 if on else 1.0) * (1.15 if overdrive > 0.0 else 1.0)


func shift() -> bool:
	if not unlocked():
		return false
	if not on and Game.energy < 15.0:
		Events.toast.emit(tr("ui.tenaga_habis"), &"i_abyss")
		return false
	if not on and Router.world and Router.world.level and Router.world.level.is_safe() and not Router.world.in_danger():
		Events.toast.emit(tr("ui.jangan_di_sini"), &"i_abyss")
		return false
	p.change("shift", {"beast": not on})
	return true


# ---------------------------------------------------------------- tiap bingkai
func tick(delta: float) -> void:
	if not unlocked():
		return
	_button(delta)
	sense = maxf(sense - delta, 0.0)
	ward = maxf(ward - delta, 0.0)
	ward_age += delta
	_whisper -= delta
	if _whisper <= 0.0:
		_whisper = randf_range(9.0, 17.0) / maxf(Game.stage(), 1.0)
		if Game.stage() >= 1:
			Sound.play("abs_bisik", -16.0 + Game.stage() * 3.0)
	if on:
		_tick_beast(delta)
	else:
		Game.energy = minf(Game.energy + (1.5 if Router.world.robots.threat() < 1.0 else 0.8) * delta, Game.ENERGY_MAX)
		Game.settle(delta)
	if Game.stage() >= 4 and p.state_name() not in ["frenzy", "dead"] and p.control:
		_stop_challenge()
		p.change("frenzy", {"blackout": true})


func _tick_beast(delta: float) -> void:
	var st := Game.stage()
	var k := (1.5 if st >= 2 else 1.0) * (0.8 if Game.skill("inang") else 1.0)
	if overdrive > 0.0:
		overdrive -= delta
		k *= 1.7
		Game.destabilize(2.4 * delta)
		p.sprite.modulate = Color(1.35, 0.9, 0.9) if fmod(overdrive, 0.24) < 0.12 else Color(1.1, 0.95, 0.95)
		if overdrive <= 0.0:
			p.sprite.modulate = Color.WHITE
	Game.energy = maxf(Game.energy - DRAIN * k * delta, 0.0)
	Game.destabilize((0.95 + _nearby()) * delta)
	_ghost -= delta
	if _ghost <= 0.0 and p.velocity.length() > 90.0 and Settings.effects() > Settings.Graphics.LOW:
		_ghost = 0.11
		Fx.spawn("abs_jejak", p.global_position + Vector2(0, -12), 0.0, true)
	if Game.energy <= 0.0 and p.state_name() in ["idle", "move"]:
		p.change("shift", {"beast": false, "forced": true})
		return
	if st >= 3 and want == "" and p.state_name() in ["idle", "move", "rend"] and p.control:
		_next -= delta
		if _next <= 0.6 and _warn <= 0.0:
			_warn = 1.0
			Sound.play("abs_detak", 0.0)
			Events.flash.emit(Color(0.75, 0.05, 0.1, 0.3))
			Settings.vibrate(90, 0.6)
		if _next <= 0.0:
			_challenge()
	elif want != "":
		want_time -= delta
		if want_time <= 0.0:
			_lose()


## Kedekatan dengan sumber mutasi membuat ABYSS gelisah.
func _nearby() -> float:
	var k := 0.6 if Game.exposure > 20.0 else 0.0
	for id: String in Router.world.robots.active:
		var r: Robot = Router.world.robots.active[id]
		if not r.dead and r.data.family != "helix" and r.near_player(120.0):
			return k + 0.5
	return k


## Tombol ABYSS: ketuk untuk berubah wujud, tahan (wujud manusia) untuk mencambuk dengan satu lengan.
func _button(delta: float) -> void:
	var down := p.control and (TouchControls.abyss or Input.is_action_pressed("abyss"))
	if down:
		if _held == -1.0:
			_held = 0.0
		elif _held >= 0.0:
			_held += delta
			if _held >= HOLD and not on:
				_held = -2.0  # sudah dipakai; tunggu dilepas
				if p.state_name() in ["idle", "move", "attack"] and pay("partial"):
					p.change("lash", {"partial": true})
	else:
		if _held >= 0.0 and p.state_name() in ["idle", "move", "attack", "rend"] and p.control:
			shift()
		_held = -1.0


# ---------------------------------------------------------------- Override
func _challenge() -> void:
	want = CHALLENGE[randi() % CHALLENGE.size()]
	want_time = CHALLENGE_TIME[clampi(Game.difficulty, 0, 3)] * (1.3 if Game.skill("jangkar") else 1.0)
	Events.abyss_challenge.emit(want, want_time)


## Dipanggil Player.press. Mengembalikan true bila tekanan itu dipakai untuk melawan ABYSS.
func resist(action: String) -> bool:
	if want == "":
		return false
	if action == want:
		_stop_challenge()
		Game.destabilize(-6.0)
		Fx.spawn("abs_guard", p.global_position + Vector2(0, -16))
		Sound.play("abs_tahan")
		Events.toast.emit(tr("ui.kendali_kembali"), &"i_abyss")
		return true
	want_time -= 0.4
	return true


func _lose() -> void:
	_stop_challenge()
	Game.destabilize(5.0)
	if Game.stage() < 4:
		p.change("frenzy", {"time": 1.5})


func _stop_challenge() -> void:
	_next = randf_range(9.0, 14.0)
	_warn = 0.0
	if want != "":
		want = ""
		Events.abyss_challenge.emit("", 0.0)


func _on_kill(_kind: StringName, at: Vector2) -> void:
	if on and at.distance_to(p.global_position) < 200.0:
		Game.energy = minf(Game.energy + (14.0 if Game.skill("inang") else 9.0), Game.ENERGY_MAX)


# ---------------------------------------------------------------- terluka
## Mengolah pukulan dalam wujud ABYSS. Mengembalikan pengali kerusakan; 0 = tertahan seluruhnya.
func absorb(info: Dictionary) -> float:
	if not on:
		return 1.0
	if ward > 0.0:
		var from: Vector2 = info.get("from", p.global_position + p.dir_vector())
		if absf(angle_difference((from - p.global_position).angle(), p.dir_vector().angle())) < deg_to_rad(115.0) or info.get("source") is Projectile:
			Game.energy = maxf(Game.energy - float(info.damage) * 0.2, 0.0)
			Fx.spawn("abs_guard", p.global_position + Vector2(0, -16))
			Sound.play("abs_tahan")
			Events.shake.emit(0.2)
			var src: Node = info.get("source")
			if ward_age < 0.26 and src is Robot and not (src as Robot).data.elite:
				Fx.hit_stop(0.08)
				(src as Robot).change("disabled", {"time": 1.3})
				Game.energy = minf(Game.energy + 8.0, Game.ENERGY_MAX)
			return 0.0
	return 0.55


## Titik kait terdekat di arah pandang (reruntuhan yang bisa dipakai menarik badan).
func anchor() -> Hook:
	var best: Hook = null
	var best_d := Hook.REACH
	for h: Hook in p.get_tree().get_nodes_in_group("kait"):
		var to := h.global_position - p.global_position
		if to.length() < best_d and to.normalized().dot(p.dir_vector()) > 0.55:
			best_d = to.length()
			best = h
	return best
