extends RobotAttack
## Sentinel: membidik dengan garis merah, lalu menembakkan peluru energi. Jeda setelah tembakan adalah celahnya.

var _shots := 0
var _aim := 0.0


func keep_distance() -> float:
	return 105.0


func begin() -> void:
	committed = false
	_shots = 0
	_aim = to_prey().angle()
	r.play("windup", 1.0, true)
	Sound.play_at("isi_tembak", r.global_position)
	r.telegraph.line(_muzzle_floor(), 190.0, 7.0, _aim, r.data.windup)


func _muzzle_floor() -> Vector2:
	return r.global_position + Vector2.from_angle(_aim) * 14.0


func tick(t: float, delta: float) -> bool:
	r.stop_moving(delta)
	if t < r.data.windup:
		# Bidikan mengikuti pemain, lalu terkunci di 35% terakhir supaya bisa dihindari.
		if t < r.data.windup * 0.65 and r.prey():
			_aim = rotate_toward(_aim, to_prey().angle(), delta * 3.2)
			r.face(Vector2.from_angle(_aim))
			r.play("windup")
			r.telegraph.aim(_muzzle_floor(), _aim)
		return false
	var i := int((t - r.data.windup) / 0.17)
	if i >= _shots and _shots < 2:
		_shots += 1
		committed = true
		r.play("attack", 1.0, true)
		var dir := Vector2.from_angle(_aim + (0.10 if _shots == 2 else 0.0) * (1.0 if randf() < 0.5 else -1.0))
		world().shoot(r.global_position + dir * 16.0, dir, 235.0, r.data.damage, r)
		Sound.play_at("tembak", r.global_position)
	return t > r.data.windup + r.data.active + 0.34
