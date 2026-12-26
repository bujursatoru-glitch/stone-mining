extends PlayerState
## Memakai alat: EMP di tempat, atau melempar umpan suara ke arah pandang.

var _done := false


func enter(_arg := {}) -> void:
	_done = false
	p.velocity *= 0.3
	p.play("use", 1.7)


func tick(delta: float) -> void:
	p.accelerate(Vector2.ZERO, delta)
	if p.sprite.frame >= 1 and not _done:
		_done = true
		var d := DB.item(Game.gadget)
		if d and Game.bag.remove(d.id, 1):
			Gadgets.fire(d, p)
	if not p.sprite.is_playing():
		p.change("idle")
