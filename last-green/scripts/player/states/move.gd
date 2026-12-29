extends PlayerState
## Jalan dan lari. Kecepatan animasi mengikuti kecepatan badan, jadi kaki tidak meluncur.

const TURN_SPEED := 110.0

var _turn := 0.0


func enter(_arg := {}) -> void:
	_turn = 0.0


func tick(delta: float) -> void:
	if PlayerActions.start(p):
		return
	var v := p.move_input()
	if v == Vector2.ZERO:
		p.accelerate(Vector2.ZERO, delta)
		if p.velocity.length() < 24.0:
			p.change("idle")
		return
	# Balik arah saat berlari: rem sejenak.
	if _turn > 0.0:
		_turn -= delta
		p.accelerate(Vector2.ZERO, delta)
		if _turn > 0.0:
			return
	elif p.velocity.length() > TURN_SPEED and v.normalized().dot(p.velocity.normalized()) < -0.6:
		_turn = 0.10
		p.face(v)
		p.play("turn")
		Fx.spawn("dust_s", p.global_position)
		return
	p.face(v)
	var run := p.wants_run()
	var speed := (Player.RUN if run else Player.WALK) * (0.88 if Game.stamina_cap() < 65.0 else 1.0) * (0.5 if p.slow > 0.0 else 1.0) * p.abyss.speed()
	p.accelerate(v.normalized() * speed, delta)
	var now := p.velocity.length()
	if now > Player.WALK * 1.3:
		p.play("run", clampf(now / Player.RUN, 0.6, 1.2), false)
	else:
		p.play("walk", clampf(now / Player.WALK, 0.5, 1.4), false)
