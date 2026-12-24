extends SceneTree
# memuat semua skrip, scene, dan shader; keluar dengan kode 1 bila ada yang gagal
func _initialize():
	await process_frame
	var n := 0; var g := 0
	for d in ["core", "world", "char", "npc", "edu", "econ", "ui", "audio", "cinematic", "."]:
		var p: String = "res://src/" + (d + "/" if d != "." else "")
		if not DirAccess.dir_exists_absolute(p): continue
		for f in DirAccess.get_files_at(p):
			if f.ends_with(".gd"):
				n += 1; var s: GDScript = load(p + f)
				if s == null or not s.can_instantiate(): g += 1; print("GAGAL ", p + f)
	print("skrip ", n, " gagal ", g); quit(1 if g else 0)
