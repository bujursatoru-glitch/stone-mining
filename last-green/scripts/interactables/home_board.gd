@tool
class_name HomeBoard
extends Interactable
## Papan rencana di Laundry: membuka layar peningkatan rumah aman.


func _init() -> void:
	human_only = true
	prompt = "ui.rumah_aman"


func interact(_player: Player) -> void:
	Events.open_screen.emit(&"home", null)


func is_done() -> bool:
	return false
