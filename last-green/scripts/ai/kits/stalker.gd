extends RobotAttack
## Moss Stalker: menyamar sebagai semak. Isyaratnya gemerisik dan mata yang berkedip. Menerkam, lalu lari dan bersembunyi lagi.
## Kelemahan: cahaya suar membongkar samarannya; menyerang lebih dulu saat ia menyamar memberi pukulan ganda.

var _dir := Vector2.DOWN
var _go := false
var _hits := 0
var _cue := 0.0
var _flee := 0.0


func first_state() -> String:
	return "lurk"


func on_deploy() -> void:
	_hits = 0
	_flee = 0.0


func passive(delta: float) -> void:
	if r.state_name() != "lurk":
		return
	_cue -= delta
	var d := to_prey().length()
	if d < 150.0 and _cue <= 0.0:
		_cue = lerpf(0.7, 2.0, d / 150.0)
		Sound.play_at("gemerisik", r.global_position, 1.0, 260.0)
		Fx.spawn("leaf_burst", r.global_position + Vector2(randf_range(-8, 8), -12))
		r.play("hide", 1.0, true)
	if d < r.data.attack_range * 0.95 and r.senses.sees and Game.health > 0.0:
		r.senses.awareness = 1.0
		r.change("attack")


func on_noise(_at: Vector2, _radius: float, _kind: StringName) -> bool:
	return r.state_name() == "lurk"


func ready_to_attack(dist: float) -> bool:
	return r.senses.sees and dist < r.data.attack_range and _flee <= 0.0


func chase(delta: float, dist: float) -> bool:
	if _hits < 2:
		return false
	# Cukup dua terkaman: mundur, lalu menyamar lagi bila lolos dari pandangan.
	_flee += delta
	var away := r.global_position + (r.global_position - r.prey().global_position).normalized() * 90.0
	r.go_to(away, r.data.chase_speed * 1.2, delta, 8.0)
	r.play("move", 1.4)
	if _flee > 1.3 and (dist > 170.0 or not r.senses.sees) or _flee > 5.0:
		_hits = 0
		_flee = 0.0
		Fx.spawn("leaf_burst", r.global_position + Vector2(0, -10))
		r.change("lurk")
	return true


func begin() -> void:
	committed = false
	_go = false
	_hits += 1
	_dir = to_prey().normalized()
	r.face(_dir)
	r.play("windup", 1.0, true)
	r.telegraph.line(r.global_position, 82.0, 20.0, _dir.angle(), r.data.windup)
	Sound.play_at("desis", r.global_position)
	Fx.spawn("leaf_burst", r.global_position + Vector2(0, -10))


func tick(t: float, delta: float) -> bool:
	if t < r.data.windup:
		r.stop_moving(delta)
		return false
	if not _go:
		_go = true
		committed = true
		r.play("attack", 1.0, true)
		strike(16.0, _dir * 12.0, 170.0)
	r.velocity = _dir * 300.0 * (1.0 - (t - r.data.windup) / r.data.active * 0.7)
	return t > r.data.windup + r.data.active
