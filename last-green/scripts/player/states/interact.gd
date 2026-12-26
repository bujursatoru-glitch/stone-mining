extends PlayerState
## Gerakan tangan saat membuka, mengambil, atau menekan sesuatu; aksinya terjadi di tengah animasi.

var _target: Interactable
var _done := false


func enter(arg := {}) -> void:
	_target = arg.get("target")
	_done = false
	p.velocity = Vector2.ZERO
	p.face(_target.focus_point() - p.global_position)
	p.play("interact", _target.gesture_speed)


func tick(delta: float) -> void:
	p.accelerate(Vector2.ZERO, delta)
	if p.sprite.frame >= 2 and not _done:
		_done = true
		if is_instance_valid(_target) and _target.can_interact():
			_target.interact(p)
	if p.state == self and not p.sprite.is_playing():
		p.change("idle")
