@tool
class_name ActionPoint
extends Interactable
## Titik serbaguna: menuntut barang tertentu, lalu menyalakan penanda cerita dan/atau memulai dialog.
## Dipakai untuk generator, terminal gerbang, radio, dan benda yang hanya diperiksa.

@export var needs: Dictionary[String, int] = {}
@export var consume := true
@export var flag: StringName
@export var dialogue := ""
@export var missing_dialogue := ""
@export var sound := "saklar"
@export var gives: Dictionary[String, int] = {}
@export var repeatable := false
## Penanda yang dipadamkan saat dipakai (misalnya kerusakan yang diperbaiki).
@export var clears: StringName


func is_done() -> bool:
	return Game.flag(String(flag)) if flag != &"" else super()


func can_interact() -> bool:
	return super() and (repeatable or not is_done())


func interact(_player: Player) -> void:
	if not needs.is_empty() and not Game.bag.has_all(needs):
		Sound.play("ui_gagal")
		if missing_dialogue != "":
			Router.world.talk(missing_dialogue)
		else:
			var names := PackedStringArray()
			for id: String in needs:
				names.append("%s %d/%d" % [DB.item(StringName(id)).display_name(), Game.bag.count(StringName(id)), needs[id]])
			Events.toast.emit(tr("ui.butuh") % ", ".join(names), &"i_rakit")
		return
	if consume:
		for id: String in needs:
			Game.bag.remove(StringName(id), needs[id])
	Sound.play(sound)
	for id: String in gives:
		Game.give(StringName(id), gives[id], false, not repeatable)
	if clears != &"":
		Game.set_flag(clears, false)
	if uid != "" and flag == &"" and not repeatable:
		put_state({"selesai": true})
	if flag != &"":
		Game.set_flag(flag)
	refresh()
	if dialogue != "":
		Router.world.talk(dialogue)
