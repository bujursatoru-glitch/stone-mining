extends RobotAttack
## ROOTBOUND SENTINEL: menara tembak yang dibelit akar. Menumbuhkan dinding akar untuk mengubah arena, lalu menembakkan meriam lurus.
## Dinding akarnya juga menahan meriam: pancing ia menembak dindingnya sendiri.

var _turn := 0
var _aim := 0.0
var _fired := false


func on_deploy() -> void:
	_turn = 0


func keep_distance() -> float:
	return 130.0


func hit_factor(_info: Dictionary) -> float:
	return 1.35 if r.state_name() in ["recover", "disabled"] else 0.7


func begin() -> void:
	committed = true
	_fired = false
	_turn += 1
	r.face(to_prey())
	r.play("windup", 1.0, true)
	if _turn % 2 == 1:
		Sound.play_at("akar", r.global_position, 2.0)
		# Setengah lingkaran dinding di sekitar pemain, selalu ada sisi yang terbuka.
		var c := r.prey().global_position
		var open_at := randf() * TAU
		for i in 5:
			var a := open_at + PI * 0.45 + i * (TAU - PI * 0.9) / 4.0
			RootWall.put(c + Vector2(cos(a), sin(a) * 0.75) * 62.0, 6.5)
	else:
		_aim = to_prey().angle()
		r.telegraph.line(r.global_position + Vector2.from_angle(_aim) * 18.0, 300.0, 20.0, _aim, r.data.windup)
		Sound.play_at("isi_tembak", r.global_position, 2.0)


func tick(t: float, delta: float) -> bool:
	r.stop_moving(delta)
	if _turn % 2 == 1:
		return t > 1.1
	if t < r.data.windup:
		if t < r.data.windup * 0.6:
			_aim = rotate_toward(_aim, to_prey().angle(), delta * 2.0)
			r.telegraph.aim(r.global_position + Vector2.from_angle(_aim) * 18.0, _aim)
			r.face(Vector2.from_angle(_aim))
		return false
	if not _fired:
		_fired = true
		r.play("attack", 1.0, true)
		var d := Vector2.from_angle(_aim)
		for i in 3:
			world().shoot(r.global_position + d * (18.0 + 16.0 * i), d, 330.0, r.data.damage, r)
		Sound.play_at("tembak", r.global_position, 3.0)
		Events.shake.emit(0.35)
	return t > r.data.windup + r.data.active
