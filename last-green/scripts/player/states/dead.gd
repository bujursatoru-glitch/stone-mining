extends PlayerState
## Jatuh. Permainan melanjutkan dari simpanan terakhir.


func enter(arg := {}) -> void:
	var from: Vector2 = arg.get("from", p.global_position)
	p.velocity = (p.global_position - from).normalized() * 160.0
	p.play("defeat", 0.9)
	p.control = false
	p.invulnerable = 999.0
	Sound.play("pemain_jatuh")
	Game.stats.jatuh += 1
	Events.player_died.emit()
	p.died.emit()


func tick(delta: float) -> void:
	p.accelerate(Vector2.ZERO, delta * 0.5)
