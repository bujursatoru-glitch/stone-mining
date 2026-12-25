extends SceneTree
# Pemain yang tidak sabar: menu dibuka secepat mungkin sesudah judul muncul. Grafis tidak boleh ikut turun ke mode aman.
# xvfb-run godot --path . --rendering-method gl_compatibility --rendering-driver opengl3_es -s tests/cepat.gd -- ke=setelan|lanjut
var u: Node
func _initialize() -> void: _jalan.call_deferred()
func _jalan() -> void:
	await process_frame
	var ke := "setelan"
	for a in OS.get_cmdline_user_args(): if a.begins_with("ke="): ke = a.substr(3)
	var St: Node = root.get_node("Setelan")
	u = load("res://src/utama.tscn").instantiate(); root.add_child(u); current_scene = u
	while u.mode == "muat": await process_frame
	await process_frame
	if ke == "setelan": u.menu.pengaturan()
	elif ke == "tirai": u._tutup_tirai("", .1)
	var t := 0.0
	while t < 7.0: t += root.get_process_delta_time(); await process_frame
	print("ke=%s mode aman: %s" % [ke, St.aman], "  GAGAL" if St.aman else "  ok")
	quit(1 if St.aman else 0)
