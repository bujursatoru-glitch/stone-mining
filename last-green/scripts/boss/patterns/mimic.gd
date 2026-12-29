extends BossPattern
## Cermin Abyss Guard: ia menunggu diserang. Pukulan ringan ditelan; pukulan berat atau Hook Lash memecahkannya.


func enter() -> void:
	b.velocity = Vector2.ZERO
	b.play("crouch", 1.0, true)
	(b as AbyssMirror).guarding = 2.6
	Sound.play("abs_perisai")
	Fx.spawn("abs_guard", b.global_position + Vector2(0, -16), 0.0, false, Color(0.6, 0.9, 1.4))
	Events.toast.emit(tr("ui.pecahkan_perisai"), &"i_perisai")


func exit() -> void:
	super()
	(b as AbyssMirror).guarding = 0.0


func tick(t: float, _delta: float) -> bool:
	b.face(b.prey().global_position - b.global_position)
	return t > 0.3 and (b as AbyssMirror).guarding <= 0.0
