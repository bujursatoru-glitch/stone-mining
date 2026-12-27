extends BossPattern
## Cincin peluru yang melebar, tiap cincin punya celah. Berjalan mengikuti celahnya.

const WINDUP := 0.75

var _n := 0
var _gap := 0.0


func enter() -> void:
	_n = 0
	_gap = (b.prey().global_position - b.global_position).angle() + randf_range(0.5, 1.0) * (1.0 if randf() < 0.5 else -1.0)
	b.play("windup", 1.0, true)
	b.telegraph.circle(b.global_position, 52.0, WINDUP)
	Sound.play("isi_tembak", 0.0)


func tick(t: float, _delta: float) -> bool:
	var rings := 1 + b.phase
	if _n < rings and t > WINDUP + _n * 0.55:
		b.play("attack", 1.2, true)
		Sound.play("tembak", -1.0)
		var count := 16
		for i in count:
			var a := TAU * i / count
			if absf(angle_difference(a, _gap)) < 0.62:
				continue
			var d := Vector2.from_angle(a)
			Router.world.shoot(b.global_position + d * (b.body + 8.0), d, 128.0 + 14.0 * b.phase, 11.0, b)
		_gap += 0.7 if _n % 2 == 0 else -0.4
		_n += 1
	return t > WINDUP + rings * 0.55 + 0.5
