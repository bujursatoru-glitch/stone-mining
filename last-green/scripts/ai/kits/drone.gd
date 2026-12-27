extends RobotAttack
## Sentry Wisp: memindai lalu memanggil robot lain; sengatannya sendiri lemah.
## Putuskan garis pandangnya sebelum pindaian selesai dan panggilannya batal.

var _done := false
var _lost := 0.0


func keep_distance() -> float:
	return 84.0


func begin() -> void:
	committed = false
	_done = false
	_lost = 0.0
	r.play("attack", 1.0, true)
	Sound.play_at("pindai", r.global_position)
	r.telegraph.circle(r.prey().global_position, 24.0, r.data.windup)


func tick(t: float, delta: float) -> bool:
	r.stop_moving(delta)
	if t < r.data.windup:
		_lost = 0.0 if r.senses.sees else _lost + delta
		if _lost > 0.25:
			r.telegraph.stop()
			Sound.play_at("hilang_target", r.global_position, -4.0)
			return true
		return false
	if not _done:
		_done = true
		var at := r.telegraph.global_position
		Fx.spawn("ping", r.global_position, 0.0, true)
		Fx.spawn("zap", at + Vector2(0, -8))
		Sound.play_at("setrum", at, -6.0)
		Events.noise.emit(at, 330.0, &"alarm")
		r.hitbox.set_circle(20.0, at - r.global_position)
		r.hitbox.activate({"damage": r.data.damage, "knockback": 60.0, "from": at, "heavy": false, "source": r})
	return t > r.data.windup + r.data.active
