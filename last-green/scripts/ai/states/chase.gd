extends RobotState
## Mengejar sampai cukup dekat untuk menyerang; kehilangan jejak bila pemain lama tak terlihat.
## Hanya beberapa musuh yang boleh menyerang bersamaan; sisanya mengitari pemain dan menunggu giliran.

const BLOCKED_LIMIT := 2.6

var _blocked := 0.0
var _side := 1.0


func enter(_arg := {}) -> void:
	_blocked = 0.0
	_side = 1.0 if r.get_instance_id() % 2 == 0 else -1.0


func tick(delta: float) -> void:
	var p := r.prey()
	if p == null or Game.health <= 0.0:
		r.change("return")
		return
	if r.senses.since_seen > r.data.lose_time or _blocked > BLOCKED_LIMIT:
		r.senses.awareness = 0.3
		Sound.play_at("hilang_target", r.global_position)
		r.change("investigate", {"at": r.senses.last_seen, "lost": true})
		return
	var seen := r.senses.sees
	var goal := p.global_position if seen else r.senses.guess()
	var d := r.global_position.distance_to(goal)
	if seen and r.attack_kit.ready_to_attack(d):
		if Router.world.robots.may_attack(r):
			r.change("attack")
			return
		_circle(goal, delta)
		return
	if r.attack_kit.chase(delta, d):
		return
	var keep := r.attack_kit.keep_distance()
	if seen and d < keep * 0.8 and keep > 60.0:
		# Unit jarak jauh mundur bila terlalu dekat.
		var away := r.global_position + (r.global_position - goal).normalized() * 50.0
		r.go_to(away, r.data.chase_speed * 0.8, delta)
		r.face(goal - r.global_position)
	elif r.go_to(goal, r.data.chase_speed, delta, 6.0) and d > r.data.attack_range:
		_blocked += delta  # tidak ada jalan ke pemain: jangan mendorong tembok selamanya
	else:
		_blocked = maxf(_blocked - delta, 0.0)
	_walk_anim()


func _circle(goal: Vector2, delta: float) -> void:
	var from := (r.global_position - goal).normalized()
	var ring := maxf(r.data.attack_range * 0.95, 46.0)
	r.go_to(goal + from.rotated(0.55 * _side) * ring, r.data.chase_speed * 0.6, delta, 6.0)
	r.face(goal - r.global_position)
	_walk_anim()


func _walk_anim() -> void:
	r.play("move", clampf(r.velocity.length() / r.data.chase_speed, 0.6, 1.3) * 1.25)
