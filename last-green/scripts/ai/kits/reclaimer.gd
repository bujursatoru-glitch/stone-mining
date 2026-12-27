extends RobotAttack
## Reclaimer: memulihkan mesin lain dan sekali membangkitkan yang baru hancur. Tidak menyerang; utamakan dia.

var _ally: Robot
var _fallen := Vector2.INF
var _kind := ""
var _t := 0.0
var _used := false
var _beam: Line2D


func on_deploy() -> void:
	_used = false
	_fallen = Vector2.INF
	_ally = null
	if _beam == null:
		_beam = Line2D.new()
		_beam.width = 2.0
		_beam.default_color = Color(0.45, 1.0, 0.75, 0.8)
		_beam.z_index = 1
		r.add_child(_beam)
		Events.robot_destroyed.connect(_on_loss)
	_beam.clear_points()


func _on_loss(kind: StringName, at: Vector2) -> void:
	if r.dead or not r.visible or _used or _fallen.is_finite() or at.distance_to(r.global_position) > 210.0:
		return
	if RobotManager.family(String(kind)) == "helix" and kind != &"reclaimer":
		_fallen = at
		_kind = String(kind)
		_t = 0.0


func ready_to_attack(_dist: float) -> bool:
	return false


func passive(delta: float) -> void:
	_beam.clear_points()
	if r.state_name() == "disabled":
		_t = 0.0
		return
	var goal := Vector2.INF
	if _fallen.is_finite():
		goal = _fallen
		if goal.distance_to(r.global_position) < 74.0:
			_t += delta
			if int(_t * 4.0) != int((_t - delta) * 4.0):
				Sound.play_at("pulih", r.global_position, -10.0)
			if _t > 2.8:
				_used = true
				_fallen = Vector2.INF
				Fx.spawn("emp", goal, 0.0, true, Color(0.6, 1.0, 0.8), 0.5)
				var back := world().robots.summon(_kind, goal, "bala:bangkit:%d" % Time.get_ticks_msec())
				back.health = back.data.health * 0.5
	else:
		_ally = _find()
		if _ally:
			goal = _ally.global_position
			_ally.heal(7.0 * delta)
	if goal.is_finite() and goal.distance_to(r.global_position) < 120.0:
		_beam.add_point(Vector2(0, -20))
		var to := goal - r.global_position + Vector2(0, -10)
		_beam.add_point(to * 0.5 + Vector2(randf_range(-4, 4), randf_range(-6, 2)))
		_beam.add_point(to)


func _find() -> Robot:
	for o: Robot in world().robots.active.values():
		if o != r and not o.dead and o.data.family != "mutan" and o.health < o.data.health and o.global_position.distance_to(r.global_position) < 115.0:
			return o
	return null


## Menjauh dari pemain, kecuali ada yang harus dibangkitkan.
func chase(delta: float, dist: float) -> bool:
	if _fallen.is_finite() and _fallen.distance_to(r.global_position) > 60.0:
		r.go_to(_fallen, r.data.chase_speed, delta, 40.0)
	elif not _fallen.is_finite() and dist < 130.0:
		var away := r.global_position - r.prey().global_position
		var goal := r.global_position + away.normalized() * 70.0
		if not world().level.grid.is_free(goal):
			goal = r.global_position + away.orthogonal().normalized() * 70.0
		r.go_to(goal, r.data.chase_speed, delta, 8.0)
	else:
		r.stop_moving(delta)
	r.play("move" if r.velocity.length() > 12.0 else "windup")
	return true


func on_destroyed() -> void:
	_beam.clear_points()
	_fallen = Vector2.INF
