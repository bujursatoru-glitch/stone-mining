extends RobotAttack
## MAW UNIT-09: buta, tetapi mendengar segalanya. Ia menggigit sumber suara, bukan pemain.
## Berjalan pelan membuatnya tersesat; umpan suara atau benda jatuh memancing rahangnya ke tempat lain.

var _at := Vector2.INF
var _bit := false
var _gulp := 0.0


func on_noise(at: Vector2, radius: float, kind: StringName) -> bool:
	if r.state_name() == "attack" or r.state_name() == "disabled":
		return true
	# Umpan selalu lebih menarik daripada langkah kaki.
	if kind == &"langkah" and _gulp > 0.0:
		return true
	if kind == &"umpan":
		_gulp = 3.0
	if at.distance_to(r.global_position) > radius * 2.0 + 40.0:
		return true
	_at = at
	r.senses.last_seen = at
	r.senses.last_vel = Vector2.ZERO
	r.senses.since_seen = 0.0
	r.senses.awareness = 1.0
	if not r.hunting():
		r.change("alert")
	return true


func passive(delta: float) -> void:
	_gulp = maxf(_gulp - delta, 0.0)


func ready_to_attack(_dist: float) -> bool:
	return false


func chase(delta: float, _dist: float) -> bool:
	if not _at.is_finite():
		_at = r.senses.last_seen
	var d := r.global_position.distance_to(_at)
	if d < r.data.attack_range and r.senses.since_seen < 1.4:
		r.change("attack")
		return true
	r.go_to(_at, r.data.chase_speed, delta, 12.0)
	r.play("move", 1.2)
	if d < 20.0:
		r.senses.since_seen = maxf(r.senses.since_seen, r.data.lose_time - 1.2)
	return true


func begin() -> void:
	committed = false
	_bit = false
	var v := _at - r.global_position
	r.face(v)
	r.play("windup", 1.0, true)
	r.telegraph.circle(_at, 34.0, r.data.windup)
	Sound.play_at("rahang", r.global_position)


func tick(t: float, delta: float) -> bool:
	if t < r.data.windup:
		r.stop_moving(delta)
		return false
	if not _bit:
		_bit = true
		committed = true
		r.play("attack", 1.0, true)
		var v := _at - r.global_position
		r.velocity = v / maxf(r.data.active, 0.1) * 0.7
	r.stop_moving(delta)
	if t > r.data.windup + r.data.active * 0.6 and _at.is_finite():
		blast(_at, 34.0, 1.0, 240.0, true)
		Fx.spawn("slam", _at, 0.0, true, Color.WHITE, 0.7)
		Sound.play_at("kena_kuat", _at)
		Events.shake.emit(0.3)
		_at = Vector2.INF
	return t > r.data.windup + r.data.active
