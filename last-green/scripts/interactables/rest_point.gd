@tool
class_name RestPoint
extends Interactable
## Tempat tidur di safehouse: memulihkan tenaga lalu menawarkan simpan manual.

@export var can_rest := true


func _init() -> void:
	prompt = "ui.istirahat"


func is_done() -> bool:
	return false


func interact(_player: Player) -> void:
	Events.open_screen.emit(&"rest" if can_rest else &"save", null)
