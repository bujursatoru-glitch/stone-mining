extends DasarUji
## Uji lalu lintas: lajur, lampu merah, jarak aman, tugas kendaraan, penumpang, kendaraan pribadi, dan panggilan darurat.

var w: World


func _dunia(jam: float, jembatan := true, hari := 2) -> World:
	if w != null:
		w.queue_free()
		await get_tree().process_frame
	seed(int(OS.get_environment("BENIH")) if OS.has_environment("BENIH") else 11)
	var g := game(3)
	g.s.flags["jembatan"] = jembatan
	g.s.day = hari
	g.s.hour = jam
	w = World.new()
	add_child(w)
	w.setup(g)
	w.set_process(false)
	w.player.visible = false
	_lihat(Vector2(-9000, -9000))
	return w


func _lihat(at: Vector2) -> void:
	w.view = Rect2(at - Vector2(320, 180), Vector2(640, 360))


func _jalan(detik: float, tiap := Callable(), dt := 0.05) -> void:
	for i in int(detik / dt):
		w.sim.advance(dt)
		w._t += dt
		w.penduduk.tick(dt, w.view, true)
		w.traffic.tick(dt, w.view)
		if tiap.is_valid() and tiap.call(dt) == true:
			return


func uji_lajur() -> bool:
	var g := WorldGrid.new()
	g.open_bridge()
	var dalam := g.bounds.grow(-20)
	var j := Jaringan.new(true)
	var buntu := 0
	var titik := 0
	var kanan := 0
	seed(5)
	for i in 120:
		var a := j.simpul[randi() % j.simpul.size()]
		var b := j.simpul[randi() % j.simpul.size()]
		var l := j.lajur(a, b, g)
		if l.size() < 2:
			continue
		for k in range(1, l.size()):
			if not dalam.has_point(l[k]):
				continue
			titik += 1
			if g.blocked(l[k], Vector2(10, 7)):
				buntu += 1
				if OS.has_environment("RINCI"): print("      halang ", l[k].round())
			var c := j.dekat(l[k], true, 200.0)
			if c.is_empty() or c.r.panjang < 260.0 or c.at < 130.0 or c.at > c.r.panjang - 130.0:
				continue                                   # tikungan persimpangan boleh melintasi tengah jalan
			if ((c.titik as Vector2) - l[k]).cross((l[k] - l[k - 1]).normalized()) > 2.0:
				kanan += 1
	yes(titik > 2000, "cukup titik lintasan: %d" % titik)
	yes(buntu < titik * 0.004, "lintasan kendaraan tidak menabrak benda: %d dari %d" % [buntu, titik])
	yes(kanan <= 2, "selalu di lajur kiri: %d" % kanan)
	return true


func uji_lampu_merah() -> bool:
	await _dunia(8.0)
	var langgar := [0, 0]
	for c in [Vector2(5888, 1504), Vector2(6784, 1952)]:
		_lihat(c)
		var lama := {}
		_jalan(80.0, func(_d):
			for m in w.traffic.tampak:
				if m.st == "jalan":
					for l in m.lampu:
						var k := "%s:%d:%d" % [m.id, int(l[0]), int(m.jarak[-1])]
						if lama.has(k) and lama[k] < l[0] + 4.0 and m.at >= l[0] + 4.0:
							langgar[1] += 1
							if Lalin.hijau(w._t, l[1]) == 0 and m.v > 8.0: langgar[0] += 1
						lama[k] = m.at
			return false)
	yes(langgar[1] >= 8, "cukup kendaraan lewat persimpangan: %d" % langgar[1])
	yes(langgar[0] <= 1, "tidak menerobos lampu merah: %d dari %d" % langgar)
	return true


func uji_jarak_aman() -> bool:
	await _dunia(7.0)
	var siapa := {}
	var hasil := {"pasang": 0, "tumpuk": 0, "macet": 0.0, "siapa": "", "tabrak": 0}
	for at in ["sd_gerbang", "halte_desa", "lapak", "halte", "taman", "peron", "smp_gerbang", "terminal"]:
		_lihat(Tempat.titik(at))
		var tahan := {}
		_jalan(45.0, func(d):
			var l := w.traffic.tampak.filter(func(m): return m.st == "jalan" or m.st == "singgah")
			for i in l.size():
				var m: Mobil = l[i]
				tahan[m.id] = float(tahan.get(m.id, 0.0)) + d if m.st == "jalan" and m.v < 4.0 and m.celah < 40.0 else 0.0
				if tahan[m.id] > hasil.macet:
					hasil.macet = tahan[m.id]
					hasil.siapa = "%s di %s oleh %s" % [m.id, at, m.penghalang]
				if m.st == "jalan" and m.v > 14.0 and m.nekat <= 0.0:
					for n in w.penduduk.tampak:
						if m.kotak().grow(-3).has_point(n.pos):
							hasil.tabrak += 1
							if OS.has_environment("RINCI"): print("harusnya kosong: %s v%d di %s arah %.1f celah %.0f %s | %s %s anim %s jalan %d minggir %.1f nyebrang %.1f" % [m.id, m.v, m.pos.round(), m.ang, m.celah, m.penghalang, n.id, n.pos.round(), n.anim, n.path.size(), n._minggir, n._nyebrang])
				for k in range(i + 1, l.size()):
					hasil.pasang += 1
					if m.kotak().grow(-4).intersects((l[k] as Mobil).kotak().grow(-4)):
						hasil.tumpuk += 1
						var k2 := "%s(%s)+%s(%s) %s" % [m.id, m.st, l[k].id, l[k].st, at]
						if OS.has_environment("RINCI"): siapa[k2] = siapa.get(k2, 0) + 1
			return false)
	print("    ", hasil)
	for k in siapa: print("      ", k, " ", siapa[k])
	yes(hasil.pasang > 3000, "cukup pasangan kendaraan: %d" % hasil.pasang)
	yes(hasil.tumpuk < hasil.pasang * 0.02, "kendaraan tidak bertumpuk: %d dari %d" % [hasil.tumpuk, hasil.pasang])
	yes(hasil.macet < 15.0, "tidak macet selamanya: %.1f detik, %s" % [hasil.macet, hasil.siapa])
	yes(hasil.tabrak < 12, "orang tidak dilindas: %d" % hasil.tabrak)
	return true


## Dari tempat mana pun kendaraan berangkat, rutenya mengikuti jalan sampai tujuan dan tidak memotong lahan.
func uji_rute_utuh() -> bool:
	await _dunia(9.0)
	var tepi: Array = Lalin.TEPI_PETA.values()
	var asal := tepi + [Vector2(-2874, 1450), Vector2(200, 1500), Vector2(3582, 2149), Vector2(6334, 894), Vector2(5789, 907), Vector2(-1404, 1536)]
	var m: Mobil = w.traffic.per_id["lintas1"]
	var kecil := 0
	for a: Vector2 in asal:
		for b: Vector2 in tepi:
			if a.distance_to(b) < 100.0: continue
			for arah in 4:
				m.pos = a
				m.ang = arah * PI * 0.5
				m.st = "jalan"
				if not w.traffic._berangkat(m, b, false): continue
				kecil += 1
				var jauh := 0.0
				var di := Vector2.ZERO
				var x := 0.0
				while x < m.sisa():
					var q: Vector2 = m.titik(x)[0]
					var d: float = w.traffic.jalan.dekat(q, true, 1800.0, true).jauh
					if d > jauh:
						jauh = d
						di = q
					x += 60.0
				yes(jauh < 80.0, "dari %s ke %s menghadap %d: keluar jalan sejauh %.0f di %s" % [a, b, arah, jauh, di.round()])
	yes(kecil > 60, "cukup perjalanan dicoba: %d" % kecil)
	return true


## Jalan ditutup di ujung peta: kendaraan yang melintas memilih ujung lain, bukan menerobos lahan.
func uji_ujung_tertutup() -> bool:
	await _dunia(9.0)
	var m: Mobil = w.traffic.per_id["lintas1"]
	w.traffic.jalan.bebaskan([Vector2(-3000, 1522)])
	m.pos = Lalin.TEPI_PETA.timur
	m.st = "luar"
	yes(not w.traffic._berangkat(m, Lalin.TEPI_PETA.barat, false), "ujung barat yang ditutup tidak dituju")
	yes(w.traffic._berangkat(m, Lalin.TEPI_PETA.utara, false), "ujung lain tetap terbuka")
	m.henti = ["barat"]
	w.traffic._alihkan(m)
	yes(m.henti[0] != "barat", "yang sudah di jalan dialihkan ke ujung lain: %s" % [m.henti])
	w.traffic.jalan.bebaskan([])
	return true


## Orang yang sudah lama menunggu di tepi jalan diberi jalan oleh sopir yang masih cukup jauh untuk mengerem, tetapi tidak oleh yang sudah dekat.
func uji_memberi_jalan() -> bool:
	await _dunia(9.0)
	var n: Warga = w.penduduk.per_id["bu_siti"]
	var y := 1504 - Jaringan.LAJUR.kota
	_lihat(Vector2(6420, 1504))
	_jalan(1.0)
	for e in [[150.0, true, true], [150.0, false, false], [40.0, true, false]]:      # [jarak mobil, meminta jalan, harus mengerem untuknya]
		var m: Mobil = w.traffic.per_id["motor_kota"]
		m.pos = Vector2(6420 - e[0], 1504)
		m.ang = 0.0
		m.st = "parkir"
		w.traffic._angkat(m)
		yes(w.traffic._berangkat(m, Vector2(7500, 1504), true), "berangkat")
		m.v = 110.0
		n.inside = false
		n.naik = false
		n.visible = true
		n.pos = Vector2(6420, y - 24)
		n.path = PackedVector2Array([Vector2(6420, 1504 + 62)])
		n._nyebrang = 3.0 if e[1] else -1.0
		if not n in w.penduduk.tampak: w.penduduk.tampak.append(n)
		m.pos.y = y
		w.traffic._lihat(m)
		eq(m.penghalang == "orang" and m.orang == n and m.celah < 400.0, e[2], "mobil %d px, meminta %s" % [e[0], e[1]])
		eq(n.sebrang().y > n.pos.y + 10.0, e[1], "titik yang dituju ada di lajur")
	# meminta jalan hanya sesudah menunggu, dan tidak terus-menerus
	n._nyebrang = -4.0
	n._tunggu = 0.0
	eq([n._tunggu > Warga.SABAR, Warga.SABAR > 0.8], [false, true], "tidak langsung melompat ke jalan")
	return true


func uji_pemain_di_jalan() -> bool:
	await _dunia(9.0)
	w.player.visible = true
	var m: Mobil = w.traffic.per_id["motor_kota"]
	_jalan(1.0)
	m.pos = Vector2(6000, 1504)
	m.st = "parkir"
	w.traffic._angkat(m)
	yes(w.traffic._berangkat(m, Vector2(7500, 1504), true), "berangkat ke timur")
	w.player.pos = Vector2(6420, 1504 - Jaringan.LAJUR.kota)
	_lihat(Vector2(6420, 1504))
	_jalan(4.6)
	yes(m.v < 3.0 and m.pos.x > 6330.0 and m.pos.x < 6400.0, "berhenti di belakang pemain: x %.0f laju %.0f" % [m.pos.x, m.v])
	eq(m.penghalang, "pemain", "tahu siapa yang di depan")
	var lama := w.player.pos
	w.player.pos = w.traffic.halangi(lama, m.pos, w.player.half)
	yes(not m.kotak().intersects(Rect2(w.player.pos - w.player.half, w.player.half * 2.0)), "pemain tidak menembus kendaraan")
	w.player.pos = Vector2(6420, 1504 - Jaringan.LAJUR.kota)
	var sentuh := [0]
	_jalan(9.0, func(_d):
		if m.kotak().intersects(Rect2(w.player.pos - w.player.half, w.player.half * 2.0)): sentuh[0] += 1
		return false)
	yes(m.pos.x > 6540.0, "memutari pemain yang diam: x %.0f" % m.pos.x)
	eq(sentuh[0], 0, "tanpa menyentuhnya")
	return true


## Truk yang sudah menepi untuk iring-iringan bertemu pemain di tepi jalan desa: ia mencari celah lain, dan yang di belakangnya ikut jalan lagi.
func uji_pemain_menutup_tepi_jalan() -> bool:
	await _dunia(9.0)
	w.player.visible = true
	for di: Vector2 in [Vector2(1052, 1468), Vector2(1052, 1478), Vector2(1052, 1490)]:
		w.player.pos = di
		_lihat(di)
		_jalan(1.0)
		var rombongan: Array = [w.traffic.per_id["truk_riski"], w.traffic.per_id["pickup_joko"]]
		for i in 2:
			var m: Mobil = rombongan[i]
			m.pos = Vector2(900 - 130 * i, 1500)
			m.ang = 0.0
			m.st = "parkir"
			w.traffic._angkat(m)
			yes(w.traffic._berangkat(m, Vector2(2300, 1500), true), "berangkat ke timur")
			m.salip = -13.0
			m.mau_salip = -13.0
			m.salip_sampai = m.at + 900.0
		var sampai := [-1.0, -1.0]
		var sentuh := [0]
		var t := [0.0]
		_jalan(45.0, func(d):
			t[0] += d
			w.player.pos = di
			for i in 2:
				if sampai[i] < 0.0 and rombongan[i].pos.x > 1130.0: sampai[i] = t[0]
				var m: Mobil = rombongan[i]
				if absf((di - m.pos).dot(m.depan())) < m.badan.x - 3.0 and absf((di - m.pos).cross(m.depan())) < m.badan.y - 1.0:
					sentuh[0] += 1
					if OS.has_environment("RINCI"): print("harusnya kosong: %s %s arah %.2f v%d salip %.0f/%.0f celah %.0f %s nekat %.1f tahan %.1f" % [rombongan[i].id, rombongan[i].pos.round(), rombongan[i].ang, rombongan[i].v, rombongan[i].salip, rombongan[i].mau_salip, rombongan[i].celah, rombongan[i].penghalang, rombongan[i].nekat, rombongan[i].tahan])
			return sampai[0] > 0.0 and sampai[1] > 0.0)
		yes(sampai[0] > 0.0 and sampai[1] > 0.0, "keduanya lewat walau pemain diam di %s: %s detik" % [di, sampai])
		eq(sentuh[0], 0, "tanpa melindas pemain di %s" % di)
		for m in rombongan: w.traffic._ke_parkir(m)
	return true


## Pemain berdiri di lajur lawan, tepat di depan motor yang sedang menyalip: motornya kembali ke lajurnya, tidak menunggu selamanya.
func uji_menyalip_bertemu_pemain() -> bool:
	await _dunia(9.0)
	w.player.visible = true
	var m: Mobil = w.traffic.per_id["motor_kota"]
	_jalan(1.0)
	m.pos = Vector2(6000, 1504)
	m.st = "parkir"
	w.traffic._angkat(m)
	w.traffic._berangkat(m, Vector2(7500, 1504), true)
	_lihat(Vector2(6200, 1504))
	_jalan(1.4)
	m.mau_salip = 36.0
	m.salip = 36.0
	m.salip_sampai = m.at + 400.0
	_jalan(0.2)
	var q := m.pos + m.depan() * (m.badan.x + 22.0)
	w.player.pos = q
	_lihat(q)
	m.v = 0.0
	_jalan(1.0)
	yes(m.v < 6.0 and m.penghalang == "pemain", "berhenti dulu di depan pemain: laju %.0f" % m.v)
	_jalan(7.0)
	yes(m.pos.x > q.x + 60.0, "lalu lewat dari lajurnya sendiri: x %.0f, pemain %.0f, salip %.0f" % [m.pos.x, q.x, m.salip])
	return true


## Tombol interaksi: pintu di depan pemain menang atas angkot yang kebetulan berhenti di belakangnya. Di halte, atau sesudah disetop, angkotnya yang menang.
func uji_pintu_atau_angkot() -> bool:
	await _dunia(9.2)
	w.player.visible = true
	var m: Mobil = w.traffic.per_id["angkot_desa"]
	m.st = "singgah"
	m.node.visible = true
	m.sela = false
	if not m in w.traffic.tampak: w.traffic.tampak.append(m)
	w.penduduk.tampak.clear()
	w.player.pos = Vector2(Db.map.tempat.rumah[0], Db.map.tempat.rumah[1] - 6)
	for x in [-40, 0, 40]:
		m.pos = w.player.pos + Vector2(x, 42)
		w.player.face(Vector2.UP, true)
		eq(w._find_target().get("id"), "rumah", "menghadap pintu, angkot di belakang (%d)" % x)
		w.player.face(Vector2.DOWN, true)
		eq(w._find_target().get("id"), "angkot_desa", "menghadap angkotnya (%d)" % x)
	w.player.face(Vector2.UP, true)
	m.sela = true
	eq(w._find_target().get("id"), "angkot_desa", "yang disetop pemain tetap didahulukan")
	m.sela = false
	w.player.pos = w.grid.unstuck(Tempat.titik("halte_desa") + Vector2(0, 6), Pemain.HALF)
	m.pos = w.player.pos + Vector2(10, 40)
	eq(w._find_target().get("id"), "angkot_desa", "di halte, busnya didahulukan daripada papan halte")
	return true



## Sesudah tidur atau memuat, kendaraan yang bertumpuk di halte hanya bergeser sedikit, tidak terlempar ke rute lamanya.
func uji_halte_tidak_terlempar() -> bool:
	await _dunia(9.0)
	var t := w.traffic
	var a: Mobil = t.per_id["angkot_desa"]
	var b: Mobil = t.per_id["ojek"]
	_jalan(90.0, func(_dt): return a.st == "jalan" and a.at > 700.0)          # menempuh rute dulu supaya punya jejak perjalanan
	yes(a.line.size() > 1, "angkotnya sempat berjalan")
	t.atur_ulang()
	a.st = "singgah"
	a.wait = 12.0
	b.st = "singgah"
	b.wait = 12.0
	b.pos = a.pos + Vector2(6, 0)
	b.ang = a.ang
	a.lekat = 0.0
	b.lekat = 0.0
	var dari := a.pos
	_lihat(dari)
	_jalan(0.5)
	yes(a.pos.distance_to(dari) < 400.0 and b.pos.distance_to(dari) < 400.0, "tetap di haltenya, bergeser %.0f dan %.0f" % [a.pos.distance_to(dari), b.pos.distance_to(dari)])
	return true


## Halte di depan kantor kabupaten saat halamannya dipakai aksi damai: angkutan berhenti di lajurnya, tidak masuk ke barisan warga.
func uji_halte_saat_acara() -> bool:
	await _dunia(9.2)
	var s := w.sim.s
	Suara.jadwalkan(s, "tambang")
	s.acara["hari"] = -1
	s.agenda.clear()
	Acara.jadwalkan(s, "aksi_kota", s.day)
	Acara.hari(s)
	w.dekor.segarkan()
	var sela := {}
	for ada in [false, true]:
		s.hour = 9.4 if ada else 7.0
		var m: Mobil = w.traffic.per_id["bus"]
		m.pos = Vector2(4000, 1472)
		m.ang = 0.0
		m.ke = 1
		yes(w.traffic._berangkat(m, Tempat.titik("kantor_kab"), true), "busnya punya jalan ke halte")
		sela[ada] = m.line[-1].y
	yes(sela[true] - sela[false] > 12.0, "di depan acara busnya berhenti di lajur (%s)" % sela)
	for b in Acara.benda(s):
		yes(absf(b.at.x - 4301.0) > 60.0 or b.at.y < sela[true] - 13.0, "badan busnya tidak menyentuh %s" % b.gbr)
	return true


func uji_mbg_dan_bus() -> bool:
	for buka in [false, true]:
		await _dunia(7.4, buka)
		var m: Mobil = w.traffic.per_id["mbg"]
		eq(m.st, "parkir", "mobil MBG menunggu di dapur")
		var singgah := []
		var orang := {}
		_jalan(215.0 if buka else 145.0, func(_d):
			if m.st == "singgah" and m.ke >= 0 and (singgah.is_empty() or singgah[-1] != m.henti[m.ke]): singgah.append(m.henti[m.ke])
			for n in m.penumpang: orang[n.id] = true
			return false, 0.1)
		eq(singgah, ["sd_gerbang", "smp_gerbang", "sma_gerbang"] if buka else ["sd_gerbang", "puskesmas", "balai"], "mobil MBG mengantar ke semua sekolah")
		eq(m.st, "parkir", "mobil MBG kembali ke dapur")
		yes(orang.has("pak_slamet") and orang.has("mbak_fitri"), "sopir dan petugas ikut: %s" % [orang.keys()])
		yes(not w.penduduk.per_id["pak_slamet"].naik, "sopirnya sudah turun")
	await _dunia(5.0, true)
	var bus: Mobil = w.traffic.per_id["bus_sekolah"]
	var naik := {}
	_jalan(130.0, func(_d):
		for n in bus.penumpang: naik[n.id] = w.sim.s.hour
		return false, 0.1)
	yes(naik.has("rafi") and naik.has("siti_z"), "murid dari seberang naik bus sekolah: %s" % [naik.keys()])
	for id in ["rafi", "siti_z"]:
		var n: Warga = w.penduduk.per_id[id]
		yes(not n.naik and Tempat.timur(n.pos), "%s sudah turun di sekolah" % id)
	return true


func uji_kendaraan_pribadi() -> bool:
	await _dunia(12.2)
	var n: Warga = w.penduduk.per_id["bian"]
	var m: Mobil = w.traffic.per_id["w:bian"]
	yes(m.st == "parkir" and m.pos.distance_to(n.pos) < 700.0, "mobil Bian terparkir di dekat rumahnya: %.0f" % m.pos.distance_to(n.pos))
	var naik := [false]
	_jalan(160.0, func(_d):
		if n.naik: naik[0] = true
		return naik[0] and not n.naik and m.st == "parkir")
	yes(naik[0], "Bian bepergian dengan mobilnya")
	yes(m.st == "parkir" and m.pos.distance_to(n.home) < 700.0, "mobilnya terparkir di dekat tujuan")
	yes(w.grid.blocked(m.pos, Vector2(4, 4)), "mobil terparkir tidak bisa ditembus")
	return true


## Yang parkir tidak menempati tepi jalan di depan halte: angkot yang singgah tidak pernah berhenti di atas sepeda orang.
## Kendaraan yang parkir atau tenda acara yang didirikan tepat di tempat pemain tidak mengurungnya, berjalan kaki maupun di atas motor.
func uji_pemain_tidak_terkurung() -> bool:
	await _dunia(19.3)
	var s := w.sim.s
	var ramai := [0, s.day]                            # malam dengan benda acara terbanyak, misalnya pasar malam
	for h in range(s.day, s.day + 8):
		s.day = h
		var n: int = Dekor.daftar(s).filter(func(b): return b.get("padat", Vector2.ZERO) != Vector2.ZERO).size()
		if n > ramai[0]: ramai = [n, h]
	s.day = ramai[1]
	w.dekor.segarkan()
	if not s.vehicles.has("motor"): s.vehicles["motor"] = {"bbm": 5.0, "kondisi": 90.0}
	var mobil: Array = w.traffic.cars.filter(func(m): return m.st == "parkir" and m.solid.size != Vector2.ZERO and not m.def.has("sungai")).slice(0, 12)
	yes(mobil.size() >= 6, "%d kendaraan parkir diperiksa" % mobil.size())
	for naik in ["", "motor"]:
		for m in mobil:
			w.player.mount("")
			w.traffic._angkat(m)
			w.player.pos = w.grid.unstuck(m.pos, w.player.half)
			if naik != "":
				s.vehicles.motor.erase("x")
				eq(w.player.mount(naik), "", "naik motor")
			w.player.pos = m.pos
			w.traffic._parkirkan(m)
			yes(not w.grid.blocked(w.player.pos, w.player.half), "%s parkir di atas pemain%s: pemain tetap bebas" % [m.id, " bermotor" if naik != "" else ""])
		w.player.mount("")
		var padat: Array = w.dekor.isi.keys().filter(func(k): return w.dekor.isi[k].padat.size != Vector2.ZERO).slice(0, 12)
		yes(padat.size() >= 3, "%d benda acara diperiksa" % padat.size())
		for k in padat:
			var at: Vector2 = w.dekor.isi[k].padat.get_center()
			w.dekor._buang(k)
			w.player.pos = w.grid.unstuck(at, w.player.half)
			if naik != "":
				s.vehicles.motor.erase("x")
				w.player.mount(naik)
			w.player.pos = at
			w.dekor.segarkan()
			yes(w.dekor.isi.has(k) and not w.grid.blocked(w.player.pos, w.player.half), "%s didirikan di tempat pemain%s: pemain tetap bebas" % [k, " bermotor" if naik != "" else ""])
			w.player.mount("")
	return true


func uji_parkir_menjauhi_halte() -> bool:
	await _dunia(7.6)
	w.sim.s.day = 15                                   # Senin, petani berjualan di los pasar
	w.penduduk.atur_ulang()
	w.view = Rect2(Tempat.titik("los_desa") - Vector2(420, 220), Vector2(840, 440))
	var parkir := {}
	var singgah := {}
	var tumpuk := {}
	_jalan(110.0, func(_d):
		w.sim.s.weather = "cerah"
		for m: Mobil in w.traffic.cars:
			if m.st == "parkir" and w.view.has_point(m.pos): parkir[m.id] = true
			if m.st != "singgah": continue
			if w.view.has_point(m.pos): singgah[m.id] = true
			for o: Mobil in w.traffic.cars:
				if o != m and o.st == "parkir" and m.kotak().grow(-4).intersects(o.kotak().grow(-4)):
					tumpuk["%s di atas %s (%s)" % [m.id, o.id, m.pos.round()]] = true
		return false)
	yes(parkir.has("w:pak_karto"), "sepeda petani terparkir di dekat los: %s" % [parkir.keys()])
	yes(not singgah.is_empty(), "ada kendaraan yang singgah: %s" % [singgah.keys()])
	yes(tumpuk.is_empty(), "tidak ada yang singgah di atas kendaraan parkir: %s" % [tumpuk.keys()])
	return true


## Tempat parkir harus bisa dimasuki dari jalan: bukan di balik pagar sekolah, walaupun halamannya kosong.
func uji_parkir_tidak_di_balik_pagar() -> bool:
	await _dunia(7.4)
	for e in [["smp_gerbang", 2], ["sma_gerbang", 2], ["sd_gerbang", 2], ["kantor_kab", 3]]:
		var dapat := 0
		for id in ["w:pak_rudi", "w:bang_ari", "w:koh_acin", "w:om_gatot", "w:pak_jamal", "w:laila", "w:bu_ratna", "w:bian"]:      # makin banyak yang datang, makin jauh dari gerbang
			var m: Mobil = w.traffic.per_id[id]
			w.traffic._angkat(m)
			m.st = "luar"
			var x := w.traffic.cari_tepi(Tempat.titik(e[0]), m)
			if x.is_empty():
				continue                                   # tepi jalannya penuh: ia berjalan kaki saja
			dapat += 1
			var q: Vector2 = w.traffic.jalan.dekat(x.pos, true).titik
			for i in 40: q = w.grid.slide(q, Vector2(6, 4), (x.pos - q).limit_length(4.0))
			yes(q.distance_to(x.pos) < 8.0, "%s: %s di %s bisa didatangi langsung dari jalan (kurang %.0f px)" % [e[0], id, x.pos.round(), q.distance_to(x.pos)])
			m.pos = x.pos
			m.ang = x.ang
			w.traffic._parkirkan(m)
		yes(dapat >= e[1], "%s: cukup tempat untuk %d kendaraan" % [e[0], dapat])
	return true


func uji_panggilan_darurat() -> bool:
	await _dunia(10.0)
	var tiba := [0.0, null]
	var t0 := w._t
	yes(w.traffic.kirim("damkar", Tempat.titik("alun_alun"), "damkar", func(m): tiba[0] = w._t - t0; tiba[1] = m), "pemadam berangkat")
	yes(not w.traffic.kirim("damkar", Tempat.titik("sma"), "damkar"), "tidak bisa dipanggil dua kali")
	_lihat(Tempat.titik("damkar"))
	_jalan(3.0)
	var m: Mobil = w.traffic.per_id["damkar"]
	eq(m.st, "jalan", "langsung jalan")
	yes(m.sirene == "damkar", "sirene menyala")
	_lihat(Tempat.titik("alun_alun"))
	_jalan(60.0, func(_d): return tiba[0] > 0.0)
	yes(tiba[0] > 5.0 and tiba[0] < 45.0, "tiba dalam %.0f detik" % tiba[0])
	yes(m.pos.distance_to(Tempat.titik("alun_alun")) < 420.0, "berhenti dekat lokasi")
	_jalan(4.0)
	eq(m.st, "singgah", "menunggu di lokasi")
	w.traffic.bubarkan("damkar")
	_jalan(60.0, func(_d): return m.st == "parkir")
	yes(m.st == "parkir" and m.pos.distance_to(m.pulang) < 4.0, "kembali ke pos")
	eq(w.traffic.pinjam("mbg").st, "pinjam", "mobil dinas bisa dipinjam")
	_jalan(2.0)
	eq(w.traffic.per_id["mbg"].st, "pinjam", "tidak jalan sendiri saat dipinjam")
	w.traffic.kembalikan("mbg")
	eq(w.traffic.per_id["mbg"].st, "parkir", "kembali terparkir")
	return true


func uji_beban() -> bool:
	await _dunia(7.4)
	_lihat(Vector2(5888, 1504))
	var top := 0
	var jumlah := 0
	for i in 600:
		w._t += 1.0 / 60.0
		w.penduduk.tick(1.0 / 60.0, w.view, true)
		var a := Time.get_ticks_usec()
		w.traffic.tick(1.0 / 60.0, w.view)
		a = Time.get_ticks_usec() - a
		top = maxi(top, a)
		jumlah += a
	print("    lalu lintas rata-rata %.0f us, puncak %d us, %d kendaraan" % [jumlah / 600.0, top, w.traffic.cars.size()])
	yes(jumlah / 600.0 < 900.0, "ringan per bingkai: %.0f us" % (jumlah / 600.0))
	w.queue_free()
	await get_tree().process_frame
	return true


func _naik_sampai(syarat: Callable, detik: float) -> bool:
	var ok := false
	for i in int(detik / 0.05):
		_lihat(w.player.pos)
		w.sim.advance(0.05)
		w._t += 0.05
		w.penduduk.tick(0.05, w.view, true)
		w.traffic.tick(0.05, w.view)
		w.tumpang.tick(0.05)
		if syarat.call():
			ok = true
			break
	return ok


func uji_menumpang() -> bool:
	for e in [["angkot_desa", 8.0], ["angkot", 8.0], ["angkot2", 9.0], ["bus", 7.0], ["ojek", 9.0]]:
		var id: String = e[0]
		await _dunia(e[1])
		var s := w.sim.s
		var m: Mobil = w.traffic.per_id[id]
		w.player.visible = true
		_jalan(90.0, func(_d):
			_lihat(m.pos)
			return m.st == "singgah" and m.ke >= 0)
		yes(m.st == "singgah", id + " berhenti di suatu tempat")
		w.player.pos = w.traffic._samping(m)
		_jalan(0.1)
		var t: Array = w.tumpang.sasaran().filter(func(x): return x.id == id)
		yes(t.size() == 1 and not t[0].get("setop", false) and w._find_target().get("jenis", "") == "umum", id + " bisa dinaiki dari trotoar")
		var l := w.tumpang.daftar(m)
		yes(l.size() >= 3, "%s: %d tujuan" % [id, l.size()])
		for x in l:
			yes(x.nama != "" and x.nama != "Rumah Warga" and x.ongkos >= 3000 and x.ongkos <= 30000, "%s ke %s ongkos %d" % [id, x.nama, x.ongkos])
		var uang := s.money
		var ke: Dictionary = l[1]
		eq(w.tumpang.naik(m, ke.id), "", id + " naik ke " + ke.id)
		eq(s.money, uang - int(ke.ongkos), id + " ongkosnya dibayar")
		yes(not w.player.visible and w._find_target().jenis == "tumpang" and w._find_target(true).jenis == "lewati", id + " pilihan selama menumpang")
		var jam := w.tumpang.sisa_jam()
		yes(jam > 0.1 and jam < 5.0, "%s perkiraan %.2f jam" % [id, jam])
		var mulai := s.hour
		var macet := [0.0, m.pos]
		yes(_naik_sampai(func():
			if m.pos.distance_to(macet[1]) > 30.0: macet[1] = m.pos
			macet[0] += 0.05
			if OS.has_environment("JEJAK") and fmod(macet[0], 8.0) < 0.05: print("        %3d dtk %s %s v %d sisa %d ke %s seg %d celah %.0f antre %s tunggu %.1f" % [macet[0], m.st, m.pos.round(), m.v, m.sisa(), m.henti[m.ke] if m.ke >= 0 else "-", m.seg, m.celah, m.antre, m.wait])
			return w.tumpang.m == null, 260.0), "%s sampai di %s, sekarang %s %s, v %d, tunggu %.1f, sisa %d, ke %s dari %s, terakhir bergerak di %s" % [id, ke.id, m.st, m.pos, m.v, m.wait, m.sisa(), m.ke, m.henti, macet[1]])
		yes(w.player.pos.distance_to(ke.at) < 460.0 and w.player.visible and not w.grid.blocked(w.player.pos, Pemain.HALF), "%s turun dekat %s, %d px" % [id, ke.id, w.player.pos.distance_to(ke.at)])
		if OS.has_environment("RINCI"): print("      %s ke %s: perkiraan %.2f jam, sebenarnya %.2f jam" % [id, ke.id, jam, s.hour - mulai])
		if id == "ojek":
			_naik_sampai(func(): return m.perintah.is_empty() and m.ke >= 0, 5.0)
			w._later.map(func(x): x[1].call())
			w._later.clear()
			yes(m.perintah.is_empty(), "ojek bebas lagi")
			continue
		# minta berhenti di tengah jalan, kendaraannya tetap meneruskan trayek
		_naik_sampai(func(): return m.st == "jalan" and m.v > 30.0, 60.0)
		_naik_sampai(func(): return m.st == "singgah", 120.0)
		var jauh: Dictionary = w.tumpang.daftar(m)[-1]
		eq(w.tumpang.naik(m, jauh.id), "", id + " naik lagi")
		yes(_naik_sampai(func(): return m.st == "jalan" and m.sisa() > 420.0 and m.v > 40.0, 200.0), "%s melaju dengan penumpang: %s, v %d, sisa %d, ke %s, tujuan %s, menumpang %s" % [id, m.st, m.v, m.sisa(), m.ke, jauh.id, w.tumpang.m != null])
		var arah := m.ke
		w.tumpang.minta_berhenti()
		yes(w.tumpang.kiri, id + " mendengar permintaan berhenti")
		yes(_naik_sampai(func(): return w.tumpang.m == null, 14.0), id + " menepi begitu diminta")
		yes(w.player.visible and w.traffic.jalan.luar_lajur(w.player.pos).distance_to(w.player.pos) < 12.0, "%s turun di tepi jalan, bukan di lajur" % id)
		_naik_sampai(func(): return m.st == "jalan" and m.v > 20.0, 30.0)
		yes(m.ke == arah and not m.sela, "%s meneruskan ke singgahan yang sama, %d %d" % [id, m.ke, arah])
		# menyetop yang sedang lewat
		yes(_naik_sampai(func(): return m.st == "jalan" and m.sisa() > 420.0 and m.v > 40.0, 200.0), id + " melaju lagi")
		w.player.pos = w.grid.unstuck(w.traffic.jalan.luar_lajur(m.titik(m.at + 110.0)[0] + m.depan().rotated(-PI * 0.5) * 30.0), Pemain.HALF)
		t = w.tumpang.sasaran().filter(func(x): return x.id == id)
		yes(t.size() == 1 and t[0].get("setop", false), "%s bisa disetop dari tepi jalan: %s, %s, sisa %d, jarak %d, tampak %s" % [id, m.st, t, m.sisa(), m.pos.distance_to(w.player.pos), m in w.traffic.tampak])
		yes(w.traffic.setop(m), id + " mau berhenti")
		yes(_naik_sampai(func(): return m.st == "singgah", 10.0) and m.pos.distance_to(w.player.pos) < 190.0, "%s berhenti dekat pemain, %d px" % [id, m.pos.distance_to(w.player.pos)])
		# melewati sisa perjalanan
		w.player.pos = w.traffic._samping(m)
		ke = w.tumpang.daftar(m)[0]
		eq(w.tumpang.naik(m, ke.id), "", id + " naik ketiga kali")
		mulai = s.hour + s.day * 24.0
		w.tumpang.langsung()
		yes(w.tumpang.m == null and w.player.visible and w.player.pos.distance_to(ke.at) < 60.0 and s.hour + s.day * 24.0 > mulai + 0.05, "%s langsung sampai di %s" % [id, ke.id])
	return true


func uji_trayek_terakhir() -> bool:
	await _dunia(20.4)
	var s := w.sim.s
	var m: Mobil = w.traffic.per_id["angkot2"]
	w.player.visible = true
	_jalan(60.0, func(_d):
		_lihat(m.pos)
		return m.st == "singgah" and m.ke >= 0)
	w.player.pos = w.traffic._samping(m)
	var l := w.tumpang.daftar(m)
	eq(w.tumpang.naik(m, l[-1].id), "", "naik angkot malam")
	var uang := s.money
	yes(_naik_sampai(func(): return w.tumpang.m == null, 200.0), "penumpang terakhir tidak terbawa pulang")
	yes(w.player.visible and (s.money == uang + 4000 or w.player.pos.distance_to(l[-1].at) < 460.0), "sampai, atau ongkosnya kembali")
	return true
