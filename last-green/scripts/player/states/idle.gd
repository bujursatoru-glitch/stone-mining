extends PlayerState
## Diam: bernapas, menunggu masukan.


func enter(_arg := {}) -> void:
	p.play("idle", 1.0, true)


func tick(delta: float) -> void:
	p.accelerate(Vector2.ZERO, delta)
	if PlayerActions.start(p):
		return
	if p.move_input() != Vector2.ZERO:
		p.change("move")
