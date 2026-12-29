extends PlayerState
## Abyss Guard: sulur menutup badan sebentar. Tepat waktu = musuh goyah. Tahan tombolnya untuk bertahan lebih lama.

var _t := 0.0


func enter(_arg := {}) -> void:
	_t = 0.0
	PlayerActions.aim_assist(p, 90.0)
	p.velocity *= 0.3
	p.play("guard")
	p.abyss.ward = 0.7
	p.abyss.ward_age = 0.0
	Sound.play("abs_perisai")
	Fx.spawn("abs_guard", p.global_position + Vector2(0, -14), 0.0, false, Color(1, 1, 1, 0.7), 0.8)


func exit() -> void:
	p.abyss.ward = 0.0


func tick(delta: float) -> void:
	_t += delta
	p.accelerate(Vector2.ZERO, delta)
	var held := Input.is_action_pressed("gadget") or TouchControls.guard
	if held and _t > 0.4 and _t < 2.2 and Game.energy > 1.0:
		p.abyss.ward = maxf(p.abyss.ward, 0.12)
		Game.energy = maxf(Game.energy - 9.0 * delta, 0.0)
	if p.abyss.ward <= 0.0:
		p.change("move" if p.move_input() != Vector2.ZERO else "idle")
		return
	if _t > 0.25 and p.take_press("attack"):
		p.change("rend", {"n": 2})
	elif _t > 0.25 and p.take_press("dodge"):
		AbyssActions.rift(p)
