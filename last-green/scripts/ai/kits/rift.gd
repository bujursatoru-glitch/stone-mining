extends RobotAttack
## Rift Crawler: merayap di langit-langit. Yang terlihat hanya bayangannya dan bunyi garukan; ia jatuh setelah lingkaran penuh.
## Begitu mendarat ia limbung: itulah celahnya. Setelah beberapa saat ia memanjat lagi.

var _drop := -1.0
var _ground := 0.0
var _cue := 0.0
var _slash := false
var _dir := Vector2.DOWN


func first_state() -> String:
	return "lurk"


func on_deploy() -> void:
	_drop = -1.0
	_ground = 0.0
	_set_up(true)


func _set_up(up: bool) -> void:
	r.sprite.visible = not up
	r.hurtbox.set_deferred("monitorable", not up)


func on_noise(_at: Vector2, _radius: float, _kind: StringName) -> bool:
	return r.state_name() == "lurk"


func passive(delta: float) -> void:
	if r.state_name() != "lurk":
		_ground += delta
		return
	if r.sprite.visible:  # baru memanjat
		_set_up(true)
	var to := to_prey()
	if _drop >= 0.0:
		_drop += delta
		r.shadow.scale = Vector2.ONE * (0.7 + _drop * 0.9)
		if _drop > r.data.windup:
			_land()
		return
	r.shadow.scale = Vector2.ONE * 0.7
	_cue -= delta
	if to.length() < 210.0:
		if _cue <= 0.0:
			_cue = 1.1
			Sound.play_at("garuk", r.global_position, 2.0, 300.0)
			Fx.spawn("dust_s", r.global_position)
		if to.length() > 14.0:
			r.velocity = to.normalized() * r.data.patrol_speed * 2.2
		else:
			r.velocity = Vector2.ZERO
			_drop = 0.0
			r.telegraph.circle(r.global_position, 30.0, r.data.windup)
			Sound.play_at("desis", r.global_position)


func _land() -> void:
	_drop = -1.0
	_ground = 0.0
	_set_up(false)
	r.shadow.scale = Vector2.ONE
	blast(r.global_position, 30.0, 1.3, 200.0, true)
	Fx.spawn("slam", r.global_position, 0.0, true, Color.WHITE, 0.7)
	Sound.play_at("bos_hentak", r.global_position, -7.0)
	Events.shake.emit(0.35)
	r.senses.awareness = 1.0
	r.senses.last_seen = r.prey().global_position
	r.senses.since_seen = 0.0
	r.change("recover", {"time": 1.1})


func chase(_delta: float, _dist: float) -> bool:
	if _ground > 9.0:
		_ground = 0.0
		Fx.spawn("dust", r.global_position)
		Sound.play_at("garuk", r.global_position)
		r.change("lurk")
		return true
	return false


func begin() -> void:
	committed = false
	_slash = false
	_dir = to_prey().normalized()
	r.face(_dir)
	r.play("windup", 1.3, true)
	r.telegraph.cone(r.global_position, 46.0, deg_to_rad(55.0), _dir.angle(), 0.42)


func tick(t: float, delta: float) -> bool:
	r.stop_moving(delta)
	if t < 0.42:
		return false
	if not _slash:
		_slash = true
		committed = true
		r.play("attack", 1.0, true)
		r.velocity = _dir * 120.0
		strike(20.0, _dir * 24.0, 130.0)
		Sound.play_at("ayun1", r.global_position)
	return t > 0.42 + r.data.active


func on_destroyed() -> void:
	r.sprite.visible = true
