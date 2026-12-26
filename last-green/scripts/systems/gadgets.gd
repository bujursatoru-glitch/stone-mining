class_name Gadgets
extends RefCounted
## Efek alat sekali pakai: EMP melumpuhkan robot di sekitar, umpan suara menarik robot menjauh.


static func fire(d: ItemData, p: Player) -> void:
	match d.id:
		&"emp":
			Sound.play("emp")
			Fx.spawn("emp", p.global_position, 0.0, false, Color.WHITE, d.radius / 80.0)
			Events.flash.emit(Color(0.4, 0.95, 0.95, 0.35))
			Events.shake.emit(0.4)
			for r: Node2D in p.get_tree().get_nodes_in_group("robot"):
				if r.global_position.distance_to(p.global_position) < d.radius + r.aim_radius():
					r.emp(d.duration)
		&"umpan_suara":
			Router.world.spawn_decoy(p.global_position, p.dir_vector(), d)
	Game.set_flag(StringName("alat_" + d.id))
