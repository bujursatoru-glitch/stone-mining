extends RobotState
## Mengepung: menunggu giliran menyerang di tempat yang dibagi RobotManager. Satu menekan dari depan, dua di samping,
## sisanya memotong jalan mundur pemain.

const MAX_TIME := 4.0

var _t := 0.0
var _feint := 0.0


func enter(_arg := {}) -> void:
	_t = 0.0
	_feint = randf_range(0.8, 2.0)


func tick(delta: float) -> void:
	_t += delta
	var p := r.prey()
	if p == null or Game.health <= 0.0:
		r.change("return")
		return
	var d := r.global_position.distance_to(p.global_position)
	if not r.senses.sees or _t > MAX_TIME or d > r.data.attack_range * 1.8 + 60.0:
		r.change("chase")
		return
	if r.attack_kit.ready_to_attack(d) and Router.world.robots.may_attack(r):
		r.change("attack")
		return
	var ring := clampf(r.data.attack_range * 0.95, 46.0, 130.0)
	var goal := p.global_position + Vector2.from_angle(Router.world.robots.slot(r)) * ring
	if not Router.world.level.grid.is_free(goal):
		goal = p.global_position + (r.global_position - p.global_position).normalized() * ring
	_feint -= delta
	if _feint < 0.0:  # gertakan: maju setapak lalu mundur, supaya tekanan terasa tanpa menyerang serempak
		_feint = randf_range(1.6, 2.8)
		r.velocity += (p.global_position - r.global_position).normalized() * 90.0
	r.go_to(goal, r.data.chase_speed * 0.72, delta, 6.0)
	r.face(p.global_position - r.global_position)
	r.play("move" if r.velocity.length() > 12.0 else "idle", clampf(r.velocity.length() / r.data.chase_speed, 0.6, 1.3) * 1.2)
