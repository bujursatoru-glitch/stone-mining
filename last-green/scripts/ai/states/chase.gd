extends RobotState
## Mengejar sampai cukup dekat untuk menyerang; kehilangan jejak bila pemain lama tak terlihat.


func tick(delta: float) -> void:
	var p := r.prey()
	if p == null or Game.health <= 0.0:
		r.change("return")
		return
	if r.senses.since_seen > r.data.lose_time:
		r.senses.awareness = 0.3
		Sound.play_at("hilang_target", r.global_position)
		r.change("investigate", {"at": r.senses.last_seen, "lost": true})
		return
	var goal := p.global_position if r.senses.since_seen < 1.0 else r.senses.last_seen
	var d := r.global_position.distance_to(p.global_position)
	if r.attack_kit.ready_to_attack(d):
		r.change("attack")
		return
	var keep := r.attack_kit.keep_distance()
	if r.senses.sees and d < keep * 0.8 and keep > 60.0:
		# Unit jarak jauh mundur bila terlalu dekat.
		var away := r.global_position + (r.global_position - p.global_position).normalized() * 50.0
		r.go_to(away, r.data.chase_speed * 0.8, delta)
		r.face(p.global_position - r.global_position)
	else:
		r.go_to(goal, r.data.chase_speed, delta, 6.0)
	r.play("move", clampf(r.velocity.length() / r.data.chase_speed, 0.6, 1.3) * 1.25)
