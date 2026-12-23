class_name Keramaian
extends Node
## Sisi dunia dari acara (sim/acara.gd): pengumuman saat mulai, perlengkapan yang dipasang dan dibereskan, pembicara yang membawakan
## naskahnya, seruan bersama, dan rombongan yang datang dengan kendaraan.

const DENGAR := 520.0
const NAIK := 74.0                 ## penumpang sedekat ini dari kendaraannya langsung naik
const TUNGGU := 9.0                ## detik menunggu penumpang sebelum rombongan berangkat
const BAHU := 40.0                 ## rombongan parkir di bahu jalan supaya kendaraan lain tetap bisa lewat
const JARAK := 150.0               ## jarak antarkendaraan rombongan saat berangkat

var w: World
var _cek := 0.0
var _jalan := {}                   ## acara yang sedang berlangsung -> [baris naskah berikutnya, detik menunggu]
var _dulu: Array = []
var sasaran: Array = []            ## acara yang bisa diikuti sekarang, untuk tombol interaksi
var _konvoi := {}                  ## acara -> {st: naik | jalan | tiba | bubar | usai, t: detik di tahap itu, n: kendaraan yang sudah berangkat}


func siapkan(dunia: World) -> void:
	w = dunia
	atur_ulang()


func _exit_tree() -> void:
	Acara.naik = {}


## Sesudah memuat atau tidur: acara yang sedang berlangsung langsung lengkap dengan rombongannya.
func atur_ulang() -> void:
	var s := w.sim.s
	_dulu = Acara.kini(s)
	sasaran = Acara.sasaran(s)
	_jalan = {}
	for id in _dulu:
		_jalan[id] = [0, 2.0]
	_konvoi = {}
	Acara.naik = {}
	var pakai := []
	for id in Acara.hari_ini(s):
		var a := Acara.def(id)
		if a.has("konvoi") and s.hour >= a.jam[0] - 0.2 and s.hour < a.jam[1]:
			_konvoi[id] = {"st": "tiba", "t": 0.0, "n": 0}
			for m in a.konvoi.mobil:
				w.traffic.taruh(m[0], Vector2(m[1], m[2]), "", BAHU)
				pakai.append(m[0])
	for m in w.traffic.cars:                             # rombongan yang tidak punya urusan lagi tidak tertinggal di jalan
		if m.def.get("tamu", false) and not m.id in pakai:
			m.st = "luar"
			m.node.visible = false


func tick(delta: float) -> void:
	_cek -= delta
	if _cek <= 0.0:
		_cek = 0.5
		_ganti()
		_rombongan()
	for id in _jalan:
		var a := Acara.lengkap(w.sim.s, id)
		if a.get("naskah", []).is_empty() or not w.view.grow(60).has_point(Acara.pusat(a)) and not (a.has("arak") and w.sim.s.hour < float(a.arak)):
			continue
		var j: Array = _jalan[id]
		j[1] -= delta
		if j[1] <= 0.0:
			j[1] = _ucapkan(a, id, int(j[0]))
			j[0] = int(j[0]) + 1


func _ganti() -> void:
	var s := w.sim.s
	w.dekor.segarkan()
	sasaran = Acara.sasaran(s)
	var kini := Acara.kini(s)
	if kini == _dulu:
		return
	for id in kini:
		if id in _dulu:
			continue
		_jalan[id] = [0, 1.5]
		var a := Acara.def(id)
		if a.get("umumkan", true) and Tempat.terjangkau(s, Acara.pusat(a)):
			w.pesan.emit(Db.t("%s dimulai di %s.") % [a.nama, Acara.di(a)], a.ikon)
			if a.get("rekaan", false):
				w.pesan.emit(Kunjungan.catatan(), "seru")
	for id in _dulu:
		if not id in kini:
			_jalan.erase(id)
	_dulu = kini


## Baris berikutnya dari naskah. Kembali lama menunggu sebelum baris sesudahnya.
func _ucapkan(a: Dictionary, id: String, i: int) -> float:
	var e: Array = a.naskah[i % a.naskah.size()]
	if e[0] == "#":
		return _serukan(id, e[1])
	if e.size() > 2 and not Acara.peserta(w.sim.s, a).has(e[2]):      # bagian dialog yang butuh orang ini, padahal ia tidak datang
		return 0.0
	if a.has("arak") and w.sim.s.hour < float(a.arak):       # pidatonya nanti, sesudah pawainya sampai
		return 0.4
	var n: Warga = w.penduduk.per_id.get(e[0])
	if n == null or not n.visible or n.mode != "hadir" and not n.place.begins_with(a.tempat) or not n.path.is_empty() or n.talking > 0.0:
		return 0.6
	if e[1] == "*":                                    # tepuk tangan
		Sfx.play("tepuk", 0.5)
		return 2.4
	return w.penduduk.balon.ucap(n, e[1]) + 1.0


## Seruan bersama: beberapa orang di kerumunan mengucapkannya serempak.
func _serukan(id: String, teks: String) -> float:
	var l: Array = w.penduduk.tampak.filter(func(n): return n.visible and n.place.begins_with("acara:%s:" % id) and n.talking <= 0.0 and n._work == "poster" and w.view.has_point(n.pos))
	l.shuffle()
	var lama := 0.6
	for n in l.slice(0, 3):
		lama = maxf(lama, w.penduduk.balon.ucap(n, teks, 2.2) + 0.6)
	return lama


# ---------------------------------------------------------------- rombongan
## Setiap setengah detik: penumpang naik, kendaraan berangkat beriringan, semuanya turun di tempat acara, lalu pulang bersama.
func _rombongan() -> void:
	var s := w.sim.s
	for id in Acara.hari_ini(s):
		var a := Acara.def(id)
		if not a.has("konvoi"):
			continue
		if not _konvoi.has(id):
			if s.hour >= a.jam[0] - float(a.konvoi.awal) and s.hour < a.jam[1] and not Acara.tertunda(s, a):
				_konvoi[id] = {"st": "usai" if _dipakai(a) else "naik", "t": 0.0, "n": 0}
				if _konvoi[id].st == "naik":
					_panggil(a)
			continue
		var k: Dictionary = _konvoi[id]
		k.t += 0.5
		match k.st:
			"naik":
				if _semua_naik(a, k.t):
					k.st = "jalan"
			"jalan":                                     # satu per satu supaya beriringan, yang paling depan lebih dulu
				if int(k.n) >= a.konvoi.mobil.size():
					k.st = "tiba"
				elif _giliran(a.konvoi.mobil, k):
					_berangkat(a.konvoi.mobil[int(k.n)])
					k.n += 1
			"tiba":
				if s.hour >= a.jam[1] and a.konvoi.get("pulang", false):
					_konvoi[id] = {"st": "usai" if _dipakai(a) else "bubar", "t": 0.0, "n": 0}
					if _konvoi[id].st == "bubar":
						_panggil(a)
			"bubar":
				if _semua_naik(a, k.t):
					k.st = "usai"
					for e in a.konvoi.mobil:
						if w.traffic.per_id[e[0]].def.get("tamu", false):
							w.traffic.keluarkan(e[0])
						else:
							w.traffic.bubarkan(e[0])
			"usai":                                      # awak yang sudah turun di pangkalan kembali ke jadwalnya, tamunya pulang di luar peta
				for e in a.konvoi.mobil:
					var m: Mobil = w.traffic.per_id[e[0]]
					for o in e[4]:
						var n: Warga = w.penduduk.per_id[o]
						if m.st == "luar" and n in m.penumpang:
							m.penumpang.erase(n)
							n.naik = false
							Acara.naik.erase(o)
							n.reset(s)
						elif Acara.naik.has(o) and not n in m.penumpang:
							Acara.naik.erase(o)
							n._cek = 0.0


## Kendaraan berikutnya boleh berangkat: yang di depannya sudah cukup jauh dari tempatnya tadi, atau sudah terlalu lama ditunggu.
func _giliran(mobil: Array, k: Dictionary) -> bool:
	var n := int(k.n)
	if n == 0:
		k["asal"] = [Vector2.INF, 0.0]
	else:
		var m: Mobil = w.traffic.per_id[mobil[n - 1][0]]
		if m.st == "jalan" and m.pos.distance_to(k.asal[0]) < JARAK and k.t - k.asal[1] < TUNGGU * 0.7:
			return false
		if k.t - k.asal[1] < 1.0:
			return false
	var ini: Mobil = w.traffic.per_id[mobil[n][0]]
	k["asal"] = [ini.pos if ini.st != "luar" else Vector2.INF, k.t]
	return true


## Salah satu kendaraannya sedang menolong orang: keadaan darurat selalu didahulukan.
func _dipakai(a: Dictionary) -> bool:
	return a.konvoi.mobil.any(func(e): return w.sim.s.kejadian.any(func(k): return k.tim.has(e[0]) and k.tim[e[0]].st != "pulang"))


## Penumpang yang sudah ada di dunia berjalan ke kendaraannya; yang masih di luar peta langsung di dalam.
func _panggil(a: Dictionary) -> void:
	for e in a.konvoi.mobil:
		var m: Mobil = w.traffic.per_id[e[0]]
		for o in e[4]:
			var n: Warga = w.penduduk.per_id[o]
			if m.st == "luar":
				_naikkan(n, m)
			else:
				var q := w.grid.unstuck(m.pos + Vector2(0, -26 if n.pos.y < m.pos.y else 26), Warga.BADAN)
				Acara.naik[o] = "janji:%d,%d:%d,%d" % [q.x, q.y, m.pos.x, m.pos.y]
				n._cek = 0.0


func _naikkan(n: Warga, m: Mobil) -> void:
	if n in m.penumpang:
		return
	w.penduduk.lepas(n)
	n.place = "kendara:" + m.id
	n.mode = ""
	n.naik = true
	n.inside = false
	n.antre = false
	n.talking = 0.0
	n.cakap = false
	n.path = PackedVector2Array()
	n.visible = false
	Acara.naik[n.id] = n.place
	m.penumpang.append(n)


## Yang sudah di samping kendaraannya naik. Sesudah TUNGGU yang masih agak jauh ikut dijemput, dan sesudah tiga kalinya rombongan berangkat tanpa yang belum datang.
func _semua_naik(a: Dictionary, lama: float) -> bool:
	var semua := true
	for e in a.konvoi.mobil:
		var m: Mobil = w.traffic.per_id[e[0]]
		for o in e[4]:
			var n: Warga = w.penduduk.per_id[o]
			if n in m.penumpang:
				continue
			if n.pos.distance_to(m.pos) < NAIK or not n.visible and not n.place.begins_with("kejadian:") or lama > TUNGGU and n.pos.distance_to(m.pos) < 260.0:
				_naikkan(n, m)
			elif lama > TUNGGU * 3.0:
				Acara.naik.erase(o)
			else:
				semua = false
	return semua


func _berangkat(e: Array) -> void:
	var m: Mobil = w.traffic.per_id[e[0]]
	var ke := Vector2(e[1], e[2])
	if not (w.traffic.masukkan(e[0], ke, e[3], _sampai, BAHU) if m.st == "luar" else w.traffic.kirim(e[0], ke, e[3], _sampai, BAHU)):
		w.traffic.taruh(e[0], ke, "", BAHU)                        # jalannya tertutup: tetap sampai, hanya tidak terlihat datang
		_sampai(m)


func _sampai(m: Mobil) -> void:
	for n: Warga in m.penumpang.duplicate():
		Acara.naik.erase(n.id)
		w.traffic.turun(n, m)
		n.rencana(w.sim.s)


# ---------------------------------------------------------------- suara
## Keras suara kerumunan dan musik acara di titik ini, 0..1.
func bunyi(jenis: String, p: Vector2) -> float:
	var k := 0.0
	for id in _jalan:
		var a := Acara.def(id)
		if a.get("bunyi", "") == jenis:
			k = maxf(k, 1.0 - p.distance_to(Acara.pusat(a)) / DENGAR)
	return clampf(k, 0.0, 1.0)


func musik(p: Vector2) -> String:
	for id in _jalan:
		var a := Acara.def(id)
		if a.has("musik") and p.distance_to(Acara.pusat(a)) < DENGAR:
			return a.musik
	return ""
