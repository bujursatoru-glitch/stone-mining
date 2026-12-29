extends PlayerState
## Tendril Blade: tiga sabetan lengan-pedang. Lebih jauh dan lebih lebar daripada pukulan tongkat; sabetan ketiga membelah sekitar.

## [frame aktif mulai, habis, boleh sambung, dorongan, pengali damage]
const MOVES := [[2, 4, 4, 150.0, 1.0], [2, 4, 4, 150.0, 1.0], [2, 5, 5, 230.0, 1.7]]

var _n := 0
var _swung := false


func enter(arg := {}) -> void:
	_n = arg.get("n", 0)
	_swung = false
	PlayerActions.aim_assist(p, 130.0 if Game.stage() >= 2 else 92.0)
	p.velocity *= 0.3
	p.play("attack%d" % (_n + 1))


func exit() -> void:
	p.hitbox.deactivate()


func tick(delta: float) -> void:
	var f := p.sprite.frame
	var m: Array = MOVES[_n]
	p.accelerate(Vector2.ZERO, delta)
	if f >= m[0] and not _swung:
		_swung = true
		var d := p.dir_vector()
		p.velocity = d * float(m[3])
		var wide := _n == 2 and p.abyss.overdrive > 0.0
		p.hitbox.set_circle(50.0 if wide else (30.0 if _n < 2 else 36.0), (Vector2.ZERO if wide else d * 32.0) + Vector2(0, -13))
		Fx.spawn(["abs_slash1", "abs_slash2", "abs_thrust"][_n], p.global_position + Vector2(0, -16) + d * 6.0, d.angle(), false, Color.WHITE, 1.0 if _n < 2 else 1.15)
		if _n == 2:
			Fx.spawn("abs_ledak" if wide else "slam", p.global_position + d * (0.0 if wide else 34.0), 0.0, true, Color.WHITE, 0.75)
			Events.shake.emit(0.26)
		Sound.play("abs_sabet%d" % (1 + _n % 2), 2.0 if _n == 2 else 0.0)
		Game.energy = maxf(Game.energy - Abyss.COST.rend, 0.0)
		Game.destabilize(Abyss.STRAIN.rend)
		p.hitbox.activate({"damage": p.abyss.damage() * m[4], "stun": [0.12, 0.12, 0.34][_n], "knockback": 250.0 if _n == 2 else 120.0, "from": p.global_position, "heavy": _n == 2, "source": p, "abyss": true})
	if f >= m[1]:
		p.hitbox.deactivate()
	if f >= m[2]:
		if p.take_press("dodge") and AbyssActions.rift(p):
			return
		if p.take_press("gadget") and AbyssActions.guard(p):
			return
		if p.take_press("attack"):
			p.change("rend", {"n": (_n + 1) % 3})
			return
		if p.take_press("heavy") and AbyssActions.lash(p):
			return
	if not p.sprite.is_playing():
		p.change("move" if p.move_input() != Vector2.ZERO else "idle")
