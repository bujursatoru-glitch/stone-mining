@tool
class_name RestPoint
extends Interactable
## Tempat tidur di safehouse: memulihkan tenaga lalu menawarkan simpan manual.

@export var can_rest := true


func _init() -> void:
	human_only = true
	prompt = "ui.istirahat"


func is_done() -> bool:
	return false


func interact(_player: Player) -> void:
	if Game.flag("pintu_rusak") and Game.level_id == "laundry":
		Sound.play("ui_gagal")
		Events.toast.emit(tr("ui.pintu_rusak"), &"i_kunci")
		Events.open_screen.emit(&"save", null)
		return
	Events.open_screen.emit(&"rest" if can_rest else &"save", null)
