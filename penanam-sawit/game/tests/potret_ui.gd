extends Node
## Ambil gambar banyak layar sekaligus untuk diperiksa mata. Jalankan dengan layar (xvfb):
## godot --path . res://tests/potret_ui.tscn --resolution 1280x720 -- folder [nama layar ...]


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	var a: Array = Array(OS.get_cmdline_user_args())
	var out: String = a[0]
	SaveStore.dir = "user://potret_ui"
	Settings.put("bahasa", "en" if a.has("en") else "id")
	if a.has("sentuh"): Settings.put("sentuh", "selalu")
	a = a.filter(func(x): return not x in ["en", "sentuh"])
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(8)
	var want := a.slice(1)
	if want.is_empty() or want.has("judul"): await _shot(out, "judul")
	var sim := Sim.new_game("Uji", "Kebun Uji", 3)
	Bot.new(sim).play(34)
	var s := sim.s
	s.hour = 9.3
	s.weather = "cerah"
	s.bag.add_lot({"m": ["golden", "giant"], "q": "A", "kg": 48.4, "n": 2})
	s.bag.add_lot({"m": [], "q": "B", "kg": 86.0, "n": 6})
	s.dex["golden"] = {"hari": 12, "n": 2, "kg": 61.0}
	s.combos["giant+golden"] = 12
	s.money = maxi(s.money, 6400000)
	s.putusan = [{"id": "api_tetangga", "sisa": 1}, {"id": "batas_lahan", "sisa": 2}]
	s.level = maxi(s.level, 8)
	for v in ["motor", "pickup"]:
		if not s.vehicles.has(v):
			s.vehicles[v] = {"bbm": 7.0, "kondisi": 62.0, "mogok": v == "motor", "lots": []}
			Business.park(s, v)
	s.active_vehicle = ""
	Game.sim = sim
	main._enter()
	await _wait(12)
	var ui: Antarmuka = main.ui
	var palm: String = s.palms.keys()[2]
	var list := {"hud": func(): pass, "putusan": main._ask.bind("putusan", ""), "dialog": main._talk.bind("rina"), "pohon": main._ask.bind("titik", palm), "toko": main._service.bind("bu_sari"), "jual": main._service.bind("pak_joko"), "bengkel": main._service.bind("andi"), "spbu": main._door.bind("spbu"), "warung": main._door.bind("warung"), "mogok": func():
		s.vehicles.motor["mogok"] = true
		main._ask("mogok", "motor"), "temuan": func(): ui.open(Temuan.new(ui, ["golden"])), "rumah": main._door.bind("rumah"), "jenjang": func(): ui.open(NaikJenjang.new(ui, 3)), "hasil": func():
		main._ask("putusan", "api_tetangga")
		ui.stack[-1].pages[0]._choose(0), "naik": func(): main.world._mount("pickup"), "alat": func(): main.world.player.mount(""), "tidur_malam": func(): ui.root.add_child(AdeganTidur.new(false, 9.0)), "tidur_hujan": func(): ui.root.add_child(AdeganTidur.new(true, 9.0)), "tidur_fajar": func():
		var bed := AdeganTidur.new(false, 9.0)
		bed._t = 8.0
		ui.root.add_child(bed)}
	list["jeda"] = ui.jeda
	list["panduan"] = ui.panduan
	list["kredit"] = func(): ui.window([HalKredit.new()], 0, Vector2(480, 330))
	list["pc"] = func(): Settings.put("sentuh", "mati")
	for t in ["tas", "misi", "peta", "warga", "kalender", "kebun", "pasar", "dex", "kendaraan", "usaha", "pekerja", "dokumen", "statistik", "capaian", "atur"]:
		list["m_" + t] = ui.menu.bind(t)
	for k in want:
		if (k as String).begins_with("t:"):           # t:<id tempat> membuka pintu itu
			s.flags["jembatan"] = true
			list[k] = func():
				s.player_pos = Tempat.titik(k.substr(2))
				main._door(k.substr(2))
		elif (k as String).begins_with("w:"):         # w:<id warga> menyapa warga itu, h:<id warga> membuka halaman hubungannya
			list[k] = main._ask.bind("orang", k.substr(2))
		elif (k as String).begins_with("k:"):
			list[k] = func():
				main._ask("orang", k.substr(2))
				main._sapaan._kabar()
		elif (k as String).begins_with("d:"):
			list[k] = func(): ui.window([HalDagang.new(k.substr(2))], 0, Vector2(470, 280))
		elif (k as String).begins_with("h:"):
			list[k] = func():
				for i in 3:
					sim.sapa(k.substr(2))
					s.day += 1
				Hubungan.tambah(s, k.substr(2), 45.0, 22.0)
				s.bag.add("bumbu", 1)
				sim.gift(k.substr(2), "bumbu")
				ui.menu("warga")
				ui.stack[-1]._page._lihat(k.substr(2))
	for k in list:
		if not want.is_empty() and not want.has(k): continue
		if (list[k] as Callable).is_null(): continue
		list[k].call()
		await _wait(50 if k in ["temuan", "hud"] else 14)
		await _shot(out, k)
		while ui.busy(): ui.closed(ui.stack[-1])
		for c in ui.root.get_children():
			if c is AdeganTidur: c.queue_free()
		await _wait(2)
	get_tree().quit()


func _shot(out: String, n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n.replace(":", "_")])


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
