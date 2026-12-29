extends BossPattern
## Cermin Hook Lash: sulur lurus yang menyeret pemain. Menangkisnya dengan Abyss Guard menyeret ia sendiri dan membukanya.

const WINDUP := 0.7

var _dir := Vector2.DOWN
var _hit := false


func enter() -> void:
	_hit = false
	b.velocity = Vector2.ZERO
	_dir = (b.prey().global_position - b.global_position).normalized()
	b.face(_dir)
	b.play("lash", 0.5, true)
	b.telegraph.line(b.global_position, 260.0, 22.0, _dir.angle(), WINDUP)
	Sound.play("abs_tahap", -6.0)


func tick(t: float, _delta: float) -> bool:
	if t >= WINDUP and not _hit:
		_hit = true
		b.play("attack3", 1.2, true)
		Sound.play("abs_cambuk", 2.0)
		var p := b.prey()
		var to := p.global_position - b.global_position
		Tendril.shoot(b, b.global_position + _dir * 260.0)
		if to.dot(_dir) > 0.0 and to.dot(_dir) < 275.0 and absf(to.cross(_dir)) < 20.0:
			if p.abyss.ward > 0.0:
				p.take_hit({"damage": 12.0, "knockback": 0.0, "from": b.global_position, "source": b})
				b.run("stun", {"time": 3.4})
				return false
			if p.take_hit({"damage": 12.0, "knockback": -minf(to.length() * 3.4, 620.0), "from": b.global_position, "heavy": true, "source": b}):
				b.run("claw")
				return false
	return t > WINDUP + 0.8
