extends DasarUji
## Uji TokTok: isi datanya, beranda, komentar dan akibatnya, unggahan pemain, pengikut, kerja sama, simpanan, dan alurnya di HP.


func _maju(g: Sim, jam: int) -> void:
	for i in jam:
		g.s.hour += 1.0
		if g.s.hour >= 24.0:
			g.s.hour -= 24.0
			g.s.day += 1
		Toktok.jam(g)


func _utama(sd := 7) -> Array:
	get_window().size = Vector2i(1280, 720)
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	for i in 3: await get_tree().process_frame
	Game.sim = game(sd)
	Game.slot = 1
	Game.sim.s.weather = "cerah"
	Game.sim.s.weather_next = "cerah"
	m._enter()
	for i in 8: await get_tree().process_frame
	for i in 5:
		if m.ui.busy(): m.ui.stack[-1].close()
		await get_tree().process_frame
	return [m, m.world.sim]


## Semua gambar latar, gerak tokoh, ikon, bunyi, dan orangnya memang ada, sepanjang lama videonya.
func uji_data() -> bool:
	for k in Db.toktok.latar:
		for x in Db.toktok.latar[k].isi: yes(Art.has(x[0]) or Art.has(x[0] + "/0"), "latar %s: %s" % [k, x[0]])
	var id := {}
	for v in Db.toktok.video:
		yes(not id.has(v.id), v.id + ": id unik")
		id[v.id] = true
		yes(Db.toktok.latar.has(v.latar) and v.komen.size() >= 3 and v.teks.length() > 5, v.id + ": lengkap")
		for b in v.get("bunyi", []): yes(ResourceLoader.exists("res://audio/%s.ogg" % b[1]), "%s: bunyi %s" % [v.id, b[1]])
		for o in v.oleh:
			yes(not Db.orang(o).is_empty() and Hp.berponsel(o), "%s: %s orang berponsel" % [v.id, o])
			var rupa: String = Db.orang(o).get("sprite", o)
			for a in v.aktor:
				var g: String = rupa if a.g == "@" else ("petani" if a.g == "pemain" else a.g)
				for i in int(float(v.lama) * 4.0):
					var q := Tayangan.titik(a.k, i * 0.25)
					var n: String = g + ("/" + q[2] if q[2] != "" else "")
					if not (Art.has(n) or Art.frames(n) > 0):
						yes(false, "%s oleh %s: gambar %s tidak ada" % [v.id, o, n])
						break
	yes(Db.toktok.video.size() >= 50, "banyak video: %d" % Db.toktok.video.size())
	for y in Db.toktok.jenis:
		yes(Art.has("ikon/" + y.ikon) and y.teks.size() >= 3 and y.komen.size() >= 3, y.id + ": lengkap")
		yes(y.gerak == "" or Art.has("petani/%s/d/0" % y.gerak) or Art.has("petani/%s/s/0" % y.gerak), "%s: gerak %s" % [y.id, y.gerak])
		for l in y.cocok: yes(Db.toktok.latar.has(l), "%s: latar %s" % [y.id, l])
	for o in Db.toktok.akun: yes(not Db.orang(o).is_empty(), "akun " + o)
	for k in Db.toktok.kolab: yes(not Db.orang(k.dari).is_empty() and not Toktok.jenis(k.jenis).is_empty() and Db.toktok.latar.has(k.latar), "kerja sama " + k.id)
	for f in Db.toktok.filter: yes(Tayangan.SARING.has(f[0]), "saringan " + f[0])
	for l in Toktok.LATAR_TEMPAT.values(): yes(Db.toktok.latar.has(l), "latar tempat " + l)
	for x in Toktok.LATAR_WILAYAH:
		yes(Db.toktok.latar.has(x[1]) and Db.map.wilayah.any(func(w): return w.nama.contains(x[0])), "latar wilayah %s" % x[0])
	return true


## Beranda terisi sejak awal, tidak mengulang video yang sama, dan mengikuti keadaan desa.
func uji_beranda() -> bool:
	var g := game()
	var s := g.s
	yes(Toktok.beranda(s).size() >= 6, "beranda langsung berisi")
	_maju(g, 24 * 6)
	var l := Toktok.beranda(s)
	yes(l.size() >= 20, "enam hari kemudian: %d video" % l.size())
	yes(l.size() <= Toktok.MAKS, "ada batasnya")
	var kapan := {}
	for p in s.toktok.b:
		if Toktok.video(p.v).has("syarat"): continue
		yes(not kapan.has(p.v) or p.h - kapan[p.v] >= 12, "%s tidak diulang terlalu cepat" % p.v)
		kapan[p.v] = p.h
	for p in s.toktok.b: yes(p.j >= 5.9 and p.j < 24.0 or p.h < 2, "tidak ada yang mengunggah tengah malam")
	yes(Toktok.beranda(s, true).all(func(p): return p.o in s.toktok.ikut), "tab Mengikuti hanya akun yang diikuti")
	s.weather = "hujan"
	yes(Toktok._cocok(s, Toktok.video("jemuran_hujan"), 10.0) and not Toktok._cocok(s, Toktok.video("kemarau_debu"), 10.0), "video hujan hanya waktu hujan")
	s.weather = "cerah"
	yes(not Toktok._cocok(s, Toktok.video("jemuran_hujan"), 10.0), "cerah: tidak ada video jemuran kehujanan")
	yes(not Toktok._cocok(s, Toktok.video("jam_lima"), 10.0) and Toktok._cocok(s, Toktok.video("jam_lima"), 17.0), "senja hanya sore")
	yes(not Toktok._cocok(s, Toktok.video("panen_pemain"), 10.0), "belum panen, belum dipuji")
	s.dunia["tt_panen"] = s.day
	yes(Toktok._cocok(s, Toktok.video("panen_pemain"), 10.0), "sesudah panen baru muncul")
	yes(not Toktok._cocok(s, Toktok.video("mirip_tokoh"), 10.0), "tanpa setelan tokoh tidak ada video mirip")
	Setelan.terima(s, "habibie")
	Setelan.pakai(s, "habibie")
	yes(Toktok._cocok(s, Toktok.video("mirip_tokoh"), 10.0), "dengan setelan tokoh ada")
	var p := Toktok._warga_unggah(s, ["mirip_tokoh", "mira"], s.day, s.hour)
	yes(Toktok.teks(s, p).contains("Habibie") and Toktok.teks(s, p).contains(s.player_name), "menyebut nama: " + Toktok.teks(s, p))
	for x in s.toktok.b:
		yes(not Toktok.teks(s, x).contains("{"), "isian lengkap: " + Toktok.teks(s, x))
		for k in Toktok.komentar(s, x): yes(k[1] != "" and not k[1].contains("{") and Hp.berponsel(k[0]) and k[0] != x.o, "komentar utuh")
	return true


func uji_komentar() -> bool:
	var g := game()
	var s := g.s
	Toktok.siap(s)
	var p: Dictionary = s.toktok.b[0]
	var o: String = p.o
	s.relations[o] = 30.0
	eq(Toktok.tulis_komentar(g, p, "  "), Db.t("Tulis dulu komentarnya"), "kosong ditolak")
	eq(Toktok.tulis_komentar(g, p, "Keren banget kak!"), "", "memuji")
	yes(Hubungan.teman(s, o) > 30.0, "pemiliknya senang")
	var l := Toktok.komentar(s, p)
	eq(l[-2], ["@", "Keren banget kak!"], "komentarku tampil")
	eq(l[-1][0], o, "dibalas pemiliknya")
	var n := Hubungan.teman(s, o)
	eq(Toktok.tulis_komentar(g, p, "jelek, norak banget"), "", "menghina")
	yes(Hubungan.teman(s, o) < n - 1.0 and Batin.emosi(s, o) in ["sedih", "tersinggung", "marah"], "ia terluka: %s" % Batin.emosi(s, o))
	yes(Batin.punya(s, o, "ganggu"), "dan mengingatnya")
	for i in 3: Toktok.tulis_komentar(g, p, "halo")
	yes(Toktok.tulis_komentar(g, p, "halo") != "", "tidak bisa membanjiri satu video")
	n = Toktok.jumlah_suka(s, p)
	yes(Toktok.suka(g, p) and Toktok.jumlah_suka(s, p) == n + 1, "suka bertambah")
	yes(not Toktok.suka(g, p) and Toktok.jumlah_suka(s, p) == n, "dan bisa ditarik")
	var f := Toktok.pengikut(s, "geral")
	yes(Toktok.ikuti(s, "geral") and Toktok.pengikut(s, "geral") == f + 1 and Toktok.diikuti(s, "geral"), "mengikuti")
	yes(not Toktok.ikuti(s, "geral") and not Toktok.diikuti(s, "geral"), "berhenti mengikuti")
	yes(Toktok.bagikan(g, p, "vina") != "", "tidak bisa mengirim ke nomor yang belum tersimpan")
	eq(Toktok.bagikan(g, p, "andi"), "", "mengirim ke Andi")
	yes(Toktok.bagikan(g, p, "andi") != "", "sekali sehari")
	s.hour += 1.0
	Hp.antar(s)
	yes(Hp.isi_dari(s, "andi").any(func(m): return m.k == "terima_video"), "Andi membalas lewat pesan")
	return true


func uji_mengunggah() -> bool:
	var g := game()
	var s := g.s
	s.hour = 9.0
	s.weather = "cerah"
	for x in [["los_desa", "pasar"], ["kafe", "kafe"], ["laundry", "laundry"], ["kopdes", "kopdes"], ["gerbang_pantai", "pantai"]]:
		s.player_pos = Tempat.titik(x[0])
		eq(Toktok.latar(s), x[1], "latar di " + x[0])
	s.player_pos = Tempat.titik("los_desa")
	yes(Toktok.syarat(s, "hujan") != "" and Toktok.syarat(s, "senja") != "" and Toktok.syarat(s, "foto") != "" and Toktok.syarat(s, "gaya") == "", "syarat jenis")
	yes(not Toktok.unggah(g, Toktok.draf(s, "hujan")).ok, "video hujan tidak bisa waktu cerah")
	var u := Toktok.draf(s, "gaya")
	var biasa: float = Toktok.daya(s, u)[0]
	u.l = "hutan"
	yes(Toktok.daya(s, u)[0] < biasa, "tempat yang tidak cocok kurang menarik")
	Setelan.terima(s, "gusdur")
	Setelan.pakai(s, "gusdur")
	yes(Toktok.daya(s, Toktok.draf(s, "gaya"))[0] > biasa * 1.3, "setelan tokoh menarik perhatian")
	var r := Toktok.unggah(g, Toktok.draf(s, "gaya"))
	yes(r.ok, "terunggah")
	yes(Toktok.daya(s, Toktok.draf(s, "gaya"))[0] < Toktok.daya(s, Toktok.draf(s, "tips"))[0] * 1.6, "yang sama terus makin sepi")
	eq(Toktok.komentar(s, r.p).size(), 0, "komentar belum ada saat baru diunggah")
	_maju(g, 14)
	yes(Toktok.komentar(s, r.p).size() >= 3, "komentar datang pelan-pelan: %d" % Toktok.komentar(s, r.p).size())
	yes(Toktok.belum(s) >= 3 and Toktok.tonton(s, r.p) > 10, "ada kabar dan penonton")
	for k in s.toktok.kabar: yes(Toktok.kabar_teks(s, k).length() > 5 and not Toktok.kabar_teks(s, k).contains("{"), "kabar terbaca: " + Toktok.kabar_teks(s, k))
	yes(Toktok.pengikut(s, "@") >= 1, "pengikut pertama")
	for d in 20:
		s.hour = 17.0
		for y in ["gaya", "makan", "curhat"]: Toktok.unggah(g, Toktok.draf(s, y))
		_maju(g, 24)
	var n := Toktok.pengikut(s, "@")
	yes(n > 60 and n < 4000, "sesudah tiga minggu rajin: %d pengikut" % n)
	yes(int(s.toktok.tonggak) >= 1, "tonggak pengikut tercapai: %d" % int(s.toktok.tonggak))
	for i in 7: Toktok.unggah(g, Toktok.draf(s, "curhat"))
	yes(not Toktok.unggah(g, Toktok.draf(s, "curhat")).ok, "ada batas sehari")
	yes(s.toktok.b.size() <= Toktok.MAKS + 1, "unggahan lama dibuang: %d" % s.toktok.b.size())
	return true


func uji_kerja_sama() -> bool:
	var g := game()
	var s := g.s
	s.hour = 9.0
	Toktok.siap(s).pengikut = 70.0
	s.toktok.tonggak = 1
	Toktok.jam(g)
	eq(Toktok.kolab(s).get("id", ""), "kafe", "Mas Raka mengajak")
	s.player_pos = Tempat.titik("kafe")
	var uang := s.money
	Toktok.unggah(g, Toktok.draf(s, "makan"))
	eq(s.money, uang, "belum diterima, belum dibayar")
	Toktok.jawab_kolab(s, true)
	s.player_pos = Tempat.titik("los_desa")
	Toktok.unggah(g, Toktok.draf(s, "makan"))
	eq(s.money, uang, "salah tempat")
	s.player_pos = Tempat.titik("kafe")
	var r := Toktok.unggah(g, Toktok.draf(s, "makan"))
	eq(r.kolab.get("id", ""), "kafe", "terpenuhi")
	eq(s.money, uang + 60000, "dibayar")
	yes(Toktok.kolab(s).is_empty() and "kafe" in s.toktok.usai, "sekali saja")
	return true


func uji_simpan() -> bool:
	var g := game()
	var s := g.s
	s.hour = 10.0
	Setelan.terima(s, "jokowi")
	Setelan.pakai(s, "jokowi")
	Toktok.unggah(g, Toktok.draf(s, "gaya"))
	Toktok.tulis_komentar(g, s.toktok.b[0], "bagus")
	_maju(g, 5)
	var t := SaveCodec.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq(t.toktok.b.size(), s.toktok.b.size(), "unggahan tersimpan")
	eq(Toktok.pengikut(t, "@"), Toktok.pengikut(s, "@"), "pengikut tersimpan")
	for i in t.toktok.b.size():
		eq(Toktok.teks(t, t.toktok.b[i]), Toktok.teks(s, s.toktok.b[i]), "isinya sama")
		eq(Toktok.komentar(t, t.toktok.b[i]).size(), Toktok.komentar(s, s.toktok.b[i]).size(), "komentarnya sama")
		yes(not Toktok.adegan(t, t.toktok.b[i]).is_empty(), "masih bisa diputar")
	var u: Dictionary = s.to_dict()
	for rusak in [{"b": 5}, {"b": [{"i": 1}], "suka": [], "ikut": ["hantu"], "kabar": [{"k": "x"}], "lalu": {}, "usai": []}, "x"]:
		u["toktok"] = rusak
		var r := SaveCodec.from_dict(JSON.parse_string(JSON.stringify(u)))
		yes(Toktok.beranda(r).size() >= 0 and not "hantu" in r.toktok.ikut, "simpanan rusak tidak membuat macet")
	u.erase("toktok")
	yes(Toktok.beranda(SaveCodec.from_dict(u)).size() >= 6, "simpanan lama langsung punya beranda")
	return true


## Alur penuh di HP: buka, geser, suka, komentar, rekam di dunia, sunting, unggah.
func uji_di_hp() -> bool:
	var a: Array = await _utama()
	var m: Node = a[0]
	var g: Sim = a[1]
	var s := g.s
	s.hour = 10.0
	m.world.player.pos = m.world.grid.unstuck(Tempat.titik("los_desa") + Vector2(0, 70), Pemain.HALF)
	m.world.sync_world()
	m.ui.ponsel("toktok")
	await get_tree().process_frame
	var hp: Ponsel = m.ui.stack[-1]
	var h: HpToktok = hp.halaman()
	yes(h._tayang != null and not h._tayang.d.is_empty(), "video langsung diputar")
	var p1: int = h.kini().i
	h.ganti(1)
	yes(h.kini().i != p1 and s.toktok.lihat.size() == 2, "geser ke video berikutnya")
	h.ganti(-1)
	eq(h.kini().i, p1, "dan kembali")
	h._suka()
	yes(p1 in s.toktok.suka, "disukai")
	h._lembar("komen")
	h._kirim("lucu sekali")
	yes(Toktok.komentar(s, h.kini()).any(func(k): return k[0] == "@"), "komentar terkirim")
	yes(h.mundur() and h.lembar == "", "tombol kembali menutup lembar komentar dulu")
	for l in ["kabar", "profil", "buat"]:
		h.pindah(l)
		await get_tree().process_frame
		yes(h.find_children("*", "Button", true, false).size() >= 4, "halaman %s berisi" % l)
	h.pindah("akun", "bang_dito")
	h._jenis("gaya")
	h._rekam("gaya", "joget")
	yes(not m.ui.busy(), "HP turun supaya geraknya terlihat")
	var w: World = m.world
	var joget := false
	for i in 200:
		w._process(0.05)
		joget = joget or w.player.anim == "joget"
		if m.ui.busy(): break
	yes(joget, "pemain sungguh berjoget di dunia")
	yes(m.ui.busy() and not HpToktok.draf.is_empty(), "HP terbuka lagi dengan videonya")
	h = m.ui.stack[-1].halaman()
	eq(h.layar, "sunting", "langsung merapikan")
	h._atur("f", "bw")
	h._atur("t", "Video pertamaku!")
	await get_tree().process_frame
	h._unggah()
	var p: Dictionary = Toktok.milik(s, "@")[0]
	eq(p.t, "Video pertamaku!", "tulisannya tersimpan")
	eq(p.f, "bw", "saringannya tersimpan")
	eq(h.kini().i, p.i, "langsung melihat hasilnya")
	yes(HpToktok.draf.is_empty(), "draf kosong lagi")
	m.ui.stack[-1].close()
	s.day += 1
	s.relations["andi"] = 90.0
	yes(["andi", "pak_tani", "vina", "bu_sari", "rina", "lisya", "haqi"].any(func(id): return Toktok.ucapan(s, id) != ""), "warga membicarakan videonya saat bertemu")
	m.queue_free()
	await get_tree().process_frame
	Game.sim = null
	return true
