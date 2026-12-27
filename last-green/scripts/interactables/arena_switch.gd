@tool
class_name ArenaSwitch
extends Interactable
## Saklar yang hanya berguna selama pertarungan bos (pompa peron metro). Bos mengatur ulang semuanya setelah celahnya tertutup.

var on := false


func _init() -> void:
	prompt = "ui.nyalakan"


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		add_to_group("saklar_bos")


func is_done() -> bool:
	return on or (condition != "" and Game.test("!" + condition) and Router.world != null and Router.world.boss == null)


func can_interact() -> bool:
	return is_visible_in_tree() and not on and Router.world != null and Router.world.boss is Boss and (Router.world.boss as Boss).awake and not (Router.world.boss as Boss).exposed


func reset() -> void:
	on = false
	refresh()


func interact(_player: Player) -> void:
	on = true
	Sound.play("pompa")
	Fx.spawn("zap", global_position + Vector2(0, -20))
	Events.noise.emit(global_position, 140.0, &"pukul")
	refresh()
	Events.boss_switch.emit()
