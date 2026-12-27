extends BossPattern
## Barisan duri akar merambat dari badan bos ke arah pemain. Fase lanjut: tiga barisan berbentuk kipas; berdirilah di antaranya.

const WINDUP := 0.85

var _dirs: Array[float] = []
var _hit := false


func enter() -> void:
	_hit = false
	_dirs.clear()
	var a := (b.prey().global_position - b.global_position).angle()
	for i in ([0] if b.phase == 1 else [-1, 0, 1]):
		_dirs.append(a + i * 0.52)
	b.play("windup", 1.0, true)
	Sound.play("akar", 0.0)
	for d in _dirs:
		b.mark().line(b.global_position + Vector2.from_angle(d) * 26.0, 330.0, 28.0, d, WINDUP)


func tick(t: float, _delta: float) -> bool:
	if t >= WINDUP and not _hit:
		_hit = true
		b.play("attack", 1.0, true)
		Events.shake.emit(0.5)
		Sound.play("akar", 3.0)
		for d in _dirs:
			var v := Vector2.from_angle(d)
			for i in 7:
				Fx.spawn("akar", b.global_position + v * (48.0 + 44.0 * i))
			var to := b.prey().global_position - b.global_position
			var along := to.dot(v)
			if along > 20.0 and along < 360.0 and absf(to.cross(v)) < 19.0 and not _sheltered():
				b.prey().take_hit({"damage": 18.0, "knockback": 200.0, "from": b.prey().global_position - v.orthogonal() * signf(to.cross(v) + 0.01), "heavy": true, "source": b})
	return t > WINDUP + 0.7


## Dinding akar atau tiang di antara bos dan pemain menahan duri.
func _sheltered() -> bool:
	var q := PhysicsRayQueryParameters2D.create(b.global_position + (b.prey().global_position - b.global_position).normalized() * (b.body + 8.0), b.prey().global_position, 1)
	q.exclude = [b.get_rid()]
	return not b.get_world_2d().direct_space_state.intersect_ray(q).is_empty()
