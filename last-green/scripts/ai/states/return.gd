extends RobotState
## Kembali ke rute semula dan menenangkan diri.


func enter(_arg := {}) -> void:
	r.senses.awareness = 0.0


func tick(delta: float) -> void:
	if r.senses.awareness >= 1.0:
		r.change("alert")
		return
	if r.senses.awareness > 0.42:
		r.change("investigate", {"at": r.senses.last_seen})
		return
	r.health = minf(r.health + r.data.health * 0.06 * delta, r.data.health)
	if r.go_to(r.home, r.data.patrol_speed * 1.2, delta, 12.0):
		r.change("patrol")
	else:
		r.play("move", 0.9)
