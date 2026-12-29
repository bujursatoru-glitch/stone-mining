@tool
class_name Hook
extends Node2D
## Titik kait untuk Hook Lash: besi menonjol di seberang celah. Sulur ABYSS menarik Sam ke titik mendaratnya.

const REACH := 190.0

@export var landing := Vector2.ZERO  ## tempat mendarat, relatif terhadap kait

var _t := randf() * 6.0


func _ready() -> void:
	add_to_group("kait")


func _process(delta: float) -> void:
	_t += delta
	if Engine.is_editor_hint() or (Router.world and Router.world.player and Router.world.player.global_position.distance_to(global_position) < 320.0):
		queue_redraw()


func _draw() -> void:
	var lit := not Engine.is_editor_hint() and Game.has_abyss()
	draw_rect(Rect2(-3, -30, 6, 30), Color("15131f"))
	draw_rect(Rect2(-2, -29, 3, 28), Color("5a5560"))
	draw_rect(Rect2(-7, -33, 14, 5), Color("15131f"))
	draw_rect(Rect2(-6, -32, 12, 3), Color("7a4a3a"))
	if lit:
		var r := 7.0 + roundf(sin(_t * 3.0) * 1.5)
		draw_arc(Vector2(0, -31), r, 0.0, TAU, 14, Color(0.92, 0.2, 0.24, 0.75), 1.0)
