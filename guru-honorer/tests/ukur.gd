extends SceneTree
# beban adegan per tingkat kualitas: draw call, segitiga, memori. -- q=0,1,2,3
func _initialize(): _go.call_deferred()
func _go():
	var arg := {}
	for a in OS.get_cmdline_user_args(): arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	await process_frame
	var G = root.get_node("Game"); var St = root.get_node("Setelan"); St.PATH; G.dir = "user://ukur"; DirAccess.make_dir_recursive_absolute(G.dir)
	var u = load("res://src/utama.tscn").instantiate(); root.add_child(u); current_scene = u
	while u.mode == "muat": await process_frame
	u._cipta(); await process_frame; G.S.nama = "Uji"; G.S.mapel = 0; u.bot = true; u.sinema.bot = true; u.permainan_baru(); while u.mode != "main" or u.sibuk > 0: await process_frame
	var T := {"rumah": [Vector3(-150, .6, 8), 200.0, 6.0], "jalan desa": [Vector3(-60, .1, 17), 90.0, 9.0], "lapangan": [Vector3(5, .1, 8), 200.0, 9.5], "kelas": [Vector3(-2.5, .5, -36.4), 270.0, 7.6], "sungai": [Vector3(68, .3, -40), 120.0, 17.0]}
	for q in (arg.get("q", "0,1,2,3,4") as String).split(","):
		St.atur_grafis(St.isi_preset(int(q)))
		for k in T:
			G.S.jam = T[k][2]; u.pemain.global_position = T[k][0]; u.pemain.yaw = deg_to_rad(T[k][1])
			for i in 14: await process_frame
			print("q%s %-11s draw=%4d  segitiga=%7d  objek=%4d  tekstur=%dMB  buffer=%dMB" % [q, k, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576])
	print("memori statis ", OS.get_static_memory_usage() / 1048576, "MB"); quit()
