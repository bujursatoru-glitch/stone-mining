extends PlayerState
## Raungan ABYSS: Predator Sense (membaca letak dan jejak ancaman) atau Overdrive (kekuatan penuh, Instability melonjak).

var _kind := "sense"
var _done := false


func enter(arg := {}) -> void:
	_kind = arg.get("kind", "sense")
	_done = false
	p.velocity *= 0.2
	p.play("roar", 1.6 if _kind == "sense" else 1.0)
	p.invulnerable = maxf(p.invulnerable, 0.5)


func tick(delta: float) -> void:
	p.accelerate(Vector2.ZERO, delta)
	if p.sprite.frame >= 2 and not _done:
		_done = true
		if _kind == "sense":
			p.abyss.sense = 9.0 if Game.skill("mata_tajam") else 7.0
			Fx.spawn("abs_indra", p.global_position, 0.0, true)
			Sound.play("abs_indra")
		else:
			p.abyss.overdrive = 8.0
			Fx.spawn("abs_ledak", p.global_position, 0.0, true)
			Fx.spawn("abs_ubah", p.global_position + Vector2(0, -20), 0.0, false, Color.WHITE, 1.4)
			Sound.play("abs_ledak")
			Events.shake.emit(0.6)
			p.make_noise(p.global_position, 320.0, &"pukul")
			for r in AbyssActions.foes(p):
				if r.global_position.distance_to(p.global_position) < 110.0 + r.aim_radius():
					r.take_hit({"damage": p.abyss.damage() * 0.8, "stun": 0.7, "knockback": 320.0, "from": p.global_position, "heavy": true, "source": p, "abyss": true})
	if not p.sprite.is_playing():
		p.change("idle")
