class_name Obrolan
extends RefCounted
## Obrolan antarwarga yang sedang terlihat, tanpa campur tangan pemain. Naskahnya dari data/obrolan.json: dipilih menurut siapa
## orangnya, di mana, jam berapa, cuacanya, keadaan desa, dan seberapa akrab keduanya. Kabar yang beredar ikut dibicarakan.

const JARAK := 92.0
const MAKS := 2                   ## percakapan yang berjalan bersamaan
const JEDA_ORANG := 13.0
const JEDA_NASKAH := 260.0
const JEDA_SAPA := 45.0
const LUCU := 0.11                ## peluang sebuah obrolan menjadi lelucon
const PELAYAN := ["pedagang", "toko", "kopdes", "medis", "kantin"]

var p: Penduduk
var jalan: Array = []             ## {a, b, baris, i, sisa, gosip, hasil}
var panggung := Vector2.INF       ## titik adegan yang sedang ditonton orang; di sekitarnya tidak ada yang mengobrol sendiri
var _waktu := 0.0
var _cari := 0.8
var _seru := 3.0
var _papas := 1.5
var _sapa := 4.0
var _orang := {}                  ## id -> detik boleh mengobrol lagi
var _naskah := {}                 ## id naskah -> detik boleh dipakai lagi
var _per_tag := {}                ## tanda -> [[naskah, terbalik]]


func _init() -> void:
	for c in Db.talks.cakap:
		for sisi in 2:
			for t in c.a if sisi == 0 else c.b:
				if not _per_tag.has(t):
					_per_tag[t] = []
				_per_tag[t].append([c, sisi == 1])


static func _tanda(n: Warga) -> Array:
	return [n.id, n.gaya, "anak" if n.anak() else "dewasa"]


func tick(delta: float, s: GameState, pemain: Pemain) -> void:
	_waktu += delta
	for i in range(jalan.size() - 1, -1, -1):
		_lanjut(jalan[i], delta, s)
		if jalan[i].i < 0:
			jalan.remove_at(i)
	_cari -= delta
	if _cari <= 0.0:
		_cari = randf_range(0.45, 0.8)
		if jalan.size() < MAKS:
			_mulai(s)
	_papas -= delta
	if _papas <= 0.0:
		_papas = 0.7
		_berpapasan(s)
	_seru -= delta
	if _seru <= 0.0:
		_seru = randf_range(4.5, 9.0)
		_memanggil()
	_sapa -= delta
	if _sapa <= 0.0:
		_sapa = 0.8
		if pemain != null and pemain.vehicle == "":
			_menyapa(s, pemain)


func bubar() -> void:
	for c in jalan:
		_akhir(c)
	jalan.clear()


## Orang ini diajak bicara pemain: obrolannya dengan warga lain berhenti dulu.
func putus(n: Warga) -> void:
	for c in jalan:
		if c.i >= 0 and (c.a == n or c.b == n):
			_akhir(c)


## Sedang mengobrol atau menyimak salah satu obrolan ini.
func sedang(n: Warga) -> bool:
	return jalan.any(func(c): return c.i >= 0 and (c.a == n or c.b == n or n in c.get("lain", [])))


## Ada adegan di sekitar titik ini: yang sedang mengobrol di dekatnya berhenti dan ikut menonton.
func beri_panggung(at: Vector2) -> void:
	panggung = at
	for c in jalan:
		if c.i >= 0 and c.a.pos.distance_to(at) < 240.0: _akhir(c)


# ---------------------------------------------------------------- mencari pasangan
func _mulai(s: GameState) -> void:
	var siap := p.tampak.filter(func(n): return n.bebas() and _waktu >= _orang.get(n.id, 0.0) and not _ramai(n.pos))
	if siap.size() < 2:
		return
	var giliran := {}                                   # yang paling lama diam lebih dulu, supaya semua kebagian bicara
	for n: Warga in siap:
		giliran[n] = _orang.get(n.id, 0.0) + randf() * 30.0
	siap.sort_custom(func(x, y): return giliran[x] < giliran[y])
	for i in mini(4, siap.size()):
		var a: Warga = siap[i]
		var melayani := randf() < 0.8
		var jarak := func(n: Warga) -> float: return n.pos.distance_to(a.pos) - (80.0 if melayani and _dilayani(a, n) else 0.0)
		var dekat := siap.filter(func(n): return n != a and n.pos.distance_to(a.pos) < JARAK)
		dekat.sort_custom(func(x, y): return jarak.call(x) < jarak.call(y))
		for j in mini(3, dekat.size()):
			var c := _lelucon(s, a, dekat[j]) if randf() < LUCU else {}
			if c.is_empty(): c = pilih(s, a, dekat[j])
			if not c.is_empty():
				buka(s, c)
				return


## Guru lebih suka berbicara dengan murid, dan penjual dengan pembeli, daripada dengan sesamanya.
static func _dilayani(a: Warga, b: Warga) -> bool:
	if "guru" in [a.gaya, b.gaya]:
		return a.anak() != b.anak()
	return (a.gaya in PELAYAN) != (b.gaya in PELAYAN)


## Di kerumunan yang sama cukup satu percakapan, supaya balonnya terbaca dan orangnya tetap terlihat.
func _ramai(at: Vector2) -> bool:
	return at.distance_to(panggung) < 240.0 or p.balon.sesak(at) or jalan.any(func(c: Dictionary) -> bool: return c.i >= 0 and absf(c.a.pos.x - at.x) < 150.0 and absf(c.a.pos.y - at.y) < 90.0)


## Naskah yang cocok untuk dua orang ini sekarang. Kembali {} kalau tidak ada yang pantas.
func pilih(s: GameState, a: Warga, b: Warga) -> Dictionary:
	var panas := Sosial.status(s, a.id, b.id) in ["musuh", "selisih"]
	var tb := _tanda(b)
	var tempat := NpcLogic.pokok(a.place)
	var duo := a.id in Dramok.DUO and b.id in Dramok.DUO   # dua sahabat itu punya bahan obrolannya sendiri, tidak berbasa-basi
	var calon := []
	var jumlah := 0.0
	for i in 3:
		var t: String = _tanda(a)[i]
		for e in _per_tag.get(t, []):
			var c: Dictionary = e[0]
			var j := -1
			for k in 3:
				if tb[k] in (c.a if e[1] else c.b):
					j = k
					break
			if j < 0 or _waktu < _naskah.get(c.id, 0.0):
				continue
			if duo and not (c.id as String).begins_with("duo"): continue
			var ketus := (c.id as String).begins_with("ms")
			if ketus != panas and (ketus or i > 0 or j > 0):
				continue                                  # yang sedang bermusuhan tidak basa-basi, dan hanya mereka yang ketus
			if c.has("tempat") and not tempat in c.tempat:
				continue
			if c.has("bukan") and (a.id in c.bukan or b.id in c.bukan):
				continue                                  # orangnya sendiri tidak ikut membicarakan dirinya
			var x: Warga = b if e[1] else a
			var y: Warga = a if e[1] else b
			if c.has("jika") and not NpcLogic.matches(s, c.jika, x.id):
				continue
			var g := {}
			if (c.id as String).begins_with("gs"):
				g = Sosial.untuk(s, x.id, y.id)
				if g.is_empty():
					continue
			var bobot: float = [9.0, 3.0, 1.0][i] * [4.0, 2.0, 1.0][j] * (2.0 if c.has("tempat") or c.has("jika") else 1.0) * _hangat(s, c) * (6.0 if not g.is_empty() else 1.0)
			jumlah += bobot
			calon.append([jumlah, c, x, y, g])
	if calon.is_empty():
		return {}
	var r := randf() * jumlah
	for e in calon:
		if r <= e[0]:
			return {"naskah": e[1], "a": e[2], "b": e[3], "gosip": e[4]}
	return {}


## Yang periang melucu kepada orang yang dikenalnya.
func _lelucon(s: GameState, a: Warga, b: Warga) -> Dictionary:
	if Batin.sifat(a.id, "ceria") < 0.5 or Sosial.akrab(s, a.id, b.id) < 5.0 or a.gaya == "tamu" or b.gaya == "tamu" or a.id in Dramok.DUO and b.id in Dramok.DUO:
		return {}
	var l := range(Db.batin.lelucon.size()).filter(func(i): return _waktu >= _naskah.get("lu%d" % i, 0.0))
	if l.is_empty():
		return {}
	var i: int = l[randi() % l.size()]
	var x: Array = Db.batin.lelucon[i]
	return {"naskah": {"id": "lu%d" % i, "baris": [[0, x[0]], [1, x[1]], [0, x[2]]], "hasil": 1.4}, "a": a, "b": b, "gosip": {}, "lucu": Batin.sifat(b.id, "ceria") + randf_range(-0.25, 0.35) > 0.5}


## Akhir sebuah cerita ramai dibicarakan beberapa hari pertama, lalu mereda.
static func _hangat(s: GameState, c: Dictionary) -> float:
	var usai: Variant = c.get("jika", {}).get("usai")
	if usai == null:
		return 1.0
	var umur: int = s.day - int(s.cerita[usai if usai is String else usai[0]].hari)
	return 14.0 if umur <= 3 else (6.0 if umur <= 10 else (1.5 if umur <= 40 else 0.4))


func buka(s: GameState, c: Dictionary) -> void:
	var a: Warga = c.a
	var b: Warga = c.b
	_naskah[c.naskah.id] = _waktu + JEDA_NASKAH
	if not c.get("sambil", false):
		for n in [a, b]:
			n.cakap = true
			n._on = 0.0
			n._wait = 0.0
		if not a.terpaku(): a.face(b.pos - a.pos)
		if not b.terpaku(): b.face(a.pos - b.pos)
	var isi := {"a": Db.orang(a.id).nama, "b": Db.orang(b.id).nama, "pa": NpcLogic.sapa(a.def, b.anak()), "pb": NpcLogic.sapa(b.def, a.anak()), "pemain": s.player_name, "gosip": "" if c.gosip.is_empty() else Sosial.teks(s, c.gosip)}
	var baris := []
	for l in c.naskah.baris:
		var t: String = (l[1] as String).format(isi)
		baris.append([int(l[0]), Fmt.awal(t)])
	var lain := []
	if not c.get("sambil", false):                    # yang berdiri di dekatnya ikut menyimak dan menimpali
		for n in p.tampak:
			if lain.size() < 2 and not n in [a, b] and not _dilayani(a, n) and not _dilayani(b, n) and n.bebas() and not n.terpaku() and n.mode in ["", "hadir"] and n.pos.distance_to((a.pos + b.pos) * 0.5) < 82.0 and _waktu >= _orang.get(n.id, 0.0):
				lain.append(n)
				n.cakap = true
				n._on = 0.0
				n._wait = 0.0
				n.face((a.pos + b.pos) * 0.5 - n.pos)
				n.dengar()
	var ketus := (c.naskah.id as String).begins_with("ms")
	var t := ""
	if c.has("lucu"): t = "tawa" if c.lucu else "garing"
	elif ketus: t = "lerai" if not lain.is_empty() else ""
	elif not c.gosip.is_empty(): t = "ragu" if Batin.percaya_kabar(s, b.id, c.gosip) in ["ragu", "tidak"] else "ya"
	elif not lain.is_empty() and randf() < 0.5: t = "ya"
	if t != "":
		var l: Array = Db.batin.timpal[t]
		baris.append([1 if lain.is_empty() or c.has("lucu") else 2, l[randi() % l.size()]])
	jalan.append({"a": a, "b": b, "lain": lain, "baris": baris, "i": 0, "sisa": 0.25, "gosip": c.gosip, "hasil": float(c.naskah.get("hasil", 0.8)), "lucu": c.get("lucu"), "ketus": ketus, "sambil": c.get("sambil", false)})


func _lanjut(c: Dictionary, delta: float, s: GameState) -> void:
	var a: Warga = c.a
	var b: Warga = c.b
	if c.i < 0:
		return
	if c.sambil:                                       # berjalan sambil berbicara: berakhir kalau terpisah
		if a.path.is_empty() or b.path.is_empty() or a.cakap or b.cakap or not (a.visible and b.visible) or a.pos.distance_to(b.pos) > 96.0:
			c.i = -1
			return
	elif not (a.cakap and b.cakap and a.visible and b.visible) or a.talking > 0.0 or b.talking > 0.0 or not a.tugas.is_empty() or not b.tugas.is_empty():
		_akhir(c)
		return
	c.sisa -= delta
	if c.sisa > 0.0:
		return
	if c.i >= c.baris.size():
		Sosial.ubah(s, a.id, b.id, c.hasil, NpcLogic.pokok(a.place))
		if not c.gosip.is_empty():
			Sosial.dengar(c.gosip, b.id)
			for n in c.lain: Sosial.dengar(c.gosip, n.id)
		_akhir(c)
		_sesudah(c, s)
		return
	var l: Array = c.baris[c.i]
	var x: Warga = a if l[0] == 0 else (b if l[0] == 1 else c.lain[0])
	if not c.sambil:
		for n in [a, b] + c.lain:
			if n == x: n._omong()
			else: n.dengar()
	c.sisa = p.balon.ucap(x, l[1]) * 0.86 + 0.15
	c.i += 1


func _akhir(c: Dictionary) -> void:
	if c.sambil:
		c.i = -1
		return
	for n: Warga in [c.a, c.b] + c.lain:
		n.cakap = false
		n._wait = randf_range(0.5, 1.5)
		n.dengar()
		if n == c.a or n == c.b: _orang[n.id] = _waktu + JEDA_ORANG * randf_range(0.8, 1.5)
	c.i = -1


## Obrolan meninggalkan perasaan: lelucon membuat tertawa atau garing, pertengkaran membuat panas dan ditonton orang.
func _sesudah(c: Dictionary, s: GameState) -> void:
	var a: Warga = c.a
	var b: Warga = c.b
	if c.lucu != null:
		for n: Warga in [b] + c.lain:
			var geli: bool = c.lucu if n == b else Batin.sifat(n.id, "ceria") > 0.5
			p.reaksi.tunjukkan(n, "tertawa" if geli else "bingung")
			if geli:
				Batin.ingat(s, n.id, "lelucon", "@" + a.id)
				isi_ulang(s, n)
		if c.lucu: p.reaksi.tunjukkan(a, "tertawa")
		else:
			p.reaksi.tunjukkan(a, "malu")
			Batin.rasa(s, a.id, "malu", 0.4)
	elif c.ketus:
		for n: Warga in [a, b]:
			p.reaksi.tunjukkan(n, "marah" if Batin.sifat(n.id, "marah") > 0.3 else "tersinggung")
			Batin.rasa(s, n.id, "marah", 0.6)
		p.reaksi.saksi(a, b, s)
	else:
		for n: Warga in [a, b] + c.lain: isi_ulang(s, n)
		if not c.gosip.is_empty() and Batin.percaya_kabar(s, b.id, c.gosip) in ["ragu", "tidak"]:
			p.reaksi.tunjukkan(b, "curiga")
		elif randf() < 0.3 and Batin.sifat(b.id, "ceria") > 0.6 and not c.sambil:
			p.reaksi.tunjukkan(b, "tertawa")


## Mengobrol mengurangi rasa bosan.
static func isi_ulang(s: GameState, n: Warga) -> void:
	var x := Batin.isi(s, n.id)
	x.b = maxf(0.0, float(x.b) - 30.0)


# ---------------------------------------------------------------- berpapasan, memanggil, menyapa pemain
func _berpapasan(s: GameState) -> void:
	var lewat := p.tampak.filter(func(n): return not n.path.is_empty() and not n.cakap and n.talking <= 0.0 and n.tugas.is_empty() and _waktu >= _orang.get("p:" + n.id, 0.0))
	for i in lewat.size():
		for j in range(i + 1, lewat.size()):
			var a: Warga = lewat[i]
			var b: Warga = lewat[j]
			if a.pos.distance_to(b.pos) > 44.0 or a.rumah == b.rumah or Sosial.akrab(s, a.id, b.id) < 5.0 or p.balon.sesak(a.pos):
				continue
			if (a.path[0] - a.pos).normalized().dot((b.path[0] - b.pos).normalized()) > 0.6 and a.path.size() > 4 and b.path.size() > 4 and jalan.size() < MAKS and Sosial.akrab(s, a.id, b.id) >= 14.0:
				var c := pilih(s, a, b)                    # searah: mengobrol sambil berjalan
				if not c.is_empty():
					for n in [a, b]: _orang["p:" + n.id] = _waktu + JEDA_SAPA
					c["sambil"] = true
					buka(s, c)
					return
			if a.anak() and not b.anak() or randf() < 0.5:
				var t := a
				a = b
				b = t
			var pilihan: Array = Db.talks.papasan.filter(func(x): return x.size() < 3 or s.hour >= x[2] and s.hour < x[3])
			var l: Array = pilihan[randi() % pilihan.size()]
			for n in [a, b]:
				_orang["p:" + n.id] = _waktu + JEDA_SAPA
			var nama := {"a": a.def.nama, "b": b.def.nama}
			p.balon.ucap(a, (l[0] as String).format(nama), 1.7)
			p.get_tree().create_timer(1.1).timeout.connect(_balas.bind(b, (l[1] as String).format(nama)))
			return


func _balas(n: Warga, teks: String) -> void:
	if is_instance_valid(n) and n.visible and not n.cakap and n.talking <= 0.0:
		p.balon.ucap(n, teks, 1.5)


## Seruan satu orang menurut pekerjaannya: pedagang menawarkan, anak-anak bermain, petugas memberi aba-aba.
func _memanggil() -> void:
	var calon := []
	for n in p.tampak:
		if n.cakap or n.talking > 0.0 or _waktu < _orang.get("s:" + n.id, 0.0):
			continue
		var k := _seruan(n)
		if k != "" and not _ramai(n.pos):
			calon.append([n, k])
	if calon.is_empty():
		return
	var e: Array = calon[randi() % calon.size()]
	var l: Array = Db.talks.seru[e[1]]
	_orang["s:" + e[0].id] = _waktu + 22.0
	p.balon.ucap(e[0], l[randi() % l.size()])


static func _seruan(n: Warga) -> String:
	if n.mode == "keliling":
		return "keliling:" + str(Db.talks.dagang.get(n.id, "perabot"))
	if not n.path.is_empty() and n.mode != "main" or n.place.begins_with("kejadian:") or n.place.begins_with("janji:"):
		return ""
	if n.mode == "hadir" and n._work in ["", "poster", "tepuk", "pidato", "bicara", "catat", "salam", "bendera"]:
		return ""                                      # sedang menyimak acara, bukan berjualan atau bekerja
	for k in [n.gaya + ":" + n._work, n.gaya + ":" + n.mode, n.gaya]:
		if k == "ronda" and n.p.w.sim.s.hour > 5.0 and n.p.w.sim.s.hour < 18.0:
			return ""                                  # seruan ronda hanya malam hari
		if Db.talks.seru.has(k):
			return k if n._work != "duduk" or k.contains(":") else ""
	return ""


## Warga di dekat pemain sesekali menyapa lebih dulu.
func _menyapa(s: GameState, pemain: Pemain) -> void:
	for n in p.tampak:
		if n.pos.distance_to(pemain.pos) < 72.0 and n.bebas() and _waktu >= _orang.get("m:" + n.id, 0.0) and randf() < 0.3 and not _ramai(n.pos):
			if not n.terpaku(): n.face(pemain.pos - n.pos)
			_orang["m:" + n.id] = _waktu + 150.0
			_sapa = 13.0
			p.balon.ucap(n, pembuka(s, n))
			n._wait = 1.6
			return


static var _terpakai: Array[String] = []            ## pembuka yang baru saja terdengar, dari mulut siapa pun


## Pilih kalimat yang paling lama tidak terdengar supaya dua orang berdekatan tidak mengucapkan hal yang sama.
static func kalimat(semua: Array, n: Warga) -> String:
	var l := semua
	if n.gaya == "remaja":                              # remaja menyebut dirinya "aku"
		var aku := l.filter(func(x): return not "saya" in (x as String).to_lower())
		if not aku.is_empty(): l = aku
	var segar := l.filter(func(x): return not x in _terpakai)
	var t := ""
	if not segar.is_empty():
		t = segar[randi() % segar.size()]
	else:
		for x in _terpakai:
			if x in l:
				t = x
				break
	_terpakai.erase(t)
	_terpakai.append(t)
	if _terpakai.size() > 40:
		_terpakai.pop_front()
	return t


## Kalimat yang hanya pantas di tempat ia berdiri sekarang, menurut golongannya. Kosong kalau ia sedang di jalan atau menghadiri sesuatu.
static func setempat(n: Warga) -> Array:
	if not n.path.is_empty() or n.mode == "hadir" or n.place.begins_with("kejadian:"):
		return []
	var d: Dictionary = Db.talks.sapaan_di.get(NpcLogic.di(n.def, n.place), {})
	return d.get(n.gaya, d.get("anak" if n.anak() else "", []))


## Kalimat pembuka untuk pemain menurut jam, cuaca, hubungan, dan tempat.
static func pembuka(s: GameState, n: Warga) -> String:
	var t: Dictionary = Db.talks.sapaan
	var teman := Hubungan.teman(s, n.id)
	var k := "pagi" if s.hour >= 4.0 and s.hour < 10.5 else ("siang" if s.hour < 15.0 and s.hour >= 10.5 else ("sore" if s.hour < 18.5 and s.hour >= 15.0 else "malam"))
	if n.anak():
		k = "anak"
	elif Hubungan.percaya(s, n.id) < 8.0:
		k = "segan"
	elif teman >= 55.0 and randf() < 0.6:
		k = "akrab"
	elif not Hubungan.kenal(s, n.id) and randf() < 0.6:
		k = "baru"
	elif WeatherLogic.is_wet(s.weather) and randf() < 0.7:
		k = "hujan"
	elif s.weather == "kemarau" and randf() < 0.6:
		k = "panas"
	var l: Array = t[k]
	if k != "segan" and randf() < (0.6 if k in ["pagi", "siang", "sore", "malam", "anak"] else 0.35):
		var baru := _terpakai.slice(-10)
		var di := setempat(n).filter(func(x): return not x in baru)
		if not di.is_empty(): l = di
	return kalimat(l, n).format({"pemain": s.player_name})
