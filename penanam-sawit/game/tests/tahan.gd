extends Node
## Uji ketahanan: menu, pindah tempat, tidur, simpan-muat, dan ganti bahasa berulang-ulang. Jumlah objek dan memori harus tetap.
## godot --headless --path . res://tests/tahan.tscn

const PLACES := [Vector2(620, 960), Vector2(2400, 900), Vector2(900, 300), Vector2(3300, 1300), Vector2(500, 1700)]


func _ready() -> void:
	SaveStore.dir = "user://tahan_simpanan"
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(3)
	var sim := Sim.new_game("Rani", "Kebun Rani", 4)
	Bot.new(sim).play(30)
	Game.sim = sim
	Game.slot = 1
	main._enter()
	var ui: Antarmuka = main.ui
	var first := []
	var bad := 0
	for round_ in 13:
		for id in ["tas", "misi", "peta", "kebun", "pasar", "dex", "usaha", "pekerja", "dokumen", "capaian", "atur"]:
			ui.menu(id)
			await _wait(1)
			while ui.busy(): ui.closed(ui.stack[-1])
		main._talk("rina")
		await _wait(1)
		while ui.busy(): ui.closed(ui.stack[-1])
		for p in PLACES:
			main.world.player.pos = p
			await _wait(4)
		Game.sim.sleep()
		main.world.refresh_everything()
		if SaveStore.write(1, Game.sim.s) != "": bad += 1
		if round_ % 3 == 2:
			Settings.put("bahasa", "en" if Settings.values.bahasa == "id" else "id")
			await _wait(2)
			if Game.load_slot(1) != "": bad += 1
			ui.detach()
			main._enter()
		await _wait(6)
		if round_ in [3, 6, 9, 12]:  # selalu di titik yang sama dalam pola tiga putaran
			var now := [Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) - main.world.props._pool.size(), OS.get_static_memory_usage() / 1048576.0]
			# sprite di kolam memang tanpa induk sampai dipakai lagi, jadi tidak dihitung sebagai simpul yatim
			print("Hasil putaran %d: %d objek, %d simpul, %d yatim, %.1f MB, kolam %d" % ([round_ + 1] + now + [main.world.props._pool.size()]))
			if first.is_empty(): first = now
			else:
				if now[1] > first[1] * 1.06 + 20 or now[2] > first[2] + 5 or now[3] > first[3] * 1.1 + 2:
					bad += 1
					print("SALAH: tumbuh dari ", first, " menjadi ", now)
	if OS.get_cmdline_user_args().has("rinci"):
		var by := {}
		for i in Node.get_orphan_node_ids():
			var n := instance_from_id(i) as Node
			if n != null and n.get_parent() == null:
				var k := "%s %s %s" % [n.get_class(), n.get_script().resource_path if n.get_script() != null else "", n.get("text") if n.get("text") != null else ""]
				by[k] = by.get(k, 0) + 1
		for k in by: print("YATIM ", by[k], " ", k)
	Settings.put("bahasa", "id")
	get_tree().quit(1 if bad > 0 else 0)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
