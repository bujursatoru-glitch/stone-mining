extends BossPattern
## Pergantian fase: meraung, lampu arena memerah, memanggil dua crawler.

var _called := false


func enter() -> void:
	_called = false
	b.velocity = Vector2.ZERO
	b.play("windup", 0.5, true)
	Sound.play("bos_raung")
	Events.shake.emit(1.0)
	Events.flash.emit(Color(1.0, 0.3, 0.25, 0.4))
	Fx.spawn("shock", b.global_position, 0.0, true, Color.WHITE, 1.3)


func tick(t: float, _delta: float) -> bool:
	if t > 0.9 and not _called:
		_called = true
		for i in 2:
			var at := Vector2(b.arena.position.x + (34.0 if i == 0 else b.arena.size.x - 34.0), b.arena.get_center().y)
			Fx.spawn("smoke", at)
			Router.world.robots.summon("crawler", at, "bala:%d:%d" % [i, Time.get_ticks_msec()])
	return t > 1.7
