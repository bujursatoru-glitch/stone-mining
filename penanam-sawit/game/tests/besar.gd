extends LapanganUji
## Uji acara besar: aksi damai beserta akibat keputusannya, laga amal untuk atap sekolah, simulasi pemadaman, Festival Panen,
## dan kunjungan tamu rekaan dengan rombongannya. Harinya dijalankan utuh di dunia, dengan atau tanpa pemain.


func _sim(jam := 6.0, hari := 22) -> Sim:
	var g := game(9)
	g.s.day = hari
	g.s.hour = jam
	g.s.flags["jembatan"] = true
	_mampu(g)
	return g


## Jalankan dunia utuh sampai jam tertentu. `tiap` dipanggil setiap setengah detik.
func _sampai(jam: float, tiap := Callable(), dt := World.LANGKAH) -> void:
	var s := w.sim.s
	var i := 0
	while s.hour < jam and i < 60000:
		w.sim.advance(dt)
		w._process(dt)
		s.energy = 100.0
		i += 1
		if tiap.is_valid() and i % 10 == 0:
			tiap.call()


## Hanya acara ini yang berlangsung hari ini.
func _hanya(ids: Array) -> void:
	var s := w.sim.s
	Acara.hari_ini(s)
	s.acara.id = ids.duplicate()
	s.acara.usai = []


func _di_tempat(s: GameState, a: Dictionary, jarak := 40.0) -> Array:
	var p := Acara.peserta(s, a)
	var ada := 0
	var semua := 0
	var kurang := []
	for id in p:
		var r: Dictionary = a.peran[p[id][0]]
		if r.has("at") or r.has("jam") and (s.hour < r.jam[0] + 0.1 or s.hour >= r.jam[1]):
			continue
		semua += 1
		var q: Vector2 = Acara.letak("acara:%s:%d:%d" % [a.id, p[id][0], p[id][1]])[0]
		var n: Warga = w.penduduk.per_id[id]
		if n.pos.distance_to(q) < jarak and not n.inside and not n.naik:
			ada += 1
		else:
			kurang.append(id)
			if OS.has_environment("RINCI"):
				print("      %-12s di %s harusnya %s tempat %s jalan %d naik %s dalam %s antre %s cakap %s" % [id, n.pos.round(), q, n.place, n.path.size(), n.naik, n.inside, n.antre, n.cakap])
	return [ada, semua, kurang]


# ---------------------------------------------------------------- aksi damai
func uji_alasan_aksi() -> bool:
	var g := _sim()
	var s := g.s
	yes(Suara.kuat(s, "pupuk") < 0.2 and Suara.kuat(s, "jalan") < 0.2, "tanpa sebab tidak ada alasan")
	s.events.append({"id": "pupuk_naik", "sisa": 4})
	yes(Suara.kuat(s, "pupuk") > 0.5, "pupuk naik menjadi alasan")
	s.market.d = 0.7
	yes(Suara.kuat(s, "harga") > 0.8, "harga jatuh menjadi alasan")
	s.lapor["riwayat"] = [{"jenis": "jalan", "hari": s.day - 3}, {"jenis": "jalan", "hari": s.day - 6}]
	yes(Suara.kuat(s, "jalan") > 0.6, "jalan yang sering rusak menjadi alasan")
	# dalam setahun yang penuh masalah, aksinya sesekali saja, selalu pada hari kerja, dan selalu diberitahukan lebih dulu
	var hari := []
	for i in 120:
		s.day += 1
		s.events = [{"id": "pupuk_naik", "sisa": 4}]
		var lama: Dictionary = s.lapor.get("suara", {}).duplicate()
		Suara.hari(g)
		var r: Dictionary = s.lapor.get("suara", {})
		if r.get("hari", 0) != lama.get("hari", 0):
			hari.append(int(r.hari))
			yes(int(r.hari) >= s.day + 2, "diberitahukan paling lambat dua hari sebelumnya")
			yes((int(r.hari) - 1) % 7 < 5, "pada hari kerja")
			yes(Acara.pada(s, int(r.hari)).any(func(a): return a.id == r.acara), "tercatat di papan kegiatan")
			s.acara["putus"] = {r.topik: {"pilih": Suara.topik(r.topik).putus.keys()[0], "hari": int(r.hari)}}      # anggap terlaksana
	yes(hari.size() >= 3 and hari.size() <= 11, "%d aksi dalam 120 hari" % hari.size())
	for i in range(1, hari.size()):
		yes(hari[i] - hari[i - 1] >= Suara.JEDA - 2, "jeda antaraksi cukup: %s" % [hari])
	return true


func uji_ditunda_hujan() -> bool:
	var g := _sim()
	var s := g.s
	Suara.jadwalkan(s, "jalan")
	var h := int(s.lapor.suara.hari)
	s.day = h
	Acara.hari_ini(s)
	s.weather = "deras"
	s.hour = 12.0
	Acara.jam(g)
	eq(Acara.putusan(s, "jalan"), "", "hujan deras: belum ada keputusan")
	s.day += 1
	var kabar := Suara.hari(g)
	yes(s.lapor.suara.st == "rencana" and int(s.lapor.suara.hari) > h and kabar.size() == 1, "dijadwalkan ulang")
	return true


## Keputusan benar-benar mengubah harga, jalan, puskesmas, dan jam truk tambang selama sebulan.
func uji_akibat() -> bool:
	var lot := {"m": [], "q": "B", "kg": 100.0, "n": 5}
	for t in ["jalan", "pupuk", "klinik", "harga", "tambang", "lahan", "titip"]:
		for p in Suara.topik(t).putus:
			var g := _sim(9.0)
			var s := g.s
			s.events = []
			var harga: float = Economy.quote(s, "kopdes", lot).unit
			var jauh: float = Economy.quote(s, "pabrik", lot).unit
			var pupuk := s.event_effect("pupuk")
			var lestari := s.lestari
			var siaga := Kejadian.siaga(s)
			Acara.putuskan(s, t, p)
			eq(Acara.putusan(s, t), "", "%s/%s: mulai besok" % [t, p])
			s.day += 1
			eq(Acara.putusan(s, t), p, "%s/%s: berlaku" % [t, p])
			var e: Dictionary = Suara.topik(t).putus[p]
			var berubah := false
			var ef: Dictionary = e.get("efek", {})
			if ef.has("harga"):
				var q := Economy.quote(s, "kopdes", lot)
				yes(absf(q.unit - harga * ef.harga) < 0.5, "%s/%s: harga" % [t, p])
				yes(q.faktor.any(func(f): return f[0] == Db.t("Kesepakatan warga")), "alasannya tertulis di rincian harga")
				berubah = true
			if ef.has("jauh"):
				yes(absf(Economy.quote(s, "pabrik", lot).unit - jauh * ef.jauh * ef.get("harga", 1.0)) < 0.5, "%s/%s: harga pembeli jauh" % [t, p])
				berubah = true
			if ef.has("pupuk"):
				yes(absf(s.event_effect("pupuk") - pupuk * ef.pupuk) < 0.001, "%s/%s: harga pupuk" % [t, p])
				berubah = true
			if ef.has("klinik_malam"):
				s.hour = 21.0
				yes(Tempat.buka(s, "puskesmas"), "puskesmas buka malam")
				yes("22" in Tempat.jam_teks("puskesmas", s), "jam bukanya tertulis benar")
				s.hour = 9.0
				berubah = true
			for k in ["rusak", "tambal", "klinik", "tambang_siang"]:
				if ef.has(k):
					yes(absf(Acara.efek(s, k) - float(ef[k])) < 0.001, "%s/%s: %s" % [t, p, k])
					berubah = true
			if e.has("harian"):
				Acara.hari(s)
				yes(s.lestari > lestari or Kejadian.siaga(s) > siaga, "%s/%s: bertambah setiap pagi" % [t, p])
				berubah = true
			yes(berubah, "%s/%s: ada akibatnya" % [t, p])
			s.day += 10
			eq(Acara.putusan(s, t), "", "%s/%s: selesai sesudah sebulan" % [t, p])
	return true


## Kedua pihak dipertemukan sebelum harinya: aksinya batal, keputusannya tetap berlaku.
func uji_bertemu_dulu() -> bool:
	for t in ["jalan", "pupuk", "klinik", "harga", "tambang", "lahan"]:
		await _dunia(9.0, true, 22)
		Game.sim = w.sim
		var s := w.sim.s
		Suara.jadwalkan(s, t)
		var r: Dictionary = s.lapor.suara
		var juru: String = Suara.topik(t).siapa.juru[0]
		yes(Suara.juru(s, juru), t + ": juru bicaranya dikenali")
		s.percaya[juru] = 5.0
		yes(Suara.bisa_temu(s) != "", t + ": belum dipercaya, belum bisa")
		Hubungan.tambah(s, juru, 60.0, 60.0)
		yes(Sapaan.urusan(null, juru).size() > 0, t + ": bisa ditawarkan lewat percakapan")
		eq(Suara.temu(w.sim), "", t + ": mulai mempertemukan")
		jawab = 0
		w.player.pos = w.grid.unstuck(Vector2(Suara.topik(t).temu[juru][0], Suara.topik(t).temu[juru][1] + 40.0), Pemain.HALF)
		s.player_pos = w.player.pos
		_sampai(12.5)                 # ketiganya berjalan ke tempat yang disepakati
		for o in Suara.topik(t).temu:
			var q := Vector2(Suara.topik(t).temu[o][0], Suara.topik(t).temu[o][1])
			yes(w.penduduk.per_id[o].pos.distance_to(q) < 40.0, "%s: %s menunggu di %s (sekarang %s)" % [t, o, q, w.penduduk.per_id[o].pos.round()])
		if not await _kerjakan({"id": "temu " + t}):
			Tugas.batal(w.sim)
			continue
		eq(s.lapor.suara.st, "damai", t + ": aksinya batal")
		yes(not s.agenda.any(func(g): return g.id == r.acara), t + ": hilang dari papan kegiatan")
		yes(s.acara.putus.has(t), t + ": keputusannya tercatat")
		_maju(3.0)
		for o in [juru, Suara.topik(t).siapa.lawan[0]]:
			yes(not w.penduduk.per_id[o].place.begins_with("janji:"), "%s: %s kembali ke kesibukannya" % [t, o])
	return true


## Cara mendengarkan kedua pihak menentukan hasil pertemuannya.
func uji_cara_mendengar() -> bool:
	for p in [[2, 0, 3], [0, 1, 2], [1, 2, 1]]:
		var g := _sim(9.0)
		Suara.jadwalkan(g.s, "jalan")
		Hubungan.tambah(g.s, "bang_tigor", 60.0, 60.0)
		eq(Suara.temu(g), "", "mulai")
		var akhir := {}
		g.kabar.connect(func(k, d): if k == "tugas" and d.apa == "selesai": akhir.merge(d))
		eq(Tugas.kini(g.s).orang, "bang_tigor", "juru bicaranya didengar lebih dulu")
		Tugas.jawab(g, p[0])
		eq(Tugas.kini(g.s).orang, "riski", "lalu pihak seberangnya")
		Tugas.jawab(g, p[1])
		Tugas.jawab(g, 0)
		eq(akhir.get("bintang", 0), p[2], "bintang untuk pilihan %s" % [p])
		eq(g.s.lapor.suara.st, "damai", "apa pun caranya, aksinya batal karena sudah ada jalan keluar")
	return true


## Hari aksi dijalankan utuh tanpa pemain: berkumpul, berjalan bersama, bicara, membuat keputusan, lalu bubar.
func uji_hari_aksi() -> bool:
	for t in ["klinik", "tambang"]:
		await _dunia(7.6, true, 23)
		var s := w.sim.s
		var a := {}
		for x in Db.acara:
			if x.get("aksi", false) and x.topik.any(func(q): return q.id == t):
				a = x
		_hanya([a.id])
		s.acara["bahas"] = {a.id: t}
		s.lapor["suara"] = {"topik": t, "acara": a.id, "hari": s.day, "st": "rencana"}
		w.player.pos = w.grid.unstuck(Acara.pusat(a) + Vector2(0, 60), Pemain.HALF)
		s.player_pos = w.player.pos
		_sampai(9.65)
		var p := Acara.peserta(s, a)
		var kumpul := p.keys().filter(func(id): return a.peran[p[id][0]].has("kumpul"))
		var ada: int = kumpul.filter(func(id): return w.penduduk.per_id[id].pos.distance_to(Acara.letak("acara:%s:%d:%d:kumpul" % [a.id, p[id][0], p[id][1]])[0]) < 60.0).size()
		yes(ada >= kumpul.size() * 0.75, "%s: %d dari %d berkumpul dulu" % [t, ada, kumpul.size()])
		yes(p.keys().all(func(id): return not NpcLogic.gaya(Db.orang(id)) in NpcLogic.ANAK), t + ": tidak ada anak-anak")
		_sampai(10.6)
		if OS.has_environment("RINCI"):
			print("   ", t, " ", s.hour, " ", s.weather, " ", Acara.hari_ini(s), " ", Acara.kini(s), " kejadian ", s.kejadian.map(func(k): return k.di))
		var d := _di_tempat(s, a)
		yes(d[0] >= d[1] * 0.85, "%s: %d dari %d sampai di tempat aksi, kurang %s" % [t, d[0], d[1], d[2]])
		_sampai(12.05)
		yes(s.acara.get("putus", {}).has(t), t + ": desa tetap memutuskan tanpa pemain")
		_sampai(12.3)
		var tinggal := w.penduduk.semua.filter(func(n): return n.place.begins_with("acara:")).map(func(n): return "%s %s naik %s" % [n.id, n.pos.round(), n.naik])
		eq(tinggal, [], t + ": semua sudah bubar")
		s.day += 1
		var kabar := Acara.hari(s)
		yes(kabar.any(func(x): return x == Suara.topik(t).putus[Acara.putusan(s, t)].kabar), t + ": hasilnya masuk kabar pagi")
	return true


# ---------------------------------------------------------------- laga amal dan atap sekolah
func uji_atap_sekolah() -> bool:
	await _dunia(17.0, true, 29)
	var s := w.sim.s
	s.basah = 0.8
	w.dekor.segarkan()
	eq(w.dekor.isi.keys().filter(func(k): return k.begins_with("bocor:")).size(), Sekolah.EMBER.size(), "ember bocor di depan kelas saat hujan")
	for q in Sekolah.EMBER:
		yes(not w.grid.blocked(q, Vector2(4, 3)), "embernya tidak di dalam tembok %s" % q)
	_hanya(["laga_amal"])
	var n := 0
	while not s.flags.get("atap_sd", false) and n < 6:
		n += 1
		s.hour = 19.0
		w.sim.s.money = 500000
		s.acara["ikut"] = {}
		if n == 1:
			eq(Acara.ikut(w.sim, "laga_amal"), "", "ikut laga amal")
			yes(await _kerjakan({"id": "laga_amal"}), "bagiannya selesai")
			yes(int(s.lapor.amal) >= 450000, "donasi dari pemain tercatat: %d" % int(s.lapor.amal))
		s.hour = 21.0
		s.acara.usai = []
		Acara.jam(w.sim)
		s.day += 1
		Acara.hari(s)
		_hanya(["laga_amal"])
	yes(n >= 2 and n <= 4, "atapnya selesai sesudah %d laga" % n)
	w.dekor.segarkan()
	yes(not w.dekor.isi.keys().any(func(k): return k.begins_with("bocor:")), "embernya pensiun")
	return true


# ---------------------------------------------------------------- festival dan lombanya
func uji_lomba_tandan() -> bool:
	var g := _sim(15.0, 18)
	var s := g.s
	Acara.hari_ini(s)
	s.acara.id = ["festival_panen"]
	yes(Acara.ikut_lomba(g, "festival_panen") != "", "tanpa tandan tidak bisa ikut")
	eq(Acara.juara(s, "festival_panen"), 0, "belum ikut")
	var n := Acara.papan_lomba(s, "festival_panen").size()
	eq(n, 4, "empat saingan")
	s.bag.add_lot({"m": [], "q": "C", "kg": 12.0, "n": 1})
	s.bag.add_lot({"m": [], "q": "B", "kg": 40.0, "n": 2})
	var kg := s.bag.total_kg()
	eq(Acara.tandan(s).q, "B", "yang terbaik dipilih")
	eq(Acara.ikut_lomba(g, "festival_panen"), "", "ikut lomba")
	eq(s.bag.total_kg(), kg, "tandannya kembali ke tas")
	eq(Acara.papan_lomba(s, "festival_panen").size(), n + 1, "pemain masuk papan")
	yes(Acara.ikut_lomba(g, "festival_panen") != "", "sekali saja")
	var lama := Acara.papan_lomba(s, "festival_panen")
	eq(str(Acara.papan_lomba(SaveCodec.decode(SaveCodec.encode(s)).state, "festival_panen")), str(lama), "papan sama sesudah dimuat")
	# tandan bermutasi menang dan hadiahnya masuk sekali
	var h := _sim(15.0, 18)
	Acara.hari_ini(h.s)
	h.s.acara.id = ["festival_panen"]
	h.s.bag.add_lot({"m": ["golden"], "q": "A", "kg": 30.0, "n": 1})
	var uang := h.s.money
	eq(Acara.ikut_lomba(h, "festival_panen"), "", "ikut dengan tandan emas")
	eq(Acara.juara(h.s, "festival_panen"), 1, "juara satu")
	yes(h.s.money > uang and h.s.bag.count("pupuk_super") == 2, "hadiahnya masuk")
	yes(h.s.gosip.any(func(x): return x.k == "lomba"), "jadi bahan cerita Vina")
	return true


# ---------------------------------------------------------------- simulasi pemadaman
func uji_simulasi() -> bool:
	await _dunia(13.0, true, 24)
	var s := w.sim.s
	_hanya(["simulasi_api"])
	var truk: Mobil = w.traffic.per_id["damkar2"]
	var pangkalan := truk.pos
	w.player.pos = w.grid.unstuck(Vector2(-1500, 1780), Pemain.HALF)
	s.player_pos = w.player.pos
	var siaga := Kejadian.siaga(s)
	var tiba := [0.0]
	_sampai(15.75, func(): tiba[0] = s.hour if tiba[0] == 0.0 and truk.st == "singgah" else tiba[0])
	yes(tiba[0] > 14.0 and tiba[0] < 15.4, "truknya tiba sebelum mulai: %.2f" % tiba[0])
	yes(truk.st == "singgah" and truk.pos.distance_to(Vector2(-1587, 1566)) < 60.0, "truk pemadam tiba di lapangan: %s %s" % [truk.st, truk.pos.round()])
	var d := _di_tempat(s, Acara.def("simulasi_api"))
	yes(d[0] >= d[1] * 0.9, "%d dari %d hadir, kurang %s" % [d[0], d[1], d[2]])
	for n in w.penduduk.semua:                          # anak-anak menonton dari jauh, tidak dekat api
		if n.anak() and not n.inside and not n.naik:
			yes(n.pos.distance_to(Vector2(-1587, 1744)) > 90.0, "%s jauh dari api: %s" % [n.id, n.pos.round()])
	eq(Acara.ikut(w.sim, "simulasi_api"), "", "ikut")
	yes(await _kerjakan({"id": "simulasi_api"}), "bagiannya selesai")
	_sampai(17.2)
	yes(Kejadian.siaga(s) >= siaga + 14.0, "warga lebih siap: %.0f ke %.0f" % [siaga, Kejadian.siaga(s)])
	_sampai(20.0)
	yes(truk.st == "parkir" and truk.pos.distance_to(pangkalan) < 20.0, "truk kembali ke pos: %s %s" % [truk.st, truk.pos.round()])
	yes(Acara.naik.is_empty(), "tidak ada awak yang tertinggal: %s" % [Acara.naik])
	for o in ["danton_iwan", "bang_roni"]:
		yes(not w.penduduk.per_id[o].naik and Tempat.timur(w.penduduk.per_id[o].pos), o + " pulang ke seberang")
	return true


## Kebakaran saat truknya sedang di lapangan: keadaan darurat didahulukan.
func uji_darurat_saat_simulasi() -> bool:
	await _dunia(15.6, true, 24)
	var s := w.sim.s
	_hanya(["simulasi_api"])
	w.atur_ulang()
	_sampai(15.8)
	var k := Kejadian.mulai(w.sim, "api", "api_pasar")
	Kejadian.lapor(w.sim, k, "pemain")
	var tiba := [false]
	_sampai(20.5, func(): tiba[0] = tiba[0] or k.tim.values().any(func(t): return t.st == "tiba"))
	yes(tiba[0], "petugas tetap datang ke kebakaran: %s" % [k.tim])
	yes(Acara.naik.is_empty(), "tidak ada penumpang yang tersangkut")
	return true


# ---------------------------------------------------------------- kunjungan tamu rekaan
func _siapkan_kunjungan(jam: float) -> int:
	await _dunia(6.0, true, 22)
	var s := w.sim.s
	yes(Kunjungan.jadwalkan(s).size() == 1, "kunjungan dijadwalkan")
	var h := Kunjungan.hari_ke(s)
	s.day = h
	s.hour = jam
	s.weather = "cerah"
	_hanya(Kunjungan.ACARA)
	w.atur_ulang()
	return h


func uji_jadwal_kunjungan() -> bool:
	var g := _sim(6.0, 1)
	var s := g.s
	for i in 15:
		s.day += 1
		eq(Kunjungan.hari(g), [], "terlalu dini untuk kunjungan")
	s.day = 20
	var kabar := []
	for i in 40:
		s.day += 1
		s.weather = "hujan"
		var x := Kunjungan.hari(g)
		kabar.append_array(x)
		if s.day == Kunjungan.hari_ke(s):
			eq(s.weather, "cerah", "cuacanya bersahabat")
			for id in Kunjungan.ACARA:
				yes(id in Acara.hari_ini(s), id + ": masuk acara hari itu")
	eq(kabar.size(), 4, "surat, persiapan, hari kunjungan, dan koran: %s" % [kabar])
	for i in 3:
		yes(kabar[i].ends_with(Kunjungan.catatan()), "kabarnya menyebut rekaan")
	yes((Kunjungan.hari_ke(s) - 1) % 7 in [1, 2, 3, 4], "Selasa sampai Jumat")
	yes(not Suara.rencana(s).get("hari", 0) == Kunjungan.hari_ke(s), "tidak bertabrakan dengan aksi warga")
	return true


## Tempat menonton di dekat acaranya, tetapi di luar badan jalan. Pemain yang mematung di tengah jalan diuji di `lalin`.
func _tepi_jalan(p: Vector2, ke: Vector2) -> Vector2:
	for i in 30:
		var q := w.grid.unstuck(p.move_toward(ke, i * 6.0), Pemain.HALF)
		if w.traffic.jalan.dekat(q, true, 400.0).get("jauh", 999.0) > 62.0: return q
	return w.grid.unstuck(ke, Pemain.HALF)


func uji_hari_kunjungan() -> bool:
	await _siapkan_kunjungan(6.3)
	var s := w.sim.s
	var tamu: Array = Db.folk.tamu.map(func(d): return d.id)
	w.player.pos = _tepi_jalan(Vector2(-93, 1470), Vector2(-93, 1400))
	s.player_pos = w.player.pos
	var nakal := []
	var jaga := func():
		for id in tamu:
			var n: Warga = w.penduduk.per_id[id]
			if n.bebas() or not n.inside and n.mode != "hadir" and not n.naik:
				nakal.append("%s %.1f %s" % [id, s.hour, n.place])
	for i in Kunjungan.ACARA.size():
		var a := Acara.def(Kunjungan.ACARA[i])
		var tiba := [0.0]
		_sampai(a.jam[0] + 0.2, func():
			jaga.call()
			var c: Mobil = w.traffic.per_id["rk_tamu"]
			if tiba[0] == 0.0 and c.st == "singgah" and c.pos.distance_to(Vector2(a.konvoi.mobil[2][1], a.konvoi.mobil[2][2])) < 60.0: tiba[0] = s.hour)
		yes(tiba[0] > 0.0 and tiba[0] <= a.jam[0] + 0.01, "%s: rombongan tiba pukul %.2f" % [a.id, tiba[0]])
		if OS.has_environment("RINCI"): print("   ", a.id, " tiba ", tiba[0])
		var d := _di_tempat(s, a)
		yes(d[0] >= d[1] * 0.85, "%s: %d dari %d hadir, kurang %s" % [a.id, d[0], d[1], d[2]])
		for id in tamu:
			yes(not id in d[2], "%s: %s sudah di tempatnya pada pukul %.2f" % [a.id, id, s.hour])
		for m in a.konvoi.mobil:
			var c: Mobil = w.traffic.per_id[m[0]]
			yes(c.st == "singgah" and c.pos.distance_to(Vector2(m[1], m[2])) < 60.0, "%s: %s terparkir di %s (%s)" % [a.id, m[0], c.pos.round(), c.st])
		w.player.pos = _tepi_jalan(Acara.pusat(a) + Vector2(0, 60), Acara.pusat(a) - Vector2(0, 40))
		if OS.has_environment("RINCI"): print("   pemain di tepi ", w.player.pos)
		s.player_pos = w.player.pos
	_sampai(18.0, jaga)
	eq(nakal, [], "tamunya tidak pernah berkeliaran")
	for m in w.traffic.cars:
		if m.def.get("tamu", false):
			yes(m.st == "luar" and not m.node.visible and m.penumpang.is_empty(), "%s sudah keluar peta (%s, %d penumpang)" % [m.id, m.st, m.penumpang.size()])
	for id in tamu:
		yes(w.penduduk.per_id[id].inside and not w.penduduk.per_id[id].naik, id + " sudah pulang")
	yes(Acara.naik.is_empty(), "tidak ada penumpang yang tersangkut: %s" % [Acara.naik])
	yes(w.di_dalam("kantor_kab").all(func(n): return n.gaya != "tamu"), "tidak tercatat menginap di kantor kabupaten")
	return true


## Memuat simpanan atau bangun tidur di tengah kunjungan: rombongannya sudah di tempat yang benar.
func uji_kunjungan_dimuat() -> bool:
	for id in Kunjungan.ACARA:
		var a := Acara.def(id)
		await _siapkan_kunjungan(a.jam[0] + 0.3)
		var s := w.sim.s
		w.player.pos = w.grid.unstuck(Acara.pusat(a) + Vector2(0, 60), Pemain.HALF)
		s.player_pos = w.player.pos
		_sampai(a.jam[0] + 0.5)
		var d := _di_tempat(s, a)
		yes(d[0] >= d[1] * 0.85, "%s: %d dari %d hadir sesudah memuat, kurang %s" % [id, d[0], d[1], d[2]])
		for m in a.konvoi.mobil:
			yes(w.traffic.per_id[m[0]].st == "singgah", "%s: %s ada" % [id, m[0]])
		var b := Sim.new(SaveCodec.decode(SaveCodec.encode(s)).state)
		eq(Kunjungan.hari_ke(b.s), Kunjungan.hari_ke(s), "hari kunjungan tersimpan")
		eq(Acara.hari_ini(b.s), Acara.hari_ini(s), "acara hari ini tersimpan")
	return true


## Tamu hanya memberi salam: tidak bisa diberi hadiah, tidak digosipkan, dan tidak ikut hitungan kenalan.
func uji_tamu_sopan() -> bool:
	for d in Db.folk.tamu:
		eq(NpcLogic.gaya(d), "tamu", d.id + ": golongannya tamu")
		yes("rekaan" in NpcLogic.jabatan(d), d.id + ": papan namanya menyebut rekaan")
		yes(not Db.folk.orang.any(func(o): return o.id == d.id), d.id + ": tidak termasuk warga")
	for a in Db.acara:
		if a.get("rekaan", false):
			yes(not a.has("pekan") and not a.has("tanggal"), a.id + ": hanya lewat jadwal kunjungan")
	return true
