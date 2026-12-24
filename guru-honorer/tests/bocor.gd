extends SceneTree
# kebocoran: judul -> permainan baru -> judul berulang; jumlah objek/node harus stabil
func _initialize(): _go.call_deferred()
func _go():
	await process_frame
	var G = root.get_node("Game"); G.dir = "user://ukur"; DirAccess.make_dir_recursive_absolute(G.dir)
	var u = load("res://src/utama.tscn").instantiate(); u.bot = true; root.add_child(u); current_scene = u; var h := []
	while u.mode == "muat": await process_frame
	for x in ["percakapan", "sesi", "meja", "sinema"]: u.get(x).bot = true
	for i in 8:
		u._cipta(); await process_frame; G.S.nama = "Uji"; G.S.mapel = i; u.permainan_baru()
		while u.mode != "main" or u.sibuk > 0: await process_frame
		u.ponsel.buka(i % 6) if u.ponsel.has_method("buka") else null
		for k in 60: await process_frame
		u.ke_judul()
		for k in 60: await process_frame
		h.append([Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage() / 1024])
		print("putaran %d objek=%d node=%d yatim=%d memori=%dKB" % [i, h[-1][0], h[-1][1], h[-1][2], h[-1][3]])
	quit()
