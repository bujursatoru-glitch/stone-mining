extends BossPattern
## Jeda bos yang berakar di tempat: saat untuk bernapas dan membaca keadaan.


func enter() -> void:
	b.velocity = Vector2.ZERO
	b.play("idle")


func tick(t: float, _delta: float) -> bool:
	return t > [1.5, 1.15, 0.9][b.phase - 1] * [1.3, 1.0, 0.85, 0.8][Game.difficulty]
