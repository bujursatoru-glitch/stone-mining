extends LapanganUji
## Uji dunia yang berjalan sendiri: peristiwa harian lahir dari sebabnya, acara digagas warga, warga sadar cuaca,
## pemain bisa membantu, dan semuanya bertahan di simpanan tanpa terulang.


func _sim(hari := 12) -> Sim:
	var g := game(5)
	g.s.flags["jembatan"] = true
	g.s.day = hari
	g.s.hour = 9.0
	_mampu(g)
	Dunia.siap(g.s)
	return g


## Tidur berkali-kali: hari baru berjalan lengkap seperti di permainan.
func _hari(g: Sim, n: int) -> void:
	for i in n:
		g.s.energy = 100.0
		g.s.hour = 21.0
		g.sleep()


func uji_data() -> bool:
	var g := _sim()
	for d in Db.dunia.peristiwa:
		yes(d.sebab.any(func(x): return not x.has("bila")), d.id + ": selalu ada sebab yang mungkin")
		yes(d.beres != "" and d.teks != "", d.id + ": keterangannya lengkap")
		if d.has("efek"): yes(Db.has_def("event", d.efek), d.id + ": akibatnya dikenal")
		for t in d.titik:
			yes(Tempat.nama(t.di) != "", d.id + ": nama tempatnya ada: " + t.di)
			for o in t.get("tokoh", []): yes(not Db.orang(o).is_empty(), d.id + ": tokohnya ada: " + o)
		for p in d.peran:
			for x in p.siapa: yes(x in ["$", "dekat"] or not Acara._cari(x).is_empty() and not Db.orang(Acara._cari(x)[0]).is_empty(), "%s: orangnya ada: %s" % [d.id, x])
			yes(p.ujar.size() >= 1, d.id + ": perannya punya ucapan")
	for p in Db.dunia.prakarsa:
		yes(Db.has_def("acara", p.acara), p.acara + ": acaranya ada")
		yes(Acara.def(p.acara).get("digagas", false) and Acara.def(p.acara).bekal.has("siap"), p.acara + ": bisa disiapkan")
		for o in p.oleh + p.orang: yes(o.begins_with("$") or not Db.orang(o).is_empty(), p.acara + ": penggagasnya ada: " + o)
	for p in Db.dunia.pasangan:
		yes(not Db.orang(p.pria).is_empty() and not Db.orang(p.wanita).is_empty(), p.id + ": mempelainya ada")
	eq(Dunia.sasaran(g.s), [], "belum ada apa-apa")
	return true


## Empat bulan tanpa campur tangan pemain: dunia tetap ramai, beragam, dan tidak terus-menerus susah.
func uji_empat_bulan() -> bool:
	for bibit in [3, 8]:
		var g := game(bibit)
		g.s.flags["jembatan"] = true
		_mampu(g)
		var macam := {}
		var acara := {}
		var susah := 0
		var sepi := 0
		var lengang := 0
		var dulu := 0
		for i in 120:
			_hari(g, 1)
			var ada := 0
			for k in g.s.dunia.kini:
				macam[k.id] = int(macam.get(k.id, 0)) + int(int(k.u / 24.0) == g.s.day)
				yes(Dunia.penyebab(g.s, k) != "" and not Dunia.teks(g.s, k).contains("{"), k.id + ": ada sebab dan keterangannya")
				ada += 1
			susah += int(g.s.dunia.kini.any(func(k): return Dunia.def(k.id).buruk) or not g.s.kejadian.is_empty())
			yes(g.s.dunia.kini.filter(func(k): return Dunia.def(k.id).buruk and k.id != "cekcok").size() <= 1, "tidak ada dua kesusahan sehari-hari sekaligus")
			for e in g.s.dunia.rencana: acara[e.id + str(e.hari)] = e.id
			lengang = lengang + 1 if ada == 0 and Acara.hari_ini(g.s).is_empty() and g.s.kejadian.is_empty() else 0
			sepi = maxi(sepi, lengang)
		var n: Dictionary = {}
		for k in acara: n[acara[k]] = int(n.get(acara[k], 0)) + 1
		if OS.has_environment("RINCI"): print("    bibit %d peristiwa %s acara %s susah %d hari sepi %d" % [bibit, macam, n, susah, sepi])
		yes(macam.size() >= 7, "peristiwanya beragam: %s" % macam)
		yes(n.size() >= 7, "acara gagasan warga beragam: %s" % n)
		yes(acara.size() >= 10 and acara.size() <= 45, "%d acara dalam 120 hari" % acara.size())
		yes(susah < 78, "%d dari 120 hari ada kesusahan" % susah)
		yes(sepi <= 5, "paling lama %d hari tanpa apa-apa" % sepi)
		yes(g.s.dunia.riwayat.size() >= 25 and g.s.dunia.riwayat.size() <= Dunia.RIWAYAT_MAKS, "riwayatnya tercatat: %d" % g.s.dunia.riwayat.size())
		for r in Dunia.riwayat(g.s):
			yes(r[2] != "" and not (r[3] as String).contains("{"), "riwayat terbaca: %s" % [r])
	return true


func uji_menurut_keadaan() -> bool:
	var g := _sim()
	g.s.gersang = 0.2
	eq(Dunia.bobot(g.s, "kering"), 0.0, "sawah tidak kering saat tanah basah")
	g.s.gersang = 0.95
	g.s.weather = "kemarau"
	g.s.weather_prev = "kemarau"
	yes(Dunia.bobot(g.s, "kering") > 2.0, "kemarau mengeringkan sawah")
	eq(Dunia.bobot(g.s, "atap"), 0.0, "atap tidak bocor tanpa badai")
	g.s.weather_prev = "petir"
	yes(Dunia.bobot(g.s, "atap") > 2.0, "badai menerbangkan atap")
	var b := Dunia.bobot(g.s, "pupuk")
	Kejadian.mulai(g, "longsor", "longsor_kampung")
	eq(Dunia.bobot(g.s, "pupuk"), 0.0, "saat ada bencana, kesusahan lain ditunda")
	yes(b > 0.0, "pupuk bisa terlambat pada hari biasa")
	yes(Dunia.akses(g.s) < 0.95, "longsor memotong harga pembeli yang jauh")
	return true


func uji_akibat_ekonomi() -> bool:
	var g := _sim()
	var lot := {"m": [], "q": "A", "kg": 100.0, "n": 5}
	var h: float = Economy.quote(g.s, "pabrik", lot).unit
	var kuota := Economy.kuota(g.s, "pabrik")
	var k := Dunia.mulai(g, "pabrik")
	yes(not k.is_empty() and k.orang.size() >= 2, "teknisi dan sopir menunggu di pabrik")
	yes(Economy.quote(g.s, "pabrik", lot).unit < h * 0.95 and Economy.kuota(g.s, "pabrik") < kuota * 0.5, "pabrik membeli lebih sedikit dan lebih murah")
	Dunia.selesaikan(g, k, "sendiri")
	yes(is_equal_approx(Economy.quote(g.s, "pabrik", lot).unit, h), "harganya pulih")
	var l := Dunia.mulai(g, "lowongan")
	var id: String = l.arg[1].get_slice(":", 1)
	yes(Kerja.upah(g.s, id) > Kerja.def(id).upah * 1.3, "upah pekerjaan yang kekurangan orang naik")
	Dunia.selesaikan(g, l, "sendiri")
	eq(Kerja.upah(g.s, id), int(snappedf(float(Kerja.def(id).upah), 500.0)), "sesudah terisi, upahnya kembali")
	return true


## Setiap peristiwa: orangnya benar-benar datang, pemain menemukannya di dunia, dan bantuannya bisa dikerjakan sampai selesai.
func uji_bantu_semua() -> bool:
	await _dunia(9.0, true, 12)
	var s := w.sim.s
	for d in Db.dunia.peristiwa:
		if not d.has("bantu"):
			continue
		for t in d.titik.size():
			Dunia.siap(s).kini.clear()
			s.day += 1
			_mampu(w.sim)
			s.weather_prev = "cerah"
			s.hour = d.jam[0] + 0.3
			var k := Dunia.mulai(w.sim, d.id, {"titik": t})
			if k.is_empty():
				yes(false, d.id + ": tidak bisa dimulai")
				continue
			w.player.pos = w.grid.unstuck(Dunia.pusat(k) + Vector2(0, 70), Pemain.HALF)
			s.player_pos = w.player.pos
			w.dekor.segarkan()
			w.atur_ulang()
			_maju(5.0, 0.1)
			var hadir := 0
			for i in k.orang.size():
				var n: Warga = w.penduduk.per_id.get(k.orang[i])
				hadir += int(n != null and n.mode == "hadir" and n.pos.distance_to(Dunia.berdiri(k, i)) < 40.0)
				if n != null and OS.has_environment("RINCI") and n.pos.distance_to(Dunia.berdiri(k, i)) >= 40.0: print("      %s %s: %s di %s seharusnya %s mode %s %s" % [d.id, t, n.id, n.pos.round(), Dunia.berdiri(k, i), n.mode, n.place])
			yes(hadir >= mini(2, k.orang.size()) and hadir >= k.orang.size() * 0.6, "%s di %s: %d dari %d orang di tempatnya" % [d.id, d.titik[t].di, hadir, k.orang.size()])
			yes(w._npc_targets().any(func(x): return x.jenis == "peristiwa" and x.id == d.id), d.id + ": bisa didatangi")
			eq(Dunia.bantu(w.sim, d.id), "", d.id + ": bisa dibantu")
			var hasil := []
			var catat := func(j, x): if j == "tugas" and x.apa == "selesai": hasil.append(x)
			w.sim.kabar.connect(catat)
			yes(_kerjakan({"id": "%s/%s" % [d.id, d.titik[t].di]}), "%s di %s: selesai dikerjakan" % [d.id, d.titik[t].di])
			w.sim.kabar.disconnect(catat)
			if Tugas.ada(s): Tugas.batal(w.sim)
			yes(hasil.size() == 1 and hasil[0].has("judul") and not (hasil[0].pesan as String).contains("{"), d.id + ": ada halaman hasil")
			yes(Dunia.ambil(s, d.id).is_empty(), d.id + ": selesai sesudah dibantu")
			eq(s.dunia.riwayat[-1].akhir, "bantu", d.id + ": riwayat mencatat bantuanmu")
	return true


func uji_cekcok() -> bool:
	var g := _sim(20)
	g.s.hour = 10.0
	Sosial.ubah(g.s, "bu_ningsih", "bu_romlah", -200.0, "los_desa")
	var k := Dunia.ambil(g.s, "cekcok")
	yes(not k.is_empty(), "perselisihan besar terlihat di tempatnya")
	if k.is_empty():
		return true
	eq(Dunia.panggil(g.s, "bu_ningsih")[1], "poster", "yang bertengkar berhadap-hadapan")
	var salah := (Dunia.cara_lerai(k) + 1) % 3
	var r := Dunia.lerai(g, salah)
	yes(not r[0] and Sosial.akrab(g.s, "bu_ningsih", "bu_romlah") < 0.0, "cara yang tidak cocok tidak mendamaikan")
	Sosial.ubah(g.s, "bu_ningsih", "bu_romlah", 100.0)
	g.s.day += 5
	Sosial.ubah(g.s, "bu_ningsih", "bu_romlah", -200.0, "los_desa")
	k = Dunia.ambil(g.s, "cekcok")
	yes(not k.is_empty() and Dunia.lerai(g, Dunia.cara_lerai(k))[0], "cara yang cocok mendamaikan")
	yes(Sosial.akrab(g.s, "bu_ningsih", "bu_romlah") >= 0.0, "mereka berbaikan")
	return true


## Acara gagasan warga: terjadwal, penggagasnya bisa dibantu, dan persiapanmu terlihat pada harinya.
func uji_gagasan_disiapkan() -> bool:
	await _dunia(9.0, true, 30)
	var s := w.sim.s
	Dunia.siap(s)
	for g in Db.dunia.prakarsa:
		s.dunia.rencana.clear()
		s.agenda.clear()
		s.day += 7
		_mampu(w.sim)
		s.hour = 9.0
		var topik := ""
		if g.acara in Dunia.DUA: topik = Db.dunia.pasangan.filter(func(p): return p.acara == g.acara)[0].id
		if g.acara in Dunia.ULTAH: topik = "pak_wagino" if g.acara == "ulang_tahun" else "bang_ari"
		var e := {"id": g.acara, "hari": s.day + 1, "oleh": Dunia._oleh(s, g, topik), "topik": topik, "siap": false}
		s.dunia.rencana.append(e)
		if topik != "": (s.acara.get_or_add("bahas", {}) as Dictionary)[g.acara] = topik
		Acara.jadwalkan(s, g.acara, e.hari)
		yes(not Dunia.ajakan(s, e).contains("{"), g.acara + ": ajakannya terbaca")
		eq(Dunia.bisa_siap(s, e.oleh).get("id", ""), g.acara, g.acara + ": penggagasnya butuh bantuan")
		eq(Dunia.siapkan(w.sim, e), "", g.acara + ": persiapannya dimulai")
		yes(_kerjakan({"id": "siap " + g.acara}), g.acara + ": persiapannya selesai")
		if Tugas.ada(s): Tugas.batal(w.sim)
		yes(e.siap and not Acara.tambahan(s, g.acara).is_empty(), g.acara + ": persiapanmu dipakai")
		s.day += 1
		s.hour = Acara.def(g.acara).jam[0] + 0.3
		s.weather = "cerah"
		s.dunia.kini.clear()
		yes(Acara.berlangsung(s, g.acara), g.acara + ": berlangsung pada harinya")
		var a := Acara.lengkap(s, g.acara)
		for x in a.naskah: yes(not (x[1] as String).contains("{") and not (x[0] as String).begins_with("$"), g.acara + ": naskahnya terisi")
		s.hour = a.jam[1] + 0.05
		Acara.jam(w.sim)
		yes(s.dunia.rencana.is_empty() and s.dunia.riwayat.any(func(r): return r.k == "a:" + g.acara), g.acara + ": masuk riwayat")
		if g.acara in Dunia.DUA:
			yes(topik in s.dunia.nikah and Batin.punya(s, Dunia.pasangan(topik).pria, "nikah"), "mempelainya mengingat hari itu")
	eq(Dunia._calon(s, Dunia.gagasan("pernikahan"), Dunia._acak(s, "x")) == "nikah_wawan", false, "pasangan yang sama tidak menikah dua kali")
	return true


func uji_ulang_tahun() -> bool:
	var g := _sim(40)
	var id: String = "vina"
	while not Dunia.ulang_tahun(g.s, id): g.s.day += 1
	yes(Batin.ujar(g.s, id) in Db.dunia.ultah.minta, "yang berulang tahun menyebutnya")
	var t := Hubungan.teman(g.s, id)
	Dunia.ucapkan(g, id)
	yes(Hubungan.teman(g.s, id) > t and Batin.punya(g.s, id, "ultah"), "ucapanmu diingat")
	yes(not Dunia.bisa_ucap(g.s, id), "sekali saja")
	return true


func uji_sadar_cuaca() -> bool:
	var g := _sim(15)
	var hitung := func(jam: float, cuaca: String, uji: Callable) -> int:
		g.s.hour = jam
		g.s.weather = cuaca
		var n := 0
		for d in Db.folk.orang:
			n += int(uji.call(d, NpcLogic.plan(g.s, d, false)))
		return n
	var kerja := func(_d, p): return p[1] in Dunia.SERUNG and not p[0].begins_with("dalam:")
	yes(hitung.call(13.6, "kemarau", kerja) < hitung.call(13.6, "angin", kerja), "siang kemarau, sebagian pekerja berteduh")
	yes(hitung.call(13.6, "kemarau", func(_d, p): return p[1] == "minum") > 0, "ada yang minum di tempat teduh")
	var luar := func(d, p): return NpcLogic.gaya(d) in NpcLogic.ANAK and (p[0].begins_with("lapangan_desa") or p[0].begins_with("taman") or p[0].begins_with("panggung") or p[0].begins_with("@"))
	yes(hitung.call(16.2, "hujan", luar) <= hitung.call(16.2, "cerah", luar) / 3, "anak-anak berhenti bermain di luar saat hujan: %d dan %d" % [hitung.call(16.2, "hujan", luar), hitung.call(16.2, "cerah", luar)])
	g.s.weather_prev = "deras"
	yes(hitung.call(7.8, "cerah", func(_d, p): return p[1] == "periksa") > 2, "sesudah badai, petani memeriksa kebun dulu")
	g.s.weather = "hujan"
	yes(Dunia.benda(g.s).any(func(b): return b.gbr == "terpal"), "dagangan ditutup terpal")
	g.s.weather = "cerah"
	eq(Dunia.benda(g.s).filter(func(b): return b.gbr == "terpal"), [], "sesudah reda, terpalnya dibuka")
	return true


## Simpanan memuat semuanya, dan memuat ulang tidak mengulang kejadian yang sama.
func uji_simpan() -> bool:
	var g := _sim(18)
	_hari(g, 25)
	Dunia.mulai(g, "umpet")
	var kini: Array = g.s.dunia.kini.map(func(k): return k.id)
	var lagi: GameState = SaveCodec.decode(SaveCodec.encode(g.s)).state
	eq(JSON.stringify(lagi.dunia.kini), JSON.stringify(JSON.parse_string(JSON.stringify(g.s.dunia.kini))), "peristiwanya sama")
	eq(lagi.dunia.riwayat.size(), g.s.dunia.riwayat.size(), "riwayatnya utuh")
	var h := Sim.new(lagi)
	for id in kini: yes(Dunia.bobot(h.s, id) == 0.0, id + ": tidak dimulai lagi")
	_hari(g, 6)
	_hari(h, 6)
	eq(h.s.dunia.riwayat.slice(-3).map(func(r): return r.k), g.s.dunia.riwayat.slice(-3).map(func(r): return r.k), "sesudah dimuat, dunia berjalan sama")
	lagi.dunia.kini = [{"id": "tidak_ada"}, 5]
	lagi.dunia.rencana = [{"id": "x"}]
	Dunia.rapikan(lagi)
	eq(lagi.dunia.kini.size() + lagi.dunia.rencana.size(), 0, "isi yang rusak dibuang")
	return true
