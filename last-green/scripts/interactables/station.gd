@tool
class_name Station
extends Interactable
## Meja kerja dan dapur: membuka layar rakitan.

@export var station := RecipeData.Station.WORKBENCH


func _init() -> void:
	human_only = true


func interact(_player: Player) -> void:
	Events.open_screen.emit(&"craft", station)


func is_done() -> bool:
	return false
