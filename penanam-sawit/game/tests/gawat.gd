extends LapanganUji
## Uji kejadian di dunia: kebakaran, kecelakaan, jalan rusak, listrik padam, dan banjir, dari sebab sampai pulih,
## dengan atau tanpa pemain, lengkap dengan kendaraan petugas yang benar-benar berangkat.


## Jalankan simulasi tanpa dunia sampai kejadiannya selesai. Kembali [jam yang dihabiskan, urutan tahap].
func _jalankan(g: Sim, k: Dictionary, maks := 240.0, tiap := Callable()) -> Array:
	var urut := [k.tahap]
	var t := 0.0
	while t < maks and not k.has("usai"):
		t += 0.1
		g.s.hour += 0.1
		if g.s.hour >= 24.0:
			g.s.hour -= 24.0
			g.s.day += 1
		Kejadian.maju(g)
		if k.tahap != urut[-1]:
			urut.append(k.tahap)
		if tiap.is_valid():
			tiap.call(k)
	return [t, urut]


func _sim(jam := 9.0, jembatan := true, hari := 6, cuaca := "cerah") -> Sim:
	Kejadian.dunia = false
	var g := game(9)
	g.s.day = hari
	g.s.hour = jam
	g.s.flags["jembatan"] = jembatan
	_mampu(g)
	g.s.weather = cuaca
	return g


func uji_data_kejadian() -> bool:
	for l in Db.kejadian.lokasi:
		var j: Dictionary = Db.kejadian.jenis[l.jenis]
		yes(l.sisi in ["barat", "timur"] and (l.sisi == "timur") == Tempat.timur(Kejadian._v(l.pusat)), l.id + ": sisi sungai cocok")
		yes(Db.places.has(l.tempat) or Db.map.tempat.has(l.tempat), l.id + ": tempatnya ada")
		for t in l.get("tutup", []):
			yes(Db.places.has(t), l.id + ": menutup tempat yang ada: " + t)
		for sb in l.get("sebab", []):
			yes(Db.kejadian.sebab.has(sb), l.id + ": sebab dikenal")
		for kunci in j.peran:
			for i in j.peran[kunci].size():
				var p: Dictionary = j.peran[kunci][i]
				for x in p.siapa:
					yes(x in ["dekat", "anak", "lansia", "@tim", "@medis", "@polisi", "@korban", "@penyidik"] or not Db.orang(x).is_empty() or Db.has_def("npc", x), "%s: orangnya ada: %s" % [l.id, x])
				for n in 3:
					var q: Array = Kejadian.letak("kejadian:%s:%s:%d:%d" % [l.id, kunci, i, n])
					yes((q[0] as Vector2).is_finite() and (q[0] as Vector2).distance_to(Kejadian._v(l.pusat)) < (1500.0 if l.jenis == "banjir" else 700.0), "%s %s: letaknya di sekitar lokasi" % [l.id, kunci])
		for t in j.bantu:
			yes(j.tahap.has(t), "%s: bantuan untuk tahap yang ada" % l.jenis)
	return true


## Setiap kejadian punya penyebab yang masuk akal menurut keadaan, terlihat oleh pemain pada saatnya, dan jarang terulang sesudah ditangani bersama.
func uji_penyebab_kejadian() -> bool:
	for j in Db.kejadian.jenis:
		if j == "api": continue
		var l: Array = Db.kejadian.karena[j]
		yes(l.size() >= 3, "%s: %d penyebab" % [j, l.size()])
		yes(l.any(func(c): return not c.has("bila") or c.bila == "parit"), j + ": selalu ada penyebab yang mungkin")
		for c in l:
			yes(c.nama != "" and c.teks.ends_with(".") and c.ingat != "", c.id + ": nama, penjelasan, dan pencegahannya")
			if j == "laka": yes(c.saksi != "" and c.fakta != "", c.id + ": keterangan saksi")
	var hitung := func(jenis_: String, di: String, atur: Callable) -> Dictionary:
		var n := {}
		for i in 60:
			var g := _sim(9.0)
			g.s.day = 20 + i
			atur.call(g.s)
			var k := Kejadian.mulai(g, jenis_, di)
			n[k.karena] = n.get(k.karena, 0) + 1
		return n
	var diam := func(_s: GameState) -> void: pass
	var kering: Dictionary = hitung.call("laka", "laka_balai", diam)
	yes(not kering.has("licin") and not kering.has("gelap") and not kering.has("lubang") and kering.size() >= 3, "siang kering di desa: %s" % [kering])
	yes(not hitung.call("laka", "laka_kantor", diam).has("ayam"), "ayam hanya menyeberang di desa")
	var hujan: Dictionary = hitung.call("laka", "laka_balai", func(s: GameState): s.weather = "hujan")
	yes(hujan.get("licin", 0) > 25, "hujan membuat jalan licin: %s" % [hujan])
	var malam: Dictionary = hitung.call("laka", "laka_balai", func(s: GameState): s.hour = 19.0)
	yes(malam.get("gelap", 0) > 25, "malam gelap: %s" % [malam])
	var badai: Dictionary = hitung.call("listrik", "listrik_desa", func(s: GameState): s.weather = "petir")
	yes(badai.get("petir", 0) + badai.get("angin", 0) > 45, "badai merobohkan pohon: %s" % [badai])
	yes(not hitung.call("listrik", "listrik_desa", diam).has("petir"), "tanpa petir tidak ada yang tersambar")
	var hijau: Dictionary = hitung.call("banjir", "banjir_pasar", func(s: GameState):
		for i in 12: s.bank[str(i)] = 1)
	yes(not hijau.has("gundul") and hitung.call("banjir", "banjir_pasar", diam).get("gundul", 0) > 10, "sempadan hijau menghapus satu penyebab banjir: %s" % [hijau])
	# jalan rusak yang dibiarkan membuat orang celaka, dan kisah saksinya cocok dengan penyebabnya
	var lubang := 0
	for i in 30:
		var g := _sim(9.0)
		g.s.day = 20 + i
		Kejadian.mulai(g, "jalan", "jalan_warung")
		if Kejadian.mulai(g, "laka", "laka_balai").karena == "lubang": lubang += 1
	yes(lubang > 12, "%d dari 30 kecelakaan karena lubang" % lubang)
	var g := _sim(9.0)
	var s := g.s
	var k := Kejadian.mulai(g, "laka", "laka_balai", {"karena": "rem"})
	eq(Kejadian.penyebab(k), [], "belum ada yang tahu sebelum petugas datang")
	Kejadian.lapor(g, k, "pemain")
	eq(Kejadian.bantu(g, k), "", "pemain menolong")
	var saksi: Dictionary = s.tugas.langkah.filter(func(l): return l.k == "temui")[0]
	var c := Kejadian.karena(k)
	yes(saksi.kata[0] == c.saksi and c.fakta in saksi.pilihan[0].teks and not "{fakta}" in str(saksi) and not "{saksi}" in str(saksi), "saksi bercerita sesuai kejadiannya: " + saksi.kata[0])
	Kejadian._ganti(g, k, "tangani")
	eq(Kejadian.penyebab(k), [c.nama, c.teks], "sesudah petugas datang penyebabnya diketahui")
	# ditangani bersama: tercatat, tersimpan, dan jarang terulang
	k.jasa = 2.0
	Kejadian._usai(g, k, "pulang")
	yes(Kejadian.waspada(s, "rem"), "warga waspada")
	yes(c.nama in Kejadian.teks_sebab(s.lapor.riwayat[0]), "riwayat menyebut penyebabnya: " + Kejadian.teks_sebab(s.lapor.riwayat[0]))
	var balik: GameState = SaveCodec.decode(SaveCodec.encode(s)).state
	yes(Kejadian.waspada(balik, "rem"), "kewaspadaan tersimpan")
	var dulu: int = kering.get("rem", 0)
	var kini: int = hitung.call("laka", "laka_balai", func(x: GameState): x.lapor["waspada"] = {"rem": x.day - 3}).get("rem", 0)
	yes(kini < dulu * 0.6, "rem tipis jadi lebih jarang: %d menjadi %d dari 60" % [dulu, kini])
	# penyebab yang berat memperlama akibatnya
	yes(Kejadian.mulai(_sim(9.0), "jalan", "jalan_warung", {"karena": "muatan"}).sisa > Kejadian.mulai(_sim(9.0), "jalan", "jalan_warung", {"karena": "kikis"}).sisa, "kerusakan karena muatan berlebih lebih lama ditambal")
	# simpanan lama tanpa penyebab tetap berjalan
	var tua := Kejadian.mulai(_sim(9.0), "jalan", "jalan_warung")
	tua.erase("karena")
	yes(not "{" in Kejadian.teks(tua) and Kejadian.penyebab(tua).is_empty(), "kejadian dari simpanan lama: " + Kejadian.teks(tua))
	return true


func uji_semua_sampai_pulih() -> bool:
	for l in Db.kejadian.lokasi:
		for jembatan in [true, false]:
			if l.sisi == "timur" and not jembatan:
				continue
			var g := _sim(minf(maxf(9.0, l.get("jam", [9.0])[0]), 16.0), jembatan)
			var k := Kejadian.mulai(g, l.jenis, l.id)
			yes(not k.is_empty(), l.id + ": dimulai")
			var orang := {}
			var r := _jalankan(g, k, 400.0, func(e):
				for o in e.hadir: orang[o] = true
				for o in e.hadir:
					yes(not Kejadian.panggil(g.s, o, g.s.hour).is_empty() or Kejadian.jenis(e).peran[e.hadir[o][0]][int(e.hadir[o][1])].has("jam"), l.id + ": yang hadir punya tempat")
				yes(Kejadian.teks(e).find("{") < 0 and Kejadian.nama(e) != "", l.id + ": keterangan lengkap")
				Kejadian.papan(g.s, e)
				Kejadian.benda(g.s))
			yes(k.has("usai"), "%s jembatan %s: pulih sendiri (berhenti di %s sesudah %d jam)" % [l.id, jembatan, k.tahap, int(r[0])])
			if OS.has_environment("RINCI"):
				print("  %-16s %s %6.1f jam %s orang %d rusak %d" % [l.id, "jembatan" if jembatan else "terpisah", r[0], ">".join(r[1]), orang.size(), int(k.rusak)])
			yes(orang.size() >= 1, l.id + ": ada warga yang datang")
			eq(g.s.kejadian.size(), 0, l.id + ": daftar bersih lagi")
			eq(Kejadian.tutup(g.s, l.get("tutup", ["balai"])[0]) if l.has("tutup") else "", "", l.id + ": tempatnya buka lagi")
	return true


# ---------------------------------------------------------------- di dunia
## Dunia dan simulasi berjalan bersama selama `detik`, atau sampai `henti` bernilai true.
func _main(detik: float, henti := Callable(), dt := 0.05) -> float:
	var t := 0.0
	while t < detik:
		t += dt
		w.sim.advance(dt)
		w._process(dt)
		if henti.is_valid() and henti.call():
			break
	return t


func _mulai_di(jenis: String, di: String, jam := 9.0, jembatan := true, jauh := Vector2(0, 120)) -> Dictionary:
	get_window().size = Vector2i(1280, 720)
	await _dunia(jam, jembatan, 6)
	var k := Kejadian.mulai(w.sim, jenis, di)
	w.pindah(w.grid.unstuck(Kejadian.pusat(k) + jauh, Pemain.HALF))
	return k


func uji_damkar_kota() -> bool:
	var k: Dictionary = await _mulai_di("api", "api_kota", 9.0, true, Vector2(-150, 40))
	k.tahap = "asap"
	var t := _main(60.0, func(): return k.tahap == "api")
	yes(k.tahap == "api" and t < 40.0, "asap berubah menjadi api (%d detik)" % int(t))
	Kejadian.lapor(w.sim, k, "warga")
	yes(k.tim.has("damkar"), "mobil pemadam dikirim")
	var m: Mobil = w.traffic.per_id.damkar
	t = _main(6.0, func(): return m.st == "jalan")
	yes(m.st == "jalan" and m.sirene == "damkar", "mobilnya berangkat dengan sirene (%.1f detik)" % t)
	eq(m.penumpang.size(), 2, "awaknya naik")
	t = _main(70.0, func(): return k.tim.has("damkar") and k.tim.damkar.st == "tiba")
	yes(k.tim.damkar.st == "tiba" and m.st == "singgah" and m.pos.distance_to(Kejadian.henti(k, "damkar")) < 90.0, "sampai di lokasi (%.1f detik, %s, jarak %d)" % [t, m.st, int(m.pos.distance_to(Kejadian.henti(k, "damkar")))])
	eq(m.penumpang.size(), 0, "awaknya turun")
	var iwan: Warga = w.penduduk.per_id.danton_iwan
	t = _main(20.0, func(): return iwan.anim == "selang")
	yes(iwan.anim == "selang" or k.tahap != "api", "komandan memegang selang (%.1f detik, %s, %s)" % [t, iwan.anim, k.tahap])
	yes(iwan.pos.distance_to(Kejadian.pusat(k)) < 130.0, "berdiri di depan api")
	t = _main(60.0, func(): return k.tahap == "padam")
	yes(k.tahap == "padam", "api padam (%.1f detik, rusak %d)" % [t, int(k.rusak)])
	yes(k.rusak < 45.0, "sebagian besar selamat")
	t = _main(80.0, func(): return not k.tim.has("damkar"))
	yes(not k.tim.has("damkar"), "awaknya kembali naik (%.1f detik)" % t)
	t = _main(90.0, func(): return m.st == "parkir")
	yes(m.st == "parkir" and m.pos.distance_to(m.pulang) < 20.0, "mobilnya kembali ke pos (%.1f detik, %s)" % [t, m.st])
	_main(4.0)
	yes(not iwan.naik and iwan.pos.distance_to(m.pos) < 700.0, "komandan kembali ke pos")
	return true


func uji_damkar_menyeberang() -> bool:
	var k: Dictionary = await _mulai_di("api", "api_pasar")
	k.t = k.u - 0.7
	_main(2.0)
	eq(k.tahap, "api", "api di pasar desa")
	Kejadian.lapor(w.sim, k, "warga")
	var m: Mobil = w.traffic.per_id.damkar
	var t := _main(80.0, func(): return k.tim.has("damkar") and k.tim.damkar.st == "tiba")
	yes(k.tim.has("damkar") and k.tim.damkar.st == "tiba" and m.pos.distance_to(Kejadian.pusat(k)) < 220.0, "mobil pemadam menyeberang jembatan sampai pasar (%.1f detik, jarak %d)" % [t, int(m.pos.distance_to(Kejadian.pusat(k)))])
	t = _main(90.0, func(): return k.tahap == "padam")
	yes(k.tahap == "padam", "api padam (%.1f detik, rusak %d)" % [t, int(k.rusak)])
	return true


func uji_barisan_ember() -> bool:
	var k: Dictionary = await _mulai_di("api", "api_pasar", 9.0, false)
	k.t = k.u - 0.7
	_main(1.0)
	Kejadian.lapor(w.sim, k, "warga")
	eq(k.tim.size(), 0, "tidak ada mobil pemadam sebelum jembatan terbuka")
	var ember := {}
	_main(25.0, func():
		for n in w.penduduk.tampak:
			if n.anim == "ember": ember[n.id] = true
		return false)
	yes(ember.size() >= 3, "warga menyiram dengan ember: %d orang" % ember.size())
	for n in w.penduduk.tampak:
		if n.anak() and n.mode == "hadir":
			yes(not n.place.begins_with("kejadian:"), n.id + ": anak-anak tidak ikut memadamkan")
	var t := _main(200.0, func(): return k.tahap == "padam")
	yes(k.tahap == "padam", "warga berhasil memadamkan sendiri (%.1f detik, rusak %d)" % [t, int(k.rusak)])
	return true


## Tekan interaksi pada sasaran kejadian yang namanya berawalan `apa`, dari jarak yang wajar. Kembali false kalau tidak ditawarkan.
func _pakai(k: Dictionary, apa: String, aksi := false) -> bool:
	for t in (w.gawat.sasaran_aksi() if aksi else w.gawat.sasaran()):
		if not (t.id as String).begins_with("%s|%s" % [k.id, apa]):
			continue
		var at: Vector2 = t.pos + Vector2(0, minf(44.0, t.r - 8.0))
		w.pindah(w.grid.unstuck(at, Pemain.HALF))
		w.player.face(t.pos - w.player.pos, true)
		_main(0.1)
		var dapat: Dictionary = w._find_target(aksi)
		if dapat.is_empty() or dapat.id != t.id and not (dapat.id as String).begins_with("%s|%s" % [k.id, apa.get_slice(":", 0)]):
			yes(false, "%s: yang ditawarkan %s, bukan %s" % [apa, dapat.get("id", "-"), t.id])
			return false
		if aksi: w.act()
		else: w.interact()
		_main(1.7)
		return true
	return false


func uji_pemain_memadamkan() -> bool:
	var k: Dictionary = await _mulai_di("api", "api_pasar", 9.0, false)
	k.t = k.u - 0.7
	_main(6.0)
	eq(k.tahap, "api", "api menyala")
	var s := w.sim.s
	yes(not Kejadian.umum(k), "belum ada yang melapor")
	yes(w.gawat.tuju() == Kejadian._v(Kejadian.lok(k).air), "panah menunjuk drum air")
	yes(_pakai(k, "lapor"), "bisa melapor")
	yes(Kejadian.umum(k) and k.oleh == "pemain", "laporan pemain diterima")
	_main(6.0)
	for o in Kejadian.panik(k):
		Kejadian.ajak(w.sim, k, o)
	_main(5.0)
	yes(_pakai(k, "siram") and Kejadian.ember(s) == 0, "ember kosong tidak memadamkan apa-apa")
	var energi := s.energy
	var padam := 0
	var hasil := []
	s.weather = "cerah"
	w.sim.kabar.connect(func(j, d): if j == "kejadian" and d.apa == "hasil": hasil.append(d.hasil))
	for i in 40:
		if k.tahap != "api":
			break
		if Kejadian.ember(s) == 0:
			yes(_pakai(k, "isi"), "bisa mengisi ember")
			eq(Kejadian.ember(s), Kejadian.EMBER, "ember penuh")
		yes(w.gawat.tuju() != Vector2.INF, "panah menunjuk titik api")
		if _pakai(k, "siram"):
			padam += 1
	eq(k.tahap, "padam", "api padam")
	yes(padam >= 1, "pemain ikut menyiram %d kali" % padam)
	yes(s.energy < energi, "menyiram memakai tenaga")
	if k.jasa >= 2.0:
		eq(hasil.size(), 1, "halaman hasil muncul sekali")
		yes(hasil.size() == 1 and not hasil[0].hasil.any(func(e): return e[0] == "koin"), "tidak dibayar dengan uang")
	return true


func uji_mengajak_menjauh() -> bool:
	var k: Dictionary = await _mulai_di("api", "api_pasar", 9.0, false)
	k.t = k.u - 0.7
	_main(20.0, func(): return Kejadian.panik(k).any(func(o): return w.penduduk.per_id[o].path.is_empty() and w.penduduk.per_id[o].pos.distance_to(Kejadian.pusat(k)) < 160.0))
	var p := Kejadian.panik(k)
	yes(not p.is_empty(), "ada yang panik di dekat api")
	if not Kejadian.umum(k): Kejadian.lapor(w.sim, k, "warga")       # sebelum dilaporkan, tombolnya selalu menawarkan melapor
	for o in p:
		var n: Warga = w.penduduk.per_id[o]
		_main(8.0, func(): return n.path.is_empty() and n.pos.distance_to(Kejadian.pusat(k)) < 160.0)
		if not n.visible or n.pos.distance_to(Kejadian.pusat(k)) > 200.0:
			continue
		var teman := Hubungan.teman(w.sim.s, o)
		w.pindah(w.grid.unstuck(n.pos + Vector2(0, 30), Pemain.HALF))
		yes(_pakai(k, "ajak:" + o), "bisa mengajak " + o)
		yes(o in k.evak, o + " mau ikut")
		yes(Hubungan.teman(w.sim.s, o) > teman, "hubungannya membaik")
		_main(9.0)
		yes(n.place.contains(":aman:") or k.tahap != "api", o + " menuju titik kumpul: " + n.place)
	w.sim.s.bag.add("apar", 1)
	if k.tahap == "api":
		var kuat := Kejadian.kuat(k)
		yes(_pakai(k, "apar", true), "APAR ditawarkan di tombol aksi")
		eq(w.sim.s.bag.count("apar"), 0, "tabungnya terpakai")
		yes(Kejadian.kuat(k) < kuat, "api mengecil")
	return true


func uji_mencegah() -> bool:
	var k: Dictionary = await _mulai_di("api", "api_kota")
	eq(k.tahap, "asap", "mula-mula hanya asap")
	yes(_pakai(k, "injak"), "sumber asap bisa ditimbun")
	yes(k.has("usai"), "tidak jadi kebakaran")
	_main(3.0)
	eq(w.sim.s.kejadian.size(), 0, "sudah bersih")
	eq(w.sim.s.stat("cegah"), 1, "tercatat")
	return true


## Bantuan pemain di setiap tahap yang menawarkannya, dikerjakan sungguhan di dunia.
func _bantu(jenis: String, di: String, tahap: String, jam: float, jembatan := true) -> void:
	var k: Dictionary = await _mulai_di(jenis, di, jam, jembatan)
	var s := w.sim.s
	if not Kejadian.umum(k) and jenis != "api": Kejadian.lapor(w.sim, k, "warga")      # api yang terlambat dilaporkan sempat merusak
	for i in 3000:
		if k.tahap == tahap or k.has("usai"):
			break
		s.hour += 0.1
		if s.hour >= 24.0:
			s.hour -= 24.0
			s.day += 1
		w.sim._tidur = true
		Kejadian.maju(w.sim)
		w.sim._tidur = false
	eq(k.tahap, tahap, "%s sampai tahap %s" % [di, tahap])
	if tahap == "periksa":
		s.day += 1
		s.hour = 8.0
		k.u = Kejadian.sekarang(s)
	elif s.hour < 7.6 or s.hour > 14.0:
		s.hour = 8.0
		s.day += 1
		k.u = Kejadian.sekarang(s)
		k.t = k.u
	s.energy = s.max_energy()
	w.penduduk.atur_ulang()
	_main(1.0)
	if k.tahap != tahap or k.has("usai"):
		yes(false, "%s: tahapnya sudah lewat menjadi %s" % [di, k.tahap])
		return
	var lihat: Array = w.gawat.sasaran().filter(func(t): return t.id == k.id + "|lihat")
	eq(lihat.size(), 1, "%s %s: halaman kejadian bisa dibuka" % [di, tahap])
	var b := Kejadian.bantuan(k)
	eq(Kejadian.bantu(w.sim, k), "", "%s %s: bisa membantu" % [di, tahap])
	yes(Tugas.ada(s) and s.tugas.langkah.size() >= 1, "%s %s: pekerjaannya tersusun" % [di, tahap])
	var hasil := []
	w.sim.kabar.connect(func(j, d): if j == "tugas" and d.apa == "selesai": hasil.append(d))
	yes(_kerjakan({"id": "%s_%s" % [di, tahap]}), "%s %s: selesai dikerjakan" % [di, tahap])
	eq(hasil.size(), 1, "%s %s: ada halaman hasil" % [di, tahap])
	if hasil.size() == 1:
		yes(hasil[0].has("judul") and hasil[0].bintang >= 0 and hasil[0].pesan != "" and hasil[0].pesan.find("{") < 0, "%s %s: hasilnya lengkap" % [di, tahap])
	yes(k.jasa > 0.0, "%s %s: jasanya dicatat" % [di, tahap])
	yes(k.has("usai") or k.tahap != tahap or Kejadian.bisa_bantu(s, k) != "", "%s %s: tidak bisa diulang terus" % [di, tahap])


func uji_bantu_kebakaran() -> bool:
	await _bantu("api", "api_pasar", "periksa", 9.0, false)
	await _bantu("api", "api_kota", "pulih", 9.0)
	return true


func uji_bantu_kecelakaan() -> bool:
	await _bantu("laka", "laka_balai", "baru", 9.0, false)
	await _bantu("laka", "laka_kantor", "bersih", 9.0)
	return true


func uji_menjenguk() -> bool:
	for e in [["laka_balai", "puskesmas"], ["laka_rs", "rumah_sakit"]]:
		var k: Dictionary = await _mulai_di("laka", e[0], 9.0)
		Kejadian.lapor(w.sim, k, "warga")
		eq(Kejadian.pasien(w.sim.s, e[1]), {}, "belum dirawat")
		_main(170.0, func(): return k.tahap == "rawat")
		eq(k.tahap, "rawat", e[0] + ": dibawa berobat")
		eq(Kejadian.pasien(w.sim.s, e[1]).get("id", ""), k.id, e[0] + ": dirawat di " + e[1])
		_main(40.0, func(): return w.di_dalam(e[1]).any(func(n): return n.id == k.korban))
		yes(w.di_dalam(e[1]).any(func(n): return n.id == k.korban), "%s ada di %s" % [k.korban, e[1]])
		var teman := Hubungan.teman(w.sim.s, k.korban)
		yes(Kejadian.jenguk(w.sim, k, "buah") != "", "buahnya belum ada")
		w.sim.s.bag.add("buah", 1)
		eq(Kejadian.jenguk(w.sim, k, "buah"), "", "bisa dijenguk")
		eq(int(w.sim.s.bag.count("buah")), 0, "buahnya diberikan")
		yes(Hubungan.teman(w.sim.s, k.korban) > teman, "lebih akrab")
		yes(Kejadian.jenguk(w.sim, k) != "", "sekali sehari")
	return true


func uji_bantu_jalan_listrik() -> bool:
	await _bantu("jalan", "jalan_kebun", "rusak", 9.0, false)
	await _bantu("jalan", "jalan_kota", "kerja", 9.0)
	await _bantu("listrik", "listrik_desa", "putus", 9.0, false)
	await _bantu("listrik", "listrik_kota", "kerja", 9.0)
	return true


func uji_bantu_halangan() -> bool:
	await _bantu("tumbang", "tumbang_kampung", "rusak", 9.0, false)
	await _bantu("tumbang", "tumbang_timur", "kerja", 9.0)
	await _bantu("longsor", "longsor_kampung", "rusak", 9.0)
	await _bantu("longsor", "longsor_bukit", "kerja", 9.0)
	return true


## Angin menumbangkan pohon dan hujan berhari-hari melongsorkan tebing, bukan sembarang hari.
func uji_halangan_menurut_cuaca() -> bool:
	var n := {}
	for e in [["cerah", 0.1], ["angin", 0.2], ["deras", 0.95]]:
		var g := _sim(6.0, true, 40, e[0])
		for i in 260:
			g.s.basah = e[1]
			g.s.day += 4
			g.s.kejadian.clear()
			g.s.lapor["terakhir"] = 0
			Kejadian._rencana(g)
			var j: String = g.s.lapor.get("rencana", {}).get("jenis", "")
			n[e[0] + j] = int(n.get(e[0] + j, 0)) + 1
	yes(n.get("angintumbang", 0) > n.get("cerahtumbang", 0) * 3, "angin menumbangkan pohon: %s" % n)
	yes(n.get("deraslongsor", 0) > 8 and n.get("cerahlongsor", 0) == 0, "longsor hanya sesudah hujan: %s" % n)
	return true


func uji_bantu_banjir() -> bool:
	for t in ["siaga", "naik", "genang", "lumpur"]:
		if Db.kejadian.jenis.banjir.bantu.has(t):
			await _bantu("banjir", "banjir_pasar", t, 9.0, false)
	await _bantu("banjir", "banjir_nelayan", "lumpur", 9.0)
	return true


func uji_tidur_dan_simpan() -> bool:
	for e in [["api", "api_kota"], ["laka", "laka_balai"], ["listrik", "listrik_desa"], ["banjir", "banjir_pasar"]]:
		var k: Dictionary = await _mulai_di(e[0], e[1], 16.0)
		if not Kejadian.umum(k): Kejadian.lapor(w.sim, k, "warga")
		_main(9.0)
		# simpan di tengah kejadian lalu muat ke dunia baru
		var r := SaveCodec.decode(SaveCodec.encode(w.sim.s))
		yes(r.ok, e[1] + ": simpanan terbaca")
		var s2: GameState = r.state
		eq(s2.kejadian.size(), 1, e[1] + ": kejadiannya ikut tersimpan")
		var k2: Dictionary = s2.kejadian[0]
		eq(k2.tahap, k.tahap, e[1] + ": tahapnya sama")
		w.queue_free()
		await get_tree().process_frame
		w = World.new()
		add_child(w)
		w.setup(Sim.new(s2))
		w.set_process(false)
		w.pindah(w.grid.unstuck(Kejadian.pusat(k2) + Vector2(0, 90), Pemain.HALF))
		_main(6.0)
		for u in k2.tim:
			if k2.tim[u].st == "tiba":
				yes(w.traffic.per_id[u].st == "singgah", "%s: %s berdiri di lokasi" % [e[1], u])
		# tidur sampai pagi: kejadian darurat sudah tertangani sendiri
		w.sim.s.hour = 21.0
		k2.u = Kejadian.sekarang(w.sim.s)
		w.sim.sleep()
		w.penduduk.atur_ulang()
		_main(3.0)
		yes(k2.has("usai") or k2.tahap in ["periksa", "pulih", "rawat", "kerja", "genang", "surut", "lumpur"], "%s: sudah tertangani selagi tidur (%s)" % [e[1], k2.tahap])
		for u in ["damkar", "ambulans", "ambulans_desa", "polisi"]:
			yes(w.traffic.per_id[u].sirene == "" or k2.tim.has(u), "%s: %s tidak menyalakan sirene sia-sia" % [e[1], u])
		yes(w.sim.s.hour < 12.0, e[1] + ": bangun pagi")
	return true


## Banjir datang dari hujan beruntun dan sungai yang tinggi, bukan karena pemain punya lahan di sana. Sempadan yang ditanami menahannya.
func uji_banjir_dari_sungai() -> bool:
	Kejadian.dunia = false
	var g := _sim(6.0, false, 20, "deras")
	var s := g.s
	s.sungai = 0.5
	eq(Kejadian.peluang_banjir(s), 0.0, "sungai sedang tidak meluap")
	s.sungai = 0.9
	var gundul := Kejadian.peluang_banjir(s)
	yes(gundul > 0.4, "sungai penuh dan hujan deras: peluangnya besar")
	for i in 12: s.bank[str(i)] = 1
	yes(Kejadian.peluang_banjir(s) <= gundul * 0.55, "sempadan yang rimbun menahan separuhnya")
	s.bank.clear()
	s.weather = "cerah"
	eq(Kejadian.peluang_banjir(s), 0.0, "tidak banjir saat cerah")
	# dua tahun hanya cuaca dan kabar pagi: banjir ada, tidak terlalu sering, dan semuanya di musim hujan
	var total := 0
	for sd in 4:
		var h := game(40 + sd)
		h.s.flags["jembatan"] = sd % 2 == 1
		var n := 0
		var sisi := {}
		for hari in 240:
			h.s.weather = Musim.cuaca(h.s, h.rng)
			Musim.hari(h.s, h.rng)
			for j in 24: Musim.jam(h.s)
			h.s.day += 1
			h.s.kejadian.clear()
			h.report = {"kabar": []}
			Kejadian._luapan(h, [])
			for k in h.s.kejadian:
				n += 1
				sisi[k.di] = sisi.get(k.di, 0) + 1
				yes(Musim.id(h.s) != "kemarau", "banjir bukan di musim kemarau")
				eq(k.tahap, "siaga", "warga sempat bersiap dulu")
		total += n
		yes(n >= 1 and n <= 12, "banjir dalam dua tahun: %d %s" % [n, sisi])
		if OS.has_environment("RINCI"): print("  benih %d: %d banjir dalam 240 hari %s" % [sd, n, sisi])
	yes(total >= 8, "banjir benar-benar terjadi: %d dalam delapan tahun" % total)
	return true


func uji_dua_bulan_a() -> bool: return _dua_bulan(3)
func uji_dua_bulan_b() -> bool: return _dua_bulan(8)
func uji_dua_bulan_c() -> bool: return _dua_bulan(21)


func _dua_bulan(benih: int) -> bool:
	Kejadian.dunia = false
	for sd in [benih]:
		var g := game(sd)
		g.s.flags["jembatan"] = sd != 3
		var jumlah := {}
		var hari_ada := 0
		for i in 60:
			var sebelum := g.s.money
			g.s.hour = 6.0
			var gawat := 0
			while g.s.hour < 21.9:
				g.advance(2.0)
				gawat = maxi(gawat, g.s.kejadian.filter(func(k): return Kejadian.gawat(k) and k.jenis != "banjir" and not k.has("usai")).size())
				yes(g.s.kejadian.size() <= 4, "tidak menumpuk")
			yes(gawat <= 1, "paling banyak satu yang gawat, hari %d" % g.s.day)
			for k in g.s.kejadian:
				jumlah[k.id] = k.jenis
			hari_ada += 1 if not g.s.kejadian.is_empty() else 0
			g.sleep()
			yes(g.s.money <= sebelum or g.s.day < 70, "uang tidak bertambah dari kejadian")
		var hitung := {}
		for id in jumlah: hitung[jumlah[id]] = hitung.get(jumlah[id], 0) + 1
		yes(jumlah.size() >= 7 and jumlah.size() <= 26, "jumlah kejadian dalam 60 hari wajar: %d %s" % [jumlah.size(), hitung])
		if OS.has_environment("RINCI"):
			print("  benih %d: %d kejadian %s, %d hari ada kejadian, riwayat %d" % [sd, jumlah.size(), hitung, hari_ada, g.s.lapor.get("riwayat", []).size()])
	return true


# ---------------------------------------------------------------- lampu
func uji_jendela_padam_di_siang_hari() -> bool:
	await _dunia(20.5, true)
	var rumah_: Vector2 = Tempat.titik("rumah")
	var hitung := func() -> int: return w._lit.values().filter(func(l): return l.visible).size()
	var tunggu := func(at: Vector2, jam: float) -> void:
		w.sim.s.hour = jam
		w.player.pos = w.grid.unstuck(at, w.player.half)
		w._camera(0.0, true)
		for i in 12: w._process(0.05)
	tunggu.call(rumah_, 20.5)
	yes(hitung.call() > 0, "malam hari ada jendela yang menyala: %d" % hitung.call())
	tunggu.call(Tempat.titik("alun_alun"), 20.6)
	tunggu.call(Tempat.titik("alun_alun"), 9.0)          # pagi datang waktu pemain jauh dari rumah-rumah tadi
	eq(hitung.call(), 0, "siang hari semua jendela padam, juga yang jauh")
	tunggu.call(rumah_, 10.0)
	eq(hitung.call(), 0, "tetap padam waktu pemain kembali")
	tunggu.call(rumah_, 21.0)
	yes(hitung.call() > 0, "menyala lagi malam berikutnya")
	return true
