extends BossPattern
## Sapuan lengan berbentuk kerucut di depan. Aman bila berada di belakangnya.

const WINDUP := 0.62

var _dir := Vector2.DOWN
var _hit := false


func enter() -> void:
	_hit = false
	_dir = (b.prey().global_position - b.global_position).normalized()
	b.face(_dir)
	b.velocity = Vector2.ZERO
	b.play("windup", 0.9, true)
	b.telegraph.cone(b.global_position, 86.0, deg_to_rad(52.0), _dir.angle(), WINDUP)


func tick(t: float, delta: float) -> bool:
	if t >= WINDUP and not _hit:
		_hit = true
		b.play("attack", 1.3, true)
		b.hitbox.set_circle(42.0, _dir * 44.0 + Vector2(0, -8))
		b.hitbox.activate({"damage": 16.0, "knockback": 280.0, "from": b.global_position, "heavy": false, "source": b})
		Fx.spawn("slash1", b.global_position + Vector2(0, -18), _dir.angle(), false, Color(1.0, 0.62, 0.5), 2.0)
		Sound.play("ayun_kuat")
		Events.shake.emit(0.3)
	if t > WINDUP + 0.15:
		b.hitbox.deactivate()
	b.velocity = b.velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	return t > WINDUP + 0.7
