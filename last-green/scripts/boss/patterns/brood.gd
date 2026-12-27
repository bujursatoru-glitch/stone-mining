extends BossPattern
## Memanggil bala bantuan dari tepi arena. Jumlahnya dibatasi supaya arena tidak pernah penuh sesak.

const LIMIT := 4

var _called := false


func enter() -> void:
	_called = false
	b.play("windup", 0.7, true)
	Sound.play("bos_raung" if b.family == "helix" else "mutan_geram", 0.0)


func tick(t: float, _delta: float) -> bool:
	if t > 0.8 and not _called:
		_called = true
		call_all(b)
	return t > 1.5


static func call_all(b: Boss) -> void:
	var alive := 0
	for id: String in Router.world.robots.active:
		alive += 1 if id.begins_with("bala:") and not (Router.world.robots.active[id] as Robot).dead else 0
	var i := 0
	for kind: String in b.brood():
		if alive >= LIMIT:
			return
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := b.arena.get_center() + Vector2(side * (b.arena.size.x / 2.0 - 36.0), randf_range(-0.2, 0.3) * b.arena.size.y)
		if not Router.world.level.grid.is_free(at):
			at = b.arena.get_center() + Vector2(side * b.arena.size.x * 0.25, 30.0)
		Fx.spawn("smoke" if b.family == "helix" else "leaf_burst", at)
		Router.world.robots.summon(kind, at, "bala:bos%d:%d" % [i, Time.get_ticks_usec()])
		alive += 1
		i += 1
