extends PlayerState
## Hantaman kuat: ancang-ancang jelas, area luas, pemulihan panjang. Paling ampuh membuat robot goyah.

var _done := false
var _finisher := false


func enter(arg := {}) -> void:
	_done = false
	_finisher = arg.get("finisher", false)
	PlayerActions.aim_assist(p, 70.0)
	p.velocity *= 0.2
	p.play("heavy", 1.35 if _finisher else 1.0)
	Sound.play("ayun_kuat", -4.0)


func exit() -> void:
	p.hitbox.deactivate()


func tick(delta: float) -> void:
	p.accelerate(Vector2.ZERO, delta)
	var f := p.sprite.frame
	if f >= 4 and not _done:
		_done = true
		var d := p.dir_vector()
		var at := p.global_position + d * 26.0
		p.hitbox.set_circle(30.0, d * 25.0 + Vector2(0, -6))
		p.hitbox.activate({"damage": Game.weapon_damage() * 2.3 * (1.6 if p.counter > 0.0 else 1.0), "stun": Game.weapon_stun() + (0.75 if _finisher else 0.55), "knockback": 260.0, "from": p.global_position, "heavy": true, "source": p})
		Fx.spawn("slam", at, 0.0, true, Color.WHITE, 0.8)
		Fx.spawn("dust", at)
		Fx.crack(at)
		Sound.play("kena_kuat", -5.0)
		Events.shake.emit(0.3)
		p.make_noise(at, 190.0, &"pukul")
		p.counter = 0.0
	if f >= 6:
		p.hitbox.deactivate()
		if p.take_press("dodge") and PlayerActions.dodge(p):
			return
	if not p.sprite.is_playing():
		p.change("move" if p.move_input() != Vector2.ZERO else "idle")
