@tool
class_name FloorDecal
extends Sprite2D
## Tempelan lantai: genangan, lumut, karpet, kertas.

@export var id: String = "":
	set(v):
		id = v
		if v != "" and is_inside_tree():
			PropLib.setup_sprite(self, v)


func _ready() -> void:
	if id != "":
		PropLib.setup_sprite(self, id)
