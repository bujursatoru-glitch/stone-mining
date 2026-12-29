extends RobotState
## Mundur saat terluka parah: menjauh ke arah kawan terdekat (atau keluar dari pandangan), memulihkan sedikit, lalu kembali.

var _t := 0.0
var _goal := Vector2.INF


func enter(_arg := {}) -> void:
	_t = 0.0
	r.show_emote("em_mundur", 1.0)
	_goal = _pick()


func _pick() -> Vector2:
	var p := r.prey().global_position
	var best := Vector2.INF
	var best_d := 520.0
	for o: Robot in Router.world.robots.active.values():
		if o == r or o.dead or o.data.family != r.data.family:
			continue
		var d := o.global_position.distance_to(r.global_position)
		if d < best_d and o.global_position.distance_to(p) > 120.0:
			best_d = d
			best = o.global_position
	if best.is_finite():
		return best
	var away := (r.global_position - p).normalized()
	for a: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var q := r.global_position + away.rotated(a) * 190.0
		if Router.world.level.grid.is_free(q):
			return q
	return r.home


func tick(delta: float) -> void:
	_t += delta
	var there := r.go_to(_goal, r.data.chase_speed * 1.05, delta, 22.0)
	r.play("move" if not there else "idle", 1.3)
	r.health = minf(r.health + r.data.health * 0.05 * delta, r.data.health * 0.7)
	if _t < 1.2 or (not there and _t < 4.5):
		return
	r.senses.last_seen = r.prey().global_position if r.senses.sees else r.senses.last_seen
	for o: Robot in Router.world.robots.active.values():  # kawan yang didatangi ikut kembali
		if o != r and not o.dead and not o.hunting() and o.state_name() != "lurk" and o.global_position.distance_to(r.global_position) < 130.0 and r.senses.last_seen.is_finite():
			o.senses.awareness = 0.6
			o.change("investigate", {"at": r.senses.last_seen, "heard": true})
	r.change("chase" if r.senses.sees else "search")
