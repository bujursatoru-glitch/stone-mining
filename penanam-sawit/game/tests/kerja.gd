extends DasarUji
## Uji kerja sampingan: setiap pekerjaan dan setiap gilirannya bisa didatangi, dikerjakan sampai upah, disimpan di tengah jalan, dan ditinggalkan.

var w: World
var nilai_gim := 90.0


func _dunia(jam := 9.0, jembatan := true, hari := 2) -> World:
	if w != null:
		w.queue_free()
		await get_tree().process_frame
	seed(int(OS.get_environment("BENIH")) if OS.has_environment("BENIH") else 11)
	Game.paused = false
	var g := game(3)
	g.s.flags["jembatan"] = jembatan
	g.s.day = hari
	g.s.hour = jam
	_mampu(g)
	w = World.new()
	add_child(w)
	w.setup(g)
	w.set_process(false)
	w.minta.connect(func(k: String, _id: String): if k == "gim": Tugas.nilai_gim(w.sim, nilai_gim))
	return w


func _mampu(g: Sim) -> void:
	g.s.level = 12
	g.s.reputation = 80.0
	g.s.energy = g.s.max_energy()
	g.s.weather = "cerah"


func _maju(detik: float, dt := 0.05) -> void:
	for i in int(ceil(detik / dt)):
		w._process(dt)


## Siapkan hari dan jam yang cocok untuk pekerjaan ini, lalu letakkan pemain di tempatnya.
func _siap(d: Dictionary, giliran := 0) -> void:
	var s := w.sim.s
	_mampu(w.sim)
	s.kerja[d.id] = {"n": giliran, "hari": 0, "bintang": 0, "jumlah": giliran * 2}
	s.hour = d.jam[0] + 0.3
	while not Kerja.hari_kerja(s, d):
		s.day += 1
	w.player.pos = w.grid.unstuck(Tempat.titik(d.tempat), Pemain.HALF)
	s.player_pos = w.player.pos


func uji_data() -> bool:
	var profesi := {}
	for d in Db.jobs:
		profesi[d.id] = true
		yes(Db.has_def("orang", d.bos) or not Db.orang(d.bos).is_empty(), d.id + ": yang memberi kerja ada")
		yes(Db.map.tempat.has(d.tempat), d.id + ": tempatnya ada")
		yes(Art.has("ikon/" + d.ikon) and Art.has("ikon_k/" + d.ikon), d.id + ": ikon")
		yes(d.jam[0] < d.jam[1] and int(d.upah) >= 40000 and int(d.upah) <= 160000, d.id + ": jam dan upah wajar")
		yes(d.kesan.size() == 3 and d.tahu.size() >= 1, d.id + ": tanggapan dan pengetahuan")
		for g in d.giliran:
			for l in g.langkah:
				yes(l.has("teks") and Art.has("ikon_k/" + l.ikon), "%s: langkah %s" % [d.id, l.get("teks", "?")])
				if l.k == "gim":
					yes(Db.gims[l.gim].has(l.isi), "%s: permainan %s" % [d.id, l.isi])
				if l.k in ["titik", "bawa"]:
					yes(Art.frames("petani/%s/d" % l.get("anim", "ambil")) > 0 or Art.frames("petani/%s/s" % l.get("anim", "ambil")) > 0, "%s: gerak %s" % [d.id, l.get("anim", "ambil")])
	for id in ["petani", "buruh", "sopir", "pedagang", "guru", "dokter", "perawat", "polisi", "pemadam", "mekanik", "penambang", "pengusaha", "koperasi", "pegawai", "jurnalis", "koki", "pabrik", "nelayan", "tukang", "kebersihan"]:
		yes(profesi.has(id), "profesi " + id)
	for id in Db.map.parkir:
		pass
	return true


func uji_titik() -> bool:
	for jembatan in [false, true]:
		await _dunia(9.0, jembatan)
		for d in Db.jobs:
			for i in d.giliran.size():
				_siap(d, i)
				if Kerja.syarat(w.sim.s, d.id) != "":
					yes(not jembatan and d.get("jembatan", false), "%s hanya tertutup karena jembatan: %s" % [d.id, Kerja.syarat(w.sim.s, d.id)])
					break
				var n := "%s/%d%s" % [d.id, i, "" if jembatan else " (barat)"]
				eq(Kerja.mulai(w.sim, d.id), "", n + " bisa dimulai")
				var t: Dictionary = w.sim.s.tugas
				if t.is_empty():
					continue
				var dari := Tempat.titik(d.tempat)
				var jalan_kaki := 0.0
				var setir := 0.0
				var tangan := 0.0
				for l in t.langkah:
					var daftar: Array = l.at if l.k == "titik" else ([l.at] if l.k in ["ke", "gim"] else ([l.dari, l.ke] if l.k == "bawa" else []))
					for a in daftar:
						var p := Vector2(a[0], a[1])
						yes(not w.grid.blocked(p, Pemain.HALF), "%s: %s %s tidak terhalang" % [n, l.teks, p])
						yes(w.traffic.jalan.luar_lajur(p).distance_to(p) < 2.5, "%s: %s %s tidak di tengah jalan" % [n, l.teks, p])
						var jalur := w.grid.path(dari, p)
						yes(not jalur.is_empty() or dari.distance_to(p) < 40.0, "%s: %s %s terjangkau dari %s" % [n, l.teks, p, dari])
						jalan_kaki += _panjang(dari, jalur) * (float(l.n) if l.k == "bawa" else 1.0)
						dari = p
						tangan += float(l.get("detik", 0.8)) * (float(l.n) if l.k == "bawa" else 1.0)
					if l.k == "titik":
						for a in l.at.size():
							for b in a:
								yes(Vector2(l.at[a][0], l.at[a][1]).distance_to(Vector2(l.at[b][0], l.at[b][1])) > 18.0, "%s: titik tidak bertumpuk" % n)
					if l.k == "gim":
						tangan += 22.0
					if l.k == "rute":
						var v: Dictionary = w.sim.s.vehicles[t.dinas]
						var q := Vector2(v.x, v.y)
						yes(dari.distance_to(q) < 900.0, "%s: kendaraan dinas dekat, %d" % [n, dari.distance_to(q)])
						jalan_kaki += dari.distance_to(q)
						for h in l.henti:
							var p := Vector2(h.at[0], h.at[1])
							var r := w.traffic.jalan.rute(q, p, true)
							yes(r.size() > 0, "%s: ada jalan ke %s" % [n, h.teks])
							var badan: Array = Db.get_def("vehicle", t.dinas).badan
							yes(p.distance_to(Vector2(v.x, v.y)) < 90.0 or not w.grid.blocked(p, Vector2(badan[0], badan[1])), "%s: kendaraan muat di %s, %s" % [n, h.teks, p])
							yes(w.traffic.jalan.dekat(p, true, 60.0).size() > 0 or not w.grid.path(w.traffic.jalan.dekat(p, true).titik, p).is_empty(), "%s: %s terjangkau dari jalan, %s" % [n, h.teks, p])
							setir += _panjang(q, r)
							tangan += float(h.detik)
							q = p
						dari = q
				var waktu := jalan_kaki / 95.0 + setir / 185.0 + tangan
				yes(waktu > 15.0 and waktu < 330.0, "%s: lama giliran wajar, %d detik" % [n, waktu])
				if OS.has_environment("RINCI"):
					print("      %-22s jalan %5d px  setir %5d px  %4d detik  upah %d" % [n, jalan_kaki, setir, waktu, Kerja.upah(w.sim.s, d.id)])
				w.sim.s.tugas.id = "uji:" + d.id            # dibatalkan tanpa mengecewakan siapa pun
				Tugas.batal(w.sim)
				yes(w.sim.s.garasi() == w.sim.s.vehicles.keys(), n + ": kendaraan dinas kembali")
	return true


func _panjang(dari: Vector2, l: PackedVector2Array) -> float:
	var n := 0.0
	for p in l:
		n += dari.distance_to(p)
		dari = p
	return n


## Kerjakan satu giliran dari awal sampai selesai lewat dunia: berpindah ke sasaran, menekan interaksi, dan menyetir sungguhan bila `setir`.
func _kerjakan(d: Dictionary, setir := false) -> bool:
	var s := w.sim.s
	for i in 260:
		if s.tugas.is_empty():
			return true
		var sasaran := Tugas.sasaran(s)
		if sasaran.is_empty():
			yes(false, d.id + ": tidak ada sasaran")
			return false
		var t: Dictionary = sasaran[0]
		if t.i < 0:                                    # naik kendaraan dinas
			w.player.pos = w.grid.unstuck(t.at + Vector2(0, 34), Pemain.HALF)
			s.player_pos = w.player.pos
			_maju(0.1)
			w._mount(s.tugas.dinas)
			yes(s.active_vehicle == s.tugas.dinas, d.id + ": naik kendaraan dinas")
			if s.active_vehicle != s.tugas.dinas:
				return false
			_maju(0.1)
			continue
		var kini := Tugas.kini(s)
		var sebelum := str(s.tugas.i, kini.get("st"), kini.get("j"), kini.get("pegang"))
		if kini.k == "rute":
			if setir:
				if not _setir(t.at, t.r):
					yes(false, "%s: tidak sampai di %s" % [d.id, t.teks])
					return false
			else:
				w.player.pos = t.at
				w.player.kemudi.stop()
				s.player_pos = w.player.pos
			_maju(0.1)
		else:
			w.player.pos = t.at + Vector2(0, 6) if not w.grid.blocked(t.at + Vector2(0, 6), Pemain.HALF) else t.at
			s.player_pos = w.player.pos
			_maju(0.1)
		w.interact()
		for k in 120:
			_maju(0.1)
			if s.tugas.is_empty() or str(s.tugas.i, Tugas.kini(s).get("st"), Tugas.kini(s).get("j"), Tugas.kini(s).get("pegang")) != sebelum:
				break
		if not s.tugas.is_empty() and str(s.tugas.i, Tugas.kini(s).get("st"), Tugas.kini(s).get("j"), Tugas.kini(s).get("pegang")) == sebelum:
			yes(false, "%s: %s tidak bisa dikerjakan di %s (sasaran %s)" % [d.id, t.teks, t.at, w._find_target()])
			return false
	yes(false, d.id + ": tidak pernah selesai")
	return false


## Mengemudi sungguhan sampai berhenti di `ke`: mengikuti jalan di sisi kiri, bergeser kalau tertahan, seperti pemain.
func _setir(ke: Vector2, r: float) -> bool:
	var kasar := PackedVector2Array([w.player.pos])
	var j := w.traffic.jalan
	var awal: Vector2 = j.dekat(w.player.pos, true).titik
	if awal.distance_to(w.player.pos) > 90.0:          # keluar dari halaman dulu
		kasar.append_array(w.grid.path(w.player.pos, awal))
	kasar.append_array(j.rute(w.player.pos, ke, true))
	if kasar[-1].distance_to(ke) > 90.0:
		kasar.append_array(w.grid.path(kasar[-1], ke))
	var l := PackedVector2Array()
	for i in range(1, kasar.size()):
		var n := maxi(1, int(kasar[i - 1].distance_to(kasar[i]) / 36.0))
		for k in n:
			l.append(kasar[i - 1].lerp(kasar[i], (k + 1.0) / n))
	var at := 0
	var geser: Array[float] = [12.0, 0.0, -14.0, 24.0, -26.0, 6.0]
	var g := 0
	var macet := 0
	var lama := w.player.pos
	for i in 12000:
		while at < l.size() - 1 and w.player.pos.distance_to(l[at]) < 62.0:
			at += 1
		if w.player.pos.distance_to(ke) < r * 0.75:
			for k in 60:
				w.player.tick(0.05, Vector2.ZERO, false)
				if w.player.speed_now < 5.0: break
			return w.player.pos.distance_to(ke) < r
		var u := (l[at] - l[maxi(0, at - 1)]).normalized()
		var arah := l[at] + Vector2(u.y, -u.x) * geser[g] - w.player.pos
		var rem := w.player.speed_now * w.player.speed_now / 500.0 + 24.0
		if w.player.speed_now > 60.0 and w.player.pos.distance_to(ke) < rem:
			arah = Vector2.ZERO                            # mengerem sebelum perhentian
		w.player.tick(0.05, arah.normalized() if macet < 2 or i % 60 > 14 else -arah.normalized(), false)
		w.sim.s.player_pos = w.player.pos
		w.view = Rect2(w.player.pos - Vector2(320, 180), Vector2(640, 360))
		w.traffic.tick(0.05, w.view)
		if i % 30 == 29:
			if w.player.pos.distance_to(lama) < 12.0:
				macet += 1
				g = (g + 1) % geser.size()
			else:
				macet = 0
			lama = w.player.pos
			if macet >= 14:
				print("      macet di ", w.player.pos.round(), " menuju ", l[at].round(), " tujuan ", ke.round())
				return false
	return false


func uji_semua_pekerjaan() -> bool:
	await _dunia(9.0, true)
	var s := w.sim.s
	for d in Db.jobs:
		for i in d.giliran.size():
			_siap(d, i)
			var uang := s.money
			var percaya := Hubungan.percaya(s, d.bos)
			eq(Kerja.mulai(w.sim, d.id), "", "%s/%d mulai" % [d.id, i])
			if d.get("seragam", "") != "":
				yes(w.player.body.material != null, d.id + ": memakai seragam")
			var energi := s.energy
			if not await _kerjakan(d):
				w.sim.s.tugas.id = "uji:x" if not s.tugas.is_empty() else ""
				Tugas.batal(w.sim)
				continue
			eq(int(s.kerja[d.id].n), i + 1, d.id + ": tercatat")
			eq(int(s.kerja[d.id].hari), s.day, d.id + ": harinya tercatat")
			yes(s.money > uang + int(d.upah) * 0.7, "%s: dibayar %d" % [d.id, s.money - uang])
			yes(Hubungan.percaya(s, d.bos) > percaya or percaya >= 99.0, d.id + ": makin dipercaya")
			yes(s.energy < energi, d.id + ": menguras tenaga")
			yes(s.energy > 5.0, "%s: tenaga masih cukup untuk pulang, %d" % [d.id, s.energy])
			yes(s.garasi() == s.vehicles.keys() and s.active_vehicle == "" and w.player.vehicle == "", d.id + ": kendaraan dinas kembali")
			yes(not w.grid.blocked(w.player.pos, Pemain.HALF), d.id + ": pemain tidak terjepit")
			eq(Kerja.tutup(s, d.id), Db.t("Sudah bekerja di sini hari ini") if s.hour < d.jam[1] else Kerja.tutup(s, d.id), d.id + ": sekali sehari")
	return true


func uji_menyetir() -> bool:
	await _dunia(9.0, true)
	for id in ["sopir", "angkot", "kurir", "penambang"]:
		var d := Kerja.def(id)
		for i in d.giliran.size():
			_siap(d, i)
			eq(Kerja.mulai(w.sim, id), "", id + " mulai")
			var ok_ := await _kerjakan(d, true)
			yes(ok_, "%s/%d selesai dengan menyetir sungguhan" % [id, i])
			if not ok_ and not w.sim.s.tugas.is_empty():
				w.sim.s.tugas.id = "uji:x"
				Tugas.batal(w.sim)
	return true


func uji_simpan_di_tengah() -> bool:
	await _dunia(9.0, true)
	var d := Kerja.def("kurir")
	_siap(d)
	eq(Kerja.mulai(w.sim, "kurir"), "", "mulai")
	while Tugas.kini(w.sim.s).k != "rute":
		var k := Tugas.kini(w.sim.s)
		if k.k == "gim": Tugas.nilai_gim(w.sim, 80.0)
		else: Tugas.tandai(w.sim, Tugas.sasaran(w.sim.s)[0].i)
	var dinas: String = w.sim.s.tugas.dinas
	yes(w.sim.s.vehicles.has(dinas), "kendaraan dinas tersedia")
	var b: GameState = SaveCodec.decode(SaveCodec.encode(w.sim.s)).state
	yes(b.tugas.get("id", "") == "kerja:kurir", "tugas ikut tersimpan")
	yes(b.vehicles.has(dinas), "kendaraan dinas ikut tersimpan")
	eq(Tugas.sasaran(b).size(), Tugas.sasaran(w.sim.s).size(), "sasarannya sama")
	# simpanan yang rusak atau dari versi lain tidak membuat permainan macet
	var r: Dictionary = JSON.parse_string(JSON.stringify(w.sim.s.to_dict()))
	r.tugas.id = "kerja:tidak_ada"
	var c := SaveCodec.from_dict(r)
	yes(c.tugas.is_empty() and not c.vehicles.has(dinas), "tugas yang tidak dikenal dibuang beserta kendaraannya")
	# lanjutkan di dunia baru
	w.queue_free()
	await get_tree().process_frame
	var g := Sim.new(b)
	w = World.new()
	add_child(w)
	w.setup(g)
	w.set_process(false)
	w.minta.connect(func(k: String, _id: String): if k == "gim": Tugas.nilai_gim(w.sim, 90.0))
	eq(w.traffic.per_id["kopdes"].st, "pinjam", "mobil koperasi masih dipinjam setelah dimuat")
	yes(w.parked.has(dinas), "kendaraan dinas terparkir di dunia baru")
	yes(await _kerjakan(d), "bisa diselesaikan setelah dimuat")
	yes(w.traffic.per_id["kopdes"].st != "pinjam", "mobil koperasi dikembalikan")
	return true


func uji_ditinggal() -> bool:
	await _dunia(9.0, true)
	var s := w.sim.s
	var d := Kerja.def("sopir")
	_siap(d)
	eq(Kerja.mulai(w.sim, "sopir"), "", "mulai")
	eq(Kerja.tutup(s, "petani"), Db.t("Selesaikan dulu pekerjaan yang sedang berjalan."), "satu pekerjaan dalam satu waktu")
	while Tugas.kini(s).k != "rute":
		var k := Tugas.kini(s)
		if k.k == "gim": Tugas.nilai_gim(w.sim, 80.0)
		else: Tugas.tandai(w.sim, Tugas.sasaran(s)[0].i)
	w.player.pos = Vector2(s.vehicles.d_truk.x, s.vehicles.d_truk.y)
	w._mount("d_truk")
	eq(s.active_vehicle, "d_truk", "menyetir truk perusahaan")
	yes(not "d_truk" in s.garasi(), "bukan milik pemain")
	var percaya := Hubungan.percaya(s, d.bos)
	var uang := s.money
	Tugas.batal(w.sim)
	yes(s.tugas.is_empty() and s.active_vehicle == "" and w.player.vehicle == "", "turun dan selesai")
	yes(not s.vehicles.has("d_truk") and not w.parked.has("d_truk"), "truk kembali")
	eq(s.money, uang, "tanpa upah")
	yes(Hubungan.percaya(s, d.bos) < percaya, "kepercayaan turun")
	_mampu(w.sim)
	eq(Kerja.tutup(s, "sopir"), Db.t("Sudah bekerja di sini hari ini"), "tidak bisa mengulang hari ini")
	# lupa menyelesaikan sampai berganti hari
	_siap(Kerja.def("petani"))
	eq(Kerja.mulai(w.sim, "petani"), "", "mulai lagi")
	w.sim.sleep(false, "rumah")
	yes(s.tugas.is_empty(), "berganti hari mengakhiri giliran")
	yes(w.sim.report.kabar.any(func(k): return str(k).contains(Kerja.def("petani").nama)), "disebut di laporan pagi")
	return true


func uji_tingkat() -> bool:
	var g := game()
	_mampu(g)
	var s := g.s
	s.hour = 8.0
	eq(Kerja.tingkat(s, "petani"), 0, "mulai sebagai magang")
	var pertama := Kerja.upah(s, "petani")
	for i in 14:
		s.day += 1
		Kerja.selesai(g, "petani", 95.0)
	eq(Kerja.tingkat(s, "petani"), 3, "rajin dan rapi menjadi andalan")
	yes(Kerja.upah(s, "petani") >= pertama * 1.5, "upah naik")
	for i in 14:
		s.day += 1
		Kerja.selesai(g, "pedagang", 20.0)
	eq(Kerja.tingkat(s, "pedagang"), 0, "asal-asalan tidak naik tingkat")
	# syarat
	s.level = 1
	yes(Kerja.syarat(s, "sopir") != "", "sopir perlu pengalaman")
	s.level = 12
	s.reputation = 5.0
	yes(Kerja.syarat(s, "polisi") != "", "membantu polisi perlu nama baik")
	s.reputation = 80.0
	s.hour = 3.0
	yes(Kerja.tutup(s, "petani") != "", "dini hari belum ada kerja")
	s.hour = 8.0
	s.energy = 3.0
	yes(Kerja.tutup(s, "petani") != "", "perlu tenaga")
	return true
