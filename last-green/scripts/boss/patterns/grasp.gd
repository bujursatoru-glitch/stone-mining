extends BossPattern
## Tangan-tangan hitam muncul dari lantai mengikuti pemain, satu demi satu. Terus bergerak, jangan berputar di tempat.

const LEAD := 0.72

var _n := 0
var _marks: Array = []  ## [tempat, detik meledak]


func enter() -> void:
	_n = 0
	_marks.clear()
	b.play("windup", 1.0, true)
	Sound.play("abs_bisik", 4.0)


func tick(t: float, _delta: float) -> bool:
	var count := 3 + b.phase * 2
	var every := 0.46 if b.phase < 3 else 0.38
	if _n < count and t > 0.4 + _n * every:
		var p := b.prey()
		var at := b.in_arena(p.global_position + p.velocity * (0.32 if _n % 2 == 1 else 0.0), 22.0)
		b.mark().circle(at, 27.0, LEAD)
		_marks.append([at, t + LEAD])
		_n += 1
		if _n == 1:
			b.play("attack", 1.0, true)
	while not _marks.is_empty() and t > float(_marks[0][1]):
		var at: Vector2 = _marks.pop_front()[0]
		b.blast(at, 27.0, 15.0, 160.0)
		Fx.spawn("akar", at, 0.0, false, Color(0.32, 0.18, 0.26))
		Fx.spawn("abs_jejak", at)
		Sound.play("akar", -3.0)
		Events.shake.emit(0.16)
	return _n >= count and _marks.is_empty() and t > 0.4 + count * every + LEAD
