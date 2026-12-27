extends RobotAttack
## Crawler: merunduk lalu menerkam lurus ke tempat pemain berdiri. Minggir, lalu balas saat ia berhenti.

var _dir := Vector2.DOWN
var _jumped := false


func begin() -> void:
	committed = false
	_jumped = false
	_dir = to_prey().normalized()
	r.face(_dir)
	r.play("windup", 1.0, true)
	r.telegraph.line(r.global_position, 66.0, 18.0, _dir.angle(), r.data.windup)
	Sound.play_at("crawler", r.global_position)


func tick(t: float, delta: float) -> bool:
	if t < r.data.windup:
		r.stop_moving(delta)
		r.telegraph.global_position = r.global_position
		return false
	if not _jumped:
		_jumped = true
		committed = true
		r.play("attack", 1.0, true)
		strike(13.0, _dir * 8.0)
		Fx.spawn("dust_s", r.global_position)
		Sound.play_at("ayun1", r.global_position, -2.0)
	r.velocity = _dir * 268.0 * (1.0 - (t - r.data.windup) / (r.data.active + 0.1) * 0.6)
	return t > r.data.windup + r.data.active
