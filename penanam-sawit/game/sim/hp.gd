class_name Hp
extends RefCounted
## Ponsel pemain: nomor yang disimpan, pesan dari warga dan lembaga, janji bertemu, dan album foto. Isinya di data/hp.json.
##
## `s.hp` = {k: [nomor tersimpan], p: [pesan], antre: [pesan yang belum terkirim], janji: [janji], g: [foto], n: nomor foto terakhir, tolak: {orang: hari}}
##   pesan  {o: pengirim, k: kunci, v: ragam kalimat, a: [rujukan], h: hari, j: jam, b: sudah dibaca, r: balasan yang dipilih atau -1}
##   janji  {o, jenis: "temu" | "acara" | "bawa", hari, jam, at: tempat, id: acara atau barang}
##   foto   {f: nama berkas, h, j, di: tempat, o: [orang di dalamnya]}
## Rujukan: "@orang", "#tempat", "$jenis:id" seperti Sosial.sebut, "rp:12000", "jam:16.5", "hari:12", "n:5".

const AWAL := ["pak_tani", "andi", "ariski"]       ## nomor yang sudah ada sejak hari pertama
const MAKS_PESAN := 90
const MAKS_FOTO := 24
const LAMA_TEMU := 2.0                             ## jam menunggu di tempat janjian
const TEMPAT_TEMU := {"barat": ["warung", "lapangan_desa", "kolam"], "tengah": ["pasar_kab", "kota"], "timur": ["kopi", "alun_alun", "pantai"]}


static func siap(s: GameState) -> Dictionary:
	if s.hp.is_empty():
		s.hp = {"k": AWAL.duplicate(), "p": [], "antre": [], "janji": [], "g": [], "n": 0, "tolak": {}}
		for id in s.relations:                          # permainan lama: yang sudah akrab tentu sudah bertukar nomor
			if float(s.relations[id]) >= 20.0 and berponsel(id) and not id in s.hp.k:
				s.hp.k.append(id)
	return s.hp


static func berponsel(id: String) -> bool:
	var d := Db.orang(id)
	return not d.is_empty() and not NpcLogic.gaya(d) in ["murid_sd", "kecil", "tamu"]


static func punya(s: GameState, id: String) -> bool:
	return id in siap(s).k


static func pengirim(o: String) -> Dictionary:
	return Db.hp.pengirim.get(o, {})


static func nama(o: String) -> String:
	return pengirim(o).nama if Db.hp.pengirim.has(o) else Db.orang(o).get("nama", o)


## Nomor yang tampil di layar. Rekaan, dan selalu sama untuk orang yang sama.
static func nomor(id: String) -> String:
	var h := absi(("no" + id).hash())
	return "08xx-%04d-%04d" % [h % 10000, int(h / 10000.0) % 10000]


# ---------------------------------------------------------------- nomor
## Boleh ditanya nomornya: sudah kenal, belum tersimpan, dan hari ini belum menolak.
static func bisa_minta(s: GameState, id: String) -> bool:
	return berponsel(id) and not punya(s, id) and Hubungan.kenal(s, id) and int(siap(s).tolak.get(id, 0)) != s.day


static func minta(sim: Sim, id: String) -> Dictionary:
	var s := sim.s
	var mau := Hubungan.teman(s, id) * 0.8 + Hubungan.percaya(s, id) * 0.5 >= 14.0 + 12.0 * (1.0 - Batin.sifat(id, "ramah")) and not Batin.menolak(s, id)
	var l: Array = Db.hp.nomor["beri" if mau else "tolak"]
	if mau:
		siap(s).k.append(id)
		s.bump("nomor")
		sim.after()
	else:
		siap(s).tolak[id] = s.day
	return {"ok": mau, "teks": l[(absi(id.hash()) + s.day) % l.size()]}


# ---------------------------------------------------------------- menelepon
## [bisa diangkat, keterangan] menurut jam, kegiatan, dan perasaannya.
static func status(s: GameState, id: String) -> Array:
	var d := Db.orang(id)
	var tokoh := Db.has_def("npc", id)
	if Batin.menolak(s, id):
		return [false, Db.t("Tidak mau diganggu")]
	if s.hour >= 22.0 or s.hour < 5.0 and not d.get("malam", false):
		return [false, Db.t("Sudah tidur")]
	if Cerita.berlaku(s, id + "_tahan", 2):
		return [false, Db.t("Di luar jangkauan")]
	if not Kejadian.panggil(s, id, s.hour).is_empty():
		return [false, Db.t("Sedang ada urusan gawat")]
	if Batin.emosi(s, id) == "marah" and Hubungan.teman(s, id) < 30.0:
		return [false, Db.t("Sedang tidak ingin bicara")]
	var at: String = NpcLogic._entri(s, NpcLogic.jadwal(s, d, tokoh), s.hour)[1]
	if at.begins_with("dalam:") or tokoh and NpcLogic.is_open(s, d):
		return [true, Db.t("Sedang bekerja")]
	return [true, Db.t("Bisa dihubungi")]


static func sapaan(s: GameState, id: String) -> String:
	var e := Batin.emosi(s, id)
	var l: Array = Db.hp.angkat.get(e, []) if e != "" else []
	if l.is_empty():
		l = Db.hp.angkat["akrab" if Hubungan.teman(s, id) >= 45.0 else "biasa"]
	return (l[(absi(id.hash()) + s.day + int(s.hour)) % l.size()] as String).replace("{pemain}", s.player_name)


## Mengobrol lewat telepon: sekali sehari menambah kedekatan.
static func obrol(sim: Sim, id: String) -> String:
	var s := sim.s
	if not Layanan.sudah(s, "telepon_" + id):
		Layanan.tandai(s, "telepon_" + id)
		Hubungan.tambah(s, id, 1.5, 0.8)
		Batin.isi(s, id).b = maxf(0.0, float(Batin.isi(s, id).b) - 20.0)
		s.bump("telepon")
		sim.after()
	var u := Batin.ujar(s, id)
	return u if u != "" else Db.hp.obrol[(absi(id.hash()) + s.day) % Db.hp.obrol.size()]


# ---------------------------------------------------------------- janji
## Usulan tempat dan jam bertemu hari ini atau besok, di sisi sungai tempat ia tinggal: [[tempat, hari, jam], ...]
static func usul_temu(s: GameState, id: String) -> Array:
	var d := Db.orang(id)
	var tokoh := Db.has_def("npc", id)
	var rumah := Sosial.rumah_dari(id)
	var p := Tempat.titik(rumah) if rumah != "" else s.player_pos
	var sisi := "timur" if p.x > 6200.0 else ("tengah" if Tempat.timur(p) else "barat")
	var out := []
	for at: String in TEMPAT_TEMU[sisi]:
		if Tempat.titik(at) == Vector2.ZERO or not Tempat.terjangkau(s, Tempat.titik(at)):
			continue
		for h in [s.day, s.day + 1]:
			for j: float in [10.0, 16.5, 19.0]:
				if h == s.day and j < s.hour + 0.8:
					continue
				var e: String = NpcLogic._entri(s, NpcLogic.jadwal(s, d, tokoh), j)[1]
				if not e.begins_with("dalam:") and not e.contains(":") and not out.any(func(x): return x[0] == at):
					out.append([at, h, j])
	return out


static func janji(s: GameState, jenis: String, id := "") -> Array:
	return siap(s).janji.filter(func(x): return x.jenis == jenis and (id == "" or x.o == id))


static func ajak(sim: Sim, id: String, u: Array) -> Dictionary:
	var s := sim.s
	if not janji(s, "temu", id).is_empty():
		return {"ok": false, "teks": Db.hp.temu.sudah}
	if Hubungan.teman(s, id) + Hubungan.percaya(s, id) * 0.5 < 24.0:
		return {"ok": false, "teks": Db.hp.temu.tolak}
	siap(s).janji.append({"o": id, "jenis": "temu", "hari": int(u[1]), "jam": float(u[2]), "at": u[0], "id": ""})
	sim.after()
	return {"ok": true, "teks": (Db.hp.temu.mau as String) % [Tempat.nama(u[0]), HalAgenda.nama_hari(s, int(u[1])).to_lower(), Fmt.clock(u[2])]}


## Tempat ia menunggu pemain sekarang, seperti Cerita.panggil.
static func panggil(s: GameState, id: String) -> Array:
	for x in s.hp.get("janji", []):
		if x.o == id and x.jenis == "temu" and int(x.hari) == s.day and s.hour >= float(x.jam) - 0.6 and s.hour < float(x.jam) + LAMA_TEMU:
			return [x.at, "lambai" if s.hour >= float(x.jam) and fmod(s.hour, 0.5) < 0.12 else ""]
	return []


## Ia sedang menunggu pemain sesuai janji.
static func menunggu(s: GameState, id: String) -> Dictionary:
	for x in s.hp.get("janji", []):
		if x.o == id and x.jenis == "temu" and int(x.hari) == s.day and s.hour >= float(x.jam) - 0.6 and s.hour < float(x.jam) + LAMA_TEMU + 0.5:
			return x
	return {}


static func bertemu(sim: Sim, id: String) -> String:
	var s := sim.s
	var x := menunggu(s, id)
	if x.is_empty():
		return ""
	s.hp.janji.erase(x)
	var tepat: bool = s.hour <= float(x.jam) + 0.6
	_tepati(s, id, "#" + x.at, 8.0 if tepat else 4.0)
	Batin.rasa(s, id, "senang", 0.7)
	sim.gain_xp(14)
	sim.after()
	return Db.hp.temu["tepat" if tepat else "telat"]


static func _tepati(s: GameState, id: String, arg: String, n: float) -> void:
	Hubungan.tambah(s, id, n, n * 0.75)
	Hubungan.catat(s, id, "janji", arg)
	s.bump("janji")


static func _ingkari(s: GameState, x: Dictionary) -> void:
	var arg: String = {"temu": "#" + str(x.at), "acara": "$acara:" + str(x.id), "bawa": "$item:" + str(x.id)}[x.jenis]
	Hubungan.tambah(s, x.o, -3.0, -7.0)
	Hubungan.catat(s, x.o, "ingkar", arg)
	Batin.rasa(s, x.o, "kecewa", 0.5)
	_pagi(s, x.o, "ingkar_" + x.jenis, [arg], 1.5)


## Barang yang dijanjikan sudah diberikan.
static func dibawakan(s: GameState, id: String, item: String) -> void:
	for x in s.hp.get("janji", []).duplicate():
		if x.o == id and x.jenis == "bawa" and x.id == item:
			s.hp.janji.erase(x)
			_tepati(s, id, "$item:" + item, 9.0)
			kirim(s, id, "terima_bawa", ["$item:" + item], 0.6)


static func janji_teks(s: GameState, x: Dictionary) -> String:
	match x.jenis:
		"temu": return Db.t("Bertemu %s di %s, %s pukul %s") % [nama(x.o), Tempat.nama(x.at), HalAgenda.nama_hari(s, int(x.hari)).to_lower(), Fmt.clock(x.jam)]
		"acara": return Db.t("Datang ke %s, diajak %s") % [Acara.def(x.id).nama, nama(x.o)]
	return Db.t("Bawakan %s untuk %s") % [Db.items[x.id].nama, nama(x.o)]


## Yang tampil di aplikasi kalender: [[hari, jam, teks, ikon], ...]
static func agenda(s: GameState) -> Array:
	return siap(s).janji.map(func(x): return [int(x.hari), float(x.jam), janji_teks(s, x), {"temu": "jabat", "acara": "kalender", "bawa": str(x.id)}[x.jenis]])


# ---------------------------------------------------------------- pesan
static func def(k: String) -> Dictionary:
	return Db.hp.pesan.get(k, {})


## Kirim pesan sekarang, atau `lagi` jam lagi. Orang yang nomornya belum tersimpan tidak bisa mengirim pesan.
static func kirim(s: GameState, dari: String, k: String, a: Array = [], lagi := 0.0) -> void:
	if not Db.hp.pengirim.has(dari) and not punya(s, dari):
		return
	var h := s.day
	var j := s.hour + lagi
	if j >= 24.0:
		h += 1
		j -= 24.0
	siap(s).antre.append({"o": dari, "k": k, "v": absi(hash([dari, k, s.day, s.seed_value])) % def(k).teks.size(), "a": a, "h": h, "j": snappedf(j, 0.01), "b": false, "r": -1})


## Untuk pesan yang disusun saat hari berganti: `n` jam sesudah pukul enam pagi, supaya tidak ada yang mengirim pesan tengah malam.
static func _pagi(s: GameState, dari: String, k: String, a: Array = [], n := 0.0) -> void:
	kirim(s, dari, k, a, maxf(0.0, 6.0 + n - s.hour))


## Antarkan pesan yang sudah waktunya. Kembali pesan-pesan yang baru masuk.
static func antar(s: GameState) -> Array:
	var baru := []
	for m in siap(s).antre.duplicate():
		if int(m.h) < s.day or int(m.h) == s.day and float(m.j) <= s.hour:
			s.hp.antre.erase(m)
			s.hp.p.append(m)
			baru.append(m)
	while s.hp.p.size() > MAKS_PESAN:
		s.hp.p.pop_front()
	return baru


static func belum_dibaca(s: GameState, dari := "") -> int:
	return siap(s).p.filter(func(m): return not m.b and (dari == "" or m.o == dari)).size()


## Pengirim yang punya percakapan, yang terbaru lebih dulu.
static func percakapan(s: GameState) -> Array:
	var out := []
	for i in range(siap(s).p.size() - 1, -1, -1):
		if not s.hp.p[i].o in out:
			out.append(s.hp.p[i].o)
	return out


static func isi_dari(s: GameState, dari: String) -> Array:
	return siap(s).p.filter(func(m): return m.o == dari)


static func _rujuk(s: GameState, a: Variant) -> String:
	var t := str(a)
	match t.get_slice(":", 0):
		"rp": return Fmt.rp(int(t.substr(3)))
		"jam": return Fmt.clock(float(t.substr(4)))
		"hari": return HalAgenda.nama_hari(s, int(t.substr(5))).to_lower()
		"n": return t.substr(2)
	if t.begins_with("kejadian:"):
		var p := t.split(":")
		return "%s, %s" % [Db.kejadian.jenis.get(p[1], {}).get("nama", Db.t("Keadaan darurat")), Db.get_def("lokasi", p[2]).get("nama", "")]
	return Sosial.sebut(s, t)


static func teks(s: GameState, m: Dictionary) -> String:
	var d := def(m.k)
	if d.is_empty():
		return ""
	var t: String = d.teks[mini(int(m.v), d.teks.size() - 1)]
	match m.k:
		"gosip": return t.format({"gosip": Sosial.teks(s, _kabar(m))})
		"lelucon":
			var l: Array = Db.batin.lelucon[int((m.a[0] as String).substr(2)) % Db.batin.lelucon.size()]
			return t.format({"lelucon": "%s ... %s" % [l[0], l[2]]})
	t = t.format(m.a.map(func(x): return _rujuk(s, x)))
	return t.left(1).to_upper() + t.substr(1)


## Kabar yang diteruskan sebuah pesan, sama bentuknya dengan isi `s.gosip`.
static func _kabar(m: Dictionary) -> Dictionary:
	return {"n": int((m.a[0] as String).substr(2)), "k": m.a[1], "a": m.a.slice(2)}


## Pilihan balasan untuk pesan ini: [[teks, jawaban, akibat], ...]. Kosong kalau sudah dibalas atau sudah lewat.
static func balasan(s: GameState, m: Dictionary) -> Array:
	if int(m.r) >= 0 or s.day - int(m.h) > int(def(m.k).get("umur", 3)):
		return []
	return def(m.k).get("balas", [])


static func balas(sim: Sim, m: Dictionary, i: int) -> void:
	var s := sim.s
	var b: Array = balasan(s, m)
	if i < 0 or i >= b.size():
		return
	m.r = i
	m.b = true
	var id: String = m.o
	s.bump("balas_pesan")
	match b[i][2] if b[i].size() > 2 else "":
		"hangat":
			Hubungan.tambah(s, id, 2.5, 1.5)
			Batin.hibur(s, id) if Batin.bisa_dihibur(s, id) else Batin.rasa(s, id, "senang", 0.4)
		"lucu":
			var suka := Batin.sifat(id, "ceria") > 0.45
			Hubungan.tambah(s, id, 2.5 if suka else -0.5, 0.0)
			Batin.rasa(s, id, "tertawa" if suka else "bingung", 0.4)
		"dingin":
			Hubungan.tambah(s, id, -1.0, -0.5)
			if Batin.sifat(id, "marah") > 0.5: Batin.rasa(s, id, "kecewa", 0.4)
		"datang":
			var a: String = (m.a[0] as String).get_slice(":", 1)
			siap(s).janji.append({"o": id, "jenis": "acara", "hari": int((m.a[1] as String).substr(5)), "jam": float(Acara.def(a).jam[0]), "at": "", "id": a})
			Hubungan.tambah(s, id, 1.0, 1.0)
		"maaf": Hubungan.tambah(s, id, 0.0, 0.5)
		"bawa":
			siap(s).janji.append({"o": id, "jenis": "bawa", "hari": s.day + 3, "jam": 21.0, "at": "", "id": (m.a[0] as String).get_slice(":", 1)})
		"cek", "sebar":                                # menanyakan sumbernya mengembalikan kabar ke awalnya, menyebarkannya membuatnya melebar
			var q := _kabar(m)
			for g in s.gosip:
				if g.k == q.k and g.a == q.a:
					g.n = 0 if b[i][2] == "cek" else mini(2, int(g.n) + 1)
			if b[i][2] == "cek": Hubungan.tambah(s, id, 0.0, 1.0)
			else: Reputasi.add(s, "warga", -0.3)
	sim.after()


# ---------------------------------------------------------------- setiap hari dan setiap jam
static func _teman_aktif(s: GameState) -> Array:
	return siap(s).k.filter(func(id): return not Batin.menolak(s, id) and not Cerita.berlaku(s, id + "_tahan", 2))


## Susun pesan untuk hari ini. Yang penting selalu dikirim, obrolan paling banyak dua supaya ponsel tidak ribut.
static func hari(sim: Sim) -> void:
	var s := sim.s
	siap(s)
	for x in s.hp.janji.duplicate():
		if int(x.hari) < s.day:
			s.hp.janji.erase(x)
			_ingkari(s, x)
	for t in Kredit.jadwal(s):
		var sisa: int = t[2] - s.day
		if sisa in [2, 0] or sisa < 0 and (-sisa) % 2 == 1:
			var dari: String = "pajak" if t[0] == Db.t("Pajak") else ("koperasi" if t[0] == Db.t("Pinjaman koperasi") else "bank")
			_pagi(s, dari, "tagih" if sisa > 0 else ("tagih_kini" if sisa == 0 else "tagih_telat"), ["rp:%d" % int(t[1]), "hari:%d" % int(t[2])], 1.2)
	if s.weather_next in ["deras", "petir", "angin", "kemarau"] and s.weather != s.weather_next:
		_pagi(s, "cuaca", "cuaca_" + s.weather_next, [], 9.5)
	if s.sungai > 0.8 and s.day - int(s.dunia.get("hp_sungai", -9)) > 3:
		s.dunia["hp_sungai"] = s.day
		_pagi(s, "siaga", "sungai", [], 1.0)
	if Musim.bahaya_api(s) >= 3 and s.day - int(s.dunia.get("hp_api", -9)) > 4:
		s.dunia["hp_api"] = s.day
		_pagi(s, "siaga", "api", [], 2.0)
	var i := Economy.price_index(s)
	if (i >= 1.14 or i <= 0.86) and s.day - int(s.dunia.get("hp_harga", -9)) > 3:
		s.dunia["hp_harga"] = s.day
		_pagi(s, "pasar", "harga_naik" if i > 1.0 else "harga_turun", ["rp:%d" % int(Db.bal.pasar.harga_dasar * i)], 1.6)
	if Kasus.aktif(s) and s.kasus.tahap == "putusan" and s.day - int(s.dunia.get("hp_kasus", -9)) > 3:
		s.dunia["hp_kasus"] = s.day
		_pagi(s, "ariski", "kasus", [], 2.0)
	_obrolan(s)


static func _obrolan(s: GameState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed_value, s.day, "hp"])
	var teman := _teman_aktif(s)
	if teman.is_empty():
		return
	var n := 0
	var cerita := Cerita.tersedia(s).filter(func(id): return Cerita.def(id).tokoh in teman and Cerita.def(id).jenis != "harian" and int(s.dunia.get("hp_" + id, 0)) == 0)
	if not cerita.is_empty() and rng.randf() < 0.7:
		var c: String = cerita[rng.randi() % cerita.size()]
		s.dunia["hp_" + c] = s.day
		_pagi(s, Cerita.def(c).tokoh, "misi", ["$cerita:" + c], 2.0 + rng.randf() * 3.0)
		n += 1
	for e in Acara.mendatang(s, 3):
		var a: Dictionary = e[1]
		if n >= 2 or int(e[0]) == s.day or a.has("syarat") or s.hp.janji.any(func(x): return x.id == a.id) or int(s.dunia.get("hp_acara_" + a.id, 0)) > s.day - 4 or not Tempat.terjangkau(s, Acara.pusat(a)):
			continue
		if rng.randf() < 0.55:
			var ikut: Array = teman.filter(func(t): return t in Acara.bernama(a))
			s.dunia["hp_acara_" + a.id] = s.day
			_pagi(s, ikut[0] if not ikut.is_empty() else teman[rng.randi() % teman.size()], "undang", ["$acara:" + a.id, "hari:%d" % int(e[0]), "jam:%s" % a.jam[0]], 3.0 + rng.randf() * 5.0)
			n += 1
	if n >= 2 or rng.randf() < 0.25:
		return
	var o: String = teman[rng.randi() % teman.size()]
	var rasa := Batin.emosi(s, o)
	var u := rng.randf()
	if rasa in ["sedih", "senang", "marah", "bosan", "bangga", "kecewa"] and u < 0.55:
		_pagi(s, o, "rasa_" + rasa, [], 4.0 + rng.randf() * 7.0)
	elif u < 0.35 and Hubungan.teman(s, o) >= 18.0:
		_pagi(s, o, "minta", ["$item:" + Hubungan.suka(o)], 3.0 + rng.randf() * 6.0)
	elif u < 0.7:
		var g := Sosial.untuk(s, o)
		if not g.is_empty() and not g.a.has(Sosial.PEMAIN) and g.k != "desas":
			_pagi(s, o, "gosip", ["n:%d" % int(g.n), g.k] + g.a, 3.0 + rng.randf() * 8.0)
		else:
			_pagi(s, o, "lelucon", ["n:%d" % (rng.randi() % Db.batin.lelucon.size())], 5.0 + rng.randf() * 7.0)
	else:
		_pagi(s, o, "sapa", [], 2.0 + rng.randf() * 9.0)


## Setiap jam: antarkan pesan, dan periksa janji hadir di acara.
static func jam(sim: Sim) -> void:
	var s := sim.s
	for x in siap(s).janji.duplicate():
		if x.jenis == "acara" and int(x.hari) == s.day:
			var a := Acara.def(x.id)
			if Acara.sudah(s, x.id) or s.hour >= a.jam[0] and s.hour <= a.jam[1] + 0.2 and s.player_pos.distance_to(Acara.pusat(a)) < 460.0:
				s.hp.janji.erase(x)
				_tepati(s, x.o, "$acara:" + x.id, 6.0)
				kirim(s, x.o, "terima_datang", ["$acara:" + x.id], 1.5)
	for m in antar(s):
		if not sim._tidur: sim.kabar.emit("pesan", {"o": m.o, "teks": teks(s, m)})


## Kejadian yang diketahui umum langsung disebar lewat ponsel.
static func darurat(s: GameState, k: Dictionary) -> void:
	if Kejadian.umum(k) and not siap(s).p.any(func(m): return m.k == "darurat" and m.a[0] == "kejadian:%s:%s" % [k.jenis, k.di] and s.day - int(m.h) < 2):
		kirim(s, "siaga", "darurat", ["kejadian:%s:%s" % [k.jenis, k.di]])


# ---------------------------------------------------------------- album
static func folder() -> String:
	return "user://album"


## Simpan satu foto. Yang paling lama dihapus kalau album penuh. Kembali "" atau alasan gagalnya.
static func simpan_foto(s: GameState, img: Image, di: String, orang: Array) -> String:
	if img == null or img.is_empty():
		return Db.t("Kamera tidak bisa mengambil gambar di perangkat ini.")
	DirAccess.make_dir_recursive_absolute(folder())
	if img.get_width() > 720:
		img.resize(720, int(720.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	siap(s).n = int(s.hp.n) + 1
	var f := "%d_%d.jpg" % [absi(s.seed_value), int(s.hp.n)]
	if img.save_jpg(folder().path_join(f), 0.86) != OK:
		return Db.t("Penyimpanan penuh. Hapus beberapa foto dulu.")
	s.hp.g.append({"f": f, "h": s.day, "j": snappedf(s.hour, 0.01), "di": di, "o": orang.slice(0, 4)})
	while s.hp.g.size() > MAKS_FOTO:
		hapus_foto(s, s.hp.g[0])
	s.bump("foto")
	return ""


static func hapus_foto(s: GameState, g: Dictionary) -> void:
	s.hp.g.erase(g)
	if FileAccess.file_exists(folder().path_join(g.f)):
		DirAccess.remove_absolute(folder().path_join(g.f))


static func sah(h: Variant) -> bool:
	return h is Dictionary and (h.is_empty() or h.get("k") is Array and h.get("p") is Array and h.p.all(func(m): return Db.hp.pesan.has(m.get("k", "")) and (Db.hp.pengirim.has(m.o) or not Db.orang(m.o).is_empty())) and h.get("antre") is Array and h.get("janji") is Array and h.get("g") is Array)


# ---------------------------------------------------------------- keterangan untuk aplikasi
## Batang sinyal 1..4. Hutan dan badai melemahkannya, kota menguatkannya.
static func sinyal(s: GameState) -> int:
	var n := 4 if Tempat.timur(s.player_pos) else 3
	if s.player_pos.distance_to(Tempat.titik("hutan")) < 900.0: n -= 1
	if s.weather in ["petir", "deras"]: n -= 1
	return clampi(n, 1, 4)


## Suhu udara menurut jam, cuaca, dan musim.
static func suhu(s: GameState) -> int:
	var siang := sin(clampf((s.hour - 6.0) / 14.0, 0.0, 1.0) * PI)
	return int(roundf(24.0 + siang * 7.5 + float({"kemarau": 3.0, "hujan": -2.5, "deras": -4.0, "petir": -3.0, "kabut": -2.0, "angin": -0.5}.get(s.weather, 0.0)) + (1.0 if Musim.id(s) == "kemarau" else 0.0)))


## Peringatan yang berlaku sekarang: [[ikon, judul, anjuran], ...]
static func peringatan(s: GameState) -> Array:
	var out := []
	if not s.ekstrem.is_empty():
		out.append([Musim.ikon(s), Musim.nama(s), Musim.teks(s)])
	if s.sungai > 0.8:
		out.append(["air", Musim.sungai_nama(s), Db.t("Hindari jalan di tepi sungai dan jangan naik perahu kalau arusnya deras.")])
	if Musim.bahaya_api(s) >= 2:
		out.append(["pemadam", Db.t("Bahaya kebakaran: %s") % Musim.bahaya_nama(Musim.bahaya_api(s)), Db.t("Jangan membakar lahan. Tebas gulma yang mengering.")])
	if s.weather == "petir":
		out.append(["w_petir", Db.t("Badai petir"), Db.t("Berteduh di dalam bangunan, bukan di bawah pohon.")])
	return out


## Perkiraan panen: [[hari, banyak pohon], ...] untuk pohon yang buahnya belum matang; hari ini berarti sudah siap.
static func panen(s: GameState) -> Array:
	var per := {}
	for p: Palm in s.palms.values():
		if p.bears():
			var h: int = s.day + (0 if p.fruit >= 1.0 else int((s.hour + Growth.jam_buah(p)) / 24.0))
			per[h] = int(per.get(h, 0)) + 1
	var out := per.keys().map(func(h): return [h, per[h]])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


static func berita_baru(s: GameState) -> int:
	return s.kejadian.filter(func(k): return Kejadian.umum(k) and not k.has("usai")).size()
