extends RobotAttack
## Rail Stalker: meluncur di rel dan pelat logam. Ia hanya bisa menyerbu lurus menyusuri rel (mendatar atau tegak),
## jadi ia selalu menyejajarkan diri dulu. Jangan berdiri segaris; kalau ia menabrak ujung rel, ia tersangkut.

const LENGTH := 250.0
const SPEED := 610.0

var _dir := Vector2.RIGHT
var _go := false
var _spark := 0.0


func keep_distance() -> float:
	return 130.0


func ready_to_attack(dist: float) -> bool:
	if not r.senses.sees or dist > r.data.attack_range or dist < 40.0:
		return false
	var v := to_prey()
	return minf(absf(v.x), absf(v.y)) < 15.0


## Menyejajarkan diri dengan sumbu terdekat, sambil menjaga jarak serbu.
func chase(delta: float, dist: float) -> bool:
	if not r.senses.sees or dist > 260.0:
		return false
	var at := r.prey().global_position
	var v := r.global_position - at
	var goal := at + (Vector2(signf(v.x + 0.01) * 145.0, 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y + 0.01) * 125.0))
	if not Router.world.level.grid.is_free(goal):
		goal = at + Vector2(-signf(v.x + 0.01) * 145.0, 0)
	if not Router.world.level.grid.is_free(goal):
		return false
	r.go_to(goal, r.data.chase_speed, delta, 5.0)
	r.play("move", 1.3)
	_trail(delta, 0.16)
	return true


func _trail(delta: float, every: float) -> void:
	_spark -= delta
	if _spark <= 0.0 and r.velocity.length() > 60.0:
		_spark = every
		Fx.spawn("zap", r.global_position + Vector2(0, -2), 0.0, true, Color(1.0, 0.86, 0.6), 0.5)


func begin() -> void:
	committed = false
	_go = false
	var v := to_prey()
	_dir = Vector2(signf(v.x + 0.01), 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y + 0.01))
	r.face(_dir)
	r.play("windup", 1.0, true)
	r.telegraph.line(r.global_position, LENGTH, 24.0, _dir.angle(), r.data.windup)
	Sound.play_at("rel_jerit", r.global_position)


func tick(t: float, delta: float) -> bool:
	if t < r.data.windup:
		r.stop_moving(delta)
		return false
	if not _go:
		_go = true
		committed = true
		r.play("attack", 1.0, true)
		strike(16.0, _dir * 10.0, 260.0, 1.0, true)
	var k := (t - r.data.windup) / r.data.active
	r.velocity = _dir * SPEED * (1.0 - k * 0.35)
	_trail(delta, 0.04)
	if k > 0.12 and r.get_slide_collision_count() > 0 and r.get_real_velocity().length() < 200.0:
		cancel()
		Sound.play_at("bos_hentak", r.global_position, -8.0)
		Fx.spawn("hit_big", r.global_position + _dir * 14.0 + Vector2(0, -8))
		Events.shake.emit(0.3)
		r.change("disabled", {"time": 1.9})
		return false
	return k >= 1.0


func hit_factor(_info: Dictionary) -> float:
	return 1.4 if r.state_name() in ["recover", "disabled"] else 1.0
