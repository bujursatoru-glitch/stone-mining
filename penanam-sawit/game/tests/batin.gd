extends DasarUji
## Uji isi hati warga: kebutuhan, keputusan, perasaan, ingatan, desas-desus, dan reaksi di dunia.

const GAYA_WAJIB := ["umur", "uang", "sifat", "hobi", "benci", "cita"]


func _semua() -> Array:
	return Db.npcs + Db.folk.orang


func uji_setiap_orang_punya_diri() -> bool:
	var cita := {}
	for d in _semua():
		var g := NpcLogic.gaya(d)
		yes(Db.batin.orang.has(d.id) or Db.batin.gaya.has(g), "%s (%s) punya dasar sifat" % [d.id, g])
		var p := Batin.profil(d.id)
		yes(p.umur >= 4 and p.umur < 90 and p.watak.size() == 2 and p.hobi != "" and p.benci != "" and p.cita != "" and p.uang != "", d.id + ": profil lengkap")
		eq(Batin.profil(d.id), p, d.id + ": profil tidak berubah-ubah")
		yes((g in NpcLogic.ANAK) == (p.umur < 19) or g == "remaja", "%s: umur %d cocok dengan golongannya" % [d.id, p.umur])
		cita[p.cita] = true
	yes(cita.size() >= 60, "cita-cita beragam: %d" % cita.size())
	for e in Db.batin.emosi:
		yes(Art.has("ikon/" + Db.batin.emosi[e].ikon), "ikon perasaan " + e)
		yes(Orang.LAJU.has(Db.batin.emosi[e].anim), "gerak perasaan " + e)
	for b in Db.batin.butuh:
		yes(Art.has("ikon/" + Db.batin.butuh[b].ikon), "ikon kebutuhan " + b)
	for k in Db.batin.tempat:
		for t in Db.batin.tempat[k]:
			yes(Tempat.titik(t) != Vector2.ZERO, "tempat %s ada" % t)
	for e in Db.batin.desas:
		for id in e.cek: yes(not Db.orang(id).is_empty(), "yang ditanya tentang %s ada: %s" % [e.id, id])
	return true


## Satu hari penuh berjalan sendiri: orang makan, minum, beristirahat, dan mencari teman, tetapi tetap bekerja.
func uji_sehari() -> bool:
	var g := game(11)
	var s := g.s
	s.weather = "cerah"
	s.weather_next = "cerah"
	var alasan := {}
	var pelaku := {}
	var menganggur := 0
	var n := 0
	var pasti := 0
	while s.hour < 20.0:
		g.advance(1.0)
		s.weather = "cerah"
		if int(s.hour * 4.0) != pasti:
			pasti = int(s.hour * 4.0)
			for d in _semua():
				var m := Batin.mau(s, d.id)
				n += 1
				if m.is_empty(): continue
				menganggur += 1
				alasan[m[3]] = alasan.get(m[3], 0) + 1
				pelaku[d.id] = true
				var pl := NpcLogic.plan(s, d, Db.has_def("npc", d.id))
				if m[0] != "" and NpcLogic.gaya(d) in Batin.TETAP: yes(false, "%s meninggalkan tugasnya" % d.id)
				if m[0] != "" and not pl[0].contains(":"): yes(Tempat.titik(pl[0]) != Vector2.ZERO, "%s menuju tempat yang ada: %s" % [d.id, pl[0]])
				if m[0] != "": eq(Batin.sisi(Tempat.titik(m[0])), Batin.sisi(Tempat.titik(NpcLogic.pokok(m[0]))), "satu sisi sungai")
	for k in ["lapar", "bekal", "capek"]:
		yes(alasan.get(k, 0) > 0, "ada yang bertindak karena %s (%s)" % [k, alasan])
	yes(alasan.get("bosan", 0) + alasan.get("ramai", 0) > 0, "ada yang mencari teman: %s" % [alasan])
	yes(pelaku.size() > 90, "banyak orang punya keinginan sendiri: %d" % pelaku.size())
	yes(float(menganggur) / n < 0.34, "sebagian besar waktu tetap untuk pekerjaan: %.2f" % (float(menganggur) / n))
	for d in _semua():
		var x := Batin.isi(s, d.id)
		yes(x.l >= 0.0 and x.l <= 100.0 and x.h <= 100.0 and x.c <= 100.0, d.id + ": kebutuhan dalam batas")
	return true


func uji_keputusan_bernalar() -> bool:
	var g := game(3)
	var s := g.s
	s.hour = 12.0
	var x := Batin.isi(s, "pak_tani")
	x.merge({"l": 95.0, "h": 5.0, "c": 5.0, "b": 5.0, "e": ""}, true)
	eq(Batin.timbang(s, "pak_tani", x), "lapar", "lapar di jam makan: mencari makan")
	x.l = 20.0
	eq(Batin.timbang(s, "pak_tani", x), "kerja", "tidak butuh apa-apa: bekerja")
	x.c = 100.0
	eq(Batin.timbang(s, "pak_tani", x), "capek", "lelah: beristirahat")
	x.c = 0.0
	Batin.rasa(s, "pak_tani", "sedih", 0.9)
	eq(Batin.timbang(s, "pak_tani", x), "sedih", "sedih: menyendiri")
	x.merge({"l": 95.0, "m": [], "e": ""}, true)
	Batin._putuskan(s, Db.orang("pak_tani"), x, "lapar", "sawah")
	yes(x.m[0] in Db.batin.tempat.makan and x.m[3] == "lapar", "pergi ke tempat makan: %s" % [x.m])
	eq(NpcLogic.plan(s, Db.orang("pak_tani"))[0], x.m[0], "rencananya mengikuti keinginan")
	yes(Batin.alasan(s, "pak_tani") != "", "alasannya bisa disebut")
	s.hour = float(x.m[2]) - s.day * 24.0 + 0.1
	yes(NpcLogic.plan(s, Db.orang("pak_tani"))[0] != "" and Batin.mau(s, "pak_tani").is_empty(), "sesudah kenyang kembali bekerja")
	x.m = []
	Batin._putuskan(s, Db.orang("briptu_sari"), Batin.isi(s, "briptu_sari"), "lapar", "polisi")
	eq(Batin.isi(s, "briptu_sari").m[0], "", "polisi makan bekal di tempatnya")
	return true


func uji_ditabrak_dan_maaf() -> bool:
	var g := game(4)
	var s := g.s
	Hubungan.tambah(s, "pak_joko", 20.0, 10.0)
	var r := Batin.tabrak(s, "pak_joko", false)
	yes(r.emosi != "marah" and not Batin.menolak(s, "pak_joko"), "sekali disenggol dimaklumi")
	for i in 7: r = Batin.tabrak(s, "pak_joko", true)
	yes(r.emosi == "marah" and Batin.menolak(s, "pak_joko"), "diganggu terus: marah dan tidak mau bicara")
	yes(Hubungan.teman(s, "pak_joko") < 20.0, "hubungan memburuk")
	yes(Batin.punya(s, "pak_joko", "ganggu"), "diingat")
	yes(not Batin.kenang(s, "pak_joko").is_empty(), "ingatannya bisa diucapkan")
	var kali := 0
	while Batin.menolak(s, "pak_joko") and kali < 9:
		Batin.maaf(s, "pak_joko")
		kali += 1
	yes(kali >= 2 and kali < 9, "perlu lebih dari sekali minta maaf: %d" % kali)
	yes(Batin.punya(s, "pak_joko", "maaf") and not Batin.punya(s, "pak_joko", "ganggu"), "yang diingat sekarang maafnya")
	Batin.rasa(s, "bu_sari", "sedih", 0.8)
	yes(Batin.bisa_dihibur(s, "bu_sari"), "yang sedih bisa ditemani")
	var dulu := Hubungan.percaya(s, "bu_sari")
	Batin.hibur(s, "bu_sari")
	yes(Hubungan.percaya(s, "bu_sari") > dulu and Batin.emosi(s, "bu_sari") == "senang", "sesudah ditemani lebih percaya")
	return true


func uji_desas_desus() -> bool:
	var g := game(21)
	var s := g.s
	var jenis := {}
	var sah := {}
	var sikap := {}
	for i in 60:
		g._new_day()
		s.hour = 12.0
		for k in s.gosip:
			if k.k != "desas": continue
			jenis[k.a[0]] = true
			yes(Sosial.teks(s, k) != "", "kabarnya terbaca")
			sah[int(k.get("s", 0))] = true
			for d in Db.npcs: sikap[Batin.percaya_kabar(s, d.id, k)] = true
			yes(Batin.status_kabar(s, k) != "", "statusnya terbaca")
			yes(Batin.cerita(s, "vina", k).length() > 12, "bisa diceritakan")
	yes(jenis.size() >= 5, "desas-desus berganti-ganti: %d" % jenis.size())
	yes(sah.has(1) and sah.has(-1) and sah.has(0), "ada yang benar, keliru, dan belum dicek: %s" % [sah.keys()])
	yes(sikap.size() >= 4, "orang bersikap berbeda: %s" % [sikap.keys()])
	s.gosip = [{"k": "desas", "a": ["$desas:haqi"], "h": s.day, "n": 1, "t": ["vina"], "b": false}]
	yes(Batin.bisa_dicek(s, "vina").is_empty() and not Batin.bisa_dicek(s, "haqi").is_empty(), "hanya yang tahu yang bisa ditanya")
	Batin.sahkan(s, s.gosip[0])
	eq(Batin.status_kabar(s, s.gosip[0]), Db.batin.status.keliru, "sesudah dicek statusnya jelas")
	yes(Batin.bisa_dicek(s, "haqi").is_empty(), "tidak bisa dicek dua kali")
	return true


func uji_simpan_muat() -> bool:
	var g := game(8)
	g.advance(200.0)
	Batin.tabrak(g.s, "haqi", true)
	Batin.ingat(g.s, "vina", "cekcok", "@bu_sari")
	SaveStore.write(1, g.s)
	var s2: GameState = SaveStore.read(1).state
	yes(s2 != null, "bisa dimuat")
	eq(s2.batin.size(), g.s.batin.size(), "semua isi hati tersimpan")
	yes(Batin.punya(s2, "vina", "cekcok") and Batin.kenang(s2, "vina") == Batin.kenang(g.s, "vina"), "ingatan sama sesudah dimuat")
	eq(Batin.mau(s2, "pak_tani"), Batin.mau(g.s, "pak_tani"), "keinginan yang sedang berjalan diteruskan")
	yes(JSON.stringify(g.s.batin).length() < 42000, "ukurannya wajar: %d" % JSON.stringify(g.s.batin).length())
	return true


## Di dunia: menabrak, membunyikan klakson, bercanda, dan bertengkar menimbulkan gerak dan perasaan.
func uji_di_dunia() -> bool:
	var g := game(5)
	g.s.hour = 9.5
	g.s.weather = "cerah"
	g.s.player_pos = Tempat.titik("pasar_baru") + Vector2(0, 40)
	var w := World.new()
	add_child(w)
	w.setup(g)
	for i in 40: w._process(0.05)
	var p := w.penduduk
	yes(p.tampak.size() >= 3, "pasar ramai: %d" % p.tampak.size())
	var n: Warga = null
	for m in p.tampak:
		if m.bebas() and not m.terpaku() and m.gaya != "tamu": n = m
	yes(n != null, "ada yang sedang berdiri")
	if n == null: return true
	w.player.vehicle = ""
	w.player.pos = n.pos - Vector2(9, 0)
	w.player.face(Vector2.RIGHT, true)
	w.player.speed_now = 60.0
	var dulu := n.pos
	p.reaksi._bahu(g.s, w.player)
	yes(Batin.emosi(g.s, n.id) != "", "%s bereaksi: %s" % [n.id, Batin.emosi(g.s, n.id)])
	yes(n.pos.x >= dulu.x and n._aksi_sisa > 0.0, "terdorong dan bergerak: %s" % n._aksi)
	for i in 60: n.tick(0.05, g.s, true)
	yes(n._aksi_sisa <= 0.0, "geraknya selesai")
	p.reaksi.tersandung(n, g.s)
	if n.punya("jatuh"):
		eq(n._aksi, "jatuh", "bisa tersandung")
		for i in 40: n.tick(0.05, g.s, true)
		yes(n._aksi_sisa <= 0.0 and n.anim != "jatuh", "bangkit lagi")
	p.waktu += 60.0
	p.reaksi.bising(w.player.pos)
	yes(not p.reaksi._nanti.is_empty(), "suara keras membuat orang menoleh")
	for i in 20: p.reaksi.tick(0.05, g.s, null)
	# lelucon dan pertengkaran
	p.obrolan.bubar()
	var dua := p.tampak.filter(func(m): return m.gaya != "tamu" and m.visible).slice(0, 2)
	for m in dua:
		m._aksi_sisa = 0.0
		m.talking = 0.0
	for uji in [["lucu", true], ["ms", false]]:
		var c := {"naskah": {"id": "ms1" if uji[0] == "ms" else "lu0", "baris": [[0, "a"], [1, "b"]]}, "a": dua[0], "b": dua[1], "gosip": {}}
		if uji[0] == "lucu": c["lucu"] = true
		p.obrolan.buka(g.s, c)
		var jalan: Dictionary = p.obrolan.jalan[-1]
		for i in 400:
			if jalan.i < 0: break
			p.obrolan._lanjut(jalan, 0.05, g.s)
		yes(jalan.i < 0, "obrolan %s selesai" % uji[0])
		yes(not dua[0].cakap and not dua[1].cakap, "keduanya bebas lagi")
		if uji[0] == "ms": yes("marah" in [Batin.emosi(g.s, dua[0].id), Batin.emosi(g.s, dua[1].id)], "bertengkar membuat marah")
		else: yes(Batin.punya(g.s, dua[1].id, "lelucon"), "leluconnya diingat")
	w.queue_free()
	return true


func uji_ongkos() -> bool:
	var g := game(9)
	g.s.hour = 10.0
	var t := Time.get_ticks_usec()
	for i in 960: Batin.cicil(g.s, 0.0004)
	var per := (Time.get_ticks_usec() - t) / 960.0
	print("      otak warga %.0f mikrodetik per bingkai" % per)
	yes(per < 900.0, "otak warga hemat: %.0f mikrodetik per bingkai" % per)
	return true
