@tool
class_name PowerSwitch
extends Interactable
## Saklar teka-teki listrik. Bila semua saklar satu kelompok sesuai pola, penandanya menyala.

@export var group := ""
@export var index := 0
## Pola yang benar, misalnya "101".
@export var pattern := "101"
@export var solved_flag: StringName


func _init() -> void:
	prompt = "ui.tekan_saklar"
	gesture_speed = 2.0


func is_done() -> bool:
	return world_state().get("nyala", false)


func can_interact() -> bool:
	return super() and not Game.flag(String(solved_flag))


func interact(player: Player) -> void:
	put_state({"nyala": not is_done()})
	Sound.play("saklar")
	refresh()
	var now := ""
	for s: PowerSwitch in _siblings():
		now += "1" if s.is_done() else "0"
	if now == pattern:
		Game.set_flag(solved_flag)
		Sound.play("daya_nyala")
		Events.shake.emit(0.25)
		Events.toast.emit(player.tr("ui.daya_pulih"), &"i_petir")
	else:
		Events.noise.emit(global_position, 90.0, &"pukul")


func _siblings() -> Array:
	var out := []
	for n in get_parent().get_children():
		if n is PowerSwitch and n.group == group:
			out.append(n)
	out.sort_custom(func(a: PowerSwitch, b: PowerSwitch) -> bool: return a.index < b.index)
	return out
