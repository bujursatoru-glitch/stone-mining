extends BossPattern
## Jeda antar serangan: melangkah berat mendekati pemain.

var _step := 0.0


func tick(t: float, delta: float) -> bool:
	var to := b.prey().global_position - b.global_position
	b.face(to)
	if to.length() > 58.0:
		b.velocity = b.velocity.move_toward(to.normalized() * (50.0 if b.phase == 1 else 64.0), 300.0 * delta)
		b.play("move", 0.9 if b.phase == 1 else 1.15)
		_step -= delta
		if _step <= 0.0:
			_step = 0.46
			Sound.play_at("langkah_beton1", b.global_position, 6.0)
			Events.shake.emit(0.12)
	else:
		b.velocity = b.velocity.move_toward(Vector2.ZERO, 400.0 * delta)
		b.play("idle")
	return t > (1.25 if b.phase == 1 else 0.8)
