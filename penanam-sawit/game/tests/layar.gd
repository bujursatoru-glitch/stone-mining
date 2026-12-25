extends Node
## Buka satu layar lalu ambil gambarnya, untuk diperiksa mata.
## godot --path . res://tests/layar.tscn --resolution 1280x720 -- keluaran.png nama [hari-bot] [sentuh]


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	SaveStore.dir = "user://layar_simpanan"
	var a := OS.get_cmdline_user_args()
	Settings.values.bahasa = "en" if a.has("inggris") else "id"
	Db.set_language(Settings.values.bahasa)
	if a.has("sentuh"):
		Settings.values.sentuh = "selalu"
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(8)
	var nm := a[1]
	if not nm.begins_with("judul"):
		main.title.queue_free()
		main.title = null
		var sim := Sim.new_game("Rani", "Kebun Rani", 4)
		if a.size() > 2 and int(a[2]) > 0:
			Bot.new(sim).play(int(a[2]))
			sim.s.active_vehicle = ""
			sim.s.hour = 9.2
			sim.s.bag.add_lot({"m": ["golden", "fresh"], "q": "A", "kg": 28.4, "n": 2})
			sim.s.bag.add_lot({"m": [], "q": "B", "kg": 96.0, "n": 8})
			sim.s.bag.add("rotan", 2)
			sim.s.bag.add("madu", 1)
		Game.sim = sim
		main._enter()
		await _wait(4)
	var ui: Antarmuka = main.ui
	match nm:
		"hud", "judul": pass
		"judul_baru": main._title_pick("baru")
		"judul_form": main._new_form(1)
		"judul_tentang": main._title_pick("tentang")
		"bicara": main._talk("rina")
		"bicara2": main._talk("pak_tani")
		"temuan": ui.open(Temuan.new(ui, ["rainbow"]))
		"laporan": main._sleep(false)
		"akhir": ui.open(Penghargaan.new(ui)); ui.stack[-1]._i = 4; ui.stack[-1]._next()
		"pohon": main._ask("titik", "pemula:7")
		"papan": main._ask("papan", "selatan" if not Game.sim.s.parcels.has("selatan") else "timur")
		"gudang": main._ask("lot", "gudang")
		"lot": main._ask("lot", "kantor")
		"rumah": main._door("rumah")
		"pelabuhan": main._door("gudang_pelabuhan")
		"tanya": ui.confirm("Hapus slot 1 beserta cadangannya? Ini tidak bisa dibatalkan.", "Hapus", func(): pass)
		_:
			if nm.begins_with("toko_"): main._service(nm.substr(5))
			elif nm.begins_with("hp_"): _ponsel(ui, nm.substr(3))
			else: ui.menu(nm)
	await _wait(170 if nm in ["bicara", "bicara2", "laporan"] else 30)
	if a.has("alat"): ui.window([HalBengkel.new("alat")], 0, Vector2(540, 310))
	if a.has("rinci"):
		ui.stack[-1].pages[0]._row(0)
	if a.has("bawah"):
		ui.stack[-1]._scroll.scroll_vertical = 100000
	await _wait(6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()


## hp_depan, hp_<aplikasi>, hp_obrolan, hp_telepon, hp_bidik
func _ponsel(ui: Antarmuka, apa: String) -> void:
	var s := Game.sim.s
	for id in ["vina", "bu_sari", "haqi"]:
		Hubungan.catat(s, id, "kenal")
		s.relations[id] = 60.0
		s.percaya[id] = 60.0
		if not id in Hp.siap(s).k: s.hp.k.append(id)
	Hp.kirim(s, "bank", "tagih", ["rp:45000", "hari:%d" % (s.day + 2)])
	Hp.kirim(s, "bu_sari", "undang", ["$acara:" + Db.acara[0].id, "hari:%d" % (s.day + 1), "jam:16"])
	Hp.kirim(s, "vina", "sapa")
	Hp.antar(s)
	Hp.balas(Game.sim, s.hp.p[-1], 0)
	Hp.kirim(s, "vina", "rasa_sedih")
	Hp.antar(s)
	if apa == "bidik":
		ui.open(Bidik.new(ui))
		return
	ui.ponsel("" if apa == "depan" else {"obrolan": "pesan", "telepon": "kontak"}.get(apa, apa))
	if apa == "obrolan": ui.stack[-1].halaman().lihat("vina")
	if apa == "telepon":
		ui.stack[-1].halaman().lihat("vina")
		ui.stack[-1].halaman()._panggil()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
