class_name Reaksi
extends RefCounted
## Reaksi warga terhadap yang terjadi di dekatnya: ditabrak pemain, kendaraan yang nyaris menyerempet, suara keras, orang bertengkar,
## dan teman yang tersandung. Perasaannya dihitung Batin; di sini hanya gerak, tanda, dan ucapannya.

const JEDA_TABRAK := 1.6
const RADIUS := 250.0

var p: Penduduk
var _boleh := {}                  ## "macam:id" -> detik boleh bereaksi lagi
var _nanti: Array = []            ## [detik tersisa, Callable]
var _suasana := 1.5
var _sandung := 1.0
var _nilai := 6.0


func _siap(k: String, jeda: float) -> bool:
	if p.waktu < _boleh.get(k, 0.0):
		return false
	_boleh[k] = p.waktu + jeda
	return true


func tick(delta: float, s: GameState, pemain: Pemain) -> void:
	for i in range(_nanti.size() - 1, -1, -1):
		_nanti[i][0] -= delta
		if _nanti[i][0] <= 0.0:
			var cb: Callable = _nanti[i][1]
			_nanti.remove_at(i)
			cb.call()
	if pemain != null and pemain.busy <= 0.0:
		if pemain.vehicle == "":
			_bahu(s, pemain)
			_berlari(pemain)
		elif pemain.speed_now > 95.0: _nyaris(s, pemain)
	_suasana -= delta
	if _suasana <= 0.0:
		_suasana = randf_range(1.4, 2.8)
		_terlihat(s)
	_nilai -= delta
	if _nilai <= 0.0 and pemain != null and pemain.vehicle == "" and pemain.busy <= 0.0:
		_nilai = 5.0
		_komentar(s, pemain)
	_sandung -= delta
	if _sandung <= 0.0:
		_sandung = 1.0
		for n in p.tampak:
			if n.anim == "lari" and not n.path.is_empty() and n.tugas.is_empty() and randf() < (0.012 if s.basah > 0.5 else 0.005):
				tersandung(n, s)
				break


## Pemain berjalan menembus orang: bahunya beradu.
func _bahu(s: GameState, pemain: Pemain) -> void:
	if pemain.speed_now < 34.0:
		return
	for n in p.tampak:
		var ke := n.pos - pemain.pos
		if absf(ke.x) > 13.0 or absf(ke.y) > 9.0 or ke.dot(pemain.facing()) <= 0.0 or n.gaya == "tamu" or n._aksi_sisa > 0.0:
			continue
		if not _siap("t:" + n.id, JEDA_TABRAK):
			continue
		var lari := pemain.speed_now > float(Db.bal.pemain.kecepatan) * 1.2
		pemain.speed_now *= 0.25
		p.obrolan.putus(n)
		var r := Batin.tabrak(s, n.id, lari)
		n.oleng(pemain.facing())
		Sfx.play("bentur", 0.12)
		if r.jatuh and not n.terpaku():
			tersandung(n, s, false)
		else:
			tunjukkan(n, r.emosi)
		_ucap(n, Db.batin.tabrak[r.kata])
		return


## Orang yang berpapasan ikut melihat keadaan pemain: baju penuh lumpur, atau wangi habis disetrika.
func _komentar(s: GameState, pemain: Pemain) -> void:
	var kotor := Badan.noda(s) > 0.6 or Badan.nilai(s, "b") < 14.0
	if not kotor and not Badan.wangi(s):
		return
	for n in p.tampak:
		if not n.bebas() or n.pos.distance_to(pemain.pos) > 72.0 or n.gaya == "tamu" or not _siap("k:" + n.id, 240.0):
			continue
		n.face(pemain.pos - n.pos)
		n._wait = maxf(n._wait, 2.0)
		p.balon.emot(n, "lumpur" if kotor else "bersih")
		_ucap(n, Db.badan.bau if kotor else Db.badan.wangi)
		if not kotor: Batin.rasa(s, n.id, "senang", 0.15)
		_nilai = 26.0
		return


func _nyaris(s: GameState, pemain: Pemain) -> void:
	for n in p.tampak:
		var ke := n.pos - pemain.pos
		var maju := pemain.kemudi.vel.normalized()
		if absf(ke.dot(maju)) < pemain.half.x + 13.0 and absf(ke.cross(maju)) < pemain.half.y + 9.0 and ke.dot(maju) > -4.0 and n.gaya != "tamu" and n.punya("jatuh") and _siap("r:" + n.id, 20.0):
			Batin.tabrak(s, n.id, true, true)
			p.w.drama.tertabrak(n)
			return
		if ke.length() > 54.0 or n.gaya == "tamu" or n.terpaku() or not _siap("n:" + n.id, 14.0):
			continue
		var r := Batin.tabrak(s, n.id, false, true)
		n.oleng((n.pos - pemain.pos).normalized() if ke.length() > 1.0 else Vector2.DOWN)
		tunjukkan(n, r.emosi)
		if _siap("n", 2.5): _ucap(n, Db.batin.tabrak[r.kata])
		return


## Suara keras di `at`: klakson, tabrakan, petir, atau sirene. Yang dekat bereaksi lebih dulu.
func bising(at: Vector2, kuat := 1.0) -> void:
	if not _siap("b", 2.0):
		return
	var s := p.w.sim.s
	var l := p.tampak.filter(func(n): return n.pos.distance_to(at) < RADIUS * kuat and n.gaya != "tamu" and n._aksi_sisa <= 0.0 and n.mode != "hadir")
	l.sort_custom(func(a, b): return a.pos.distance_squared_to(at) < b.pos.distance_squared_to(at))
	for i in mini(7, l.size()):
		var n: Warga = l[i]
		var takut := Batin.sifat(n.id, "takut")
		var k := "takut" if takut > 0.56 else ("marah" if Batin.sifat(n.id, "marah") > 0.45 else "tenang")
		_nanti.append([0.08 + n.pos.distance_to(at) / 900.0 + randf() * 0.12, func():
			if not is_instance_valid(n) or not n.visible: return
			if not n.terpaku(): n.face(at - n.pos)
			if k != "tenang":
				tunjukkan(n, "terkejut" if k == "takut" else "marah")
				Batin.rasa(s, n.id, k, 0.35, 0.4)
			elif i > 0: return
			if i < 2: _ucap(n, Db.batin.bising[k])])


## Yang berlari kadang tersandung, dan orang di dekatnya menengok.
func tersandung(n: Warga, s: GameState, malu := true) -> void:
	if not n.punya("jatuh"):
		return
	n.aksi("jatuh", 1.5)
	if malu:
		Batin.rasa(s, n.id, "malu", 0.5)
		_nanti.append([1.7, func(): if is_instance_valid(n) and n.visible: _ucap(n, Db.batin.jatuh)])
	for m in p.tampak:
		if m != n and m.bebas() and m.pos.distance_to(n.pos) < 100.0:
			m.face(n.pos - m.pos)
			var geli: bool = Batin.sifat(m.id, "ceria") > 0.6 and Batin.sifat(m.id, "ramah") < 0.75
			_nanti.append([0.7, func():
				if not is_instance_valid(m) or not m.visible: return
				tunjukkan(m, "tertawa" if geli else "terkejut")
				if not geli: _ucap(m, Db.batin.tolong)])
			break


## Orang di sekitar pertengkaran menoleh; yang dekat dengan keduanya melerai, anak-anak mundur.
func saksi(a: Warga, b: Warga, s: GameState) -> void:
	var tengah := (a.pos + b.pos) * 0.5
	for n in p.tampak:
		if n in [a, b] or not n.bebas() or n.pos.distance_to(tengah) > 135.0:
			continue
		n.face(tengah - n.pos)
		n._wait = 2.5
		p.balon.emot(n, Db.batin.emosi["takut" if n.anak() else ("curiga" if Batin.sifat(n.id, "usil") > 0.6 else "bingung")].ikon)


# ---------------------------------------------------------------- menonton kejadian lucu
const MEME_MAKS := 7
## cara bereaksi -> [gerak, ikon, perasaan, lama]
const CARA := {"tertawa": ["tawa", "tawa", "tertawa", 2.2], "tahan": ["cekikik", "malu", "tertawa", 2.0], "tepuk": ["tepuk", "senang", "senang", 2.0], "semangat": ["semangat", "energi", "bersemangat", 1.8],
	"kaget": ["kaget", "kaget", "terkejut", 1.1], "tatap": ["bingung", "bingung", "bingung", 2.2], "geleng": ["geleng", "bosan", "", 1.6], "tunjuk": ["tunjuk", "seru", "", 1.8], "tengok": ["tengok", "tanya", "", 2.0], "haru": ["sedih", "hati", "senang", 2.0]}


## Cara orang ini menanggapi, menurut wataknya. Jenis: lucu, aneh, kaget, tepuk, haru, panas (orang bertengkar).
static func cara(id: String, anak_: bool, jenis: String) -> String:
	var v := func(k: String) -> float: return Batin.sifat(id, k)
	match jenis:
		"lucu":
			if anak_: return "tunjuk" if v.call("usil") > 0.55 else "tertawa"
			if v.call("marah") > 0.55 and v.call("ceria") < 0.5: return "geleng"
			if v.call("ceria") > 0.6: return "tertawa"
			return "tahan" if v.call("ramah") > 0.5 else "tatap"
		"aneh":
			if v.call("takut") > 0.62: return "kaget"
			if anak_ or v.call("usil") > 0.58: return "tunjuk"
			return "tengok" if v.call("ramah") > 0.55 else "tatap"
		"kaget": return "geleng" if v.call("takut") < 0.3 else "kaget"
		"tepuk":
			if anak_ or v.call("usil") > 0.62: return "semangat"
			return "tepuk" if v.call("ramah") + v.call("ceria") > 0.9 else "tatap"
		"haru": return "haru" if v.call("ramah") > 0.5 else "tepuk"
		"panas":
			if v.call("takut") > 0.6: return "kaget"
			if v.call("usil") > 0.6: return "tahan"
			return "geleng" if v.call("ramah") > 0.5 else "tengok"
	return "tengok"


## Yang menonton di sekitar `at` bereaksi satu demi satu, masing-masing menurut wataknya: ada yang tertawa, ada yang menahannya, ada yang
## saling menatap bingung. Tawa menular ke yang periang di sebelahnya. Kembali daftar caranya.
func meme(at: Vector2, jenis: String, l: Array) -> Array:
	var out := []
	var s := p.w.sim.s
	var geli := 0
	for i in l.size():
		if out.size() >= MEME_MAKS: break
		var n: Warga = l[i]
		if not _siap("m:" + n.id, 3.0): continue
		var k := cara(n.id, n.anak(), jenis)
		if k == "tatap" and geli >= 2 and Batin.sifat(n.id, "ceria") > 0.42: k = "tertawa"      # ikut tertawa karena yang lain tertawa
		geli += int(k == "tertawa")
		out.append(k)
		var teman: Warga = l[i + 1] if k == "tatap" and i + 1 < l.size() and l[i + 1].pos.distance_to(n.pos) < 90.0 else null
		_nanti.append([0.12 + out.size() * 0.16 + randf() * 0.2, _bermeme.bind(n, k, at, teman)])
	if not out.is_empty() and randf() < 0.55:
		var n: Warga = l[randi() % mini(3, l.size())]
		_nanti.append([1.3, func(): if is_instance_valid(n) and n.visible and not p.balon.sesak(n.pos): _ucap(n, Db.meme.sorak[jenis])])
	if geli > 0: Batin.rasa(s, l[0].id, "senang", 0.25)
	return out


func _bermeme(n: Warga, k: String, at: Vector2, teman: Warga) -> void:
	if not is_instance_valid(n) or not n.visible or n.cakap: return
	var e: Array = CARA[k]
	var ke := teman.pos if teman != null and is_instance_valid(teman) else at
	if not n.terpaku(): n.face(ke - n.pos)
	p.balon.emot(n, e[1])
	n.aksi(e[0], e[3] + randf() * 0.6)
	if not n.terpaku(): n.face(ke - n.pos)
	if e[2] != "": Batin.rasa(p.w.sim.s, n.id, e[2], 0.25, 0.6)


## Pemain berlari lewat: satu dua orang menoleh, sisanya meneruskan urusannya.
func _berlari(pemain: Pemain) -> void:
	if pemain.speed_now < float(Db.bal.pemain.kecepatan) * 1.2 or not _siap("lari", 2.2): return
	var ada := 0
	for n in p.tampak:
		if ada >= 2: return
		if not n.bebas() or n.terpaku() or n.pos.distance_to(pemain.pos) > 86.0 or not _siap("l:" + n.id, 30.0): continue
		ada += 1
		n.face(pemain.pos - n.pos)
		n._wait = maxf(n._wait, 1.2)
		if Batin.sifat(n.id, "usil") > 0.55 and not p.balon.sesak(n.pos): _ucap(n, Db.meme.sorak.lari)
		elif Batin.sifat(n.id, "takut") > 0.62: p.balon.emot(n, "kaget")


## Gerak dan tanda di atas kepala untuk satu perasaan.
func tunjukkan(n: Warga, e: String, lama := 0.0) -> void:
	var d: Dictionary = Db.batin.emosi[e]
	p.balon.emot(n, d.ikon)
	n.aksi(d.anim, lama if lama > 0.0 else (0.9 if d.anim == "kaget" else 1.7))


## Rintik pertama atau hujan yang reda: beberapa orang di luar bereaksi, dan semua orang memikirkan ulang tujuannya.
func langit(apa: String) -> void:
	var s: GameState = p.w.sim.s
	var kata: Dictionary = Db.batin.langit[apa]
	var bicara := 0
	for n in p.tampak:
		n._cek = randf_range(0.1, 0.8)
		if bicara >= 4 or not n.bebas() or n.gaya == "tamu" or randf() < 0.3: continue
		bicara += 1
		p.balon.emot(n, "senang" if n.anak() or apa == "reda" else "kaget")
		if s.weather in ["deras", "petir"]: n.aksi("kaget", 0.7)
		_ucap(n, kata.anak if n.anak() else kata.dewasa)


func _ucap(n: Warga, l: Array) -> void:
	p.balon.ucap(n, l[randi() % l.size()])


## Perasaan dan kebutuhan yang kuat sesekali kelihatan pada orang yang sedang diam.
func _terlihat(s: GameState) -> void:
	var l := p.tampak.filter(func(n): return n.bebas() and p.waktu >= _boleh.get("s:" + n.id, 0.0) and (Batin.emosi(s, n.id) != "" or Batin.butuh(s, n.id) != ""))
	if l.is_empty():
		return
	var n: Warga = l[randi() % l.size()]
	_boleh["s:" + n.id] = p.waktu + randf_range(9.0, 16.0)
	var e := Batin.emosi(s, n.id)
	if e != "":
		tunjukkan(n, e, 2.2 if e == "sedih" else 0.0)
		return
	var b := Batin.butuh(s, n.id)
	p.balon.emot(n, Db.batin.butuh[b].ikon)
	if b == "haus": n.aksi("minum", 1.6)
	elif b == "capek": n.aksi("seka", 1.4)
