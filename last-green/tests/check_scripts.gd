extends SceneTree
## Memuat semua skrip, scene, dan shader; gagal bila ada yang tidak bisa dikompilasi.


func _initialize() -> void:
	var bad := 0
	var n := 0
	for path in _walk("res://"):
		n += 1
		var r := load(path)
		if r == null or (r is GDScript and not r.can_instantiate()):
			bad += 1
			print("GAGAL ", path)
	print("diperiksa: %d, gagal: %d" % [n, bad])
	quit(1 if bad else 0)


func _walk(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["gd", "tscn", "tres", "gdshader"]:
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and d != "art" and d != "audio":
			out.append_array(_walk(dir.path_join(d)))
	return out
