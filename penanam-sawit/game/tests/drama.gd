extends LapanganUji
## Adegan kecil antarwarga dan pekerjaan sopir: setiap adegan berjalan sampai selesai, orangnya kembali ke urusannya, dan pertolongan
## atau kesalahan pemain punya akibat. godot --headless --path . res://tests/drama.tscn -- [nama]

var d: Drama


func _siap(jam := 9.0, hari := 5) -> void:
	get_window().size = Vector2i(1280, 720)
	await _dunia(jam, true, hari)
	w.sim.s.weather = "cerah"
	w.sim.s.weather_next = "cerah"
	w.sim.s.weather_prev = "cerah"
	w.sim.s.basah = 0.0
	d = w.drama
	d._jeda = 9999.0


## Dudukkan orang ini di dekat pemain dalam keadaan bebas.
func _taruh(id: String, geser: Vector2) -> Warga:
	var n: Warga = w.penduduk.per_id[id]
	n.reset(w.sim.s)
	n._masuk(false)
	n.naik = false
	n.tugas = {"ke": "@%d,%d" % [int(w.player.pos.x + geser.x), int(w.player.pos.y + geser.y)], "act": ""}
	n._mulai([n.tugas.ke, ""])
	n.pos = w.grid.unstuck(w.player.pos + geser, Warga.BADAN)
	n.position = n.pos.round()
	n.home = n.pos
	n.path = PackedVector2Array()
	n.antre = false
	n.tugas = {}
	n._cek = 60.0
	n.visible = true
	return n


func _ke(at: String, geser := Vector2.ZERO) -> void:
	w.pindah(Tempat.titik(at) + geser)
	d._jeda = 9999.0
	_maju(0.2, 0.05)


## Jalankan sampai adegannya selesai. `saat` dipanggil setiap langkah. Kembali lamanya, atau -1 kalau tidak selesai.
func _tonton(batas := 110.0, saat := Callable()) -> float:
	var t := 0.0
	while d.sibuk() and t < batas:
		_maju(0.1, 0.05)
		t += 0.1
		if saat.is_valid(): saat.call()
	return -1.0 if d.sibuk() else t


func _bebas_lagi(l: Array, apa: String) -> void:
	for n: Warga in l: yes(not n.cakap and n.tugas.is_empty(), "%s: %s kembali ke urusannya" % [apa, n.id])


func uji_data() -> bool:
	await _siap()
	for t in Db.traffic.tugas:
		if t.has("tepi") or t.has("sungai") or t.jam.is_empty(): continue
		yes(Db.drivers.sopir.has(t.id), "kendaraan %s punya sopir dan pekerjaan" % t.id)
	for id in Db.drivers.sopir:
		var x: Dictionary = Db.drivers.sopir[id]
		yes(Art.has("%s/jalan/s/0" % x.gambar) and Art.has("potret/%s/biasa" % x.gambar), "%s: gambar %s lengkap" % [id, x.gambar])
		yes(x.kerja != "" and (x.has("seru") or x.ujar.size() >= 2), id + ": punya pekerjaan dan kalimat")
		if x.has("benda"): yes(Art.has("obj/" + x.benda), "%s: muatan %s ada gambarnya" % [id, x.benda])
	var anak := w.penduduk.semua.filter(func(n): return n.gaya in ["murid_sd", "kecil"])
	for n in anak: yes(d.wali(n) != null, "%s punya orang dewasa di rumahnya" % n.id)
	yes(anak.size() >= 10, "banyak anak kecil: %d" % anak.size())
	return true


func _anak() -> Array:
	var rumah := Tempat.titik("rumah_a")
	w.pindah(w.grid.unstuck(rumah + Vector2(90, 150), Pemain.HALF))
	_maju(0.2, 0.05)
	return [_taruh("kiki", Vector2(40, -10)), _taruh("lulu", Vector2(80, 0))]


func uji_anak_menangis() -> bool:
	await _siap(15.5)
	var a := _anak()
	var o := d.wali(a[0])
	yes(o != null and o.id == "nurul", "ibunya Kiki yang dipanggil: %s" % (o.id if o != null else "-"))
	o.reset(w.sim.s)
	d.anak_menangis(a[0], a[1], o)
	var lihat := {}
	var t := _tonton(110.0, func():
		lihat[a[0].anim] = true
		if OS.has_environment("RINCI") and d.sibuk() and d.kini.baru == false and fmod(d.kini.t, 1.0) < 0.06: print(d.kini.i, " ", d.kini.l[d.kini.i][0], " k", a[0].pos.round(), a[0].place, " p", a[1].pos.round(), a[1].place, " o", o.pos.round(), o.place, o.inside, o.path.size())
		if o.pos.distance_to(a[1].pos) < 60.0 and o.visible: lihat.bertemu = true)
	yes(t > 12.0, "adegannya selesai sendiri dalam %.0f detik" % t)
	yes(lihat.has("nangis") or lihat.has("sedih"), "anaknya menangis: %s" % [lihat.keys()])
	yes(lihat.has("bertemu"), "ibunya mendatangi yang mengejek")
	_bebas_lagi([a[0], a[1], o], "anak menangis")
	return true


func uji_menenangkan() -> bool:
	await _siap(15.5)
	var a := _anak()
	var suka := Hubungan.teman(w.sim.s, "kiki")
	d.anak_menangis(a[0], a[1], d.wali(a[0]))
	var t := 0.0
	while d.sasaran().is_empty() and t < 40.0:
		_maju(0.1, 0.05)
		t += 0.1
	yes(not d.sasaran().is_empty(), "pemain bisa menenangkan anaknya")
	d.pakai()
	yes(_tonton() > 2.0, "selesai tanpa memanggil orang tua")
	yes(Hubungan.teman(w.sim.s, "kiki") > suka, "anaknya jadi lebih akrab")
	return true


## Pemain membuat anak menangis: ibunya mencari pemain dan pemain harus menjawab.
func uji_diganggu_pemain() -> bool:
	for j in ["maaf", "bohong"]:
		await _siap(15.5)
		var a := _anak()
		var s := w.sim.s
		var o := d.wali(a[0])
		var dulu := Hubungan.percaya(s, o.id)
		var minta := []
		w.minta.connect(func(k, _i): if k == "drama": minta.append(k))
		d.diganggu_pemain(a[0])
		var t := _tonton(110.0, func():
			if not minta.is_empty() and d.sibuk() and d.kini.jawab == "": d.jawab(j))
		yes(t > 5.0, "%s: selesai dalam %.0f detik" % [j, t])
		yes(not minta.is_empty(), j + ": ibunya datang bertanya")
		var beda := Hubungan.percaya(s, o.id) - dulu
		yes(beda > 0.0 if j == "maaf" else beda < 0.0, "%s: kepercayaannya berubah %.1f" % [j, beda])
	return true


func uji_menolong() -> bool:
	for e in [["terpeleset", "pak_wagino"], ["tumpah", "bu_lilis"], ["pusing", "bu_lilis"]]:
		for tolong in [true, false]:
			await _siap(10.0)
			_ke("los_desa", Vector2(0, 60))
			var n := _taruh(e[1], Vector2(44, 0))
			var s := w.sim.s
			var suka := Hubungan.teman(s, n.id)
			d.call(e[0], n)
			var sudah := [false]
			var t := _tonton(60.0, func():
				if tolong and not d.sasaran().is_empty():
					d.pakai()
					sudah[0] = true
				if d.sibuk() and d.kini.has("dialog") and d.kini.jawab == "": d.jawab("minum"))
			var apa := "%s, %s" % [e[0], "ditolong" if tolong else "dibiarkan"]
			yes(t > 3.0, "%s: selesai dalam %.0f detik" % [apa, t])
			yes(sudah[0] == tolong, apa + ": kesempatan menolong ada")
			yes(Hubungan.teman(s, n.id) > suka if tolong else true, apa + ": hubungan membaik")
			yes(d._barang.is_empty(), apa + ": barangnya tidak tertinggal")
			if e[0] == "pusing": yes(Batin.sakit(s, n.id) != tolong, apa + ": sakit kalau tidak ditolong")
			_bebas_lagi([n], apa)
	return true


func uji_tertabrak() -> bool:
	for tolong in [true, false]:
		await _siap(10.0)
		_ke("los_desa", Vector2(0, 80))
		var n := _taruh("bu_lilis", Vector2(40, 0))
		var s := w.sim.s
		var rep: float = s.rep.get("warga", 0.0) if s.get("rep") is Dictionary else 0.0
		Hubungan.tambah(s, n.id, 30.0, 30.0)
		var suka := Hubungan.teman(s, n.id)
		s.money = 300000.0
		d.tertabrak(n)
		var t := _tonton(60.0, func():
			if tolong and not d.sasaran().is_empty(): d.pakai()
			if d.sibuk() and d.kini.has("dialog") and d.kini.jawab == "": d.jawab("obat"))
		yes(t > 4.0, "selesai dalam %.0f detik" % t)
		if tolong: eq(int(s.money), 250000, "uang obat dibayar")
		else:
			yes(Hubungan.teman(s, n.id) < suka, "yang ditinggal pergi kecewa")
			yes(s.gosip.any(func(g): return g.k == "kabur"), "kabarnya menyebar")
			yes(Sosial.teks(s, s.gosip.filter(func(g): return g.k == "kabur")[0]) != "", "kabarnya punya kalimat")
	return true


## Menabrak sungguhan dengan kendaraan, bukan lewat panggilan langsung.
func uji_menabrak_dengan_motor() -> bool:
	await _siap(10.0)
	_ke("los_desa", Vector2(-60, 120))
	var s := w.sim.s
	s.vehicles["motor"] = {"kondisi": 100.0, "bbm": 100.0} if not s.vehicles.has("motor") else s.vehicles["motor"]
	var n := _taruh("bu_lilis", Vector2(70, 0))
	w.player.vehicle = "motor"
	w.player.half = w.player._half()
	w.player.kemudi.vel = Vector2(130, 0)
	w.player.speed_now = 130.0
	w.player.pos = n.pos - Vector2(20, 0)
	w.penduduk.tampak = [n] as Array[Warga]
	w.penduduk.reaksi._nyaris(s, w.player)
	eq(d.kini.get("id", ""), "tertabrak", "yang tertabrak jatuh dan pemain diminta berhenti")
	yes(w.player.kemudi.laju == 0.0, "kendaraannya berhenti")
	return true


## Yang berhalangan sakit: di rumah atau di puskesmas, sembuh pada waktunya, lebih cepat kalau dijenguk.
func uji_sakit() -> bool:
	await _siap(14.0)
	var s := w.sim.s
	Batin.jatuh_sakit(s, "bu_lilis")
	yes(Batin.sakit(s, "bu_lilis"), "ia sakit")
	eq(NpcLogic.plan(s, Db.orang("bu_lilis"), false)[0], "pulang:rumah_l", "beristirahat di rumah")
	s.hour = 9.0
	eq(NpcLogic.plan(s, Db.orang("bu_lilis"), false)[0], "puskesmas", "berobat paginya")
	Batin.jenguk(s, "bu_lilis")
	s.day += 1
	yes(not Batin.sakit(s, "bu_lilis"), "sesudah dijenguk besoknya sembuh")
	Batin.jatuh_sakit(s, "rina")
	yes(not Batin.sakit(s, "rina"), "tokoh cerita tidak ikut sakit")
	s.weather_prev = "deras"
	var n := 0
	for i in 30:
		s.day += 1
		Batin.hari(s)
		n = maxi(n, Db.folk.orang.filter(func(x): return Batin.sakit(s, x.id)).size())
	yes(n >= 1 and n < Db.folk.orang.size() * 0.12, "yang sakit bersamaan paling banyak %d" % n)
	return true


## Kendaraan yang singgah di dekat layar: sopirnya turun, bekerja, naik lagi, lalu berangkat.
func uji_sopir() -> bool:
	for id in ["kopdes", "motor_desa", "motor_kota2", "truk_sampah", "polisi", "pickup_bayu"]:
		await _siap(9.0, 4)
		var m: Mobil = w.traffic.per_id[id]
		var j := 0
		m.henti = w.traffic._daftar(m, j)
		m.ke = 1
		if not w.traffic._di_rute(m):
			yes(false, id + ": tidak ada tempat singgah")
			continue
		w.traffic._angkat(m)
		w.pindah(w.traffic._samping(m) + Vector2(60, 70))
		d._jeda = 9999.0
		m.st = "singgah"
		m.wait = 5.0
		m.dekat = true
		w.traffic.sopir.singgah(m, m.henti[m.ke])
		yes(w.traffic.sopir.turun.has(id), id + ": sopirnya turun")
		var anim := {}
		var t := 0.0
		var jauh := 0.0
		while w.traffic.sopir.turun.has(id) and t < 60.0:
			var o: Sopir = w.traffic.sopir.turun[id]
			anim[o.anim] = true
			jauh = maxf(jauh, o.pos.distance_to(m.pos))
			_maju(0.1, 0.05)
			t += 0.1
		yes(t > 2.0 and t < 55.0, "%s: bekerja %.0f detik, sampai %d px: %s" % [id, t, jauh, anim.keys()])
		for i in 60:
			_maju(0.2, 0.05)
			if m.st == "jalan": break
		yes(m.st == "jalan", id + ": berangkat lagi")
	return true


## Rute pengantar berganti setiap jalan, bukan putaran yang sama.
func uji_rute_berganti() -> bool:
	await _siap(9.0, 4)
	for id in ["motor_desa", "mobil_kota", "motor_kota", "kopdes"]:
		var m: Mobil = w.traffic.per_id[id]
		var l := {}
		for i in 12: l[str(w.traffic._daftar(m, 0))] = true
		yes(l.size() >= 5, "%s: %d susunan alamat dari 12 perjalanan" % [id, l.size()])
	return true


## Tidak ada adegan yang menggantung walau pemain pergi, tidur, atau berpindah jauh.
func uji_ditinggal() -> bool:
	await _siap(15.5)
	var a := _anak()
	d.anak_menangis(a[0], a[1], d.wali(a[0]))
	_maju(3.0, 0.05)
	w.pindah(Tempat.titik("alun_alun"))
	yes(not d.sibuk(), "berpindah jauh menghentikan adegannya")
	_bebas_lagi(a, "ditinggal")
	return true


## Di pasar yang ramai adegannya memang muncul sendiri.
func uji_muncul_sendiri() -> bool:
	await _siap(9.0)
	_ke("los_desa", Vector2(0, 70))
	var muncul := {}
	for i in 14:
		d._jeda = 0.0
		d._cek = 0.0
		for k in 200:
			_maju(0.1, 0.05)
			if d.sibuk(): break
		if OS.has_environment("RINCI"): print(d.kini.get("id", "-"), " jeda ", d._jeda, " kendali ", w.control, " tugas ", Tugas.ada(w.sim.s), " raga ", w.raga.sibuk(), " bebas ", d._bebas().map(func(n): return n.id), " tampak ", w.penduduk.tampak.size(), " view ", w.view, w.player.pos)
		if d.sibuk():
			muncul[d.kini.id] = true
			d.jawab("tidak")
			for k in 700:
				_maju(0.1, 0.05)
				if d.sibuk() and d.kini.has("dialog") and d.kini.jawab == "": d.jawab("tidak")
				if not d.sibuk(): break
		w.sim.s.hour = 9.0
	yes(muncul.size() >= 3, "macam adegan yang muncul sendiri: %s" % [muncul.keys()])
	return true
