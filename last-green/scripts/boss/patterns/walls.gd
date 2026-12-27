extends BossPattern
## Akar tumbuh menjadi dinding yang membelah arena. Selalu ada celah; dinding juga menahan duri dan peluru.

var _done := false


func enter() -> void:
	_done = false
	b.play("windup", 0.8, true)
	Sound.play("akar", 3.0)


func tick(t: float, _delta: float) -> bool:
	if t > 0.5 and not _done:
		_done = true
		var box := b.arena
		var vertical := randf() < 0.5
		var p := b.prey().global_position
		var side := 58.0 if randf() < 0.5 else -58.0
		var span := box.size.y if vertical else box.size.x
		var gap := randf_range(0.25, 0.75) * span
		var c := 24.0
		while c < span - 20.0:
			if absf(c - gap) > 44.0:
				var at := Vector2(clampf(p.x + side, box.position.x + 30.0, box.end.x - 30.0), box.position.y + c) if vertical else Vector2(box.position.x + c, clampf(p.y + side, box.position.y + 30.0, box.end.y - 30.0))
				if at.distance_to(b.home) > 60.0:
					RootWall.put(at, 8.0)
			c += 30.0
	return t > 1.3
