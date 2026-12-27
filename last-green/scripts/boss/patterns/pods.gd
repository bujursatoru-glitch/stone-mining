extends BossPattern
## Kantong spora dilempar beruntun ke tempat pemain akan berada. Terus bergerak; yang mendarat meninggalkan awan sebentar.

const FALL := 0.95

var _shots: Array = []
var _n := 0


func enter() -> void:
	_shots.clear()
	_n = 0
	b.play("windup", 1.0, true)


func tick(t: float, _delta: float) -> bool:
	var total := 3 + b.phase
	if _n < total and t > 0.35 + _n * 0.42:
		_n += 1
		var p := b.prey()
		var at := b.in_arena(p.global_position + p.velocity.limit_length(110.0) * 0.55 + (Vector2.ZERO if _n % 2 else Vector2.from_angle(randf() * TAU) * 34.0))
		b.mark().circle(at, 30.0, FALL)
		b.play("attack", 1.2, true)
		Sound.play_at("desis", b.global_position, -3.0)
		_shots.append([t + FALL, at])
	while not _shots.is_empty() and t >= _shots[0][0]:
		var at: Vector2 = _shots.pop_front()[1]
		b.blast(at, 30.0, 14.0, 120.0)
		Fx.spawn("spora", at + Vector2(0, -8), 0.0, false, Color.WHITE, 1.3)
		Sound.play_at("spora", at)
		Events.shake.emit(0.12)
		if randf() < 0.5:
			SporeCloud.put(at, 26.0, 3.0)
	return _n >= total and _shots.is_empty()
