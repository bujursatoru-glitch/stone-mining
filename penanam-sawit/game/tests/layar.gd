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
	Settings.values.mutu = "tinggi"                      # perender perangkat lunak lambat, jadi mode otomatis akan turun ke hemat
	for x in OS.get_cmdline_user_args():
		if x.begins_with("mutu:"): Settings.values.mutu = x.substr(5)
	for x in OS.get_cmdline_user_args():                 # set:kunci=nilai, misalnya set:render=sedikit
		if x.begins_with("set:"):
			var kv := x.substr(4).split("=")
			Settings.values[kv[0]] = str_to_var(kv[1]) if kv[1].is_valid_float() or kv[1] in ["true", "false"] else kv[1]
	Settings.apply_display()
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
	for x in a:                                          # di:x,y memindahkan pemain; jam:n mengatur jamnya
		if x.begins_with("jam:"): Game.sim.s.hour = float(x.substr(4))
	for x in a:
		if x.begins_with("di:"): main.world.pindah(Vector2(float(x.substr(3).get_slice(",", 0)), float(x.get_slice(",", 1))))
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
			elif nm.begins_with("atur_"):
				HalAtur.bagian = nm.substr(5)
				ui.menu("atur")
			elif nm in ["memuat", "pembuka"]:
				var l := Memuat.new(Game.sim.s)
				if nm == "pembuka":
					l._kebun = "Aku Sang Penanam Sawit"
					l._hari = "Karya Samsuri Al Aziz"
					l._kiat = ""
				main.add_child(l)
				await get_tree().create_timer(2.0).timeout
			elif nm.begins_with("sinema_"): await _sinema(main, nm.substr(7), a)
			elif nm == "tata": ui.open(TataTombol.new(ui))
			elif nm.begins_with("hp_"): _ponsel(ui, nm.substr(3))
			elif nm.begins_with("peristiwa_"): await _peristiwa(main, nm.substr(10), a.has("lembar"))
			elif nm.begins_with("tempat_"): await _tempat(main, nm.substr(7), a)
			elif nm.begins_with("skin_"): await _skin(main, nm.substr(5), a)
			elif nm.begins_with("dekatpohon"):                 # dekatpohon[tahap]: berdiri di sebelah pohon pada tahap itu
				var th := int(nm.substr(10)) if nm.length() > 10 else 5
				for k in main.world.palms:
					var p: Palm = Game.sim.s.palms.get(k)
					if p == null: continue
					if th == 9: p.ripe_hours = 200.0
					elif th != 5:
						p.growth_stage = th
						p.stage_hours = 5.0
						p.fruit = 0.0
					main.world.refresh_palm(k)
					main.world.player.pos = main.world.palms[k].position + Vector2(-34, 26)
				ui.hud.refresh()
				await _wait(40)
			elif nm.begins_with("obrol_"): await _obrol(main, nm.substr(6), a)
			elif nm.begins_with("tt_"): await _toktok(main, nm.substr(3), a)
			elif nm in ["reza_bicara", "reza_pancing", "ladesh_galon", "dramok", "dramok_warga", "dramok_meme", "dramok_kenal"]:       # menu interaksi Reza dan Ladesh
				var x := "ladesh" if nm == "ladesh_galon" else "auditore"
				Game.sim.s.relations[x] = 60.0
				for k in ["dramok", "galon", "kejar_tv", "tatapan", "debat", "sekampung"]: Dramok.catat(Game.sim.s, k, true)
				if nm.begins_with("dramok"): _koleksi(ui, nm)
				elif nm == "reza_bicara": main._talk(x)
				elif nm == "reza_pancing": main._pancing(x)
				else: main._terpancing(x, "dramok")
				await _wait(120)
			elif nm == "rekamduo":
				await _rekam_duo(main, a)
				return
			elif nm.begins_with("duo_"):
				await _duo(main, nm.substr(4), a)
				return
			elif nm.begins_with("meme_") or nm.begins_with("warga_"):
				await _semesta(main, nm, a)
				return
			elif nm.begins_with("drama_"): await _drama(main, nm.substr(6), a)
			elif nm.begins_with("raga_"): await _raga(main, nm.substr(5), a)
			elif nm.begins_with("latihan_"): await _latihan(main, int(nm.substr(8)))
			elif nm.begins_with("acara_"): await _acara(main, nm.substr(6), a.has("lembar"))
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
	if a.has("tahan"): await get_tree().create_timer(20.0).timeout
	get_tree().quit()


## Peristiwa sehari-hari di tempatnya, orangnya sudah datang. "lembar" membuka halamannya.
func _peristiwa(main: Node, id: String, lembar: bool) -> void:
	var s := Game.sim.s
	s.flags["jembatan"] = true
	s.level = 15
	s.hour = Dunia.def(id).jam[0] + 0.4
	if id == "cekcok": Sosial.ubah(s, "bu_ningsih", "bu_romlah", -200.0, "los_desa")
	else: Dunia.mulai(Game.sim, id)
	var k := Dunia.ambil(s, id)
	await _ke(main, Dunia.pusat(k) + Vector2(0, 46))
	if lembar: main._ask("peristiwa", id)


## Dunia di sebuah tempat: tempat_kopdes jam:17.6 cuaca:hujan geser:0,-60
func _tempat(main: Node, id: String, a: PackedStringArray) -> void:
	var s := Game.sim.s
	s.flags["jembatan"] = true
	s.level = 15
	var g := Vector2(0, 60)
	for x in a:
		if x.begins_with("jam:"): s.hour = float(x.substr(4))
		if x.begins_with("cuaca:"): s.weather = x.substr(6)
		if x.begins_with("geser:"): g = Vector2(float(x.substr(6).split(",")[0]), float(x.substr(6).split(",")[1]))
	var b: Array = Db.map.bangunan.filter(func(v): return v.id == id)
	await _ke(main, (Vector2(b[0].x, b[0].y) if not b.is_empty() else Vector2(Db.map.tempat[id][0], Db.map.tempat[id][1])) + g)


## Gerak sehari-hari pemain: raga_mandi, raga_kafe, raga_makan, raga_lemari, raga_laundry, raga_licin
func _raga(main: Node, apa: String, a: PackedStringArray) -> void:
	var s := Game.sim.s
	s.hour = 16.4
	s.weather = "cerah"
	s.badan = {}
	Badan.isi(s).merge({"k": 46.0, "a": 38.0, "b": 60.0, "j": 22.0, "kotor": 1, "siap": 1, "no": 11, "cuci": [{"no": 11, "l": "setrika", "n": 1, "mulai": 0.0, "siap": 1.0, "biaya": 13000, "kabar": true}] if apa == "laundry" else []}, true)
	if apa == "laundry": s.badan.siap = 0
	for x in a:
		if x.begins_with("jam:"): s.hour = float(x.substr(4))
	var ui: Antarmuka = main.ui
	var di := {"mandi": "mandi", "kafe": "kafe_1b", "pesan": "kafe_pesan", "laundry": "laundry_meja", "licin": "kafe_pesan"}
	await _ke(main, Tempat.titik(di.get(apa, "mandi")) + Vector2(0, 26 if apa != "licin" else 60))
	var r: Raga = main.world.raga
	s.money = 900000.0
	match apa:
		"kotor":
			for x in a:
				if x.begins_with("j:"): Badan.isi(s).j = float(x.substr(2))
			await _wait(20)
		"mandi":
			r.mandi()
			await _wait(150)
		"kafe":
			Kafe.pesan(Game.sim, "mi_goreng")
			Kafe.pesan(Game.sim, "es_teh")
			Kafe.pesan(Game.sim, "pisang_goreng")
			r.duduk(r.kosong())
			s.badan.kafe.meja = true
			await _wait(100)
		"pesan":
			Kafe.pesan(Game.sim, "kopi_susu")
			ui.window([HalKafe.new()], 0, Vector2(500, 316))
		"laundry": ui.window([HalLaundry.new()], 0, Vector2(500, 316))
		"lemari": ui.window([HalRumah.new(), HalDapur.new()], 0, Vector2(500, 290))
		"licin":
			r.jatuh()
			await _wait(50)
		"senja":
			s.hour = 17.4
			main.world.player.sit(Tempat.titik("kafe_1b"))
			main._ask("senja", "")
			var lama := 6.0
			for x in a:
				if x.begins_with("detik:"): lama = float(x.substr(6))
			ui.stack[-1]._t = lama
			ui.stack[-1].modulate.a = 1.0
			await _wait(4)
		"makan":
			s.bag.add("nasi", 1)
			r.makan("nasi")
			await _wait(90)


## Mengobrol bebas: obrol_<id> kata:<ketikan dengan _>
func _obrol(main: Node, id: String, a: PackedStringArray) -> void:
	Game.sim.s.relations[id] = 50.0
	var x := Ngobrol.new(main.ui, id)
	main.ui.open(x)
	await _wait(100)
	for k in a:
		if k.begins_with("kata:"):
			x.kirim(k.substr(5).replace("_", " "))
			await _wait(260)


## Aplikasi TokTok: tt_<id video> detik:N, tt_komen, tt_bagi, tt_buat, tt_sunting, tt_profil, tt_akun, tt_kabar; pakai:<setelan>
func _toktok(main: Node, apa: String, a: PackedStringArray) -> void:
	var s := Game.sim.s
	var ui: Antarmuka = main.ui
	var detik := 1.0
	for x in a:
		if x.begins_with("detik:"): detik = float(x.substr(6))
		if x.begins_with("pakai:"):
			Setelan.terima(s, x.substr(6))
			Setelan.pakai(s, x.substr(6))
	for id in ["vina", "bu_sari", "haqi"]:
		Hubungan.catat(s, id, "kenal")
		s.relations[id] = 60.0
		if not id in Hp.siap(s).k: s.hp.k.append(id)
	Toktok.siap(s)
	var u := Toktok.draf(s, "gaya")
	for i in 3:
		Toktok.unggah(Game.sim, Toktok.draf(s, ["gaya", "panen", "tips"][i]))
		s.toktok.b[-1].h = s.day - i
	s.toktok.pengikut = 142.0
	s.toktok.kolab = {"id": "kafe", "h": s.day}
	s.hour += 4.0
	Toktok.jam(Game.sim)
	if not Toktok.video(apa).is_empty():
		Toktok._warga_unggah(s, [apa, Toktok.video(apa).oleh[0]], s.day, s.hour - 1.0)
	if apa == "sunting":
		HpToktok.draf = u
	ui.ponsel("toktok")
	var h: HpToktok = ui.stack[-1].halaman()
	if not Toktok.video(apa).is_empty(): h._lihat(s.toktok.b[-1].i)
	elif apa in ["komen", "bagi"]:
		h._lihat(Toktok.milik(s, "@")[0].i)
		h._lembar(apa)
	elif apa == "akun": h.pindah("akun", "bang_dito")
	else: h.pindah(apa)
	await _wait(int(detik * 60.0))
	if h._tayang != null and detik >= 2.0:
		h._tayang.t = detik
		await _wait(3)


## Setelan pemain: skin_<id> [gaya] [aks:kacamata,bunga] di pasar, skin_lemari bagian:tokoh coba:<id>, skin_tawaran nama:Prabowo
func _skin(main: Node, id: String, a: PackedStringArray) -> void:
	var s := Game.sim.s
	s.flags["jembatan"] = true
	s.hour = 9.6
	s.weather = "cerah"
	s.money = 900000.0
	var ui: Antarmuka = main.ui
	for x in a:
		if x.begins_with("aks:"): for k in x.substr(4).split(","): Setelan.pasang(s, k)
		if x.begins_with("pakai:"):
			Setelan.terima(s, x.substr(6))
			Setelan.pakai(s, x.substr(6))
		if x.begins_with("nama:"): s.player_name = x.substr(5)
	if not id in ["lemari", "tawaran"]:
		Setelan.terima(s, id)
		Setelan.pakai(s, id)
	await _ke(main, Tempat.titik("los_desa") + Vector2(0, 60))
	main.world.player.pakai_skin()
	ui.hud.wajah()
	match id:
		"lemari":
			var h := HalLemari.new("setelan")
			for x in a:
				if x.begins_with("bagian:"): h.bagian = x.substr(7)
				if x.begins_with("coba:"): h.coba_ = x.substr(5)
			ui.window([h], 0, Vector2(600, 340))
			await _wait(8)
			h._peragakan()
			await _wait(24)
		"tawaran":
			HalTawaran.tawarkan(ui)
			await _wait(40)
		_:
			if a.has("gaya"):
				main.world.raga.gaya("khas" if Setelan.def(id).has("gaya") else "joget")
				await _wait(100)


## Beberapa adegan berurutan untuk direkam: godot --write-movie x.avi --fixed-fps 30 ... rekamduo adegan:galon,kejar_tv
func _rekam_duo(main: Node, a: PackedStringArray) -> void:
	var s := Game.sim.s
	s.flags["jembatan"] = true
	s.level = 15
	s.weather = "cerah"
	s.weather_prev = "cerah"
	var w: World = main.world
	var d := w.duo
	main.ui.visible = false
	for x in a:
		if not x.begins_with("adegan:"): continue
		for id: String in x.substr(7).split(","):
			var def := Dramok.def(id)
			var di: String = def.di[0]
			var at: String = {"halaman": "duo_halaman", "kafe": "kafe", "warung": "warung", "jalan": "lapangan"}[di]
			s.hour = 15.8
			w.pindah(Tempat.titik(at) + Vector2(-18, 52))
			w.player.face(Vector2.UP, true)
			var orang := [[d.r, Vector2(-24, -44)], [d.l, Vector2(44, -44)]]
			for i in 4: orang.append([w.penduduk.per_id[["lisya", "andi", "dimas", "vina"][i]], Vector2([-120, -84, 74, 112][i], [-4, 18, 16, -6][i])])
			for o in orang:
				var n: Warga = o[0]
				n.reset(s)
				n._masuk(false)
				n._mulai(["@%d,%d" % [int(w.player.pos.x + o[1].x), int(w.player.pos.y + o[1].y)], ""])
				n.pos = w.grid.unstuck(w.player.pos + o[1], Warga.BADAN)
				n.home = n.pos
				n.path = PackedVector2Array()
				n.tugas = {}
				n._cek = 90.0
				n.visible = true
				if n in [d.r, d.l]: n.place = at
			await _wait(20)
			d._jeda = 999.0
			for i in 240:                                   # menunggu yang sedang melangkah berhenti dulu
				if d.coba(id) != "": break
				await get_tree().process_frame
			print("mulai ", id, " ", d.sibuk())
			while d.sibuk(): await get_tree().process_frame
			await _wait(25)
	get_tree().quit()


## Adegan Reza dan Ladesh sebagai lembar potongan gambar berurutan: duo_galon tiap:2.5 banyak:12 pojok:1 jam:16 di:kafe
func _duo(main: Node, id: String, a: PackedStringArray) -> void:
	var s := Game.sim.s
	s.flags["jembatan"] = true
	s.level = 15
	s.hour = 15.8
	s.weather = "cerah"
	s.weather_prev = "cerah"
	var o := {"tiap": 2.5, "banyak": 12.0, "di": "", "cabang": ""}
	for x in a:
		var k := x.get_slice(":", 0)
		if k == "jam": s.hour = float(x.substr(4))
		elif o.has(k): o[k] = x.substr(k.length() + 1) if o[k] is String else float(x.substr(k.length() + 1))
	var w: World = main.world
	var d := w.duo
	var def := Dramok.def(id)
	var di: String = o.di if o.di != "" else (def.di[0] if def.has("di") else "halaman")
	var at: String = {"halaman": "duo_halaman", "kafe": "kafe", "warung": "warung", "jalan": "lapangan", "rumah": "duo_halaman"}[di]
	w.pindah(Tempat.titik(at) + Vector2(0, 34))
	var taruh := func(n: Warga, g: Vector2, tempat := "") -> void:
		n.reset(s)
		n._masuk(false)
		n._mulai(["@%d,%d" % [int(w.player.pos.x + g.x), int(w.player.pos.y + g.y)], ""])
		n.pos = w.grid.unstuck(w.player.pos + g, Warga.BADAN)
		n.home = n.pos
		n.path = PackedVector2Array()
		n.tugas = {}
		n._cek = 90.0
		n.visible = true
		if tempat != "": n.place = tempat
	if di == "rumah":
		s.hour = 23.0
		w.penduduk.atur_ulang()
	else:
		taruh.call(d.r, Vector2(-34, -28), at)
		taruh.call(d.l, Vector2(30, -28), at)
		for i in 4: taruh.call(w.penduduk.per_id[["lisya", "andi", "dimas", "vina"][i]], Vector2(-120 + i * 66 + (40 if i > 1 else 0), 20 + (i % 2) * 14))
	await _wait(12)
	d._jeda = 999.0
	main.ui.visible = a.has("hud")
	print("mulai ", d.coba(id), " ", d.konteks(), " ", [d.r, d.l].map(func(n): return [d.siap_main(n, true), n.visible, n.inside, n.tugas, n.cakap, n.mode, n.anim]))
	var potong := []
	var skala: float = get_viewport().get_visible_rect().size.x / w.view.size.x
	for i in int(o.banyak):
		var sampai := Time.get_ticks_msec() + int(float(o.tiap) * 1000.0)
		while Time.get_ticks_msec() < sampai:
			if o.cabang != "" and not d.kini.is_empty() and not d.kini.bantu.is_empty(): d.pakai()
			await get_tree().process_frame
		print("  %d %s langkah %s" % [i, d.kini.get("id", "-"), d.kini.get("i", "")])
		await RenderingServer.frame_post_draw
		var g := get_viewport().get_texture().get_image()
		skala = g.get_width() / w.view.size.x
		var c := (d.r.position + d.l.position) * 0.5 + Vector2(0, -34) - w.view.position
		var u := Vector2i(int(230 * skala), int(130 * skala))
		var p := Vector2i(clampi(int(c.x * skala) - u.x / 2, 0, g.get_width() - u.x), clampi(int(c.y * skala) - u.y / 2, 0, g.get_height() - u.y))
		potong.append(g.get_region(Rect2i(p, u)))
	var kolom := 4
	var u: Vector2i = potong[0].get_size()
	var hasil := Image.create(u.x * kolom, u.y * ceili(potong.size() / float(kolom)), false, potong[0].get_format())
	for i in potong.size(): hasil.blit_rect(potong[i], Rect2i(Vector2i.ZERO, u), Vector2i(i % kolom * u.x, i / kolom * u.y))
	hasil.save_png(a[0])
	get_tree().quit()


## Halaman koleksi dengan sebagian isinya sudah ditemukan: dramok, dramok_warga, dramok_meme
func _koleksi(ui: Antarmuka, nm: String) -> void:
	var g := Game.sim.s
	g.hour = 10.0
	for i in Db.kampung.adegan.size():
		if i % 3 == 0: DramaWarga.catat(g, Db.kampung.adegan[i].id, "rina", "andi", true)
	Sosial.berselisih(g, "rina", "andi", "panen")
	Sosial.berselisih(g, "pak_joko", "bu_sari", "harga")
	for k in ["spadermen", "kera", "buah"]: MemeLogic.temu(g, k)
	for x in ["jaring", "jerami", "kenal_kera", "buah_1", "buah_2"]: MemeLogic.catat(g, x, true)
	g.meme.sayang = 45.0
	if nm == "dramok_kenal":                       # kartu warga beserta hubungannya dengan warga lain
		g.relations["rina"] = 62.0
		var q := HalWarga.new()
		q.orang = "rina"
		ui.window([q], 0, Vector2(560, 330))
		await get_tree().create_timer(0.4).timeout
		for x in ui.find_children("*", "ScrollContainer", true, false): x.scroll_vertical = 260
		return
	ui.window([HalDramok.new(nm.get_slice("_", 1) if "_" in nm else "duo")], 0, Vector2(560, 330))


## Adegan Semesta Meme atau drama warga berurutan di satu lembar: meme_jerami tiap:1.5 banyak:16 di:padang cabang hud; warga_ember
func _semesta(main: Node, nm: String, a: PackedStringArray) -> void:
	var s := Game.sim.s
	s.flags["jembatan"] = true
	s.level = 15
	s.hour = 10.0
	s.day = 5
	for x in ["weather", "weather_prev", "weather_next"]: s.set(x, "cerah")
	var o := {"tiap": 1.5, "banyak": 16.0, "tempat": "", "lebar": 250.0, "jam": 10.0}
	for x in a:
		var k := x.get_slice(":", 0)
		if o.has(k): o[k] = x.substr(k.length() + 1) if o[k] is String else float(x.substr(k.length() + 1))
	s.hour = o.jam
	var w: World = main.world
	var meme := nm.begins_with("meme_")
	var id := nm.get_slice("_", 0)
	id = nm.substr(id.length() + 1)
	for e: Drama in w.panggung(): e._jeda = 99999.0
	var d: Dictionary = MemeLogic.def(id) if meme else DramaWarga.def(id)
	var di: String = o.tempat if o.tempat != "" else (d.di[0] if meme and not d.di.is_empty() else (Db.meme.jadwal[d.tokoh].di[1 % Db.meme.jadwal[d.tokoh].di.size()] if meme else {"jalan": "lapangan", "umum": "lapangan", "warung": "warung", "kafe": "kafe", "pasar": "pasar_desa", "kebun": "kebun", "rumah": "rumah_c"}[d.lokasi[0]]))
	var at := Meme.titik(di)
	w.pindah(w.grid.unstuck(at + Vector2(16, 96), Vector2(7, 5)))
	var e: Panggung = w.meme if meme else w.kampung
	var taruh := func(n: Warga, q: Vector2) -> void:
		n.reset(s)
		n._masuk(false)
		n._mulai(["@%d,%d" % [int(q.x), int(q.y)], ""])
		n.pos = w.grid.unstuck(q, Warga.BADAN)
		n.home = n.pos
		n.path = PackedVector2Array()
		n._cek = 90.0
		n.visible = true
	var l := ["lisya", "andi", "dimas", "vina", "rina", "pak_tani"].map(func(x): return w.penduduk.per_id[x])
	for i in l.size(): taruh.call(l[i], at + Vector2(-120 + i * 46, 50 + (i % 2) * 14))
	s.meme = {"lihat": {"kenal_kera": 1}}
	if meme:
		while (posmod(s.day + s.seed_value, MemeLogic.SELANG) == 0) != (d.get("boneka", "") != ""): s.day += 1
	if d.get("boneka", "") == "bawa": MemeLogic.pungut(s)
	s.bag.add("pisang", 1)
	w.meme._cek = 9999.0
	if meme:
		for n in w.meme.tokoh.values(): w.meme._simpan(n)
		var hadir := [d.tokoh]
		for x in d.peran.values():
			if w.meme.rombongan.has(x) and not x in hadir: hadir.append(x)
		for g in hadir:
			w.meme._di[g] = di
			w.meme._muncul(g, at + (Vector2(54, 4) if g != d.tokoh else Vector2.ZERO))
	else:
		taruh.call(l[0], at + Vector2(-20, 16))
		taruh.call(l[1], at + Vector2(24, 18))
	await _wait(10)
	main.ui.visible = a.has("hud")
	if meme: (w.meme.pakai_pada if d.get("pancing", false) else w.meme.coba).call(id)
	else: w.kampung.main(d, {"a": l[0], "b": l[1], "c": l[2]} if d.peserta.has("c") else {"a": l[0], "b": l[1]}, d.lokasi[0])
	print("mulai ", e.kini.get("id", "GAGAL"))
	var potong := []
	for i in int(o.banyak):
		var sampai := Time.get_ticks_msec() + int(float(o.tiap) * 1000.0)
		while Time.get_ticks_msec() < sampai:
			if a.has("cabang") and not e.kini.is_empty() and not e.kini.bantu.is_empty(): e.pakai()
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var g := get_viewport().get_texture().get_image()
		if a.has("utuh"):
			potong.append(g)
			continue
		var skala := g.get_width() / w.view.size.x
		var c := at + Vector2(0, -24) - w.view.position
		var u := Vector2i(int(float(o.lebar) * skala), int(float(o.lebar) * 0.56 * skala))
		var p := Vector2i(clampi(int(c.x * skala) - u.x / 2, 0, g.get_width() - u.x), clampi(int(c.y * skala) - u.y / 2, 0, g.get_height() - u.y))
		potong.append(g.get_region(Rect2i(p, u)))
	var kolom := 4 if potong.size() > 4 else 2
	var u: Vector2i = potong[0].get_size()
	var hasil := Image.create(u.x * kolom, u.y * ceili(potong.size() / float(kolom)), false, potong[0].get_format())
	for i in potong.size(): hasil.blit_rect(potong[i], Rect2i(Vector2i.ZERO, u), Vector2i(i % kolom * u.x, i / kolom * u.y))
	hasil.save_png(a[0])
	get_tree().quit()


## Adegan kecil di tempatnya: drama_anak detik:8, drama_terpeleset, drama_tumpah, drama_tertabrak, drama_sopir mobil:kopdes
func _drama(main: Node, apa: String, a: PackedStringArray) -> void:
	var s := Game.sim.s
	s.flags["jembatan"] = true
	s.level = 15
	s.money = 300000.0
	s.hour = 15.8
	s.weather = "cerah"
	s.weather_prev = "cerah"
	var detik := 5.0
	var mobil := "kopdes"
	for x in a:
		if x.begins_with("detik:"): detik = float(x.substr(6))
		if x.begins_with("jam:"): s.hour = float(x.substr(4))
		if x.begins_with("mobil:"): mobil = x.substr(6)
	var w: World = main.world
	var taruh := func(id: String, g: Vector2) -> Warga:
		var n: Warga = w.penduduk.per_id[id]
		n.reset(s)
		n._masuk(false)
		n._mulai(["@%d,%d" % [int(w.player.pos.x + g.x), int(w.player.pos.y + g.y)], ""])
		n.pos = w.grid.unstuck(w.player.pos + g, Warga.BADAN)
		n.home = n.pos
		n.path = PackedVector2Array()
		n._cek = 60.0
		n.visible = true
		return n
	if apa == "sopir":
		var m: Mobil = w.traffic.per_id[mobil]
		m.henti = w.traffic._daftar(m, 0)
		m.ke = 1
		w.traffic._di_rute(m)
		w.traffic._angkat(m)
		var h: Array = m.henti
		await _ke(main, w.traffic._samping(m) + Vector2(20, 60))
		m.henti = h
		m.ke = 1
		w.traffic._di_rute(m)
		w.traffic._angkat(m)
		m.st = "singgah"
		m.wait = 5.0
		m.dekat = true
		w.traffic.sopir.singgah(m, m.henti[m.ke])
	elif apa in ["anak", "pemain"]:
		await _ke(main, Tempat.titik("rumah_a") + Vector2(90, 150))
		var k: Warga = taruh.call("kiki", Vector2(40, -14))
		var p: Warga = taruh.call("lulu", Vector2(84, -6))
		if apa == "anak": w.drama.anak_menangis(k, p, w.drama.wali(k))
		else: w.drama.diganggu_pemain(k)
	else:
		await _ke(main, Tempat.titik("los_desa") + Vector2(0, 60))
		w.drama.call(apa, taruh.call("bu_lilis", Vector2(48, -8)))
	await _wait(int(detik * 60.0))


func _acara(main: Node, id: String, lembar: bool) -> void:
	var s := Game.sim.s
	s.flags["jembatan"] = true
	s.level = 15
	if Acara.def(id).get("rancang", "") == "pasangan": (s.acara.get_or_add("bahas", {}) as Dictionary)[id] = Db.dunia.pasangan.filter(func(p): return p.acara == id)[0].id
	if Acara.def(id).get("rancang", "") == "ultah": (s.acara.get_or_add("bahas", {}) as Dictionary)[id] = "pak_wagino" if id == "ulang_tahun" else "bang_ari"
	Acara.jadwalkan(s, id, s.day)
	s.hour = Acara.def(id).jam[0] + 0.5
	await _ke(main, Acara.pusat(Acara.def(id)) + Vector2(0, 60))
	if lembar: main._ask("acara", id)


func _latihan(main: Node, i: int) -> void:
	Latihan.mulai(Game.sim.s)
	Game.sim.s.latihan.at = [Game.sim.s.player_pos.x, Game.sim.s.player_pos.y]
	Game.sim.s.latihan.i = i
	await _wait(200)


func _ke(main: Node, q: Vector2) -> void:
	var w: World = main.world
	w.player.pos = w.grid.unstuck(q, Pemain.HALF)
	Game.sim.s.player_pos = w.player.pos
	w.atur_ulang()
	w.dekor.segarkan()
	await _wait(120)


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


## sinema_<tempat>, sinema_senja, sinema_acara
func _sinema(main: Node, id: String, a: PackedStringArray) -> void:
	var w: World = main.world
	var s := Game.sim.s
	var b := Db.get_def("bangunan", id if not id in ["senja", "acara"] else "kafe")
	w.player.pos = Vector2(b.pintu[0] + 130, b.pintu[1] + 90)
	for x in a:
		if x.begins_with("jam:"): s.hour = float(x.substr(4))
	s.weather = "cerah"
	w._camera(0.0, true)
	await _wait(30)
	w.sinema._diam = 99.0
	if id == "senja":
		for k in Db.sinema.tempat: s.flags["jumpa:" + k] = 1
	var d := w.sinema.pilih()
	w.sinema.mulai(d.ke, d.nama, d.teks, 60.0, d.get("geser", Vector2.ZERO))
	await get_tree().create_timer(2.6).timeout


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
