class_name SaveList
extends VBoxContainer
## Daftar slot simpanan; mode simpan atau muat.

signal chosen(slot: int)

var _saving := false


func _init(saving := false) -> void:
	_saving = saving


func _ready() -> void:
	add_theme_constant_override("separation", 5)
	fill()


func fill() -> void:
	UiKit.clear(self)
	for s in range(1 if _saving else 0, SaveGame.SLOTS + 1):
		var info := SaveGame.peek(s)
		var title := tr("ui.otomatis") if s == 0 else tr("ui.slot") % s
		var b := UiKit.button("", func() -> void: chosen.emit(s))
		b.custom_minimum_size = Vector2(300, 38)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = DB.ui_icon(&"i_simpan")
		b.add_theme_font_size_override("font_size", UiKit.fs(12))
		if info.is_empty():
			b.text = "%s\n%s" % [title, tr("ui.kosong")]
			b.disabled = not _saving
		else:
			var d: Dictionary = info.data
			b.text = "%s  ·  %s\n%s  ·  %s %d  ·  %s" % [title, d.name, tr("tempat." + str(d.level)), tr("ui.hari"), int(d.day), UiKit.time_text(d.time)]
		add_child(b)
