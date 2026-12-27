extends RobotAttack
## Hollow Grazer: besar dan teritorial, bukan pemburu. Ia memberi peringatan dulu; mundurlah dan ia tenang kembali.
## Bila marah ia menyeruduk lurus; tembok menghentikannya.

const TERRITORY := 135.0

var _angry := false
var _warn := 0.0
var _dir := Vector2.DOWN
var _go := false


func on_deploy() -> void:
	_angry = false
	_warn = 0.0


func on_hit(_info: Dictionary) -> void:
	_angry = true


func hit_factor(info: Dictionary) -> float:
	return 0.55 if from_front(info, 50.0) and r.state_name() != "disabled" else 1.2


func ready_to_attack(dist: float) -> bool:
	return _angry and r.senses.sees and dist < r.data.attack_range


func chase(delta: float, dist: float) -> bool:
	if _angry:
		if r.senses.since_seen > 2.0:
			_angry = false
		return false
	r.stop_moving(delta)
	r.face(to_prey())
	r.play("crouch")
	if _warn <= 0.0:
		Sound.play_at("mutan_geram", r.global_position, 3.0)
		r.show_emote("em_alert", 1.6)
	_warn += delta
	if dist > TERRITORY or not r.senses.sees:
		_warn = 0.0
		r.senses.awareness = 0.0
		r.change("return")
	elif _warn > 2.4 or dist < 46.0:
		_angry = true
		_warn = 0.0
	return true


func begin() -> void:
	committed = false
	_go = false
	_dir = to_prey().normalized()
	r.face(_dir)
	r.play("windup", 1.0, true)
	r.telegraph.line(r.global_position, 178.0, 38.0, _dir.angle(), r.data.windup)
	Sound.play_at("lolong", r.global_position, -2.0)


func tick(t: float, delta: float) -> bool:
	if t < r.data.windup:
		r.stop_moving(delta)
		return false
	if not _go:
		_go = true
		committed = true
		r.play("attack", 1.0, true)
		strike(24.0, _dir * 16.0, 340.0, 1.0, true)
	var k := (t - r.data.windup) / r.data.active
	r.velocity = _dir * 285.0 * (1.0 - k * 0.5)
	if int(t * 12.0) != int((t - delta) * 12.0):
		Fx.spawn("dust", r.global_position)
		Events.shake.emit(0.12)
	if k > 0.12 and r.get_slide_collision_count() > 0 and r.get_real_velocity().length() < 100.0:
		cancel()
		Events.shake.emit(0.5)
		Sound.play_at("bos_hentak", r.global_position, -4.0)
		r.change("disabled", {"time": 2.6})
		return false
	return k >= 1.0
