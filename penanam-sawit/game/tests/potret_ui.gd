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
	list["anggota"] = func():                      # anggota koperasi yang sudah memilih usul
		s.day += 1
		Kopdes.siapkan(s)
		Kopdes.gabung(sim)
		Kopdes.setor(sim, 400000)
		s.kopdes.gabung = s.day - 12
		s.kopdes.belanja = 640000
		s.kopdes.jual = 2100000
		s.docs["buku_usaha"] = 0
		Kopdes.pilih(sim, Kopdes.daftar_usul(s)[1].id)
	list["pinjam"] = func(): Kopdes.pinjam(sim, 1000000, 4)
	for t in ["tas", "misi", "kerja", "peta", "warga", "kalender", "kebun", "pasar", "dex", "kendaraan", "usaha", "kas", "pekerja", "dokumen", "statistik", "capaian", "atur"]:
		list["m_" + t] = ui.menu.bind(t)
	for k in want:
		if (k as String).begins_with("kas:"):         # kas:<nota|tagih|telat> buku kas pada tiga keadaan
			list[k] = func():
				s.tax = GameState.new().tax
				s.ledger_month = {"Penjualan TBS": 2860000, "Kerja sampingan": 85000, "Sarana kebun": -264000, "Gaji": -420000, "Makan": -45000, "Bahan bakar": -66000, "Tabungan": -200000}
				s.tax.omzet = 2860000
				for e in [["Penjualan TBS", 1, "u"], ["Sarana kebun", -1, "u"], ["Makan", -1, "u"]]:
					Buku.catat(s, e[0], e[1], e[2])
				if not k.begins_with("kas:nota"):
					s.day = 31
					Buku.hari(s)
					Economy.earn(s, 640000, "Penjualan TBS")
					Economy.pay(s, 38000, "Makan")
				if k.begins_with("kas:telat"):
					for h in range(32, 40):
						s.day = h
						Buku.hari(s)
				ui.menu("kas")
				if k.ends_with(".bawah"):
					await get_tree().process_frame
					await get_tree().process_frame
					ui.stack[-1]._scroll.scroll_vertical = 900
		elif k == "buah":                             # halaman Misi sesudah beberapa cerita tuntas
			list[k] = func():
				for e in [["vina_kabar", "papan"], ["tio_lereng", "jujur"], ["bian_harga", "perang"], ["riski_surat", "antar"], ["afan_pulang", "kader"]]:
					s.cerita[e[0]] = {"st": "selesai", "l": "", "akhir": e[1], "hari": s.day - 2, "kali": 1, "pilih": [], "jejak": [], "v": {}}
				for f in ["sahabat_tio", "sahabat_riski", "kader_desa"]: s.flags[f] = true
				Cerita.sementara(s, "harga", 0.92, 6)
				Cerita.sementara(s, "rusak", 0.4, 20)
				HalMisi.bagian = 2
				ui.menu("misi")
		elif (k as String).begins_with("t:"):           # t:<id tempat>[.halaman] membuka pintu itu
			s.flags["jembatan"] = true
			var e := (k as String).substr(2).split(".")
			list[k] = func():
				s.player_pos = Tempat.titik(e[0])
				while Tempat.libur(s, e[0]): s.day += 1
				main._door(e[0])
				if e.size() > 1 and ui.busy(): ui.stack[-1].show_page(int(e[1]))
		elif (k as String).begins_with("w:"):         # w:<id warga> menyapa warga itu, h:<id warga> membuka halaman hubungannya
			list[k] = main._ask.bind("orang", k.substr(2))
		elif (k as String).begins_with("k:"):
			list[k] = func():
				main._ask("orang", k.substr(2))
				main._sapaan._kabar()
		elif (k as String).begins_with("g:"):         # g:<jenis>.<isi>[.main|.hasil] permainan keterampilan
			var e := (k as String).substr(2).split(".")
			list[k] = func():
				s.tugas = {"id": "kerja:" + ("petani" if s.kerja.is_empty() else str(s.kerja.keys()[0])), "judul": "", "ikon": "kerja", "langkah": [{"k": "ke", "at": [0, 0], "teks": "", "ikon": "kerja", "w": 0.0}], "i": 0, "nilai": [], "warna": "c8553d"}
				var g := Gim.buka(ui, e[0], e[1], func(_n): pass)
				if e.size() > 2:
					g.rng.seed = 4
					g.mulai()
				if e.size() > 2 and e[2] == "hasil":
					while g.hasil.size() < g.n: g.hasil.append(0.9)
					g._tamat()
				s.tugas = {}
		elif (k as String).begins_with("j:"):         # j:<id pekerjaan> hasil kerja, b:<id tempat> papan kerja di sana
			list[k] = func():
				var h := Kerja.selesai(sim, k.substr(2), 95.0)
				h["naik"] = 1
				ui.open(Layar.new(ui, [HalHasil.new(h)], 0, Vector2(470, 240)))
		elif (k as String).begins_with("l:"):         # l:<id pekerjaan>[.langkah] sedang bekerja di dunia
			var e := (k as String).substr(2).split(".")
			list[k] = func():
				if Tugas.ada(s): Tugas.batal(sim)
				var d := Kerja.def(e[0])
				s.flags["jembatan"] = true
				s.level = 12
				s.reputation = 80.0
				s.energy = 100.0
				s.kerja.clear()
				s.hour = d.jam[0] + 1.0
				var w: World = main.world
				w.player.mount("")
				w.player.pos = Tempat.titik(d.tempat)
				print(k, " ", Kerja.mulai(sim, e[0]))
				while e.size() > 1 and Tugas.ada(s) and int(s.tugas.i) < int(e[1]):
					if Tugas.kini(s).k == "gim": Tugas.nilai_gim(sim, 90.0)
					else: Tugas.tandai(sim, maxi(0, int(Tugas.sasaran(s)[0].i)))
				var t0: Dictionary = Tugas.sasaran(s)[0]
				if t0.i < 0:
					w.player.pos = t0.at
					w._mount(s.tugas.dinas)
					t0 = Tugas.sasaran(s)[0]
					w.player.pos = t0.at + Vector2(-150, 0)
				else:
					w.player.pos = w.grid.unstuck(t0.at + Vector2(34, 10), Pemain.HALF)
				w.penduduk.atur_ulang()
				w._camera(0.0, true)
		elif (k as String).begins_with("n:"):         # n:<id angkutan>[.naik] halaman ongkosnya, atau sudah duduk di dalamnya
			var e := (k as String).substr(2).split(".")
			list[k] = func():
				var w: World = main.world
				s.flags["jembatan"] = true
				s.hour = 9.0
				s.money = 500000
				w.player.mount("")
				w.traffic.atur_ulang()
				var m: Mobil = w.traffic.per_id[e[0]]
				for i in 6000:
					if m.st == "singgah" and m.ke >= 0: break
					w.sim.advance(0.05)
					w.penduduk.tick(0.05, w.view, true)
					w.traffic.tick(0.05, w.view)
				w.pindah(w.traffic._samping(m))
				if e.size() == 1:
					main._ask("umum", e[0])
				else:
					w.tumpang.naik(m, w.tumpang.daftar(m)[-1].id)
					for i in 160:
						w.traffic.tick(0.05, w.view)
						w.tumpang.tick(0.05)
						w.player.position = w.player.pos
						w._camera(0.05, false)
					ui.hud.refresh()
		elif (k as String).begins_with("a:"):         # a:<id acara>[.dunia|.ikut|.hasil] halaman acaranya, suasananya, sedang ikut, atau hasilnya
			list[k] = func():
				var id: String = k.substr(2).get_slice(".", 0)
				var cara: String = k.get_slice(".", 1) if k.contains(".") else ""
				_hari_acara(s, id)
				s.tugas = {}
				s.acara["ikut"] = {}
				if (k as String).get_slice_count(".") > 2:         # a:<id>..<topik>
					s.acara["bahas"] = {id: k.get_slice(".", 2)}
				if id == "festival_panen":
					s.bag.add_lot({"m": [], "q": "B", "kg": 21.0, "n": 1})
					if cara == "lomba":
						Acara.ikut_lomba(sim, id)
				var a_ := Acara.def(id)
				var w: World = main.world
				w.player.pos = w.grid.unstuck(Acara.pusat(a_) + Vector2(10, 34), Pemain.HALF)
				s.player_pos = w.player.pos
				w.dekor.segarkan()
				w.penduduk.atur_ulang()
				for i in 240:
					w._process(0.05)
					w._camera(0.05, false)
				if cara == "dunia":                              # suasananya saja, tanpa panel dan pemberitahuan
					ui.hud.visible = false
					ui._toasts.visible = false
					for x in ["dafa", "citra", "bu_ratna"]:
						var nn: Warga = w.penduduk.per_id[x]
						print("%s %s %s %s mode %s dalam %s tampak %s jalan %d view %s" % [id, x, nn.pos.round(), nn.place, nn.mode, nn.inside, nn.visible, nn.path.size(), w.view])
				match cara:
					"": main._ask("acara", id)
					"lomba":
						main._ask("acara", id)
						for g in ui.stack[-1].find_children("*", "ScrollContainer", true, false):
							g.set_deferred("scroll_vertical", 260)
					"ikut": Acara.ikut(sim, id)
					"hasil": ui.open(Layar.new(ui, [HalHasil.new(Acara.selesai(sim, id, 92.0))], 0, Vector2(470, 240)))
				for i in 10:
					w._process(0.05)
				ui.hud.refresh()
		elif (k as String).begins_with("s:"):         # s:<sekolah|dapur>.<halaman>[.<hari pekan>[.<jam>]]
			list[k] = func():
				var b: PackedStringArray = k.substr(2).split(".")
				while s.weekday() != (int(b[2]) if b.size() > 2 else 1):
					s.day += 1
				s.hour = float(b[3]) if b.size() > 3 else 9.2
				s.flags["jembatan"] = true
				s.mbg["saran"] = {"id": Db.mbg.saran[2].id, "hari": s.day}
				s.bag.add("sayur", 20)
				s.bag.add("buku", 3)
				Sekolah.dekati(s, "sd", 22.0)
				main._door("dapur_mbg" if b[0] == "dapur" else b[0] + "_kelas")
				ui.stack[-1].show_page(int(b[1]) if b.size() > 1 else 0)
		elif (k as String).begins_with("y:"):         # y:<tahap kasus>[.berkas|.bekas] kantor polisi, berkas kasus, atau bekasnya di kebun
			var e := (k as String).substr(2).split(".")
			list[k] = func():
				s.flags["jembatan"] = true
				Bantu.kasus(sim, e[0])
				if e.size() > 1 and e[1] == "bekas":
					var w: World = main.world
					w.player.pos = w.grid.unstuck(Kasus.letak(s.kasus)[1] + Vector2(-20, 30), Pemain.HALF)
					s.player_pos = w.player.pos
					w.dekor.segarkan()
					for i in 60: w._process(0.05)
				elif e.size() > 1:
					ui.window([HalKasus.new()], 0, Vector2(540, 320))
				else:
					s.player_pos = Tempat.titik("polisi")
					main._door("polisi")
		elif (k as String).begins_with("x:"):         # x:<lokasi kejadian>.<tahap>[.dunia] halaman kejadiannya, atau suasananya
			var e := (k as String).substr(2).split(".")
			list[k] = func():
				s.kejadian.clear()
				s.weather = "cerah"
				s.hour = 9.0
				var kj := Kejadian.mulai(sim, Db.get_def("lokasi", e[0]).jenis, e[0])
				for i in 4000:
					if kj.tahap == e[1]: break
					sim._tidur = true
					s.hour += 0.05
					if s.hour >= 24.0:
						s.hour -= 24.0
						s.day += 1
					Kejadian.maju(sim)
					sim._tidur = false
				var w: World = main.world
				w.player.pos = w.grid.unstuck(Gawat.tempat_lihat(kj, Kejadian.lok(kj)) + Vector2(20, 30), Pemain.HALF)
				w.penduduk.atur_ulang()
				Game.paused = false
				for i in 200:
					sim.advance(0.05)
					w._process(0.05)
				if e.size() < 3: main._ask("kejadian", kj.id)
		elif (k as String).begins_with("p:"):         # p:<id bedengan> pilihan tanamnya
			list[k] = func():
				s.bedeng.erase(k.substr(2))
				s.bag.add("benih_cabai", 2)
				main._ask("bedeng", k.substr(2))
		elif (k as String).begins_with("b:"):
			list[k] = func(): ui.window([HalKerja.new(k.substr(2))], 0, Vector2(480, 220))
		elif (k as String).begins_with("v:"):         # v:<pelacak|agenda|tamu|juru> kunjungan tamu dan aksi damai
			list[k] = func():
				s.flags["jembatan"] = true
				s.kasus = {}
				match k.substr(2):
					"pelacak", "agenda":
						Kunjungan.jadwalkan(s)
						Suara.jadwalkan(s, "klinik")
						s.acara["putus"] = {"jalan": {"pilih": "patungan", "hari": s.day - 1}}
						if k == "v:agenda":
							main._door("panggung")
						else:
							s.day = Kunjungan.hari_ke(s) - 1
							Lacak.pasang(s, "kunjungan")
						ui.hud.refresh()
					"tamu":
						_hari_acara(s, "kunjungan_kopdes")
						main._ask("orang", "presiden")
					"juru":
						Suara.jadwalkan(s, "jalan")
						Hubungan.tambah(s, "bang_tigor", 60.0, 60.0)
						main._ask("orang", "bang_tigor")
		elif (k as String).begins_with("c:"):         # c:<id cerita>.<langkah|tawar|akhir>[.<baris>|.pilih|.dunia] adegan ceritanya dengan orang-orangnya
			var c := (k as String).substr(2).split(".")
			list[k] = func():
				s.flags["jembatan"] = true
				var d := Cerita.def(c[0])
				for o in Db.npcs:
					Hubungan.tambah(s, o.id, 62.0, 50.0)
				s.cerita.clear()
				s.tugas = {}
				s.acara["bekal"] = {}
				if c[1] == "tawar":
					Kisah.tawarkan(ui, c[0])
				elif c[1] == "akhir":
					var ak: Dictionary = d.langkah.values().filter(func(x): return x.k == "akhir" and x.kode == c[2])[0]
					s.cerita[c[0]] = {"st": "aktif", "l": "", "h": s.day, "j": s.hour, "v": {}, "pilih": [], "jejak": [], "akhir": "", "hari": 0, "kali": 0, "tunda": 0, "kumpul": []}
					Cerita.masuk(sim, c[0], d.langkah.find_key(ak))
				else:
					var l: Dictionary = d.langkah[c[1]]
					if l.has("jam"):
						s.hour = float(l.jam[0]) + 0.6
					s.cerita[c[0]] = {"st": "aktif", "l": c[1], "h": s.day, "j": s.hour, "v": {}, "pilih": [], "jejak": [], "akhir": "", "hari": 0, "kali": 0, "tunda": 0, "kumpul": []}
					main.world.dekor.segarkan()
					main.world.penduduk.atur_ulang()
					if l.k == "tugas":
						Cerita.kerjakan(sim, c[0])
						main.world.lapangan.segarkan()
						main.world.pindah(main.world.lapangan.titik[0].at + Vector2(-46, 20))
						return
					var q := Vector2(l.di[0], l.di[1]) if l.has("di") else (main.world.penduduk.per_id[l.orang] as Warga).pos
					main.world.pindah(main.world.grid.unstuck(q + Vector2(-34, 26), Pemain.HALF))
					main.world.player.face(q - main.world.player.pos, true)
					main.world._process(0.05)
					if c.size() > 2 and c[2] == "dunia":
						return
					Kisah.buka(ui, c[0])
				if ui.busy() and ui.stack[-1] is Dialog:
					var g: Dialog = ui.stack[-1]
					g._i = g.lines.size() - 1 if c.size() > 2 and c[2] == "pilih" else (int(c[2]) if c.size() > 2 else 0)
					g._start()
					g._finish_line()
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
				if k.substr(2) in ["vina", "tio", "afan", "reza", "ariski", "bian", "riski", "geral"]: s.flags["sahabat_" + k.substr(2)] = true
				ui.menu("warga")
				ui.stack[-1]._page._lihat(k.substr(2))
	for k in list:
		if not want.is_empty() and not want.has(k): continue
		if (list[k] as Callable).is_null(): continue
		list[k].call()
		await _wait(50 if k in ["temuan", "hud"] or k.begins_with("l:") or k.begins_with("n:") or k.ends_with(".dunia") else 14)
		await _shot(out, k)
		while ui.busy(): ui.closed(ui.stack[-1])
		for c in ui.root.get_children():
			if c is AdeganTidur: c.queue_free()
		await _wait(2)
	get_tree().quit()


func _hari_acara(s: GameState, id: String) -> void:
	s.flags["jembatan"] = true
	var x := Acara.def(id)
	while not Acara.pada(s, s.day).any(func(a): return a.id == id):
		s.day += 1
		if not x.has("pekan") and not x.has("tanggal") and not x.has("jadwal"):
			Acara.jadwalkan(s, id, s.day)
	s.hour = float(Acara.def(id).jam[0]) + 0.5
	s.weather = "cerah"


func _shot(out: String, n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n.replace(":", "_")])


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
