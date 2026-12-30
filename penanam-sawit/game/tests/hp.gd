extends DasarUji
## Handphone: nomor, telepon, janji, pesan, album, dan kedelapan aplikasinya.


func _utama(sd := 7) -> Array:
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	for i in 3: await get_tree().process_frame
	Game.sim = game(sd)
	Game.slot = 1
	m._enter()
	for i in 8: await get_tree().process_frame
	for i in 5:
		if m.ui.busy(): m.ui.stack[-1].close()
		await get_tree().process_frame
	return [m, m.world.sim]


func _teman(g: Sim, id: String, n := 60.0) -> void:
	Hubungan.catat(g.s, id, "kenal")
	g.s.relations[id] = n
	g.s.percaya[id] = 60.0


func uji_data() -> bool:
	for k in Db.hp.pesan:
		var d: Dictionary = Db.hp.pesan[k]
		yes(not d.teks.is_empty(), k + " punya kalimat")
		if d.has("buka"):
			yes(Ponsel.APLIKASI.any(func(a): return a[0] == d.buka), k + " membuka aplikasi yang ada")
		for b in d.get("balas", []):
			yes(b.size() == 2 or b[2] in ["hangat", "lucu", "dingin", "datang", "maaf", "bawa", "cek", "sebar"], k + ": akibat balasan dikenal")
	for a in Ponsel.APLIKASI:
		yes(Art.has("ikon/" + a[2]), a[0] + " punya ikon")
	for p in Db.hp.pengirim.values():
		yes(Art.has("ikon/" + p.ikon), p.nama + " punya ikon")
	eq(Ponsel.APLIKASI.size(), 10, "sepuluh aplikasi")
	return true


func uji_nomor() -> bool:
	var g := game()
	for id in Hp.AWAL:
		yes(Hp.punya(g.s, id), id + " tersimpan sejak awal")
	yes(not Hp.bisa_minta(g.s, "vina"), "belum kenal, belum bisa diminta")
	Hubungan.catat(g.s, "vina", "kenal")
	g.s.relations["vina"] = 0.0
	g.s.percaya["vina"] = 5.0
	yes(not Hp.minta(g, "vina").ok, "orang yang belum akrab menolak")
	yes(not Hp.bisa_minta(g.s, "vina"), "ditolak: tidak ditanya terus di hari yang sama")
	_teman(g, "vina")
	g.s.day += 1
	yes(Hp.minta(g, "vina").ok, "teman memberi nomornya")
	yes(Hp.punya(g.s, "vina"), "tersimpan")
	eq(Hp.nomor("vina"), Hp.nomor("vina"), "nomornya tetap")
	for d in Db.folk.orang:
		if NpcLogic.gaya(d) in ["murid_sd", "kecil"]:
			yes(not Hp.berponsel(d.id), "anak kecil tidak punya nomor: " + d.id)
	return true


func uji_status() -> bool:
	var g := game()
	_teman(g, "vina")
	g.s.hour = 23.0
	yes(not Hp.status(g.s, "vina")[0], "malam tidak mengangkat")
	g.s.hour = 16.0
	yes(Hp.status(g.s, "vina")[0], "sore bisa dihubungi")
	for i in 12: Batin.tabrak(g.s, "vina", true)
	yes(not Hp.status(g.s, "vina")[0], "yang sedang kesal tidak mengangkat")
	return true


## Janji bertemu: ia benar-benar datang ke tempatnya, ditepati dihargai, dan diingkari diingat.
func uji_janji() -> bool:
	var g := game()
	_teman(g, "vina")
	g.s.hour = 8.0
	var u := Hp.usul_temu(g.s, "vina")
	yes(not u.is_empty(), "ada usulan tempat")
	yes(Hp.ajak(g, "vina", u[0]).ok, "teman mau diajak")
	yes(not Hp.ajak(g, "vina", u[0]).ok, "tidak dua janji sekaligus")
	eq(Hp.agenda(g.s).size(), 1, "tercatat di kalender")
	g.s.day = int(u[0][1])
	g.s.hour = float(u[0][2]) + 0.2
	eq(NpcLogic.plan(g.s, Db.orang("vina"), true)[0], u[0][0], "ia menunggu di tempat janjian")
	var t := Hubungan.percaya(g.s, "vina")
	yes(Hp.bertemu(g, "vina") != "", "bertemu")
	yes(Hubungan.percaya(g.s, "vina") > t, "janji yang ditepati menambah kepercayaan")
	eq(Hp.agenda(g.s).size(), 0, "janjinya selesai")
	g.s.hour = 8.0
	u = Hp.usul_temu(g.s, "vina")
	Hp.ajak(g, "vina", u[0])
	g.s.day = int(u[0][1]) + 1
	t = Hubungan.percaya(g.s, "vina")
	Hp.hari(g)
	yes(Hubungan.percaya(g.s, "vina") < t, "janji yang diingkari mengurangi kepercayaan")
	yes(g.s.hp.antre.any(func(m): return m.k == "ingkar_temu"), "ia mengirim pesan kecewa")
	return true


## Semua pesan bisa dirangkai menjadi kalimat utuh dalam kedua bahasa, dan setiap balasan berjalan.
func uji_pesan() -> bool:
	for bahasa in ["id", "en"]:
		Db.set_language(bahasa)
		var g := game()
		_teman(g, "vina")
		Hp.siap(g.s).k.append("vina")
		g.s.hour = 12.0
		var a := {"cucian": ["n:4"], "tagih": ["rp:20000", "hari:3"], "tagih_kini": ["rp:20000", "hari:1"], "tagih_telat": ["rp:1", "hari:1"], "darurat": ["kejadian:api:api_pasar"], "harga_naik": ["rp:2400"], "harga_turun": ["rp:1500"], "misi": ["$cerita:haqi_pohon"], "undang": ["$acara:" + Db.acara[0].id, "hari:2", "jam:8"], "minta": ["$item:kopi"], "terima_bawa": ["$item:kopi"], "terima_datang": ["$acara:" + Db.acara[0].id], "ingkar_temu": ["#warung"], "ingkar_acara": ["$acara:" + Db.acara[0].id], "ingkar_bawa": ["$item:kopi"], "lelucon": ["n:1"], "gosip": ["n:0", "bantu", "@pemain", "@bu_sari"]}
		for k in Db.hp.pesan:
			for v in Db.hp.pesan[k].teks.size():
				var dari: String = "vina" if Db.hp.pesan[k].has("orang") else "siaga"
				Hp.kirim(g.s, dari, k, a.get(k, []))
				var m: Dictionary = g.s.hp.antre[-1]
				m.v = v
				var t := Hp.teks(g.s, m)
				yes(t.length() > 8 and not t.contains("{") and not t.contains("$") and not t.contains("  "), "%s %s: %s" % [bahasa, k, t])
				for i in Hp.balasan(g.s, m).size():
					m.r = -1
					Hp.balas(g, m, i)
					eq(int(m.r), i, k + " dibalas")
		yes(Hp.antar(g.s).size() > 30, "semua terkirim")
	Db.set_language("id")
	return true


## Dua puluh hari biasa: pesan datang, tidak membanjiri, dan tidak ada yang tengah malam.
func uji_hari() -> bool:
	var g := game(11)
	for id in ["vina", "bu_sari", "pak_joko", "rina"]:
		_teman(g, id, 45.0)
		Hp.siap(g.s).k.append(id)
	var orang := 0
	var hari := {}
	for h in 20:
		for j in 24:
			g.s.hour = float(j) + 0.99
			g._tidur = j < 6
			g.advance(float(Db.bal.waktu.detik_per_hari) / 24.0, 1 << 20)
	for m in g.s.hp.p:
		yes(float(m.j) >= 5.9 or m.k == "darurat", "selain peringatan darurat, tidak ada pesan sebelum subuh: %s %s" % [m.k, m.j])
		if not Db.hp.pengirim.has(m.o):
			orang += 1
			hari[int(m.h)] = int(hari.get(int(m.h), 0)) + 1
	yes(orang >= 8, "teman mengirim pesan: %d" % orang)
	yes(hari.values().all(func(n): return n <= 6), "tidak membanjiri: %s" % str(hari))
	yes(g.s.hp.p.size() <= Hp.MAKS_PESAN, "pesan lama dibuang")
	return true


func uji_simpan() -> bool:
	var g := game()
	_teman(g, "vina")
	Hp.siap(g.s).k.append("vina")
	Hp.kirim(g.s, "vina", "sapa")
	Hp.antar(g.s)
	Hp.balas(g, g.s.hp.p[0], 0)
	var l := SaveCodec.from_dict(JSON.parse_string(JSON.stringify(g.s.to_dict())))
	yes(Hp.punya(l, "vina"), "nomor ikut tersimpan")
	eq(Hp.teks(l, l.hp.p[0]), Hp.teks(g.s, g.s.hp.p[0]), "pesan sama setelah dimuat")
	yes(Hp.balasan(l, l.hp.p[0]).is_empty(), "yang sudah dibalas tidak ditanya lagi")
	var lama: Dictionary = g.s.to_dict()
	lama.hp = {"k": 3}
	yes(SaveCodec.from_dict(lama).hp.is_empty(), "isi yang rusak dikosongkan")
	return true


func uji_album() -> bool:
	var g := game()
	var img := Image.create(1280, 720, false, Image.FORMAT_RGB8)
	for i in Hp.MAKS_FOTO + 2:
		eq(Hp.simpan_foto(g.s, img, "Desa", ["vina"]), "", "foto tersimpan")
	eq(g.s.hp.g.size(), Hp.MAKS_FOTO, "album ada batasnya")
	var f: Dictionary = g.s.hp.g[0]
	var t := HpKamera.gambar(f)
	yes(t != null and t.get_width() == 720, "berkasnya bisa dibuka dan sudah dikecilkan")
	for x in g.s.hp.g.duplicate(): Hp.hapus_foto(g.s, x)
	yes(HpKamera.gambar(f) == null, "berkas ikut terhapus")
	yes(Hp.simpan_foto(g.s, null, "", []) != "", "kamera yang gagal memberi alasan")
	return true


## Kedelapan aplikasi terbuka, semua tombolnya terpasang, dan tombol kembali selalu berujung di layar depan.
func uji_aplikasi() -> bool:
	var u := await _utama()
	var ui: Antarmuka = u[0].ui
	var g: Sim = u[1]
	_teman(g, "vina")
	g.s.hour = 16.0
	Hp.siap(g.s).k.append("vina")
	Hp.kirim(g.s, "vina", "sapa")
	Hp.antar(g.s)
	Economy.earn(g.s, 9000, "Panen")
	ui.ponsel()
	await get_tree().process_frame
	var p: Ponsel = ui.stack[-1]
	yes(p.app == "", "mulai dari layar depan")
	for a in Ponsel.APLIKASI:
		p.buka(a[0])
		await get_tree().process_frame
		eq(p.app, a[0], "terbuka")
		yes(p.halaman().get_child_count() > 0, a[0] + " berisi")
		for b in p.halaman().find_children("*", "Button", true, false):
			yes(b.pressed.get_connections().size() > 0, "%s: tombol %s berfungsi" % [a[0], b.text])
			yes(b.get_global_rect().end.x <= p._badan.get_global_rect().end.x + 1.0, "%s: tombol %s di dalam layar" % [a[0], b.text])
		p.kembali()
		eq(p.app, "", "kembali ke layar depan")
	p.buka("pesan")
	p.halaman().lihat("vina")
	eq(Hp.belum_dibaca(g.s), 0, "pesan terbaca")
	p.halaman()._balas(g.s.hp.p[0], 0)
	eq(int(g.s.hp.p[0].r), 0, "balasan terkirim")
	p.buka("kontak")
	p.halaman().lihat("vina")
	p.halaman()._panggil()
	yes(p.halaman().telepon, "tersambung")
	for f in ["_kabar", "_di_mana", "_gosip", "_usul"]:
		p.halaman().call(f)
		yes(p.halaman().kata != "", f)
	eq(g.s.penanda, "orang:vina", "ditandai di peta")
	if not p.halaman().ajakan.is_empty():
		p.halaman()._ajak(p.halaman().ajakan[0])
		eq(Hp.agenda(g.s).size(), 1, "janji dibuat lewat telepon")
	p.kembali()
	yes(not p.halaman().telepon, "kembali menutup telepon")
	p.buka("uang")
	p.tambah(HalModal.new("kredit"))
	eq(p.tumpuk.size(), 2, "pinjaman dibuka di atas keuangan")
	p.kembali()
	eq(p.tumpuk.size(), 1, "kembali ke keuangan")
	p.buka("peta")
	for k in ["orang", "usaha", "layanan", "semua"]:
		p.halaman().saring = k
		p.halaman().ulang()
		yes(p.halaman().peta.tanda.size() > 1, "peta punya penanda " + k)
	p.buka("kamera")
	p.halaman()._buka()
	yes(ui.stack[-1] is Bidik, "kamera terbuka")
	await ui.stack[-1].potret()
	ui.stack[-1].close()
	yes(not ui.busy(), "semuanya tertutup")
	yes(ui.world.control, "pemain bisa bergerak lagi")
	u[0].queue_free()
	return true
