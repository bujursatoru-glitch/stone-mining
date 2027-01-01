class_name Panggung
extends Drama
## Mesin adegan yang naskahnya berupa data. Dipakai Duo (Reza dan Ladesh), Kampung (drama semua warga), dan Meme (Semesta Meme), jadi cara
## berjalan, berbicara, bergerak, dan bereaksinya hanya ditulis sekali di sini. Langkah dasarnya dari Drama.
##
## Pelaku ditulis dengan hurufnya: Duo memakai "r", "l", "w"; yang lain memakai "a", "b", "c"; "p" selalu pemain.
## Titik: "a", "a+40,0", "#warung", "#warung+10,20", "pusat", atau nama tempat.
## Langkah: kata, gerak, gaya, emot, hadap, tunggu, bunyi, ke, rapat, kejar, luncur, benda, angkut, pegang, lepas, saksi, ramai, reaksi, bantu,
## tanya, cabang, akhir, pemain, rasa, hubungan, selisih, damai, debu, kilau, urut; serta acak, ulang, dan jika yang diputuskan di awal.

const JARAK_LIHAT := 250.0
const JEDA_PUTUS := 2.0            ## jam permainan sebelum adegan yang terputus boleh dicoba lagi

var folder := "duo"                ## folder bunyinya di audio/
var _umur := 0.0
var _lihat := 0.0
var _diam := 0.0                   ## lama pemain berdiri menonton
var _ulangan := 0                  ## naik setiap adegan mulai, supaya perintah tertunda milik adegan lama diabaikan


# ---------------------------------------------------------------- titik dan pelaku
## Kerasnya suara di titik itu menurut jaraknya dari pemain, 0 sampai 1.
func keras(at: Vector2) -> float:
	return clampf(1.25 - at.distance_to(w.player.pos) / 330.0, 0.0, 1.0)


## Badan yang terlihat milik orang ini: dirinya sendiri, atau titik lain kalau ia sedang di dalam rumah.
func badan(n: Warga) -> Node2D:
	return n


func bunyi(n: String, at: Vector2, k := 1.0) -> void:
	var v := keras(at) * k * 0.8
	if v > 0.03: Sfx.play(folder + "/" + n, v, 0.05)


func orang(k: String) -> Variant:
	return w.player if k == "p" else kini.get("peran", {}).get(k)


## "r+40,0" menjadi titik di dunia yang tidak menabrak apa-apa.
func letak(k: String) -> Vector2:
	var geser := Vector2.ZERO
	var i := -1
	for j in range(1, k.length()):
		if k[j] in "+-":
			i = j
			break
	if i > 0:
		geser = Vector2(float(k.substr(i).trim_prefix("+").get_slice(",", 0)), float(k.get_slice(",", 1)))      # "+-28" berarti ke kiri 28
		k = k.left(i)
	var at := Vector2.ZERO
	var o: Variant = orang(k)
	if o is Warga: at = o.pos if not o.inside else badan(o).position
	elif o != null: at = o.pos
	elif k == "pusat": at = kini.get("pusat", w.player.pos)
	else: at = _tempat(k.trim_prefix("#"))
	return at if geser == Vector2.ZERO else w.grid.unstuck(at + geser, Warga.BADAN)


func _tempat(k: String) -> Vector2:
	return Tempat.titik(k)


## Titik di antara para pelaku yang terlihat: ke sanalah kamera dan penonton menghadap.
func tengah() -> Vector2:
	var at := Vector2.ZERO
	var n := 0
	for o: Warga in kini.get("orang", []):
		if o.visible and not o.inside:
			at += o.pos
			n += 1
	return at / n if n > 0 else w.player.pos


## Titik yang pantas dilirik kamera sekarang, atau INF. Hanya saat pemain berdiri menonton, jadi kendalinya tidak pernah diambil.
func sorot() -> Vector2:
	if kini.is_empty() or w.player.speed_now > 4.0 or w.player.vehicle != "": return Vector2.INF
	var at := tengah()
	return at if at.distance_to(w.player.pos) < 190.0 and _diam > 0.6 else Vector2.INF


## Warga lain yang bebas di sekitar titik itu, yang terdekat lebih dulu.
func _penonton(at: Vector2, jauh := 190.0) -> Array:
	var pelaku: Array = kini.get("orang", [])
	var o := w.penduduk.tampak.filter(func(n): return not n in pelaku and boleh_menonton(n) and n.gaya != "tamu" and n.bebas() and n.pos.distance_to(at) < jauh)
	o.sort_custom(func(a, b): return a.pos.distance_squared_to(at) < b.pos.distance_squared_to(at))
	return o


func boleh_menonton(_n: Warga) -> bool:
	return true


func _terlihat() -> bool:
	return w.player.visible and kini.orang.any(func(n): return badan(n).position.distance_to(w.player.pos) < JARAK_LIHAT)


## Desa sedang tenang: tidak ada keadaan darurat, tugas, atau sorotan kamera.
func luang() -> bool:
	var s := w.sim.s
	return s.kejadian.is_empty() and not Tugas.ada(s) and (w.sinema == null or not w.sinema.aktif) and w.tumpang.m == null


## Hitung berapa lama pemain berdiri menonton di dekat titik ini.
func _menonton(delta: float, jarak: float) -> void:
	_diam = _diam + delta if jarak < 190.0 and w.player.speed_now < 2.0 and w.control else 0.0


# ---------------------------------------------------------------- memulai dan menyelesaikan
## Mainkan naskah `d` dengan `peran` huruf -> Warga. Langkah pembuka tambahan boleh diberikan di `awal`.
func mainkan(d: Dictionary, peran: Dictionary, pelaku: Array, awal := []) -> void:
	_ulangan += 1
	mulai(d.id, pelaku, [])
	kini["def"] = d
	kini["simpanan"] = w.sim.s
	kini["peran"] = peran
	kini["nama"] = {"pemain": w.sim.s.player_name}
	for k in peran:
		kini.nama[k] = peran[k].def.nama
		kini.nama["s" + k] = NpcLogic.sapa(peran[k].def)
	kini["pusat"] = tengah()
	_umur = 0.0
	_lihat = 0.0
	kini.l = _susun(awal + d.l)


## Adegan yang terputus di tengah jalan (pemain pergi, pelakunya naik kendaraan) tidak langsung diulang dari awal. `catatan` milik panggungnya: {nanti: {id: jam}}.
func _tunda(catatan: Callable) -> void:
	if kini.is_empty() or _umur < 3.0 or not is_same(kini.get("simpanan"), w.sim.s): return           # permainan lain baru dimuat: jangan menulis ke sana
	var p: Dictionary = catatan.call(w.sim.s)
	var jam := Kejadian.sekarang(w.sim.s)
	p.nanti[kini.id] = snappedf(maxf(float(p.nanti.get(kini.id, -1.0)), jam + JEDA_PUTUS), 0.01)


func _lepas(n: Warga) -> void:
	n.gaya_jalan = ""
	n.dikendali = false
	n.genggam("")
	super(n)


# ---------------------------------------------------------------- menyusun langkah
func _susun(langkah: Array) -> Array:
	var out := []
	for x: Array in langkah:
		match x[0]:
			"acak": out.append_array(_susun(x[1 + randi() % (x.size() - 1)]))
			"ulang":
				for i in int(x[1]): out.append_array(_susun(x[2]))
			"jika":
				if _cocok(x[1]): out.append_array(_susun(x[2]))
				elif x.size() > 3: out.append_array(_susun(x[3]))
			"ke":                                      # ["ke", [[orang, titik, "lari"/"jalan", gaya], ...], jarak]
				var e := []
				for y in x[1]:
					var n: Warga = orang(y[0])
					var satu := [n, Vector2.ZERO, y.size() > 2 and y[2] == "lari"]
					e.append(satu)
					out.append(["lalu", func():                  # titiknya dihitung sekali saat langkahnya mulai, jadi "r+40,0" tidak ikut bergeser
						satu[1] = letak(y[1])
						n.gaya_jalan = y[3] if y.size() > 3 else ""])
				out.append(["ke", e, float(x[2]) if x.size() > 2 else 12.0])
				for y in x[1]:
					if (y[1] as String).begins_with("sofa_"):    # tepat di bantalannya, bukan di pinggir sofa
						out.append(["lalu", func():
							orang(y[0]).pos = letak(y[1])
							orang(y[0]).position = orang(y[0]).pos.round()])
			"bantu":                                   # ["bantu", orang, teks, ikon, cabang, detik]
				out.append(["bantu", orang(x[1]), (x[2] as String).format(kini.get("nama", {})), x[3], _ke_cabang.bind(x[4]), float(x[5]) if x.size() > 5 else 5.0])
			"tanya":                                   # ["tanya", orang, [kalimat], [[jawaban, cabang, ikon], ...], raut]
				out.append(["dialog", _dialog.bind(x)])
				out.append(["lalu", func(): if kini.get("jawab", "") != "": _ke_cabang(kini.jawab)])
			_: out.append(x)
	return out


## Syarat untuk langkah "jika" dan pilihan "akhir".
func _cocok(y: Dictionary) -> bool:
	var s := w.sim.s
	if y.has("pemain") and w.player.pos.distance_to(tengah()) > float(y.pemain): return false
	if y.has("malam") and (s.hour >= 18.5 or s.hour < 5.5) != y.malam: return false
	if y.has("hubungan") and not Sosial.status(s, orang(y.hubungan[0]).id, orang(y.hubungan[1]).id) in y.hubungan.slice(2): return false
	if y.has("sifat"):                                 # {"sifat": ["a", "marah", 0.5]}; batas negatif berarti di bawahnya
		var v := Batin.sifat(orang(y.sifat[0]).id, y.sifat[1])
		if (v < float(y.sifat[2])) if float(y.sifat[2]) >= 0.0 else (v > -float(y.sifat[2])): return false
	if y.has("kenal") and Hubungan.teman(s, orang(y.kenal[0]).id) < float(y.kenal[1]): return false
	return not y.has("peluang") or randf() < float(y.peluang)


func _ke_cabang(k: String) -> void:
	var d: Dictionary = kini.def
	if d.get("cabang", {}).has(k): cabang(_susun(d.cabang[k]))


func _dialog(ui: Antarmuka, x: Array) -> Dialog:
	var n: Warga = orang(x[1])
	var teks: String = (x[2][randi() % x[2].size()] as String).format(kini.nama)
	var g := Dialog.new(ui, n.id, [teks], x[3].map(func(j): return [(j[0] as String).format(kini.nama), jawab.bind(j[1]), j[2]]))
	g.raut = x[4] if x.size() > 4 else "biasa"
	g.boleh_pergi = false
	return g


# ---------------------------------------------------------------- langkah
## Langkah yang unsur keduanya huruf pelaku.
const BERPELAKU := ["suara", "kata", "gerak", "gaya", "emot", "hadap", "luncur", "pegang", "lepas", "rasa", "suka", "kilau", "debu"]


func _langkah(x: Array, baru: bool) -> bool:
	var t: float = kini.t
	var n: Variant = orang(x[1]) if x.size() > 1 and x[1] is String and x[0] in BERPELAKU else null
	match x[0]:
		"kata":                            # ["kata", orang, [kalimat], tunggu]
			if baru:
				var teks: String = (x[2][randi() % x[2].size()] as String).format(kini.nama)
				kini["lama"] = 1.0 + teks.length() * 0.047
				kata(n if not n is Warga else badan(n), teks, kini.nama)
				if n is Warga and not n.inside and not n.terpaku() and n.anim in ["diam", "debat", "lambai", "tengok", "salam", "bersih", "siul"] and n.punya("bicara"): n.set_anim("bicara")
			if t < (float(x[3]) if x.size() > 3 else float(kini.lama)): return false
			if n is Warga and n.anim == "bicara": n.set_anim("diam")
			return true
		"gerak":
			if baru: gerak(n, x[2])
			return t >= (float(x[3]) if x.size() > 3 else 0.0)
		"gaya":                            # seperti gerak, tetapi yang sedang duduk dibiarkan duduk
			if baru and not n.terpaku(): gerak(n, x[2])
			return t >= (float(x[3]) if x.size() > 3 else 0.0)
		"emot":
			if baru: w.penduduk.balon.emot(badan(n), x[2])
			return true
		"hadap":
			if not n.terpaku(): n.face(letak(x[2]) - n.pos)
			return true
		"bunyi":
			bunyi(x[1], badan(kini.orang[0]).position, float(x[2]) if x.size() > 2 else 0.8)
			return true
		"rapat": return _rapat(baru)
		"kejar": return _kejar(x, baru)
		"luncur": return _luncur(n, x, baru)
		"urut": return _urut(x, baru)
		"jalan":                           # ["jalan", orang, x, y, gaya, laju]: di dalam urut, menuju titik dari pusat panggungnya
			var m: Warga = orang(x[1])
			kini.urut.tuju[m] = [kini.urut.pusat + Vector2(float(x[2]), float(x[3])), x[4] if x.size() > 4 else "", float(x[5]) if x.size() > 5 else 62.0]
			m.dikendali = true
			return true
		"benda":                           # ["benda", gambar, titik]
			var b := Art.sprite(x[1])
			b.position = letak(x[2]).round()
			w.sorted.add_child(b)
			_barang.append(b)
			return true
		"angkut":                          # benda terakhir diambil lagi
			if not _barang.is_empty(): _barang.pop_back().queue_free()
			return true
		"pegang":                          # ["pegang", orang, gambar]: barangnya terlihat di tangan sampai dilepas
			n.genggam(x[2])
			return true
		"lepas":
			n.genggam("")
			return true
		"saksi":                           # ["saksi", [kalimat], ikon]
			_saksi(badan(kini.orang[0]).position, kini.orang, x[1] if x.size() > 1 else kini.def.komentar, x[2] if x.size() > 2 else "")
			return true
		"ramai":                           # ["ramai", gerak, detik]: semua yang menonton ikut
			for o: Warga in _penonton(kini.orang[0].pos, 230.0):
				if not o.terpaku(): o.face(kini.orang[0].pos - o.pos)
				o.aksi(x[1], float(x[2]) + randf() * 0.8)
				w.penduduk.balon.emot(o, "tawa")
				Batin.rasa(w.sim.s, o.id, "senang", 0.3)
			return true
		"reaksi":                          # ["reaksi", jenis]: tiap penonton bereaksi menurut wataknya sendiri
			w.penduduk.reaksi.meme(tengah(), x[1] if x.size() > 1 else kini.def.reaksi, _penonton(tengah(), 210.0))
			return true
		"rasa":                            # ["rasa", orang, emosi, kuat]
			w.penduduk.reaksi.tunjukkan(n, x[2], 0.0)
			Batin.rasa(w.sim.s, n.id, x[2], float(x[3]) if x.size() > 3 else 0.5)
			return true
		"hubungan":                        # ["hubungan", a, b, geser]
			Sosial.ubah(w.sim.s, orang(x[1]).id, orang(x[2]).id, float(x[3]), kini.get("tempat", ""))
			return true
		"selisih":                         # ["selisih", a, b, soal]: keduanya berselisih sampai berbaikan atau reda sendiri
			Sosial.berselisih(w.sim.s, orang(x[1]).id, orang(x[2]).id, x[3], kini.get("tempat", ""))
			return true
		"damai":
			Sosial.berdamai(w.sim.s, orang(x[1]).id, orang(x[2]).id, kini.get("tempat", ""))
			return true
		"suka":                            # ["suka", orang, banyaknya]: orang ini jadi lebih menyukai pemain
			Hubungan.tambah(w.sim.s, n.id, float(x[2]), float(x[2]) * 0.5)
			w.penduduk.balon.emot(n, "hati")
			return true
		"debu":
			w.fx.dust(n.pos + Vector2(0, 2))
			return true
		"kilau":
			for i in 5: w.fx.add("ui/kilau", n.pos + Vector2(randf_range(-14, 14), randf_range(-46, -14)), Vector2(0, -12), 0.9, Color("ffe9a0"))
			return true
		"pemain":                          # ["pemain", gerak, detik]
			if w.player.vehicle == "": w.player.play_action(x[1], float(x[2]))
			return true
		"cabang":
			_ke_cabang(x[1])
			return true
		"akhir":                           # penyelesaian pertama yang syaratnya terpenuhi, dari "akhir" di naskahnya
			for a in kini.def.get("akhir", []):
				if _cocok(a.get("bila", {})):
					kini["penutup"] = a.get("nama", "")
					cabang(_susun(a.l))
					return true
			return true
	return super(x, baru)


## Dua pelaku pertama berdiri berhadapan: yang duduk bangun dulu, yang jauh mendekat.
func _rapat(baru: bool) -> bool:
	var r: Warga = kini.orang[0]
	var l: Warga = kini.orang[1]
	var sisi := 1.0 if l.pos.x >= r.pos.x else -1.0
	if baru:
		if not r.terpaku() and not l.terpaku() and absf(l.pos.x - r.pos.x) > 24.0 and absf(l.pos.x - r.pos.x) < 52.0 and absf(l.pos.y - r.pos.y) < 10.0:
			r.face(l.pos - r.pos)
			l.face(r.pos - l.pos)
			kini["pusat"] = (r.pos + l.pos) * 0.5
			return true
		var dasar := r.pos
		if r.terpaku(): dasar = w.grid.unstuck(r.pos + Vector2(0, 24), Warga.BADAN)
		elif l.terpaku() and l.kursi >= 0: dasar = w.grid.unstuck(l.pos + Vector2(-sisi * 36.0, 26), Warga.BADAN)
		kini["rapat"] = [dasar, w.grid.unstuck(dasar + Vector2(sisi * 36.0, 0), Warga.BADAN)]
	if not _pergi(["ke", [[r, kini.rapat[0], false], [l, kini.rapat[1], false]], 9.0], baru): return false
	if kini.is_empty(): return true
	r.face(l.pos - r.pos)
	l.face(r.pos - l.pos)
	kini["pusat"] = (r.pos + l.pos) * 0.5
	return true


## Tengah lingkaran kejar-kejaran.
func _putaran(b: Warga) -> Vector2:
	return b.pos


## ["kejar", pengejar, buron, detik, gaya pengejar, gaya buron]: berputar-putar mengitari tempat itu.
func _kejar(x: Array, baru: bool) -> bool:
	var a: Warga = orang(x[1])
	var b: Warga = orang(x[2])
	if baru:
		kini["putar"] = {"pusat": _putaran(b), "sudut": (b.pos - a.pos).angle(), "macet": 0.0, "arah": 1.0 if randf() < 0.5 else -1.0, "t": 0.0}
		for n: Warga in [a, b]:
			if n.kursi >= 0: w.penduduk.lepas(n)
			n.dikendali = true
			n.path = PackedVector2Array()
	var k: Dictionary = kini.putar
	var delta := clampf(kini.t - float(k.t), 0.0, 0.1)
	k.t = kini.t
	if kini.t >= float(x[3]):
		for n: Warga in [a, b]:
			n.dikendali = false
			n.set_anim("diam")
		return true
	var q: Vector2 = k.pusat + Vector2(cos(k.sudut) * 84.0, sin(k.sudut) * 36.0)
	var lama := b.pos
	b.kejar(q, delta, 116.0, x[5] if x.size() > 5 else "")
	k.macet = float(k.macet) + delta if b.pos.distance_to(lama) < 40.0 * delta else 0.0
	if b.pos.distance_to(q) < 20.0 or float(k.macet) > 0.25:
		k.sudut += 0.75 * float(k.arah)
		if float(k.macet) > 0.25: k.macet = 0.0
	if a.pos.distance_to(b.pos) > 34.0: a.kejar(b.pos, delta, 122.0 if a.pos.distance_to(b.pos) > 70.0 else 104.0, x[4] if x.size() > 4 else "")
	else:
		a.face(b.pos - a.pos)
		a.advance(delta)
	for n: Warga in [a, b]: n.position = n.pos.round()
	return false


## ["luncur", orang, jarak x, detik, gerak, benda]: meluncur lurus, misalnya di atas kursi beroda.
func _luncur(n: Warga, x: Array, baru: bool) -> bool:
	if baru:
		kini["luncur"] = {"t": 0.0, "b": null}
		n.dikendali = true
		n.face(Vector2(float(x[2]), 0), true)
		n.set_anim(n.bisa(x[4]))
		if x.size() > 5 and x[5] != "":
			var b := Art.sprite(x[5] + "/0")
			w.sorted.add_child(b)
			_barang.append(b)
			kini.luncur.b = b
	var k: Dictionary = kini.luncur
	var delta := clampf(kini.t - float(k.t), 0.0, 0.1)
	k.t = kini.t
	var maju := float(x[2]) / float(x[3])
	n.pos = w.grid.slide(n.pos, Warga.BADAN, Vector2(maju * delta * (1.4 - 0.8 * kini.t / float(x[3])), 0))
	n.position = n.pos.round()
	n.advance(delta)
	if k.b != null:
		Art.put(k.b, "%s/%d" % [x[5], int(kini.t * 14.0) % 8])
		k.b.position = n.pos.round() + Vector2(0, -1)
	if kini.t < float(x[3]): return false
	n.dikendali = false
	return true


func _pusat_urut() -> Vector2:
	return kini.get("pusat", tengah())


## ["urut", lama, [[detik, langkah...], ...]]: langkah menurut detiknya, untuk adegan yang gerak dan ucapannya saling menindih. Langkah
## "jalan" membuat orangnya berpindah sambil yang lain tetap bermain.
func _urut(x: Array, baru: bool) -> bool:
	if baru: kini["urut"] = {"i": 0, "t": 0.0, "tuju": {}, "pose": {}, "banting": [], "pusat": _pusat_urut()}
	var k: Dictionary = kini.urut
	var delta := clampf(kini.t - float(k.t), 0.0, 0.1)
	k.t = kini.t
	while k.i < x[2].size() and kini.t >= float(x[2][k.i][0]):
		var y: Array = (x[2][k.i] as Array).slice(1)
		k.i += 1
		if not _urut_khusus(y):
			var n: Variant = orang(y[1]) if y.size() > 1 and y[1] is String else null
			match y[0]:
				"kata": ucapkan(n, (y[2][randi() % y[2].size()] as String).format(kini.nama), float(y[3]) if y.size() > 3 else 0.0)
				"gerak":
					if k.tuju.has(n): k.pose[n] = y[2]
					else: gerak(n, y[2])
				_: _langkah(y, true)
		if kini.is_empty(): return true
	_urut_jalan(k)
	for n: Warga in k.tuju.keys():
		var e: Array = k.tuju[n]
		if n.kejar(e[0], delta, e[2], e[1]) < 5.0:
			k.tuju.erase(n)
			n.dikendali = false
			var lawan: Array = kini.orang.filter(func(o): return o != n)
			if not lawan.is_empty(): n.face(lawan[0].pos - n.pos)
			gerak(n, k.pose.get(n, "diam"))
			k.pose.erase(n)
		n.position = n.pos.round()
	if kini.t < float(x[1]): return false
	for n: Warga in kini.orang: n.dikendali = false
	return true


## Langkah di dalam "urut" yang perlu diperlakukan lain oleh panggung tertentu. Kembali true kalau sudah ditangani.
func _urut_khusus(_y: Array) -> bool:
	return false


func _urut_jalan(_k: Dictionary) -> void:
	pass


# ---------------------------------------------------------------- ucapan
## Ucapan adegan: balon di atas kepala, suara bicaranya, dan takarir di bawah layar kalau pemain cukup dekat.
func ucapkan(n: Node2D, t: String, lama := 0.0) -> float:
	var hasil := w.penduduk.balon.ucap(n, t, lama)
	var at: Vector2 = n.position
	w.takarir(n, t, hasil)
	Celoteh.ucap(n, t, keras(at))
	return hasil


func kata(n: Node2D, x: Variant, isi := {}) -> void:
	var t: String = x if x is String else x[randi() % x.size()]
	ucapkan(n, t.format(kini.get("nama", {}) if n is Warga else isi))
	if n is Warga and not n.terpaku() and n.anim == "diam" and n.punya("bicara"): n.set_anim("bicara")
