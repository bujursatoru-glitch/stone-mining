@tool
class_name Doorway
extends Interactable
## Pintu ke area lain. Bisa dikunci sampai syarat cerita terpenuhi atau pemain punya kuncinya.

@export var to_level := ""
@export var to_marker := "masuk"
@export var locked_unless := ""
@export var locked_text := "ui.terkunci"
## Barang yang membuka kunci (dipakai habis sekali).
@export var key_item: StringName


func _init() -> void:
	prompt = "ui.masuk"
	rank = 0.4


func is_locked() -> bool:
	if world_state().get("terbuka", false):
		return false
	return (locked_unless != "" and not Game.test(locked_unless)) or (key_item != &"" and Game.bag.count(key_item) == 0)


func interact(_player: Player) -> void:
	if is_locked():
		Sound.play("terkunci")
		Events.toast.emit(tr(locked_text), &"i_kunci")
		Game.set_flag(StringName("coba_" + uid))
		return
	if key_item != &"" and not world_state().get("terbuka", false):
		put_state({"terbuka": true})
		Sound.play("saklar")
	Sound.play("pintu")
	Events.noise.emit(global_position, 110.0, &"pintu")
	Router.go_level(to_level, to_marker)
