extends RobotAttack
## Wire Weaver: memasang jerat di jalan pemain dan menjaga jarak. Lemah dari dekat; jeratnya putus bila dilewati sambil berguling.

var _n := 0


func keep_distance() -> float:
	return 118.0


func begin() -> void:
	committed = false
	_n = 0
	r.face(to_prey())
	r.play("windup", 1.0, true)
	Sound.play_at("isi_tembak", r.global_position, -4.0)


func tick(t: float, delta: float) -> bool:
	r.stop_moving(delta)
	if t < r.data.windup:
		return false
	var i := int((t - r.data.windup) / 0.22)
	if i >= _n and _n < 1 + mini(Game.difficulty, 2):
		_n += 1
		r.play("attack", 1.0, true)
		var p := r.prey()
		# Yang pertama di arah langkah pemain (tepat di kaki bila ia diam), sisanya di sekitarnya.
		var at := p.global_position + p.velocity.limit_length(90.0) * 0.8 + Vector2.from_angle(randf() * TAU) * (18.0 * (_n - 1) + (16.0 if _n > 1 else 0.0))
		if world().level.grid.is_free(at):
			WireTrap.put(at, r.data.damage)
			Sound.play_at("jerat", at, -4.0)
	return t > r.data.windup + 0.75
