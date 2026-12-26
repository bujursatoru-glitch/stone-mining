extends PlayerState
## Makan, minum, memakai obat. Bisa gagal bila terkena serangan sebelum selesai.

var _item: StringName
var _done := false


func enter(arg := {}) -> void:
	_item = arg.item
	_done = false
	p.velocity *= 0.3
	p.play("use", 0.85)


func tick(delta: float) -> void:
	p.accelerate(Vector2.ZERO, delta)
	if p.sprite.frame >= 2 and not _done:
		_done = true
		var d := DB.item(_item)
		if Game.use_item(_item):
			Sound.play("minum" if d.thirst > d.hunger else ("pulih" if d.health > 0.0 else "makan"))
			Fx.spawn("heal", p.global_position + Vector2(0, -22))
			Events.toast.emit(d.display_name(), &"")
	if not p.sprite.is_playing():
		p.change("idle")
