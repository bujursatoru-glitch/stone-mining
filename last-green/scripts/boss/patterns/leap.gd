extends BossPattern
## Melompat tinggi lalu jatuh di tempat pemain. Bayangannya mengikuti sebentar, lalu terkunci.

const UP := 0.45
const FOLLOW := 0.55
const LOCK := 0.42

var _at := Vector2.ZERO
var _from := Vector2.ZERO
var _landed := false


func enter() -> void:
	_landed = false
	_from = b.global_position
	_at = _from
	b.velocity = Vector2.ZERO
	b.play("crouch", 1.2, true)
	Sound.play("bos_serbu", -2.0)


func exit() -> void:
	super()
	b.veiled = false
	b.sprite.position = Vector2.ZERO


func tick(t: float, delta: float) -> bool:
	if t < UP:
		return false
	var air := t - UP
	if not _landed:
		if not b.veiled:
			b.veiled = true
			b.telegraph.circle(b.prey().global_position, 54.0, FOLLOW + LOCK)
			Fx.spawn("dust", b.global_position)
		if air < FOLLOW:
			_at = b.in_arena(b.prey().global_position, 40.0)
			b.telegraph.aim(_at, 0.0)
		var k := clampf(air / (FOLLOW + LOCK), 0.0, 1.0)
		b.global_position = _from.lerp(_at, k)
		b.sprite.position.y = -sin(k * PI) * 170.0
		if air >= FOLLOW + LOCK:
			_landed = true
			b.veiled = false
			b.global_position = _at
			b.sprite.position = Vector2.ZERO
			b.play("attack", 1.0, true)
			b.blast(_at, 54.0, 24.0, 320.0, true)
			Fx.spawn("slam", _at, 0.0, true, Color.WHITE, 1.5)
			Fx.crack(_at)
			Fx.spawn("shock", _at, 0.0, true, Color.WHITE, 1.2)
			Sound.play("bos_hentak", 2.0)
			Events.shake.emit(1.0)
			Settings.vibrate(90)
	return air > FOLLOW + LOCK + (1.2 if b.phase < 3 else 0.85)
