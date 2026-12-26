extends Control
## Layar pertama: kartu judul singkat selagi data disiapkan, lalu ke menu.


func _ready() -> void:
	var l := UiKit.label("LAST GREEN", 22, UiKit.GREEN)
	l.set_anchors_and_offsets_preset(PRESET_CENTER)
	l.grow_horizontal = GROW_DIRECTION_BOTH
	l.grow_vertical = GROW_DIRECTION_BOTH
	add_child(l)
	await get_tree().create_timer(0.5).timeout
	Router.to_title()
