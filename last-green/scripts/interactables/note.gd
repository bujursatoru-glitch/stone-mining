@tool
class_name Note
extends Interactable
## Surat atau catatan yang bisa dibaca. Isinya dari berkas lokalisasi: catatan.<id>.judul dan catatan.<id>.isi

@export var note_id := ""
@export var flag: StringName
@export var gives: Dictionary[String, int] = {}
@export var vanish := false


func _init() -> void:
	prompt = "ui.baca"


func can_interact() -> bool:
	return super() and not (vanish and is_done())


func refresh() -> void:
	super()
	if vanish and is_done():
		visible = false


func interact(_player: Player) -> void:
	var first := not is_done()
	if first:
		put_state({"baca": true})
		for id: String in gives:
			Game.give(StringName(id), gives[id], false, true)
		var notes: Array = Game.flags.get("catatan", [])
		if not note_id in notes:
			notes.append(note_id)
			Game.flags["catatan"] = notes
	Sound.play("ui_ok")
	Events.open_screen.emit(&"note", note_id)
	if flag != &"":
		Game.set_flag(flag)
	refresh()
