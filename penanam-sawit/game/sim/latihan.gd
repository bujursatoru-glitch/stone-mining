class_name Latihan
extends RefCounted
## Tutorial empat belas langkah bersama Pak Tani: data/latihan.json. Petunjuknya mengikuti perangkat (PC atau sentuh) dan langkahnya
## dinilai dari yang benar-benar dilakukan pemain, jadi boleh dikerjakan lebih dulu atau sambil menjalankan misi lain.
## `s.latihan` = {i: langkah sekarang, dasar: {stat: nilai saat mulai}, tanda: [yang sudah dibuka], at: [x, y], lewat: dilewati, tamat: selesai}

const MENTOR := "pak_tani"
const DEPAN := Vector2(604, 1492)            ## Pak Tani menunggu di depan rumah pemain
const TEPI := Vector2(842, 1318)             ## lalu di tepi Kebun Pemula


static func langkah() -> Array:
	return Db.latihan.langkah


static func mulai(s: GameState) -> void:
	s.latihan = {"i": 0, "dasar": {}, "tanda": [], "at": [roundi(s.player_pos.x), roundi(s.player_pos.y)], "hadiah": s.latihan.get("tamat", false) or s.latihan.get("hadiah", false)}
	for l in langkah():
		for c in l.cek:
			if c.has("stat"): s.latihan.dasar[c.stat] = s.stat(c.stat)
	Lacak.pasang(s, "latihan")


static func aktif(s: GameState) -> bool:
	return s.latihan.has("i") and not s.latihan.get("lewat", false) and not s.latihan.get("tamat", false)


static func kini(s: GameState) -> Dictionary:
	return langkah()[int(s.latihan.i)] if aktif(s) else {}


## Pemain membuka sesuatu atau berbicara dengan seseorang.
static func tanda(s: GameState, apa: String) -> void:
	if aktif(s) and not apa in s.latihan.tanda and langkah().any(func(l): return l.cek.any(func(c): return c.get("tanda", "") == apa)):
		s.latihan.tanda.append(apa)


static func terpenuhi(s: GameState, c: Dictionary) -> bool:
	if c.has("tanda"):
		return c.tanda in s.latihan.tanda
	if c.has("stat"):
		return s.stat(c.stat) > float(s.latihan.dasar.get(c.stat, 0.0))
	match c.cek:
		"angkut": return s.stat("angkutan") > float(s.latihan.dasar.get("angkutan", 0.0)) or not s.garasi().is_empty() and s.stat("jarak") > 0.0
		"kendaraan": return not s.garasi().is_empty()
		"usaha": return s.parcels.size() > 1 or not s.facilities.is_empty() or not s.workers.is_empty()
	return false


## Dipanggil berkala oleh HUD. Langkah yang sudah dikerjakan lebih dulu ikut selesai.
static func detak(sim: Sim) -> void:
	var s := sim.s
	if not aktif(s):
		return
	if s.player_pos.distance_to(Vector2(s.latihan.at[0], s.latihan.at[1])) > 90.0:
		tanda(s, "jalan")
	var l := kini(s)
	if l.id == "tanam" and not s.bag.items.keys().any(func(b): return (b as String).begins_with("bibit_") and int(s.bag.items[b]) > 0) and not terpenuhi(s, l.cek[0]) and not s.latihan.get("beri", false):
		s.latihan["beri"] = true                              # bibitnya telanjur terpakai atau terjual: Pak Tani menitipkan satu lagi, sekali saja
		s.bag.add("bibit_rakyat", 1)
	if not l.cek.all(func(c): return terpenuhi(s, c)):
		return
	s.latihan.i = int(s.latihan.i) + 1
	if not s.latihan.hadiah:
		sim.gain_xp(float(Db.latihan.xp))
	if int(s.latihan.i) >= langkah().size():
		_tamat(sim)
	else:
		sim.kabar.emit("latihan", {"apa": "langkah", "judul": l.judul})


static func _tamat(sim: Sim) -> void:
	var s := sim.s
	var pertama: bool = not s.latihan.hadiah
	s.latihan["tamat"] = true
	s.latihan.i = langkah().size()
	Lacak.lepas(s, "latihan")
	if pertama:
		s.latihan.hadiah = true
		Economy.earn(s, int(Db.latihan.hadiah.uang), "Hadiah misi")
		for i in Db.latihan.hadiah.item: s.bag.add(i, int(Db.latihan.hadiah.item[i]))
		Hubungan.tambah(s, MENTOR, 10.0, 6.0)
	sim.kabar.emit("latihan", {"apa": "tamat", "kata": Db.latihan.tamat.slice(0, 2 if pertama else 1)})


static func lewati(s: GameState) -> void:
	if aktif(s):
		s.latihan["lewat"] = true
		Lacak.lepas(s, "latihan")


## Petunjuk langkah ini untuk perangkat yang sedang dipakai. Nama tombolnya mengikuti pengaturan.
static func cara(l: Dictionary, sentuh: bool, tombol: Callable) -> String:
	if sentuh:
		return l.sentuh
	var d := {}
	for a in ["atas", "bawah", "kiri", "kanan", "interaksi", "tas", "hp", "misi", "kendaraan"]:
		d[a] = tombol.call(a)
	return (l.pc as String).format(d)


## Isi papan misi dan panah penunjuk, untuk Lacak.
static func pelacak(s: GameState) -> Dictionary:
	var l := kini(s)
	var papan: Array = l.cek.map(func(c): return [c.teks, terpenuhi(s, c)])
	return {"judul": Db.t("Latihan %d/%d: %s") % [int(s.latihan.i) + 1, langkah().size(), l.judul], "ikon": l.ikon, "papan": papan + [[cara(l, Settings.use_touch(), Settings.key_name), false]], "tuju": tuju(s, l)}


static func tuju(s: GameState, l: Dictionary) -> String:
	var titik: Array = Db.map.petak.filter(func(p): return p.id == "pemula")[0].titik
	var cocok := func(k: String) -> bool:
		if l.tuju == "tanam": return int(s.spots.get(k, 0)) == 1
		var p: Palm = s.palms.get(k)
		if p == null: return false
		if l.tuju == "panen": return p.is_ripe()
		return p.water < 90.0 if not terpenuhi(s, l.cek[0]) else p.weeds > 8.0
	if not l.tuju in ["tanam", "panen", "rawat"]:
		return l.tuju
	var best := ""
	var top := INF
	for i in titik.size():
		var q := Vector2(titik[i][0], titik[i][1])
		if cocok.call("pemula:%d" % i) and q.distance_to(s.player_pos) < top:
			top = q.distance_to(s.player_pos)
			best = "@%d,%d" % [int(q.x), int(q.y)]
	return best if best != "" else "kebun"


## Selama langkah pertama, Pak Tani menemani: menunggu di depan rumah, lalu di tepi kebun. Kembali [tempat, kegiatan] atau [].
static func panggil(s: GameState, id: String) -> Array:
	if id != MENTOR or not aktif(s) or s.day > 2 or s.hour < 5.5 or s.hour > 17.5 or int(s.latihan.i) > 5:
		return []
	var q := DEPAN if int(s.latihan.i) < 3 else TEPI
	var ke := s.player_pos if int(s.latihan.i) < 3 else Vector2(960, 1200)
	return ["janji:%d,%d:%d,%d" % [int(q.x), int(q.y), int(snappedf(ke.x, 48.0)), int(snappedf(ke.y, 48.0))], "lambai" if int(s.latihan.i) < 2 else ""]


static func rapikan(s: GameState) -> void:
	if s.latihan.has("i"):
		s.latihan.i = clampi(int(s.latihan.i), 0, langkah().size() if s.latihan.get("tamat", false) else langkah().size() - 1)
		for k in [["dasar", {}], ["tanda", []], ["at", [0, 0]], ["hadiah", false]]:
			if typeof(s.latihan.get(k[0])) != typeof(k[1]): s.latihan[k[0]] = k[1]
