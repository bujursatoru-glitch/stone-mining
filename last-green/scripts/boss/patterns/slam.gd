extends BossPattern
## Hantaman dua tangan ke tempat pemain berdiri. Fase 2: disusul gelombang kejut melingkar yang harus dilompati dengan berguling.

const WINDUP := 0.92

var _at := Vector2.ZERO
var _hit := false
var _ring := -1.0


func enter() -> void:
	_hit = false
	_ring = -1.0
	var to := b.prey().global_position - b.global_position
	b.face(to)
	_at = b.global_position + to.limit_length(74.0)
	b.velocity = Vector2.ZERO
	b.play("windup", 4.0 / WINDUP / 8.0, true)
	b.telegraph.circle(_at, 46.0, WINDUP)
	Sound.play_at("ayun_kuat", b.global_position)


func tick(t: float, delta: float) -> bool:
	if t >= WINDUP and not _hit:
		_hit = true
		b.play("attack", 1.0, true)
		b.hitbox.set_circle(42.0, _at - b.global_position)
		b.hitbox.activate({"damage": 22.0, "knockback": 260.0, "from": b.global_position, "heavy": true, "source": b})
		Fx.spawn("slam", _at, 0.0, true, Color.WHITE, 1.2)
		Fx.crack(_at)
		for i in 4:
			Fx.spawn("dust", _at + Vector2.from_angle(i * TAU / 4.0) * 30.0)
		Sound.play("bos_hentak")
		Events.shake.emit(0.75)
		Settings.vibrate(80)
		if b.phase >= 2:
			_ring = 0.0
			Fx.spawn("shock", _at, 0.0, true, Color.WHITE, 1.35)
	if t > WINDUP + 0.16:
		b.hitbox.deactivate()
	if _ring >= 0.0:
		_shockwave(delta)
	return t > WINDUP + (1.05 if b.phase == 1 else 0.85)


## Cincin melebar; hanya melukai yang berdiri tepat di tepinya.
func _shockwave(delta: float) -> void:
	var before := _ring
	_ring += delta * 300.0
	var to := b.prey().global_position - _at
	var d := Vector2(to.x, to.y / Telegraph.SQUASH).length()
	if d > 48.0 and d >= before - 6.0 and d <= _ring + 6.0 and _ring < 150.0:
		b.prey().take_hit({"damage": 12.0, "knockback": 150.0, "from": _at, "heavy": false})
