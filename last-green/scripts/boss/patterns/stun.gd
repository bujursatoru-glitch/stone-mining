extends BossPattern
## Goyah: inti di dada terbuka dan semua serangan masuk penuh.

var _arc := 0.0


func enter() -> void:
	b.exposed = true
	b.velocity = Vector2.ZERO
	b.play("stun", 1.0, true)
	Sound.play("bos_pusing" if b.family == "helix" else "mutan_sakit")
	Events.toast.emit(tr("ui.inti_terbuka"), &"i_petir")


func exit() -> void:
	super()
	b.exposed = false


func tick(t: float, delta: float) -> bool:
	_arc -= delta
	if _arc <= 0.0:
		_arc = 0.3
		Fx.spawn("stun", b.global_position + Vector2(randf_range(-14, 14), randf_range(-46, -20)))
	return t > float(arg.get("time", 3.0))
