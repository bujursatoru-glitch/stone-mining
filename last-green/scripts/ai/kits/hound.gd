extends RobotAttack
## Scrap Hound: berburu berkelompok. Tiap ekor mengambil sisi berbeda, lalu menerjang bergantian.
## Kelemahan: terjangannya lurus. Buat ia menabrak tembok atau benda dan ia pingsan.

var _dir := Vector2.DOWN
var _go := false
var _slot := 0.0


func on_deploy() -> void:
	_slot = randf() * TAU


func passive(delta: float) -> void:
	_slot += delta * 0.35


func keep_distance() -> float:
	return 58.0


func ready_to_attack(dist: float) -> bool:
	return r.senses.sees and dist < r.data.attack_range and dist > 26.0


func chase(delta: float, dist: float) -> bool:
	if not r.senses.sees or dist > 150.0:
		return false
	# Mengepung: berlari ke sisinya sendiri dalam lingkaran, bukan antre dari depan.
	var goal := r.prey().global_position + Vector2.from_angle(_slot + float(r.get_index() % 5) * 1.9) * 62.0
	if not Router.world.level.grid.is_free(goal):
		_slot += 0.6
	r.go_to(goal, r.data.chase_speed, delta, 8.0)
	r.play("move", 1.35)
	return true


func begin() -> void:
	committed = false
	_go = false
	_dir = to_prey().normalized()
	r.face(_dir)
	r.play("windup", 1.0, true)
	r.telegraph.line(r.global_position, 104.0, 20.0, _dir.angle(), r.data.windup)
	Sound.play_at("anjing", r.global_position)


func tick(t: float, delta: float) -> bool:
	if t < r.data.windup:
		r.stop_moving(delta)
		return false
	if not _go:
		_go = true
		committed = true
		r.play("attack", 1.0, true)
		strike(15.0, _dir * 12.0, 190.0)
		Fx.spawn("dust", r.global_position)
		Sound.play_at("ayun2", r.global_position)
	var k := (t - r.data.windup) / r.data.active
	r.velocity = _dir * 330.0 * (1.0 - k * 0.45)
	if k > 0.15 and r.get_slide_collision_count() > 0 and r.get_real_velocity().length() < 120.0:
		cancel()
		Sound.play_at("tangkis", r.global_position)
		Events.shake.emit(0.25)
		Fx.spawn("hit_big", r.global_position + _dir * 12.0 + Vector2(0, -8))
		r.change("disabled", {"time": 1.6})
		return false
	return k >= 1.0
