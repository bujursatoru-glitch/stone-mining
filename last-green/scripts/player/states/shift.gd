extends PlayerState
## Berubah wujud: ABYSS menyelimuti Sam, atau ditarik kembali. Bila tenaga habis, tubuh Sam ambruk sebentar.

var _beast := false
var _forced := false
var _done := false
var _t := 0.0


func enter(arg := {}) -> void:
	_beast = arg.get("beast", true)
	_forced = arg.get("forced", false)
	_done = false
	_t = 0.0
	p.velocity *= 0.2
	p.invulnerable = maxf(p.invulnerable, 0.75 if _beast else 0.35)
	if _beast:
		p.play("transform")
		Sound.play("abs_ubah")
		Events.shake.emit(0.24)
	else:
		p.abyss.put(false)
		Fx.spawn("abs_ubah", p.global_position + Vector2(0, -18))
		Sound.play("abs_kembali")
		if _forced:
			p.play("exhaust")
			Events.toast.emit(tr("ui.abyss_padam"), &"i_abyss")
		else:
			p.sprite.play("transform_" + Player.DIRS[p.facing], -1.7, true)


func tick(delta: float) -> void:
	_t += delta
	p.accelerate(Vector2.ZERO, delta)
	if _beast:
		if p.sprite.frame >= 4 and not _done:
			_done = true
			Fx.spawn("abs_ubah", p.global_position + Vector2(0, -20), 0.0, false, Color.WHITE, 1.25)
			Fx.spawn("abs_ledak", p.global_position, 0.0, true, Color.WHITE, 0.7)
			Events.shake.emit(0.4)
			Events.flash.emit(Color(0.7, 0.05, 0.1, 0.25))
			Settings.vibrate(80, 0.7)
			p.make_noise(p.global_position, 170.0, &"pukul")
			for r in AbyssActions.robots(p):  # ledakan sulur mendorong yang terlalu dekat
				if r.is_targetable() and not r.data.elite and r.near_player(64.0):
					r.knock = (r.global_position - p.global_position).normalized() * 230.0 * (1.0 - r.data.knockback_resist)
		if not p.sprite.is_playing() or _t > 1.2:
			p.abyss.put(true)
			p.change("idle")
	elif _forced:
		if _t > 1.5 or (_t > 0.8 and p.move_input() != Vector2.ZERO):
			p.change("idle")
	elif not p.sprite.is_playing() or _t > 0.7:
		p.change("idle")


func exit() -> void:
	# Bila terpotong setelah ledakan sulur, wujudnya tetap jadi.
	if _beast and _done and not p.abyss.on and Game.health > 0.0:
		p.abyss.put(true)
