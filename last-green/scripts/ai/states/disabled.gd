extends RobotState
## Lumpuh sementara (goyah, EMP) atau hancur untuk seterusnya.

var _t := 0.0
var _destroyed := false
var _arc := 0.0
var _boom := false


func enter(arg := {}) -> void:
	_destroyed = arg.get("destroyed", false)
	_t = arg.get("time", 1.5)
	_arc = 0.0
	_boom = false
	r.telegraph.stop()
	r.hitbox.deactivate()
	r.emote.visible = false
	if _destroyed:
		r.dead = true
		_t = 0.55
		r.play("disabled", 1.0, true)
	else:
		r.play("hurt", 0.5, true)
		if r.data.family == "helix":
			r._shader("off", 1.0)
			Sound.play_at("setrum", r.global_position)
		else:
			Sound.play_at("mutan_sakit", r.global_position)


func exit() -> void:
	r._shader("off", 0.0)


func tick(delta: float) -> void:
	r.stop_moving(delta)
	_t -= delta
	_arc -= delta
	if _arc <= 0.0 and not _boom and r.data.family != "mutan":
		_arc = 0.34
		Fx.spawn("stun", r.hurtbox.global_position + Vector2(randf_range(-5, 5), -12))
	if not _destroyed:
		if _t <= 0.0:
			# Sadar kembali: hanya ingat tempat terakhir pemain terlihat, bukan letaknya sekarang.
			if not r.senses.last_seen.is_finite():
				r.senses.last_seen = r.global_position
			if r.senses.see_now():
				r.change("chase")
			else:
				r.senses.since_seen = maxf(r.senses.since_seen, 1.0)
				r.change("investigate", {"at": r.senses.last_seen, "lost": true})
		return
	if _t <= 0.0 and not _boom:
		_boom = true
		_t = 3.2
		var at := r.global_position + Vector2(0, -10)
		if r.data.family == "mutan":
			Fx.spawn("spora", at)
			Fx.spawn("getah", at + Vector2(0, -6))
			Sound.play_at("mutan_mati", at)
			Events.noise.emit(at, 90.0, &"pukul")
		else:
			Fx.spawn("boom", at)
			Fx.spawn("smoke", at + Vector2(0, -8))
			Sound.play_at("meledak", at, -2.0)
			Events.shake.emit(0.32)
			Events.noise.emit(at, 170.0, &"ledakan")
		r._shader("off", 1.0)
		r.attack_kit.on_destroyed()
		r.drop_loot()
		Game.stats.robot += 1
		Events.robot_destroyed.emit(r.data.id, r.global_position)
	elif _boom:
		if _t < 0.8:
			r.sprite.modulate.a = maxf(_t / 0.8, 0.0)
			r.shadow.visible = false
		if _t <= 0.0:
			Router.world.robots.release(r)
