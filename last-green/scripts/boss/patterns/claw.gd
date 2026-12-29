extends BossPattern
## Cermin Tendril Blade: tiga sabetan maju. Kalau sabetan ketiganya meleset, ia kehilangan keseimbangan dan terbuka.

const STEP := 0.52
const WINDUP := 0.55

var _n := -1
var _dir := Vector2.DOWN
var _hp := 0.0


func enter() -> void:
	_n = -1
	_hp = Game.health
	b.velocity = Vector2.ZERO
	_aim()
	b.play("windup", 1.6, true)
	b.telegraph.cone(b.global_position, 78.0, deg_to_rad(58.0), _dir.angle(), WINDUP)
	Sound.play("abs_cambuk", -3.0)


func _aim() -> void:
	_dir = (b.prey().global_position - b.global_position).normalized()
	b.face(_dir)


func tick(t: float, delta: float) -> bool:
	b.velocity = b.velocity.move_toward(Vector2.ZERO, 700.0 * delta)
	if t < WINDUP:
		return false
	var n := int((t - WINDUP) / STEP)
	if n > _n and n < 3:
		_n = n
		if n > 0:
			_aim()
		b.play("attack3" if n == 2 else "attack", 1.1, true)
		b.velocity = _dir * (250.0 if n < 2 else 340.0)
		b.hitbox.set_circle(32.0, _dir * 30.0 + Vector2(0, -10))
		b.hitbox.activate({"damage": 13.0 if n < 2 else 19.0, "knockback": 170.0 if n < 2 else 300.0, "from": b.global_position, "heavy": n == 2, "source": b})
		Fx.spawn("abs_slash%d" % (1 + n % 2), b.global_position + Vector2(0, -18) + _dir * 8.0, _dir.angle(), false, Color(0.55, 0.85, 1.5))
		Sound.play("abs_sabet%d" % (1 + n % 2))
		if n < 2:
			b.telegraph.cone(b.global_position + _dir * 40.0, 70.0, deg_to_rad(55.0), _dir.angle(), STEP)
	if fmod(t - WINDUP, STEP) > 0.2:
		b.hitbox.deactivate()
	if t > WINDUP + STEP * 3.0:
		if Game.health >= _hp:  # tidak satu pun mengenai Sam
			b.run("stun", {"time": 2.6})
			return false
		return t > WINDUP + STEP * 3.0 + 0.6
	return false
