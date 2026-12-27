extends RobotAttack
## FERRUM BLOOM: kelopak baja menutup dan membuka bergantian. Saat menutup, pukulan mental; saat membuka, intinya rapuh.
## EMP memaksa kelopaknya terbuka.

var open := false
var _phase := 0.0
var _n := 0
var _dir := Vector2.DOWN


func on_deploy() -> void:
	open = false
	_phase = 0.0


func passive(delta: float) -> void:
	if r.state_name() in ["disabled", "attack"]:
		if r.state_name() == "disabled":
			open = true
			_phase = 0.0
		return
	_phase += delta
	if _phase > (3.4 if open else 4.6):
		_phase = 0.0
		open = not open
		Sound.play_at("kelopak", r.global_position)
		Fx.spawn("glint" if not open else "leaf_burst", r.global_position + Vector2(0, -20))


func hit_factor(_info: Dictionary) -> float:
	return 1.45 if open or r.state_name() == "disabled" else 0.12


func keep_distance() -> float:
	return 52.0 if open else 88.0


func chase(delta: float, dist: float) -> bool:
	if open:
		return false
	# Tertutup: maju pelan seperti benteng.
	if dist > keep_distance():
		r.go_to(r.prey().global_position if r.senses.sees else r.senses.guess(), r.data.chase_speed * 0.55, delta)
	else:
		r.stop_moving(delta)
		r.face(to_prey())
	r.play("crouch")
	return true


func begin() -> void:
	committed = false
	_n = 0
	_dir = to_prey().normalized()
	r.face(_dir)
	r.play("windup", 1.0, true)
	if open:
		r.telegraph.cone(r.global_position, 84.0, deg_to_rad(38.0), _dir.angle(), r.data.windup)
	else:
		r.telegraph.circle(r.global_position, 58.0, r.data.windup)
	Sound.play_at("kelopak", r.global_position, -3.0)


func tick(t: float, delta: float) -> bool:
	r.stop_moving(delta)
	if t < r.data.windup:
		return false
	if _n == 0:
		_n = 1
		committed = true
		r.play("attack", 1.0, true)
		if open:
			var to := to_prey()
			if to.length() < 88.0 and absf(angle_difference(to.angle(), _dir.angle())) < deg_to_rad(42.0):
				r.prey().take_hit({"damage": r.data.damage * 0.8, "knockback": 120.0, "from": r.global_position, "heavy": false, "source": r})
			for i in 2:
				SporeCloud.put(r.global_position + _dir * (36.0 + 34.0 * i), 24.0, 3.0)
		else:
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0 + 0.2)
				world().shoot(r.global_position + d * 14.0, d, 165.0, r.data.damage * 0.7, r)
			blast(r.global_position, 40.0, 1.0, 230.0, true)
			Sound.play_at("tembak", r.global_position)
	return t > r.data.windup + r.data.active + 0.25
