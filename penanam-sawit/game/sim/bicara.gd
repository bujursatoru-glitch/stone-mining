class_name Bicara
extends RefCounted
## Percakapan bebas dengan warga. Ketikan pemain dimengerti lewat Paham, lalu dijawab menurut umur, sifat, suasana hati, ingatan, dan keadaan desa saat itu.
## Semuanya berjalan di perangkat, tanpa jaringan. Isinya di data/bicara.json.
##
## Konteks `c` hidup selama satu percakapan: {n: {niat: berapa kali}, lalu: niat terakhir, tunggu: pertanyaan warga yang belum dijawab, letak: Callable(id) -> nama tempat}.
## Jawaban: {teks: [kalimat], raut, gerak, emot, niat, akhir: bool, opsi: [[teks, kunci]], aksi: [[teks, jenis, id]]}

const YA := ["ya", "iya", "boleh", "oke", "ok", "mau", "siap", "ayo", "betul", "setuju", "sudah", "yes", "sure"]
const TIDAK := ["tidak", "belum", "nanti", "malas", "ogah", "no", "nope"]
const TERUS := ["terus", "lalu", "lanjut", "kenapa", "masa", "maksudnya"]
const DIINGAT := ["sedih", "senang", "kesehatan", "uang"]
const PANJANG_FAKTA := 32


static func konteks(letak: Callable = Callable()) -> Dictionary:
	return {"n": {}, "lalu": "", "tunggu": {}, "letak": letak, "putar": 0}


## anak, muda, dewasa, atau tua.
static func golongan(id: String) -> String:
	if NpcLogic.gaya(Db.orang(id)) in ["murid_sd", "kecil", "murid_smp"]: return "anak"
	var u := Batin.umur(id)
	return "muda" if u < 25 else ("tua" if u >= 57 else "dewasa")


# ---------------------------------------------------------------- merangkai kalimat
static func _acak(s: GameState, id: String, c: Dictionary, n: int) -> int:
	c.putar += 1
	return absi(hash([id, s.day, int(c.putar), int(s.hour)])) % maxi(1, n)


## Satu kalimat dari kumpulan menurut golongannya. Kalimat khas golongan lebih sering dipakai daripada yang umum.
static func _dari(s: GameState, id: String, c: Dictionary, k: String) -> String:
	var d: Dictionary = Db.bicara.jawab.get(k, {})
	var l: Array = d.get("anak" if k == "cinta" and NpcLogic.gaya(Db.orang(id)) in NpcLogic.ANAK else golongan(id), [])
	var umum: Array = d.get("semua", [])
	if l.is_empty() or k != "cinta" and golongan(id) != "anak" and not umum.is_empty() and _acak(s, id, c, 5) < 2: l = umum
	return "" if l.is_empty() else l[_acak(s, id, c, l.size())]


static func _satu(s: GameState, id: String, c: Dictionary, l: Array) -> String:
	return "" if l.is_empty() else l[_acak(s, id, c, l.size())]


static func _isi(s: GameState, id: String, c: Dictionary, t: String, lain := {}) -> String:
	var d := {"pemain": s.player_name, "nama": Db.orang(id).get("nama", ""), "kerja": ""}
	if t.contains("{kerja}"):
		var di := _letak(c, id)
		d.kerja = _satu(s, id, c, Db.bicara.kerja).format({"tempat": di}) if di != "" else ""
	if t.contains("{kesan"):
		d["kesan"] = kesan(s, id)
		d["kesan_kecil"] = Sapaan._kecil(kesan(s, id))
	d.merge(lain, true)
	return t.format(d).replace("  ", " ").strip_edges()


static func _letak(c: Dictionary, id: String) -> String:
	var f: Callable = c.get("letak", Callable())
	return str(f.call(id)) if f.is_valid() else ""


## Pendapatnya tentang pemain, dari yang ia alami sendiri.
static func kesan(s: GameState, id: String) -> String:
	var k: Dictionary = Db.bicara.kesan
	var i := absi(id.hash()) % 7
	if Batin.punya(s, id, "ganggu") or Batin.punya(s, id, "tabrak"): return k.ganggu[i % k.ganggu.size()]
	if Batin.punya(s, id, "bantu") or Batin.punya(s, id, "hibur"): return k.bantu[i % k.bantu.size()]
	var t := Hubungan.teman(s, id)
	var j := "akrab" if t >= 60.0 else ("sahabat" if t >= 25.0 else ("ragu" if Hubungan.percaya(s, id) < 8.0 and t < 6.0 else "baru"))
	return k[j][i % k[j].size()]


static func _hasil(teks: Array, raut := "biasa", gerak := "bicara", emot := "") -> Dictionary:
	return {"teks": teks.filter(func(t): return t != ""), "raut": raut, "gerak": gerak, "emot": emot, "niat": "", "akhir": false, "opsi": [], "aksi": []}


# ---------------------------------------------------------------- membuka percakapan
## Kalimat pertama. Kalau kemarin pemain curhat, itu yang ditanyakan lebih dulu.
static func mulai(sim: Sim, id: String, c: Dictionary) -> Dictionary:
	var s := sim.s
	var l := lanjutan(s, id)
	if l != "":
		c.tunggu = {"jenis": "balik", "opsi": Db.bicara.lanjut_opsi, "niat": "lanjut"}
		Batin.isi(s, id).erase("p")
		var r := _hasil([l], "cemas")
		r.opsi = _opsi(c.tunggu)
		return r
	var out := [_dari(s, id, c, "salam")]
	var f := fakta_ingat(s, id, c)
	if f != "" and _acak(s, id, c, 3) == 0: out = [f]
	var r2 := _hasil(out.map(func(t): return _isi(s, id, c, t)), Sapaan.raut(s, id), "lambai")
	return r2


## Pertanyaan lanjutan dari yang diceritakan pemain pada hari sebelumnya, atau "".
static func lanjutan(s: GameState, id: String) -> String:
	var p: Variant = s.batin.get(id, {}).get("p")
	if not p is Array or int(p[0]) >= s.day or s.day - int(p[0]) > 5: return ""
	var l: Array = Db.bicara.lanjut.get(p[1], [])
	return "" if l.is_empty() else l[(s.day + absi(id.hash())) % l.size()]


## Sesuatu tentang pemain yang masih ia ingat, atau "".
static func fakta_ingat(s: GameState, id: String, c: Dictionary) -> String:
	var f: Dictionary = s.batin.get(id, {}).get("f", {})
	var l: Array = Db.bicara.fakta.filter(func(x): return f.has(x.id) and int(f[x.id][1]) < s.day)
	if l.is_empty(): return ""
	var x: Dictionary = l[_acak(s, id, c, l.size())]
	return (x.ingat[_acak(s, id, c, x.ingat.size())] as String).format([f[x.id][0]])


static func _opsi(t: Dictionary) -> Array:
	var out := []
	for i in t.get("opsi", []).size(): out.append([t.opsi[i][0], "o:%d" % i])
	return out


## Contoh yang bisa ditanyakan, berganti-ganti dan tidak mengulang yang baru saja dibahas.
static func saran(s: GameState, id: String, c: Dictionary, n := 6) -> Array:
	var l: Array = Db.bicara.saran.filter(func(x): return not c.n.has(x.niat))
	var out := []
	var geser: int = absi(id.hash()) + int(c.putar) + s.day
	for i in l.size():
		var x: Dictionary = l[(i * 7 + geser) % l.size()]
		if golongan(id) != "anak" or not x.niat in ["kerja", "arti", "uang"]: out.append([x.teks, x.kunci_kata])
		if out.size() >= n: break
	return out


# ---------------------------------------------------------------- menjawab
static func jawab(sim: Sim, id: String, ketikan: String, c: Dictionary) -> Dictionary:
	var s := sim.s
	var teks := ketikan.strip_edges().left(160)
	var p := Paham.baca(teks)
	var niat: String = p.niat
	var kata: PackedStringArray = (p.kata as String).split(" ", false)
	if not c.tunggu.is_empty():
		var r := _balas_tunggu(sim, id, teks, p, kata, c)
		if not r.is_empty(): return _selesai(sim, id, c, r)
	if niat == "" and kata.size() <= 3 and kata.size() > 0:
		if kata[0] in YA: niat = "ya"
		elif kata[0] in TIDAK: niat = "tidak"
		elif kata[0] in TERUS: niat = "terus"
	if niat == "" and p.barang != "": niat = "harga"
	if niat == "" or niat in ["nasihat", "kesehatan", "uang", "anak"]:
		if not _tahu(p.kata).is_empty() and (niat != "uang" or not p.kata.contains("pinjam")): niat = "tahu"
	var n := int(c.n.get(niat, 0))
	c.n[niat] = n + 1
	var r := _jawab(sim, id, niat, p, c, n)
	r.niat = niat
	return _selesai(sim, id, c, r)


static func _jawab(sim: Sim, id: String, niat: String, p: Dictionary, c: Dictionary, n: int) -> Dictionary:
	var s := sim.s
	if n >= 2 and niat in ["kabar", "harga", "cuaca", "diri", "aku", "mesin", "tokoh", "cinta", "arti"]:
		return _hasil([_dari(s, id, c, "ulang")], "biasa", "bingung", "bingung")
	match niat:
		"kasar": return _kasar(sim, id, c, n)
		"maaf": return _maaf(s, id, c)
		"harga": return _harga(s, id, c, p)
		"cuaca": return _cuaca(s, id, c)
		"jalan": return _jalan(s, id, c, p)
		"orang": return _orang(s, id, c, p)
		"sawit", "tahu": return _sawit(s, id, c, p)
		"kerja": return _kerja(s, id, c)
		"gosip": return _gosip(s, id, c)
		"diri": return _diri(s, id, c, p, n)
		"uang": return _uang(sim, id, c)
		"makan": return _makan(sim, id, c)
		"ajak": return _ajak(s, id, c)
		"lucu": return _lucu(s, id, c, p, n)
		"aku": return _hasil([_isi(s, id, c, _dari(s, id, c, "aku_kenal")), fakta_ingat(s, id, c)], Sapaan.raut(s, id))
		"puji":
			if n == 0: Batin.rasa(s, id, "senang", 0.45)
			return _balik(s, id, c, _hasil([_isi(s, id, c, _dari(s, id, c, "puji"))], "senang", "tawa", "senang"), "puji", 3)
		"terima_kasih": return _hasil([_isi(s, id, c, _dari(s, id, c, "terima_kasih"))], "senang")
		"semangat":
			if Batin.emosi(s, id) in ["sedih", "kecewa", "takut"]:
				Batin.hibur(s, id)
				return _hasil([Db.batin.terima_hibur[_acak(s, id, c, Db.batin.terima_hibur.size())]], "senang", "bicara", "hati")
			return _hasil([_isi(s, id, c, _dari(s, id, c, "semangat"))], "senang", "tawa")
		"sedih":
			_titip(s, id, "sedih")
			return _balik(s, id, c, _hasil([_isi(s, id, c, _dari(s, id, c, "sedih"))], "cemas", "bicara", "hati"), "sedih", 1)
		"senang":
			_titip(s, id, "senang")
			return _balik(s, id, c, _hasil([_isi(s, id, c, _dari(s, id, c, "senang"))], "senang", "tawa", "senang"), "senang", 2)
		"kesehatan":
			if not s.sakit.is_empty(): _titip(s, id, "kesehatan")
			var r := _hasil([_isi(s, id, c, _dari(s, id, c, "kesehatan"))], "cemas")
			r.aksi.append([Db.bicara.bingkai.tandai, "tandai", "puskesmas"])
			return r
		"pamit":
			var r := _hasil([_isi(s, id, c, _dari(s, id, c, "pamit"))], "senang", "lambai")
			r.akhir = true
			return r
		"cinta": return _hasil([_isi(s, id, c, _dari(s, id, c, "cinta"))], "kaget" if n == 0 else "biasa", "kaget" if golongan(id) != "anak" else "bingung", "malu" if Db.batin.emosi.has("malu") else "")
		"ya", "tidak", "terus", "nasihat", "arti", "tokoh", "mesin", "anak", "salam":
			return _balik(s, id, c, _hasil([_isi(s, id, c, _dari(s, id, c, niat))], Sapaan.raut(s, id)), niat, 2)
		"toktok": return _toktok(s, id, c)
		"kabar":
			var hati := Batin.ujar(s, id)
			return _balik(s, id, c, _hasil([hati if hati != "" and _acak(s, id, c, 3) < 2 else _isi(s, id, c, _dari(s, id, c, "kabar"))], Sapaan.raut(s, id)), "kabar", 1)
	return _bingung(s, id, c, p)


## Sentuhan terakhir: suasana hati ikut terdengar, sifatnya tampak, dan kedekatan bertambah sekali sehari.
static func _selesai(sim: Sim, id: String, c: Dictionary, r: Dictionary) -> Dictionary:
	var s := sim.s
	c.lalu = r.niat
	if not Layanan.sudah(s, "ngobrol_" + id) and not r.niat in ["kasar", "", "pamit"]:
		Layanan.tandai(s, "ngobrol_" + id)
		Hubungan.tambah(s, id, 1.2, 0.8)
		Batin.isi(s, id).b = maxf(0.0, float(Batin.isi(s, id).b) - 30.0)
		s.bump("ngobrol")
	if r.teks.is_empty(): r.teks = [_isi(s, id, c, _dari(s, id, c, "bingung"))]
	var jumlah: int = c.n.values().reduce(func(a, b): return a + b, 0)
	if jumlah == 1 and not r.niat in ["kasar", "maaf", "pamit", "sedih", "cinta"]:       # sekali di awal, bukan setiap kalimat
		var e := Batin.emosi(s, id)
		var l: Array = Db.bicara.suasana.get(e if e != "" else Batin.butuh(s, id), [])
		if not l.is_empty(): r.teks[0] = _satu(s, id, c, l) + " " + r.teks[0]
	elif r.raut == "senang" and golongan(id) != "tua" and _acak(s, id, c, 4) == 0 and Batin.sifat(id, "ceria") > 0.62 and r.teks[0].length() < 90:
		r.teks[0] += " " + _satu(s, id, c, Db.bicara.tambah.ceria)
	if r.opsi.is_empty() and r.aksi.is_empty() and c.tunggu.is_empty() and not r.akhir and jumlah >= 2 and not r.niat in ["kasar", "maaf", "pamit", "sedih", ""]:
		_tanya_fakta(s, id, c, r)
	sim.after()
	return r


## Warga juga ingin tahu tentang pemain: satu pertanyaan per hari, jawabannya diingat.
static func _tanya_fakta(s: GameState, id: String, c: Dictionary, r: Dictionary) -> void:
	if Layanan.sudah(s, "fakta_" + id) or _acak(s, id, c, 2) == 1: return
	var f: Dictionary = s.batin.get(id, {}).get("f", {})
	var l: Array = Db.bicara.fakta.filter(func(x): return not f.has(x.id))
	if l.is_empty(): return
	var x: Dictionary = l[absi(hash([id, s.day])) % l.size()]
	Layanan.tandai(s, "fakta_" + id)
	r.teks.append(x.tanya)
	c.tunggu = {"jenis": "fakta", "id": x.id}


static func _balik(s: GameState, id: String, c: Dictionary, r: Dictionary, niat: String, satu_dari: int) -> Dictionary:
	var l: Array = Db.bicara.balik.get(niat, [])
	if l.is_empty() or c.has("balik_" + niat) or _acak(s, id, c, satu_dari) != 0: return r
	c["balik_" + niat] = true
	var x: Array = l[_acak(s, id, c, l.size())]
	r.teks.append(x[0])
	c.tunggu = {"jenis": "balik", "opsi": x[1], "niat": niat}
	r.opsi = _opsi(c.tunggu)
	return r


## Pemain menjawab pertanyaan warga, dengan tombol atau ketikan. {} kalau ternyata ia membicarakan hal lain.
static func _balas_tunggu(sim: Sim, id: String, teks: String, p: Dictionary, kata: PackedStringArray, c: Dictionary) -> Dictionary:
	var s := sim.s
	var t: Dictionary = c.tunggu
	match t.jenis:
		"cerita":
			c.tunggu = {}
			if p.niat in ["kasar", "pamit"] or teks.length() < 4: return {}
			_titip(s, id, "sedih" if p.nada <= 0.0 else "senang")
			var r := _hasil([_satu(s, id, c, Db.bicara.dengar)], "cemas", "diam", "hati")
			r.niat = "sedih"
			if int(t.get("n", 0)) < 2:
				c.tunggu = {"jenis": "cerita", "n": int(t.get("n", 0)) + 1}
			elif not Layanan.sudah(s, "lega"):
				Layanan.tandai(s, "lega")
				s.energy = minf(s.max_energy(), s.energy + 6.0)
				Hubungan.tambah(s, id, 1.5, 2.5)
			return r
		"tebak":
			c.tunggu = {}
			var x: Dictionary = Db.bicara.tebak[int(t.i)]
			var benar: bool = kata.size() > 0 and x.kunci_kata.any(func(k): return Paham._kena(p.kata, k))
			var r := _hasil([_satu(s, id, c, Db.bicara.tebak_betul), x.jawab] if benar else [_satu(s, id, c, Db.bicara.tebak_salah).format([x.jawab])], "kaget" if benar else "senang", "tawa", "tertawa")
			r.emot = "tawa"
			r.niat = "lucu"
			Batin.rasa(s, id, "tertawa", 0.4)
			return r
		"fakta":
			c.tunggu = {}
			var x: Dictionary = Db.bicara.fakta.filter(func(e): return e.id == t.id)[0]
			if p.niat in ["kasar", "pamit", "maaf"] or p.tanya and teks.contains("?"): return {}
			var isi := _petik(teks, x.buang)
			if isi == "" or p.nada <= -0.5 or kata.size() > 0 and kata.size() <= 2 and kata[0] in TIDAK: return _hasil([_satu(s, id, c, Db.bicara.fakta_batal)])
			var b := Batin.isi(s, id)
			if not b.has("f"): b["f"] = {}
			b.f[x.id] = [isi, s.day]
			Hubungan.tambah(s, id, 1.0, 1.5)
			var r := _hasil([_kapital((_satu(s, id, c, x.terima)).format([isi]))], "senang", "bicara", "senang")
			r.niat = "fakta"
			return r
		"balik":
			var i := -1
			for j in t.opsi.size():
				if Paham.baku(t.opsi[j][0]) == p.kata: i = j
			if i < 0 and kata.size() > 0 and kata.size() <= 4:
				if kata[0] in YA: i = 0
				elif kata[0] in TIDAK: i = mini(1, t.opsi.size() - 1)
			if i < 0:
				c.tunggu = {}
				return {}
			return _pilihan(s, id, c, i)
	c.tunggu = {}
	return {}


## Tombol jawaban ditekan.
static func pilih(sim: Sim, id: String, kunci: String, c: Dictionary) -> Dictionary:
	if c.tunggu.get("jenis", "") != "balik": return _hasil([])
	return _selesai(sim, id, c, _pilihan(sim.s, id, c, int(kunci.get_slice(":", 1))))


static func _pilihan(s: GameState, id: String, c: Dictionary, i: int) -> Dictionary:
	var o: Array = c.tunggu.opsi[clampi(i, 0, c.tunggu.opsi.size() - 1)]
	c.tunggu = {"jenis": "cerita", "n": 0} if o[2] == "cerita" else {}
	var n: String = "sedih" if o[2] == "cerita" else o[2]
	if n in DIINGAT: _titip(s, id, n)
	if n == "senang": Hubungan.tambah(s, id, 0.4, 0.2)
	var r := _hasil([o[1]], {"senang": "senang", "lucu": "senang", "puji": "senang", "sedih": "cemas"}.get(n, "biasa"), "tawa" if n == "lucu" else "bicara")
	r.niat = n
	return r


## Yang diceritakan pemain hari ini akan ditanyakan lagi pada hari berikutnya.
static func _titip(s: GameState, id: String, n: String) -> void:
	Batin.isi(s, id)["p"] = [s.day, n]


## Inti jawaban pemain: "aku suka banget rendang padang" menjadi "rendang padang".
static func _petik(teks: String, buang: Array) -> String:
	var t := " ".join(teks.replace("\n", " ").replace("\"", "").split(" ", false)).trim_suffix(".").trim_suffix("!")
	for k: String in buang + ["banget", "sekali", "sih", "deh", "dong"]:
		if t.to_lower().begins_with(k + " "): t = t.substr(k.length() + 1)
		if t.to_lower().ends_with(" " + k): t = t.left(-k.length() - 1)
	t = t.strip_edges()
	if t.length() > PANJANG_FAKTA: t = t.left(PANJANG_FAKTA).get_slice(",", 0).rsplit(" ", true, 1)[0]
	return t if t.length() >= 2 else ""


static func _kapital(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


# ---------------------------------------------------------------- menurut pokok pembicaraan
static func _kasar(sim: Sim, id: String, c: Dictionary, n: int) -> Dictionary:
	var s := sim.s
	var anak := golongan(id) == "anak"
	Hubungan.tambah(s, id, -2.0 - n, -2.0 - n)
	Batin.isi(s, id).j = minf(10.0, float(Batin.isi(s, id).j) + 1.6)
	Batin.rasa(s, id, "sedih" if anak or Batin.sifat(id, "marah") < 0.3 else "marah", 0.55 + 0.15 * n)
	c.tunggu = {}
	if n >= 1 or Batin.menolak(s, id):
		Batin.ingat(s, id, "ganggu", "", 0.8)
		var r := _hasil([_dari(s, id, c, "kasar_lagi")], "marah", "nangis" if anak else "marah", "marah")
		r.akhir = true
		return r
	var l: Array = Db.bicara.jawab.kasar.panas
	return _hasil([_satu(s, id, c, l) if Batin.sifat(id, "marah") > 0.5 and not anak else _dari(s, id, c, "kasar")], "marah" if not anak else "cemas", "kaget", "marah" if not anak else "sedih")


static func _maaf(s: GameState, id: String, c: Dictionary) -> Dictionary:
	if float(Batin.isi(s, id).j) > 0.5 or Batin.punya(s, id, "ganggu"):
		var ok := Batin.maaf(s, id)
		if not ok: return _hasil([Db.batin.belum_maaf[0]], "marah", "diam")
		Hubungan.catat(s, id, "maaf")
	return _hasil([_isi(s, id, c, _dari(s, id, c, "maaf"))], "senang", "bicara", "hati")


static func _harga(s: GameState, id: String, c: Dictionary, p: Dictionary) -> Dictionary:
	var h: Dictionary = Db.bicara.harga
	if p.barang != "" and not p.kata.contains("tandan") and not p.kata.contains("sawit"):
		var b: Dictionary = Db.items[p.barang]
		return _hasil([_satu(s, id, c, h.barang if int(b.get("harga", 0)) > 0 else h.gratis).format({"barang": b.nama, "harga": Fmt.rp(int(b.get("harga", 0)))})])
	var i := Economy.price_index(s)
	var k := "naik" if i >= 1.08 else ("turun" if i <= 0.93 else "biasa")
	return _hasil([_satu(s, id, c, h[k]).format({"harga": Fmt.rp(int(roundf(float(Db.bal.pasar.harga_dasar) * i / 10.0) * 10.0))})], "senang" if k == "naik" else ("cemas" if k == "turun" else "biasa"))


static func _cuaca(s: GameState, id: String, c: Dictionary) -> Dictionary:
	var h: Dictionary = Db.bicara.cuaca
	var kini: String = (Db.weather.jenis[s.weather].nama as String).to_lower()
	var besok: String = (Db.weather.jenis[s.weather_next].nama as String).to_lower()
	var out: String = (h.kini[0] as String).format({"kini": kini}) + " " + (_satu(s, id, c, h.sama) if s.weather == s.weather_next else _satu(s, id, c, h.besok).format({"besok": besok}))
	var k := "hujan" if WeatherLogic.is_wet(s.weather_next) else ("kemarau" if s.weather_next == "kemarau" else "cerah")
	return _balik(s, id, c, _hasil([out + " " + _satu(s, id, c, h[k])]), "cuaca", 3)


## Delapan arah mata angin dari pemain ke titik itu.
static func arah(dari: Vector2, ke: Vector2) -> String:
	return [Db.t("timur"), Db.t("tenggara"), Db.t("selatan"), Db.t("barat daya"), Db.t("barat"), Db.t("barat laut"), Db.t("utara"), Db.t("timur laut")][posmod(int(roundf((ke - dari).angle() / (TAU / 8.0))), 8)]


static func _jalan(s: GameState, id: String, c: Dictionary, p: Dictionary) -> Dictionary:
	var h: Dictionary = Db.bicara.jalan
	if p.tempat == "":
		return _orang(s, id, c, p) if p.orang != "" else _hasil([_satu(s, id, c, h.mana)], "biasa", "bicara", "bingung")
	var q := Tempat.titik(p.tempat)
	if q == Vector2.ZERO: return _hasil([_satu(s, id, c, h.mana)])
	var d := {"tempat": Tempat.nama(p.tempat), "arah": arah(s.player_pos, q), "jam": Tempat.jam_teks(p.tempat, s)}
	var jauh := s.player_pos.distance_to(q)
	var k := "dekat" if jauh < 420.0 else ("sedang" if jauh < 1700.0 else "jauh")
	if not Tempat.terjangkau(s, q): k = "seberang"
	var t := _satu(s, id, c, h[k]).format(d)
	if k != "seberang" and not Tempat.jam(p.tempat, s).is_empty(): t += " " + _satu(s, id, c, h.buka if Tempat.buka(s, p.tempat) else h.tutup).format(d)
	var r := _hasil([t], "biasa", "tunjuk")
	if k != "seberang": r.aksi.append([Db.bicara.bingkai.tandai, "tandai", p.tempat])
	return r


static func _orang(s: GameState, id: String, c: Dictionary, p: Dictionary) -> Dictionary:
	var h: Dictionary = Db.bicara.orang
	var x: String = p.orang
	if x == "": return _bingung(s, id, c, p)
	if x == id: return _hasil([_satu(s, id, c, h.diri)], "senang", "tawa")
	var d := Db.orang(x)
	var i := {"nama": d.nama, "jabatan": Sapaan._kecil(NpcLogic.jabatan(d))}
	if Sosial.lawan(s, id) == x: return _hasil([_satu(s, id, c, h.musuh).format(i)], "marah", "diam")
	var out := [_satu(s, id, c, h.siapa).format(i)]
	if x in Batin.keluarga(id): out[0] += " " + _satu(s, id, c, h.keluarga).format(i)
	else: out[0] += " " + _satu(s, id, c, h.dekat if Sosial.akrab(s, id, x) >= 45.0 else h.jauh).format(i)
	var di := _letak(c, x)
	var r := _hasil(out, "biasa")
	if s.hour >= 21.5 or s.hour < 5.0: r.teks.append(_satu(s, id, c, h.tidur))
	elif di != "":
		r.teks.append(_satu(s, id, c, h.di_mana).format({"tempat": di}))
		r.aksi.append([Db.bicara.bingkai.tandai, "tandai", "orang:" + x])
	return r


static func _tahu(t: String) -> Dictionary:
	var paling := 0
	var out := {}
	for e in Db.bicara.tahu:
		for k: String in e.kunci_kata:
			if k.length() > paling and Paham._kena(t, k):
				paling = k.length()
				out = e
	return out


## Pengetahuan umum, ditambah keadaan kebun pemain kalau memang ada yang perlu dikerjakan.
static func _sawit(s: GameState, id: String, c: Dictionary, p: Dictionary) -> Dictionary:
	var e := _tahu(p.kata)
	if e.is_empty(): e = Db.bicara.tahu[0]
	var r := _hasil([_satu(s, id, c, e.jawab)])
	if golongan(id) != "anak" and e.id in ["panen", "pupuk", "gulma", "hama", "air", "lama"]:
		var k: Dictionary = Db.bicara.kebun
		var l: Array = s.palms.values()
		var matang: int = l.filter(func(q): return q.is_ripe()).size()
		if matang > 0: r.teks.append((k.matang[0] as String).format({"n": matang}))
		elif l.any(func(q): return q.pests > 12.0): r.teks.append(k.hama[0])
		elif l.any(func(q): return q.weeds > 55.0): r.teks.append(k.gulma[0])
		elif l.any(func(q): return q.water < 22.0): r.teks.append(k.kering[0])
	return r


static func _kerja(s: GameState, id: String, c: Dictionary) -> Dictionary:
	if golongan(id) == "anak": return _hasil([_dari(s, id, c, "uang")])
	var h: Dictionary = Db.bicara
	for j in Kerja.milik(id):
		if Kerja.tutup(s, j.id) == "":
			var r := _hasil([_satu(s, id, c, h.kerja_sendiri).format({"nama": j.nama, "upah": Fmt.rp(Kerja.upah(s, j.id))})], "senang")
			r.aksi.append([Db.t("Minta kerja: %s") % j.nama, "kerja", j.id])
			return r
	var l: Array = Db.jobs.filter(func(j): return Kerja.tutup(s, j.id) == "" and Tempat.terjangkau(s, Tempat.titik(j.tempat)))
	if l.is_empty(): return _hasil([_satu(s, id, c, h.kerja_kosong)])
	l.sort_custom(func(a, b): return Tempat.titik(a.tempat).distance_to(s.player_pos) < Tempat.titik(b.tempat).distance_to(s.player_pos))
	var j: Dictionary = l[_acak(s, id, c, mini(3, l.size()))]
	var r := _hasil([_satu(s, id, c, h.kerja_ada).format({"bos": Db.orang(j.bos).get("nama", Tempat.nama(j.tempat)), "nama": j.nama, "kecil": Sapaan._kecil(j.nama), "upah": Fmt.rp(Kerja.upah(s, j.id))})])
	r.aksi.append([h.bingkai.tandai, "tandai", j.tempat])
	return r


static func _gosip(s: GameState, id: String, c: Dictionary) -> Dictionary:
	var g := Sosial.untuk(s, id)
	if g.is_empty() or c.has("gosip"): return _hasil([_dari(s, id, c, "gosip_kosong")])
	c["gosip"] = true
	if not g.t.has(Sosial.PEMAIN): g.t.append(Sosial.PEMAIN)
	return _hasil([Batin.cerita(s, id, g) + (" " + _satu(s, id, c, Db.bicara.tambah.usil) if Batin.sifat(id, "usil") > 0.55 else "")], "biasa", "bicara", "gosip")


static func _diri(s: GameState, id: String, c: Dictionary, p: Dictionary, n: int) -> Dictionary:
	var h: Dictionary = Db.bicara.diri
	var pr := Batin.profil(id)
	var t: String = p.kata
	var serumah: Array = (pr.keluarga as Array).map(func(m): return Db.orang(m).nama)
	var pilihan := {"umur": ["umur"], "hobi": ["hobi", "suka", "senggang"], "cita": ["cita", "impian"], "keluarga": ["keluarga", "rumah", "tinggal", "anak", "istri", "suami", "asal"], "benci": ["benci"]}
	var k := ["nama", "hobi", "keluarga", "benci", "cita"][mini(n, 4)] as String
	for x in pilihan:
		if pilihan[x].any(func(w): return t.contains(w)): k = x
	if k == "keluarga" and serumah.is_empty(): k = "sendiri"
	Hubungan.catat(s, id, "cerita")
	return _hasil([_kapital(_satu(s, id, c, h[k]).format({"nama": Db.orang(id).nama, "jabatan": Sapaan._kecil(NpcLogic.jabatan(Db.orang(id))), "sifat": Sapaan._kecil(pr.watak[0]), "umur": pr.umur,
		"hobi": Sapaan._kecil(pr.hobi), "benci": Sapaan._kecil(pr.benci), "cita": pr.cita, "serumah": Sapaan._dan(serumah.slice(0, 3)) if not serumah.is_empty() else ""}))], "senang")


static func _uang(sim: Sim, id: String, c: Dictionary) -> Dictionary:
	var s := sim.s
	_titip(s, id, "uang")
	if s.money < 25000 and Hubungan.teman(s, id) >= 45.0 and golongan(id) != "anak" and s.day - int(s.sekali.get("uang_teman", -99)) >= 7:
		s.sekali["uang_teman"] = s.day
		Economy.earn(s, 20000, "Hadiah")
		var r := _hasil([_dari(s, id, c, "uang_kasih")], "senang", "raih", "hati")
		r["dapat"] = "+" + Fmt.rp(20000)
		return r
	return _hasil([_dari(s, id, c, "uang")])


static func _makan(sim: Sim, id: String, c: Dictionary) -> Dictionary:
	var s := sim.s
	if Badan.nilai(s, "k") < 45.0 and Hubungan.teman(s, id) >= 20.0 and golongan(id) != "anak" and not Layanan.sudah(s, "bekal_teman"):
		Layanan.tandai(s, "bekal_teman")
		var b: String = ["roti", "pisang", "nasi"][_acak(s, id, c, 3)]
		s.bag.add(b, 1)
		var r := _hasil([_dari(s, id, c, "makan_kasih").format({"barang": (Db.items[b].nama as String).to_lower()})], "senang", "raih", "makan")
		r["dapat"] = "+1 " + Db.items[b].nama
		return r
	return _balik(s, id, c, _hasil([_dari(s, id, c, "makan")]), "makan", 2)


static func _ajak(s: GameState, id: String, c: Dictionary) -> Dictionary:
	if golongan(id) == "anak": return _hasil([_dari(s, id, c, "ajak")], "senang")
	if Hubungan.teman(s, id) + Hubungan.percaya(s, id) * 0.5 < 18.0: return _hasil([_dari(s, id, c, "ajak_tolak")])
	var r := _hasil([_dari(s, id, c, "ajak")], "senang", "lambai", "senang")
	r.aksi.append([Db.bicara.bingkai.temani, "temani", id])
	for u in Hp.usul_temu(s, id).slice(0, 2):
		r.aksi.append(["%s, %s %s" % [Tempat.nama(u[0]), HalAgenda.nama_hari(s, int(u[1])).to_lower(), Fmt.clock(u[2])], "janji", u])
	return r


static func _lucu(s: GameState, id: String, c: Dictionary, p: Dictionary, n: int) -> Dictionary:
	if p.kata.begins_with("haha") and n == 0 and not p.kata.contains("tebak"): return _hasil([_dari(s, id, c, "lucu")], "senang", "tawa", "tawa")
	var i := _acak(s, id, c, Db.bicara.tebak.size())
	if not p.kata.contains("tebak") and _acak(s, id, c, 2) == 0:
		var l: Array = Db.batin.lelucon[_acak(s, id, c, Db.batin.lelucon.size())]
		return _hasil([l[0], l[2]], "senang", "tawa", "tawa")
	c.tunggu = {"jenis": "tebak", "i": i}
	return _hasil([Db.bicara.tebak[i].tanya], "senang", "bicara", "tanya")


static func _toktok(s: GameState, id: String, c: Dictionary) -> Dictionary:
	var t := Toktok.ucapan(s, id)
	return _balik(s, id, c, _hasil([t if t != "" else _isi(s, id, c, _dari(s, id, c, "toktok"))], "senang", "tawa" if t != "" else "bicara"), "toktok", 2)


## Tidak mengerti lebih baik diakui daripada menjawab asal. Kata yang tidak dikenal disebut lagi supaya pemain tahu bagian mana.
static func _bingung(s: GameState, id: String, c: Dictionary, p: Dictionary) -> Dictionary:
	var asing := ""
	for k in (p.kata as String).split(" ", false):
		if k.length() >= 5 and k.length() > asing.length() and not k in Db.paham.tanya: asing = k
	if asing != "" and golongan(id) != "anak" and _acak(s, id, c, 2) == 0:
		return _hasil([_isi(s, id, c, _dari(s, id, c, "bingung_kata"), {"kata": asing})], "biasa", "bingung", "bingung")
	return _hasil([_isi(s, id, c, _dari(s, id, c, "bingung"))], "biasa", "bingung", "bingung")


# ---------------------------------------------------------------- simpanan
## Catatan percakapan yang rusak dibuang, yang lain dibiarkan.
static func rapikan(s: GameState) -> void:
	for id in s.batin:
		var b: Variant = s.batin[id]
		if not b is Dictionary: continue
		if b.has("p") and not (b.p is Array and b.p.size() == 2 and (b.p[0] is float or b.p[0] is int) and b.p[1] is String): b.erase("p")
		if b.has("f"):
			if not b.f is Dictionary: b.erase("f")
			else:
				for k in b.f.keys():
					var v: Variant = b.f[k]
					if not (v is Array and v.size() == 2 and v[0] is String and (v[1] is float or v[1] is int)): b.f.erase(k)
