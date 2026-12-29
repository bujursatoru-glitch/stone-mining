extends RobotState
## Mencari di sekitar tempat terakhir pemain terlihat. Tiap musuh mengambil arah berbeda; mutan mengikuti jejak langkah yang tertinggal.

const TIME := 11.0

var _points: Array[Vector2] = []
var _t := 0.0
var _look := 0.0
var _turn := 0.0


func enter(_arg := {}) -> void:
	_t = 0.0
	_look = 0.0
	_points.clear()
	r.show_emote("em_tanya")
	var last := r.senses.last_seen if r.senses.last_seen.is_finite() else r.global_position
	_points.append(last)
	var grid := Router.world.level.grid
	if r.data.family != "helix":
		for q in Router.world.scent_after(last, 5):
			_points.append(q)
	var a := r.senses.last_vel.angle() if r.senses.last_vel.length() > 10.0 else randf() * TAU
	var mine := Router.world.robots.search_turn(r)
	for i in 3:
		for tries in 4:
			var q := last + Vector2.from_angle(a + mine * 1.25 + (i - 1) * 0.7 + tries * 0.8) * randf_range(70.0, 150.0)
			if grid.is_free(q):
				_points.append(q)
				break


func tick(delta: float) -> void:
	_t += delta
	if r.senses.sees and r.senses.awareness >= 1.0:
		r.change("alert", {"quick": true})
		return
	if _look > 0.0:
		_look -= delta
		_turn -= delta
		r.stop_moving(delta)
		if _turn <= 0.0:
			_turn = 0.45
			r.facing = posmod(r.facing + 2, 8)
		r.play("idle")
		return
	if _points.is_empty() or _t > TIME:
		r.change("return")
		return
	if r.go_to(_points[0], r.data.patrol_speed * 1.9, delta, 14.0):
		_points.pop_front()
		_look = 1.0
	else:
		r.play("move", 1.1)
