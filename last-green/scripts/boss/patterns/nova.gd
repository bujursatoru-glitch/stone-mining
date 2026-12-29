extends BossPattern
## Cermin Overdrive: tiga gelombang melingkar yang makin jauh. Masuk ke celah di antara gelombang.

const GAP := 0.62
const WINDUP := 0.95
const RINGS := [58.0, 104.0, 152.0]

var _n := 0


func enter() -> void:
	_n = 0
	b.velocity = Vector2.ZERO
	b.play("windup", 0.8, true)
	Sound.play("abs_ledak" if b.family != "mutan" else "inang_raung", -2.0)
	b.telegraph.circle(b.global_position, RINGS[0], WINDUP)


func tick(t: float, _delta: float) -> bool:
	if _n < RINGS.size() and t > WINDUP + _n * GAP:
		var r: float = RINGS[_n]
		b.play("attack", 1.0, true)
		var d := b.prey().global_position - b.global_position
		if Telegraph.inside(d, r) and (_n == 0 or not Telegraph.inside(d, RINGS[_n - 1] - 6.0)):
			b.prey().take_hit({"damage": 17.0, "knockback": 220.0, "from": b.global_position, "heavy": true, "source": b})
		Fx.spawn("abs_ledak", b.global_position, 0.0, true, Color(0.7, 0.95, 1.5) if b.family != "mutan" else Color.WHITE, 0.6 + 0.42 * _n)
		Sound.play("bos_hentak", -3.0)
		Events.shake.emit(0.45)
		_n += 1
		if _n < RINGS.size():
			b.telegraph.circle(b.global_position, RINGS[_n], GAP)
	return t > WINDUP + GAP * 3.0 + 0.6
