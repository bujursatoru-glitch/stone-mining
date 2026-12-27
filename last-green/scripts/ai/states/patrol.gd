extends RobotState
## Patroli: berjalan di antara titik rute, berhenti sebentar dan menoleh.

var _i := 0
var _wait := 0.0
var _turn := 0.0


func enter(_arg := {}) -> void:
	_wait = randf_range(0.2, 1.4)
	_i = 0


func tick(delta: float) -> void:
	if r.senses.awareness >= 1.0:
		r.change("alert")
		return
	if r.senses.awareness > 0.42:
		r.change("investigate", {"at": r.senses.last_seen})
		return
	if _wait > 0.0:
		_wait -= delta
		_turn -= delta
		r.stop_moving(delta)
		if _turn <= 0.0:
			_turn = randf_range(0.9, 1.8)
			r.facing = posmod(r.facing + [-1, 1, 2, -2][randi() % 4], 8)
		r.play("idle")
		return
	if r.data.patrol_speed <= 0.0:
		_wait = 1.0
		return
	var goal := r.home + (r.route[_i] if r.route.size() > 0 else Vector2.ZERO)
	if r.go_to(goal, r.data.patrol_speed, delta, 8.0):
		_wait = randf_range(1.0, 2.4)
		_turn = 0.6
		_i = (_i + 1) % maxi(r.route.size(), 1)
	else:
		r.play("move", clampf(r.velocity.length() / r.data.patrol_speed, 0.5, 1.2) * 0.75)
