extends Node
## Ambil gambar dunia untuk diperiksa mata. Jalankan dengan layar (xvfb):
## godot --path . res://tests/potret.tscn --resolution 1280x720 -- keluaran.png tempat jam cuaca [hari-bot]


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	Db.set_language("id")
	var a := Array(OS.get_cmdline_user_args())
	var sim := Sim.new_game("Uji", "Kebun Uji", 3)
	if a.size() > 4 and int(a[4]) > 0:
		var bot := Bot.new(sim)
		bot.play(int(a[4]))
		sim.s.active_vehicle = ""
	var at: Array = Db.map.tempat[a[1]] if Db.map.tempat.has(a[1]) else [float(a[1].get_slice(",", 0)), float(a[1].get_slice(",", 1))]
	sim.s.player_pos = Vector2(at[0], at[1])
	sim.s.hour = float(a[2])
	sim.s.weather = a[3]
	for x in a:                                # misalnya gersang:0.9 sungai:0.1 basah:1 hari:66
		if ":" in x:
			match x.get_slice(":", 0):
				"hari": sim.s.day = int(x.get_slice(":", 1))
				"hidup", "tanpa", "kejadian", "main", "bisu", "curi": pass
				"acara":                       # acara:aksi_desa[:jalan] = hanya acara itu yang berlangsung hari ini
					sim.s.flags["jembatan"] = true
					Acara.jadwalkan(sim.s, x.get_slice(":", 1), sim.s.day)
					Acara.hari_ini(sim.s)
					sim.s.acara.id = [x.get_slice(":", 1)]
					if x.get_slice_count(":") > 2:
						sim.s.acara["bahas"] = {x.get_slice(":", 1): x.get_slice(":", 2)}
				"bekal":                       # bekal:laga_amal = acaranya sudah disiapkan pemain lewat misi
					var a_: String = x.get_slice(":", 1)
					(sim.s.acara.get_or_add("bekal", {}) as Dictionary)[a_] = [Acara.def(a_).bekal.keys()[0], sim.s.day]
				"jembatan": sim.s.flags["jembatan"] = true
				"mutu": Settings.values.mutu = x.get_slice(":", 1)      # mutu:hemat|sedang|tinggi
				"flag":                        # flag:hutan_pulih[:30] = penanda cerita, dicatat 30 hari yang lalu
					sim.s.day = maxi(sim.s.day, 90)
					sim.s.flags[x.get_slice(":", 1)] = sim.s.day - (int(x.get_slice(":", 2)) if x.get_slice_count(":") > 2 else 0)
				_: sim.s.set(x.get_slice(":", 0), float(x.get_slice(":", 1)))
	Game.sim = sim
	Game.paused = true
	var w := World.new()
	add_child(w)
	w.setup(sim)
	w.light._wtint = Color(Cahaya.WEATHER[a[3]])
	w.sky.rain = {"hujan": 0.45, "deras": 1.0, "petir": 0.85}.get(a[3], 0.0)
	w.sky.fog = 1.0 if a[3] == "kabut" else 0.0
	for x in a:                                # curi:pemula = bekas pencurian di petak itu
		if x.begins_with("curi:"):
			Bantu.kasus(sim, "hilang", x.get_slice(":", 1))
	for x in a:                                # kejadian:api_pasar[:tahap] main:40 = mulai kejadian lalu jalankan dunia penuh 40 detik
		if x.begins_with("kejadian:"):
			var k := Kejadian.mulai(sim, Db.get_def("lokasi", x.get_slice(":", 1)).jenis, x.get_slice(":", 1))
			for i in 4000:
				if x.get_slice_count(":") < 3 or k.tahap == x.get_slice(":", 2):
					break
				sim._tidur = true
				sim.s.hour += 0.05
				if sim.s.hour >= 24.0:
					sim.s.hour -= 24.0
					sim.s.day += 1
				Kejadian.maju(sim)
				sim._tidur = false
			w.penduduk.atur_ulang()
	for x in a:
		if x.begins_with("main:"):
			Game.paused = false
			for i in int(float(x.get_slice(":", 1)) * 20.0):
				sim.advance(0.05)
				w._process(0.05)
			Game.paused = true
	for x in a:                                # hidup:30 = biarkan warga bergerak dan mengobrol 30 detik dulu; tanpa:1 = pemain disembunyikan
		if x.begins_with("tanpa:"): w.player.visible = false
		if x.begins_with("hidup:"):
			w._camera(0.0, true)
			for i in int(float(x.get_slice(":", 1)) * 20.0):
				_hidup(w)
	if a.has("bisu:1"):
		w.penduduk.balon.visible = false
	for i in 40:
		await get_tree().process_frame
	for i in 600:                              # tunggu sampai ada yang berbicara kalau diminta
		if not a.any(func(x): return x.begins_with("hidup:")) or w.penduduk.balon._balon.size() >= 2:
			break
		_hidup(w)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if a.has("lampu"): w.light._vp.get_texture().get_image().save_png(a[0] + ".peta.png")
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()


## Dunia berjalan 0,05 detik: warga, lalu lintas, dan balon ucapan.
func _hidup(w: World) -> void:
	w._t += 0.05
	w.penduduk.tick(0.05, w.view, true)
	w.traffic.tick(0.05, w.view)
	w.ramai.tick(0.05)
	w.penduduk.balon._process(0.05)
