extends RobotAttack
## Sporeling: kecil dan bergerombol. Mudah pecah, tetapi pecahnya meninggalkan awan spora; jangan berdiri di atasnya.

var _dir := Vector2.DOWN
var _go := false


func begin() -> void:
	committed = false
	_go = false
	_dir = to_prey().normalized()
	r.face(_dir)
	r.play("windup", 1.0, true)
	r.telegraph.circle(r.global_position + _dir * 24.0, 15.0, r.data.windup)
	Sound.play_at("cicit", r.global_position)


func tick(t: float, delta: float) -> bool:
	if t < r.data.windup:
		r.stop_moving(delta)
		return false
	if not _go:
		_go = true
		committed = true
		r.play("attack", 1.0, true)
		strike(11.0, _dir * 6.0, 70.0)
	r.velocity = _dir * 175.0
	return t > r.data.windup + r.data.active


func on_destroyed() -> void:
	SporeCloud.put(r.global_position, 30.0, 4.0)
