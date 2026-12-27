extends PlayerState
## Kombo tiga pukulan: ayun, balas ayun, tusuk. Tekan lagi di ujung ayunan untuk menyambung.

## [frame aktif mulai, frame aktif habis, frame boleh sambung, dorongan maju, pengali damage]
const MOVES := [[2, 4, 4, 95.0, 1.0], [2, 4, 4, 95.0, 1.05], [2, 4, 5, 190.0, 1.5]]

var _n := 0
var _swung := false


func enter(arg := {}) -> void:
	_n = arg.get("n", 0)
	_swung = false
	PlayerActions.aim_assist(p, 62.0)
	p.velocity = p.velocity * 0.25
	p.play("attack%d" % (_n + 1))
	p.regen_wait = 0.4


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
		if _n < 2:
			p.hitbox.set_circle(21.0, d * 21.0 + Vector2(0, -13))
			Fx.spawn("slash%d" % (_n + 1), p.global_position + Vector2(0, -16) + d * 3.0, d.angle())
			Sound.play("ayun%d" % (_n + 1))
		else:
			p.hitbox.set_box(Vector2(46, 22), d * 27.0 + Vector2(0, -13), d.angle())
			Fx.spawn("thrust", p.global_position + Vector2(0, -16) + d * 4.0, d.angle())
			Sound.play("ayun2", 2.0)
		var boost := 1.6 if p.counter > 0.0 else 1.0
		if boost > 1.0:
			p.counter = 0.0
			Fx.spawn("glint", p.global_position + d * 24.0 + Vector2(0, -14))
		p.hitbox.activate({"damage": Game.weapon_damage() * m[4] * boost, "stun": Game.weapon_stun() * (1.4 if _n == 2 else 1.0), "knockback": 210.0 if _n == 2 else 110.0, "from": p.global_position, "heavy": false, "source": p})
	if f >= m[1]:
		p.hitbox.deactivate()
	if f >= m[2]:
		if p.take_press("dodge") and PlayerActions.dodge(p):
			return
		if _n < 2 and p.take_press("attack"):
			p.change("attack", {"n": _n + 1})
			return
		if p.take_press("heavy") and PlayerActions.heavy(p, _n > 0):
			return
	if not p.sprite.is_playing():
		p.change("move" if p.move_input() != Vector2.ZERO else "idle")
