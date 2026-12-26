@tool
class_name RobotSpawn
extends Marker2D
## Titik muncul robot. Rute patroli relatif terhadap titik ini.

@export_enum("crawler", "drone", "sentinel") var kind := "crawler"
@export var route := PackedVector2Array()
@export var condition := ""
## Robot cerita tidak muncul lagi setelah pemain beristirahat.
@export var permanent := false


func _draw() -> void:
	if Engine.is_editor_hint():
		var pts := PackedVector2Array([Vector2.ZERO])
		pts.append_array(route)
		if pts.size() > 1:
			draw_polyline(pts, Color(1, 0.4, 0.3, 0.7), 2.0)
