extends BossPattern
## Serbuan lurus. Pancing ke tembok: benturannya membuka inti di dadanya.

const WINDUP := 0.95
const SPEED := 330.0

var _dir := Vector2.DOWN
var _going := false
var _dust := 0.0


func enter() -> void:
	_going = false
	b.velocity = Vector2.ZERO
	_aim()
	b.play("crouch", 0.8, true)
	b.telegraph.line(b.global_position, 330.0, 46.0, _dir.angle(), WINDUP)
	Sound.play("bos_serbu", -4.0)


func _aim() -> void:
	_dir = (b.prey().global_position - b.global_position).normalized()
	b.face(_dir)


func tick(t: float, delta: float) -> bool:
	if t < WINDUP * 0.6:
		_aim()
		b.play("crouch", 0.8)
		b.telegraph._angle = _dir.angle()
		return false
	if t < WINDUP:
		return false
	if not _going:
		_going = true
		b.play("charge", 1.3, true)
		b.hitbox.set_circle(27.0, _dir * 10.0 + Vector2(0, -10))
		b.hitbox.activate({"damage": 20.0, "knockback": 320.0, "from": b.global_position, "heavy": true, "source": b})
	b.velocity = _dir * SPEED
	_dust -= delta
	if _dust <= 0.0:
		_dust = 0.07
		Fx.spawn("dust", b.global_position - _dir * 20.0)
		Events.shake.emit(0.14)
	if t > WINDUP + 0.12 and b.hit_wall:
		Fx.spawn("slam", b.global_position + _dir * 24.0, 0.0, true)
		Sound.play("bos_hentak")
		Events.shake.emit(0.9)
		Settings.vibrate(90)
		b.run("stun", {"time": 3.4})
		return false
	if t > WINDUP + 1.25:
		b.hitbox.deactivate()
		b.velocity *= 0.3
		return true
	return false
