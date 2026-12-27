extends BossPattern
## Pergantian fase: meraung, lampu arena memerah, memanggil bala bantuan.

var _called := false


func enter() -> void:
	_called = false
	b.velocity = Vector2.ZERO
	b.play("windup", 0.5, true)
	Sound.play("bos_raung" if b.family == "helix" else "lolong", 2.0)
	Events.shake.emit(1.0)
	Events.flash.emit(Color(1.0, 0.3, 0.25, 0.4))
	Fx.spawn("shock", b.global_position, 0.0, true, Color.WHITE, 1.3)


func tick(t: float, _delta: float) -> bool:
	if t > 0.9 and not _called:
		_called = true
		preload("res://scripts/boss/patterns/brood.gd").call_all(b)
	return t > 1.7
