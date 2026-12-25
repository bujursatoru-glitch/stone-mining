extends LapanganUji
## Uji keamanan desa: tandan yang dicuri dan penyelidikannya, ronda malam, latihan pemadam, barang tercecer, dan warga yang berselisih.


func _sim(hari := 9, jam := 7.0, jembatan := false, sd := 9) -> Sim:
	var g := game(sd)
	g.s.day = hari
	g.s.hour = jam
	g.s.flags["jembatan"] = jembatan
	_mampu(g)
	return g


func _curi(g: Sim, petak := "pemula", sd := 5) -> void:
	if not g.s.parcels.has(petak):
		g.s.parcels.append(petak)
	Bantu.matang(g, petak)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	Kasus.mulai(g, petak, rng)


func uji_data() -> bool:
	for b in 3:
		for e in Db.kasus[Kasus.BAGIAN[b]]:
			yes(e.nama != "" and e.bekas != "", "%s %s lengkap" % [Kasus.BAGIAN[b], e.id])
			yes(b == 1 or e.has("lihat"), e.id + ": saksi bisa melihatnya")
			yes(b != 2 or Art.has("obj/" + e.gbr), e.id + ": gambarnya ada")
	for sisi in ["barat", "timur"]:
		for o in Db.kasus.saksi[sisi]:
			yes(not Db.orang(o).is_empty(), o + ": saksi dikenal")
			eq(Tempat.timur(Tempat.titik(Sosial.rumah_dari(o))), sisi == "timur", o + ": tinggal di sisi yang benar")
		for t in Db.kasus.temuan_di[sisi]:
			eq(Tempat.timur(Tempat.titik(t)), sisi == "timur", t + ": di sisi yang benar")
	for t in Db.kasus.temuan:
		yes(Art.has("obj/" + t.gbr) and Art.has("ikon/" + t.ikon) and t.kata.size() >= 2, t.id + ": barang temuan lengkap")
		for g in t.siapa:
			yes(Db.folk.orang.any(func(d): return NpcLogic.gaya(d) == g), "%s: ada warga golongan %s" % [t.id, g])
	for r in Db.kasus.rujuk:
		yes(r.kisah_a.size() >= 1 and r.kisah_b.size() >= 1 and r.temu.size() == 2 and r.pilihan.size() == 3, r.id + ": lengkap")
		yes(r.pilihan.any(func(p): return p.nilai >= 88) and r.pilihan.any(func(p): return p.nilai < 62), r.id + ": pilihannya bermakna")
	for e in Db.kasus.ronda.kejadian:
		yes(e.pilihan.size() == 3 and e.pilihan.any(func(p): return p.nilai == 100), "kejadian ronda punya jawaban terbaik")
	eq(Db.kasus.ronda.kesan.size(), 3, "kesan ronda")
	for k in ["curi", "tuduh", "tuntas"]:
		eq(Db.talks.gosip[k].size(), 3, "gosip " + k)
	return true


## Nama Haqi sering terbawa, tetapi jarang memang dia. Sesudah punya pekerjaan ia tidak pernah lagi mengambil.
func uji_haqi() -> bool:
	var g := _sim(9, 7.0, true, 9)
	var s := g.s
	var n := {-1: 0, 0: 0, 2: 0, 3: 0}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 2000:
		n[Kasus.haqi(s, rng)] += 1
	yes(n[-1] > 400 and n[0] > 200 and n[2] + n[3] > n[0] * 2, "lebih sering dituduh daripada bersalah: %s" % n)
	s.flags["haqi_kerja"] = true
	for i in 500:
		yes(Kasus.haqi(s, rng) != 0, "yang sudah bekerja tidak mencuri")
	s.flags = {"jembatan": true}
	for cara in ["hukum", "damai"]:
		var k := {"petak": "pemula", "no": 1, "hari": s.day, "tahap": "selidik", "kg": 60.0, "nilai": 100000, "pohon": ["pemula:0"], "bukti": [1, 1, 1], "salah": 0, "lapor": s.day, "sampai": 0, "tuduh": -1}
		Kasus._susun(k, rng, false, 0)
		s.kasus = k
		s.flags.erase("haqi_tahan")
		var p := Hubungan.percaya(s, "haqi")
		var lain: int = k.orang.find_custom(func(o): return Kasus.tokoh(o) != "haqi")
		yes(not Kasus.tuduh(g, lain).benar and Kasus.tuduh(g, int(k.pelaku)).benar, "Haqi terbukti")
		Kasus.putus(g, cara)
		eq(Cerita.berlaku(s, "haqi_tahan", 2), cara == "hukum", cara + ": ditahan hanya lewat proses hukum")
		yes(NpcLogic.jadwal(s, Db.orang("haqi")) == Db.orang("haqi").jadwal_flag[0][1] if cara == "hukum" else Hubungan.percaya(s, "haqi") > p, cara + ": akibatnya terasa")
	var k2 := {"petak": "pemula", "no": 1, "hari": s.day, "tahap": "selidik", "kg": 60.0, "nilai": 100000, "pohon": ["pemula:0"], "bukti": [1, 1, 1], "salah": 0, "lapor": s.day, "sampai": 0, "tuduh": -1}
	Kasus._susun(k2, rng, false, 2)
	s.kasus = k2
	var dulu := Hubungan.percaya(s, "haqi")
	Kasus.tuduh(g, k2.orang.find_custom(func(o): return Kasus.tokoh(o) == "haqi"))
	yes(Hubungan.percaya(s, "haqi") < dulu - 10.0, "menuduh Haqi tanpa bukti melukai kepercayaannya")
	return true


## Hanya satu orang yang cocok dengan ketiga petunjuk, dan pelakunya tidak pernah punya alibi kuat.
func uji_teka_teki() -> bool:
	var tempat := {}
	for sd in 300:
		var g := _sim(9, 7.0, true, 9)
		var k := {"petak": "pemula", "no": sd}
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var peran: int = [-1, 0, 2, 3][sd % 4]
		Kasus._susun(k, rng, sd % 2 == 1, peran)
		var haqi: Array = k.orang.filter(func(o): return Kasus.tokoh(o) == "haqi")
		eq(haqi.size(), 0 if peran < 0 else 1, "Haqi terseret kalau perannya ada")
		yes(peran < 0 or haqi[0].benar == (peran == 0) and Kasus.alibi(haqi[0]) != "", "peran Haqi %d sesuai" % peran)
		g.s.kasus = k
		var cocok: Array = k.orang.filter(func(o): return o.ciri == k.ciri)
		eq(cocok.size(), 1, "satu orang yang cocok")
		eq(k.orang[k.pelaku].ciri, k.ciri, "pelakunya yang cocok")
		yes(not k.orang[k.pelaku].kuat, "alibi pelaku lemah")
		eq(k.orang.filter(func(o): return o.kuat).size(), 1, "satu orang beralibi kuat")
		eq(k.orang.map(func(o): return o.o).reduce(func(a, b): return a if b in a else a + [b], []).size(), 4, "empat orang berbeda")
		eq(k.saksi.map(func(x): return x.id).reduce(func(a, b): return a if b in a else a + [b], []).size(), 3, "tiga saksi berbeda")
		var kabar: Dictionary = k.orang[k.orang.find_custom(func(o): return o.kabar)]
		yes(not kabar.benar, "yang dikabarkan orang bukan pelakunya")
		for x in k.saksi:
			var t := Kasus.keterangan(g.s, x)
			yes(t != "" and not t.contains("{"), "keterangan lengkap: " + t)
			yes(int(x.isi) != 2 or t.contains(Kasus.nama(kabar)), "kabar menyebut nama")
		tempat[k.pelaku] = tempat.get(k.pelaku, 0) + 1
	yes(tempat.size() == 4 and tempat.values().all(func(n): return n > 40), "letak pelaku menyebar: %s" % tempat)
	return true


## Peluang pencurian: jarang, berjarak, lebih sering kalau desa rawan, dan tidak terjadi saat ikut ronda.
func uji_kapan_terjadi() -> bool:
	var banyak := {}
	for rawan in [0.0, 30.0, 90.0]:
		banyak[rawan] = 0
		for sd in 6:
			var g := _sim(8, 0.0, false, 20 + sd)
			var akhir := -99
			for h in 60:
				g.s.day = 8 + h
				g.s.weather = "cerah"
				g.s.lapor["rawan"] = rawan
				Bantu.matang(g, "pemula")
				g._tidur = true
				var l := Kasus._malam(g)
				if not l.is_empty():
					banyak[rawan] += 1
					yes(g.s.day - akhir >= Kasus.JEDA, "berjarak")
					akhir = g.s.day
					yes(g.s.kasus.kg > 5.0 and g.s.kasus.nilai > 5000 and g.s.kasus.pohon.size() in [1, 2, 3], "kerugian wajar: %s kg %s" % [g.s.kasus.kg, g.s.kasus.nilai])
					for k in g.s.kasus.pohon:
						yes(not g.s.palms[k].is_ripe(), "tandannya sudah diambil")
					g.s.kasus = {}
	if OS.has_environment("RINCI"):
		print("  pencurian dalam 360 hari: ", banyak)
	yes(banyak[0.0] < banyak[90.0] and banyak[30.0] >= 6 and banyak[30.0] <= 24, "lebih jarang di desa yang tenang: %s" % banyak)
	var g := _sim(20, 0.0)
	Bantu.matang(g, "pemula")
	g.s.lapor["rawan"] = 100.0
	var ada := 0
	for h in 200:
		g.s.day = 20 + h
		g.s.lapor["ronda"] = g.s.day - 1
		g._tidur = true
		ada += Kasus._malam(g).size()
	eq(ada, 0, "tidak ada pencurian pada malam yang dironda")
	g.s.lapor["ronda"] = 0
	g._tidur = false
	g.s.player_pos = Kasus._petak("pemula").get_center()
	for h in 200:
		g.s.day = 300 + h
		ada += Kasus._malam(g).size()
	eq(ada, 0, "kebun yang ditunggui tidak didatangi")
	for k in g.s.palms:
		g.s.palms[k].fruit = 0.4
	g._tidur = true
	for h in 200:
		g.s.day = 600 + h
		ada += Kasus._malam(g).size()
	eq(ada, 0, "tanpa tandan matang tidak ada yang dicuri")
	return true


func uji_tuntas_dua_cara() -> bool:
	for cara in ["hukum", "damai"]:
		var g := _sim()
		_curi(g)
		var s := g.s
		eq(s.tracked, "kasus", "kasus langsung dilacak")
		var uang := s.money
		yes(NpcLogic.matches(s, {"cerita": "curi_tbs"}, "ariski"), "dialog tokoh tahu ada pencurian")
		yes(Kasus.cukup(s) != "", "belum boleh menuduh sebelum melapor")
		for i in 3:
			yes(Kasus.periksa(g, i) != "", "bekas %d diperiksa" % i)
			eq(Kasus.periksa(g, i), "", "bekas %d hanya sekali" % i)
		eq(Kasus.lapor(g), "", "melapor")
		yes(Kasus.lapor(g) != "", "tidak melapor dua kali")
		yes(Kasus.cukup(s) != "", "perlu saksi")
		for x in s.kasus.saksi:
			yes(Kasus.dengar(g, x.id) != "", "saksi bicara")
		eq(Kasus.cukup(s), "", "bukti cukup")
		eq(s.money, uang, "belum ada uang sebelum diproses")
		var r := Kasus.tuduh(g, int(s.kasus.pelaku))
		yes(r.benar and s.kasus.tahap == "periksa", "polisi memeriksa")
		eq(s.money, uang, "menunjuk pelaku tidak dibayar")
		s.day += 1
		eq(Kasus.hari(g).size(), 1, "kabar esok paginya")
		eq(s.kasus.tahap, "putusan", "menunggu putusan")
		var nilai: int = s.kasus.nilai
		var rawan := Kasus.rawan(s)
		var h := Kasus.putus(g, cara)
		yes(s.money > uang and s.money - uang < nilai, "%s: ganti rugi di bawah kerugian (%d dari %d)" % [cara, s.money - uang, nilai])
		yes(Kasus.rawan(s) < rawan, "desa lebih tenang")
		yes(not Kasus.aktif(s) and s.tracked != "kasus", "berkas ditutup")
		eq(h.bintang, 3, "tanpa salah tuduh")
		yes(not h.hasil.is_empty() and h.pesan != "", "halaman hasil lengkap")
		if cara == "damai":
			yes(s.palms.values().all(func(p): return p.weeds == 0.0), "gulmanya dibersihkan")
		eq(int(s.stat("kasus")), 1, "tercatat")
	return true


func uji_salah_tuduh() -> bool:
	var g := _sim()
	_curi(g)
	var s := g.s
	Kasus.lapor(g)
	for i in 2: Kasus.periksa(g, i)
	Kasus.dengar(g, s.kasus.saksi[0].id)
	var salah := range(4).filter(func(i): return i != int(s.kasus.pelaku))
	var patuh := float(s.rep.get("patuh", 30.0))
	var uang := s.money
	yes(not Kasus.tuduh(g, salah[0]).benar, "bukan orangnya")
	yes(s.kasus.orang[salah[0]].bebas and s.kasus.tahap == "selidik", "yang tidak bersalah dibebaskan")
	yes(float(s.rep.patuh) < patuh, "salah tuduh menurunkan nama baik")
	Kasus.tuduh(g, salah[1])
	eq(s.kasus.tahap, "polisi", "salah dua kali: polisi mengambil alih")
	eq(s.money, uang, "tidak ada hadiah dari menuduh")
	s.day += 3
	Kasus.hari(g)
	yes(not Kasus.aktif(s) and s.money > uang, "polisi menuntaskan, sebagian uang kembali")
	yes(s.gosip.any(func(e): return e.k == "tuduh"), "warga membicarakan tuduhannya")
	return true


func uji_dibiarkan() -> bool:
	var g := _sim()
	_curi(g)
	var rawan := Kasus.rawan(g.s)
	var uang := g.s.money
	for i in 5:
		g.s.day += 1
		if Kasus.aktif(g.s):
			Kasus.hari(g)
	yes(not Kasus.aktif(g.s), "tidak dilaporkan: kasusnya ditutup")
	yes(Kasus.rawan(g.s) > rawan and g.s.money == uang, "desa makin rawan, uang tidak kembali")
	g = _sim()
	_curi(g)
	Kasus.lapor(g)
	for i in 12:
		g.s.day += 1
		if Kasus.aktif(g.s):
			Kasus.hari(g)
	yes(not Kasus.aktif(g.s) and g.s.money > uang, "dilaporkan lalu ditinggal: polisi menuntaskan sendiri")
	g = _sim()
	_curi(g)
	Kasus.lapor(g)
	for i in 3: Kasus.periksa(g, i)
	Kasus.dengar(g, g.s.kasus.saksi[1].id)
	Kasus.tuduh(g, int(g.s.kasus.pelaku))
	for i in 9:
		g.s.day += 1
		if Kasus.aktif(g.s):
			Kasus.hari(g)
	yes(not Kasus.aktif(g.s) and int(g.s.stat("kasus")) == 1, "putusan yang tidak dijawab memakai proses hukum")
	return true


## Simpanan di setiap tahap bisa dimuat lagi, dan yang rusak dibuang tanpa menggagalkan simpanan.
func uji_simpan() -> bool:
	var g := _sim()
	_curi(g)
	for langkah in 4:
		match langkah:
			1: Kasus.lapor(g)
			2:
				for i in 3: Kasus.periksa(g, i)
				Kasus.dengar(g, g.s.kasus.saksi[0].id)
			3: Kasus.tuduh(g, int(g.s.kasus.pelaku))
		var r := SaveCodec.decode(SaveCodec.encode(g.s))
		yes(r.ok, "tahap %s bisa dimuat" % g.s.kasus.tahap)
		var s: GameState = r.state
		eq(s.kasus.tahap, g.s.kasus.tahap, "tahapnya sama")
		var h := Sim.new(s)
		eq(Kasus.benda(s).size(), Kasus.benda(g.s).size(), "bekasnya sama")
		yes(Kasus.pelacak(s).papan.size() > 0, "pelacak berjalan sesudah dimuat")
		s.day += 1
		Kasus.hari(h)
	var d := g.s.to_dict()
	d.kasus = {"petak": "tidak_ada", "tahap": "selidik"}
	d.lapor["temuan"] = {"jenis": "gajah"}
	var s2 := SaveCodec.from_dict(d)
	yes(s2.kasus.is_empty() and not s2.lapor.has("temuan"), "kasus yang rusak dibuang")
	return true


## Di setiap petak, ketiga bekas terlihat, bisa didatangi dengan berjalan kaki, dan bisa diperiksa dengan tombol interaksi.
func uji_bekas_di_dunia() -> bool:
	for petak in ["pemula", "barat", "selatan", "tua", "timur"]:
		var g := _sim(9, 8.0, true)
		for coba in 3:
			if g.s.kasus.is_empty():
				_curi(g, petak, 5 + coba)
		await _pakai_sim(g)
		var s := g.s
		w.dekor.segarkan()
		for i in 3:
			var at: Vector2 = Kasus.letak(s.kasus)[i]
			yes(not w.grid.is_water(at), "%s bekas %d tidak di air" % [petak, i])
			var q := w.grid.unstuck(at + Vector2(0, 12), Pemain.HALF)
			yes(q.distance_to(at) < 40.0, "%s bekas %d bisa didekati (%.0f px)" % [petak, i, q.distance_to(at)])
			var dari := Tempat.titik("@%d,%d" % [Db.get_def("petak", petak).papan[0], Db.get_def("petak", petak).papan[1] + 40])
			yes(not w.grid.path(w.grid.unstuck(dari, Pemain.HALF), q).is_empty(), "%s bekas %d tersambung jalan" % [petak, i])
			w.player.pos = q
			s.player_pos = q
			w.player.face(at - q, true)
			_maju(0.15)
			var t := w._find_target()
			eq(t.get("id", ""), "bukti:%d" % i, "%s bekas %d jadi sasaran" % [petak, i])
			w.interact()
			_maju(1.4)
			eq(int(s.kasus.bukti[i]), 1, "%s bekas %d diperiksa" % [petak, i])
		eq(Kasus.sasaran(s).size(), 0, petak + ": semua bekas sudah diperiksa")
	return true


func _pakai_sim(g: Sim) -> void:
	if w != null:
		w.queue_free()
		await get_tree().process_frame
	Game.paused = false
	w = World.new()
	add_child(w)
	w.setup(g)
	w.set_process(false)
	_sambung()


## Barang yang tercecer selalu bisa diambil, di mana pun jatuhnya.
func uji_temuan() -> bool:
	await _dunia(9.0, true, 5)
	var s := w.sim.s
	for sisi in ["barat", "timur"]:
		for di in Db.kasus.temuan_di[sisi]:
			for arah in [-1.0, 1.0]:
				for jauh in [34.0, 62.0]:
					var at := Tempat.titik(di) + Vector2(jauh * arah, 10.0)
					var q := w.grid.unstuck(at, Pemain.HALF)
					yes(not w.grid.is_water(at) and q.distance_to(at) < 36.0, "%s %d: bisa didekati (%.0f px)" % [di, int(jauh * arah), q.distance_to(at)])
					yes(w.penduduk.tersambung(q, Tempat.titik("rumah" if sisi == "barat" else "halte")), "%s %d: tersambung" % [di, int(jauh * arah)])
	var n := 0
	for h in 60:
		s.day = 5 + h
		var baru := Siaga.hari(w.sim)
		if baru.is_empty():
			continue
		n += 1
		var t := Siaga.temuan(s)
		yes(baru[0].contains(Db.orang(t.siapa).nama), "kabarnya menyebut pemiliknya")
		eq(Tempat.timur(Vector2(t.at[0], t.at[1])), Tempat.timur(Tempat.titik(Sosial.rumah_dari(t.siapa))), "pemiliknya di sisi yang sama")
		w.dekor.segarkan()
		yes(w.dekor.isi.has("temuan"), "barangnya terlihat")
		w.player.pos = w.grid.unstuck(Vector2(t.at[0], t.at[1]) + Vector2(0, 8), Pemain.HALF)
		s.player_pos = w.player.pos
		w.player.face(Vector2(t.at[0], t.at[1]) - w.player.pos, true)
		_maju(0.15)
		w.use(Siaga.sasaran(s)[0])
		_maju(1.4)
		yes(t.bawa and s.tracked == "temuan", "diambil dan dilacak")
		yes(not w.dekor.isi.has("temuan"), "barangnya tidak lagi di tanah")
		yes(SaveCodec.decode(SaveCodec.encode(s)).state.lapor.has("temuan"), "ikut tersimpan")
		var o: String = t.siapa
		var percaya := Hubungan.percaya(s, o)
		if n % 2 == 0:
			yes(Siaga.kembalikan(w.sim, o) != "", "dikembalikan")
			yes(Hubungan.percaya(s, o) >= percaya + 8.0 or Hubungan.percaya(s, o) == 100.0, "pemiliknya percaya")
		else:
			eq(Siaga.titip(w.sim), "", "dititipkan")
			yes(Hubungan.percaya(s, o) > percaya, "pemiliknya berterima kasih")
		yes(not s.lapor.has("temuan") and s.tracked != "temuan", "urusannya selesai")
	yes(n >= 8 and n <= 20, "barang tercecer sesekali saja: %d dalam 60 hari" % n)
	s.day = 200
	while Siaga.hari(w.sim).is_empty():
		s.day += 1
	s.day += Siaga.UMUR_TEMUAN
	Siaga.hari(w.sim)
	yes(not s.lapor.has("temuan"), "yang dibiarkan akhirnya ditemukan pemiliknya sendiri")
	return true


## Ronda malam dari pos sampai selesai: temannya benar-benar ikut berjalan.
func uji_ronda() -> bool:
	for hari in [6, 7]:
		await _dunia(20.7, false, hari)
		var s := w.sim.s
		s.lapor["rawan"] = 50.0
		for i in 60:                                        # petugas rondanya berjalan ke pos dulu
			_maju(0.5)
			w.sim.advance(0.0)
		eq(Siaga.bisa_ronda(s), "", "bisa ikut ronda")
		eq(Siaga.ronda(w.sim), "", "ronda dimulai")
		var teman: Warga = w.penduduk.per_id[s.tugas.teman]
		yes(not teman.inside, "temannya sudah di luar rumah")
		var jauh := 0.0
		var l := Tugas.kini(s)
		w.player.pos = w.grid.unstuck(teman.pos + Vector2(0, 26), Pemain.HALF)
		s.player_pos = w.player.pos
		_maju(0.2)
		w.interact()
		_maju(0.5)
		eq(int(s.tugas.i), 1, "sudah bertemu di pos ronda")
		for i in 4:
			var at: Vector2 = Tugas.sasaran(s)[0].at
			w.player.pos = w.grid.unstuck(at + Vector2(0, 8), Pemain.HALF)
			s.player_pos = w.player.pos
			for k in 400:
				_maju(0.1)
				if teman.pos.distance_to(at) < 70.0:
					break
			jauh = teman.pos.distance_to(at)
			yes(jauh < 70.0, "titik %d: %s ikut sampai (%.0f px)" % [i + 1, teman.def.nama, jauh])
			w.interact()
			_maju(1.6)
		eq(int(s.tugas.i), 2, "keempat titik diperiksa")
		w.player.pos = w.grid.unstuck(teman.pos + Vector2(0, 24), Pemain.HALF)
		s.player_pos = w.player.pos
		_maju(0.3)
		jawab = 0
		w.interact()
		_maju(0.5)
		yes(s.tugas.is_empty(), "ronda selesai")
		yes(Kasus.rawan(s) < 30.0, "desa lebih tenang: %.0f" % Kasus.rawan(s))
		yes(Siaga.bisa_ronda(s) != "", "sekali semalam")
		eq(int(s.stat("ronda")), 1, "tercatat")
	return true


## Dua orang yang berselisih didengarkan, dipertemukan, lalu berbaikan. Keduanya benar-benar datang.
func uji_rukun() -> bool:
	var pasangan := [["bu_ningsih", "bu_lilis"], ["pak_karto", "pak_wagino"], ["bang_tigor", "vina"], ["uda_ramli", "mas_anton"], ["bu_shinta", "bu_dahlia"]]
	for i in pasangan.size():
		var a: String = pasangan[i][0]
		var b: String = pasangan[i][1]
		await _dunia(8.0, true, 9)
		var s := w.sim.s
		s.akrab[Sosial.kunci(a, b)] = -40.0
		s.percaya[a] = 60.0
		eq(Sosial.lawan(s, a), b, a + ": lawannya dikenal")
		yes(Siaga.bisa_dibantu(a, b), "%s dan %s bisa ditengahi" % [a, b])
		eq(Siaga.rukun(w.sim, a), "", "mulai menengahi")
		jawab = 0
		var kali := 0
		while not s.tugas.is_empty() and kali < 900:
			kali += 1
			var l := Tugas.kini(s)
			var at: Vector2 = Tugas.sasaran(s)[0].at if not Tugas.sasaran(s).is_empty() else Vector2.INF
			_maju(0.1)
			if l.k == "temui":
				at = w.penduduk.per_id[l.orang].pos
				if w.penduduk.per_id[l.orang].naik:
					continue                                   # masih di dalam mobilnya: jangan berdiri di depannya
			if kali % 5 == 0:
				w.player.pos = w.grid.unstuck(at + Vector2(0, 26 if l.k == "temui" else 6), Pemain.HALF)
				s.player_pos = w.player.pos
				_maju(0.1)
				w.interact()
				_maju(0.9)
		yes(s.tugas.is_empty(), "%s dan %s: selesai (%d kali)" % [a, b, kali])
		if not s.tugas.is_empty():
			print("   berhenti di ", Tugas.kini(s).teks, " ", w.penduduk.per_id[a].pos.round(), " ", w.penduduk.per_id[b].pos.round(), " titik ", s.tugas.langkah[2].at, " tempat ", w.penduduk.per_id[a].place, " ", w.penduduk.per_id[b].place)
			continue
		yes(Sosial.akrab(s, a, b) > 20.0, "%s dan %s berbaikan: %.0f" % [a, b, Sosial.akrab(s, a, b)])
		eq(int(s.stat("rukun")), 1, "tercatat")
		yes(s.gosip.any(func(e): return e.k == "damai"), "kabarnya menyebar")
	return true


func uji_latihan_dan_syarat() -> bool:
	var g := _sim(9, 10.0, true)
	var s := g.s
	eq(Siaga.bisa_latih(s), "", "boleh berlatih")
	var n := Siaga.latih(g, 100.0)
	yes(n >= 10 and Kejadian.siaga(s) >= 10.0, "kesiapan naik %d" % n)
	yes(Siaga.bisa_latih(s) != "" and Siaga.latih(g, 100.0) == 0, "tidak bisa berulang-ulang")
	s.day += Siaga.JEDA_LATIH
	eq(Siaga.bisa_latih(s), "", "tiga hari kemudian boleh lagi")
	Bantu.matang(g, "pemula")
	for p: Palm in s.palms.values(): p.weeds = 60.0
	eq(Siaga.gulma(s)[0][1], 60.0, "gulma kebun terbaca")
	yes(Siaga.bisa_ronda(s) != "", "siang hari tidak ada ronda")
	s.hour = 23.0
	eq(Siaga.bisa_ronda(s), "", "malam hari bisa")
	s.weather = "deras"
	yes(Siaga.bisa_ronda(s) != "", "hujan lebat libur")
	s.weather = "cerah"
	s.hour = 0.5
	s.day += 1
	s.lapor["ronda"] = s.day - 1
	yes(Siaga.bisa_ronda(s) != "", "lewat tengah malam masih malam yang sama")
	eq(Siaga.bisa_dibantu("bian", "riski"), false, "perselisihan Bian dan Riski punya ceritanya sendiri")
	eq(Siaga.bisa_dibantu("dafa", "joni"), false, "anak-anak tidak ditengahi lewat tugas ini")
	return true
