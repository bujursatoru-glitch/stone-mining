@tool
class_name RobotSpawn
extends Marker2D
## Titik muncul robot. Rute patroli relatif terhadap titik ini.

@export_enum("crawler", "drone", "sentinel", "hound", "bulwark", "weaver", "reclaimer", "stalker", "grazer", "sporeling", "rift", "matriarch", "bloom", "maw", "rootbound", "grafted", "choir") var kind := "crawler"
@export var route := PackedVector2Array()
@export var condition := ""
## Robot cerita tidak muncul lagi setelah pemain beristirahat.
@export var permanent := false
## Penjaga tetap: boleh terlihat sejak pemain masuk area.
@export var still := false
## Hanya muncul mulai kesulitan ini (0 Cerita .. 3 Kepunahan).
@export_range(0, 3) var min_difficulty := 0


func _draw() -> void:
	if Engine.is_editor_hint():
		var pts := PackedVector2Array([Vector2.ZERO])
		pts.append_array(route)
		if pts.size() > 1:
			draw_polyline(pts, Color(1, 0.4, 0.3, 0.7), 2.0)
