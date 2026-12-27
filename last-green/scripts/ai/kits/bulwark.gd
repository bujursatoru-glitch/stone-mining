extends RobotAttack
## Bulwark: perisai depan menahan hampir semua pukulan. Pancing hantamannya, lalu serang selagi perisai turun,
## putari ke belakang, atau lumpuhkan dengan EMP.

var _dir := Vector2.DOWN
var _hit := false


func hit_factor(info: Dictionary) -> float:
	if r.state_name() in ["disabled", "recover"] or (r.state_name() == "attack" and _hit):
		return 1.35
	return 0.1 if from_front(info) else 1.15


func keep_distance() -> float:
	return 40.0


func on_hit(info: Dictionary) -> void:
	if r.state_name() in ["patrol", "investigate", "return"]:
		r.senses.last_seen = info.from
		r.change("alert", {"quick": true})


func begin() -> void:
	committed = false
	_hit = false
	_dir = to_prey().normalized()
	r.face(_dir)
	r.play("windup", 1.0, true)
	r.telegraph.cone(r.global_position, 74.0, deg_to_rad(48.0), _dir.angle(), r.data.windup)
	Sound.play_at("bos_serbu", r.global_position, -6.0)


func tick(t: float, delta: float) -> bool:
	if t < r.data.windup:
		r.stop_moving(delta)
		return false
	if not _hit:
		_hit = true
		committed = true
		r.play("attack", 1.0, true)
		strike(25.0, _dir * 30.0, 290.0, 1.0, true)
		r.velocity = _dir * 210.0
		Fx.spawn("slam", r.global_position + _dir * 34.0, 0.0, true, Color.WHITE, 0.9)
		Sound.play_at("bos_hentak", r.global_position, -5.0)
		Events.shake.emit(0.35)
	r.stop_moving(delta)
	return t > r.data.windup + r.data.active
