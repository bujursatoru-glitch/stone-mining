class_name Dramok
extends RefCounted
## Otak persahabatan Reza Auditore dan Ladesh Gimank: adegan mana yang pantas sekarang, seberapa akur mereka, dan apa yang mereka ingat.
## Panggungnya ada di world/duo.gd dan naskahnya di data/dramok.json. Di luar pandangan pemain hidup mereka tetap berjalan (`jam`).
##
## `s.dramok` = {akur: 0..100, skor: {r, l}, bela: {r, l}, nanti: {adegan: jam boleh diulang}, lihat: {adegan: banyaknya ditonton},
##   kabar: [[jam, adegan, ditonton]], rahasia: jam adegan rahasia terakhir, isyarat: {}}

const DUO := ["auditore", "ladesh"]
const HURUF := {"r": "auditore", "l": "ladesh"}
const KABAR_MAKS := 12
const JEDA_RAHASIA := 20.0          ## jam permainan paling sedikit di antara dua adegan rahasia
const AWAL := {"akur": 62.0, "skor": {"r": 0, "l": 0}, "bela": {"r": 0, "l": 0}, "nanti": {}, "lihat": {}, "kabar": [], "rahasia": -99.0, "isyarat": {}}


## Keadaan yang sudah lengkap. Simpanan lama atau yang berlubang diisi nilai awalnya.
static func siap(s: GameState) -> Dictionary:
	var d := s.dramok
	for k in AWAL:
		if not d.has(k) or typeof(d[k]) != typeof(AWAL[k]) and not (d[k] is int and AWAL[k] is float):
			d[k] = AWAL[k].duplicate(true) if AWAL[k] is Dictionary or AWAL[k] is Array else AWAL[k]
	for k in ["skor", "bela"]:
		for x in ["r", "l"]: d[k][x] = int(d[k].get(x, 0))
	return d


static func kini(s: GameState) -> float:
	return s.day * 24.0 + s.hour


static func teman(id: String) -> String:
	return DUO[1] if id == DUO[0] else DUO[0]


static func def(id: String) -> Dictionary:
	for d in Db.dramok.adegan:
		if d.id == id: return d
	return {}


## Suasana persahabatan mereka: "akur", "biasa", atau "ngambek".
static func suasana(s: GameState) -> String:
	var a := float(siap(s).akur)
	return "akur" if a >= 72.0 else ("ngambek" if a < 34.0 else "biasa")


## Seberapa dekat pemain dengan keduanya.
static func dekat(s: GameState) -> float:
	return (Hubungan.teman(s, DUO[0]) + Hubungan.teman(s, DUO[1])) * 0.5


# ---------------------------------------------------------------- memilih adegan
## Boleh dimainkan sekarang? `k` = {di: tempat, saksi: banyaknya orang di sekitar, pemain: jaraknya, diam: detik pemain berdiri menonton, sendiri: "r"/"l"/""}
static func boleh(s: GameState, d: Dictionary, k: Dictionary, paksa := false) -> bool:
	var y: Dictionary = d.get("syarat", {})
	if d.has("sendiri") != (str(k.get("sendiri", "")) != ""): return false
	if d.has("sendiri") and not k.sendiri in d.sendiri: return false
	if d.has("di") and not k.get("di", "") in d.di: return false
	if y.has("pemain") and float(k.get("pemain", 9999.0)) > float(y.pemain): return false
	if y.has("saksi") and int(k.get("saksi", 0)) < int(y.saksi): return false
	if paksa: return true
	if y.has("diam") and float(k.get("diam", 0.0)) < float(y.diam): return false
	if y.has("jam") and not (s.hour >= y.jam[0] and s.hour < y.jam[1]) and not (y.jam[0] > y.jam[1] and (s.hour >= y.jam[0] or s.hour < y.jam[1])): return false
	if y.has("cuaca") and not s.weather in y.cuaca: return false
	if y.has("kering") and s.basah > 0.35: return false
	if y.has("basah") and s.basah < 0.4: return false
	if y.has("suasana") and not suasana(s) in y.suasana: return false
	if y.has("dekat") and dekat(s) < float(y.dekat): return false
	if y.has("lihat") and ditonton(s) < int(y.lihat): return false
	if y.has("hari") and s.day < int(y.hari): return false
	var p := siap(s)
	if kini(s) < float(p.nanti.get(d.id, -1.0)): return false
	return not rahasia(d) or kini(s) - float(p.rahasia) >= JEDA_RAHASIA


static func rahasia(d: Dictionary) -> bool:
	return d.jenis == "rahasia"


## Pilih satu adegan, atau {} kalau tidak ada yang pantas. Yang belum lama terlihat didahulukan supaya tidak berulang.
static func pilih(s: GameState, k: Dictionary, acak: Callable) -> Dictionary:
	var p := siap(s)
	var calon := []
	var jumlah := 0.0
	for d in Db.dramok.adegan:
		if not boleh(s, d, k): continue
		var b := float(d.get("bobot", 1.0)) / (1.0 + 0.35 * float(p.lihat.get(d.id, 0)))
		var umur := 99
		for i in p.kabar.size():
			if p.kabar[i][1] == d.id: umur = p.kabar.size() - i
		if umur <= 5: b *= 0.12 * umur
		if rahasia(d): b *= 0.4
		jumlah += b
		calon.append([jumlah, d])
	if calon.is_empty(): return {}
	var r := float(acak.call()) * jumlah
	for c in calon:
		if r <= c[0]: return c[1]
	return calon[-1][1]


## Catat adegan yang sudah selesai: jedanya, akur atau tidaknya, dan siapa yang menang.
static func catat(s: GameState, id: String, ditonton_: bool) -> void:
	var p := siap(s)
	var d := def(id)
	if d.is_empty(): return
	p.nanti[id] = kini(s) + float(d.get("jeda", 8.0))
	if rahasia(d): p.rahasia = kini(s)
	p.kabar.append([snappedf(kini(s), 0.01), id, ditonton_])
	while p.kabar.size() > KABAR_MAKS: p.kabar.pop_front()
	nilai(s, d.get("hasil", {}))
	if ditonton_:
		p.lihat[id] = int(p.lihat.get(id, 0)) + 1
		s.bump("dramok_tonton")
		if rahasia(d) and int(p.lihat[id]) == 1: s.bump("dramok_rahasia")
		for x in DUO: Hubungan.tambah(s, x, 0.6, 0.2)


static func nilai(s: GameState, h: Dictionary) -> void:
	var p := siap(s)
	p.akur = clampf(float(p.akur) + float(h.get("akur", 0.0)), 0.0, 100.0)
	if h.has("skor"): p.skor[h.skor] = int(p.skor[h.skor]) + 1
	if h.has("bela"): p.bela[h.bela] = int(p.bela[h.bela]) + 1
	for x in ["r", "l"]:
		if h.has("suka_" + x): Hubungan.tambah(s, HURUF[x], float(h["suka_" + x]), float(h["suka_" + x]) * 0.5)
	if h.has("catat"): s.bump(h.catat)


## Banyaknya adegan berbeda yang sudah pernah ditonton.
static func ditonton(s: GameState) -> int:
	return siap(s).lihat.size()


# ---------------------------------------------------------------- di luar pandangan
## Setiap jam: kalau tidak ada adegan yang terlihat belakangan ini, mereka tetap punya urusannya sendiri.
static func jam(sim: Sim) -> void:
	var s := sim.s
	var p := siap(s)
	p.akur = lerpf(float(p.akur), 60.0, 0.035)            # sahabat selalu kembali baik, pelan-pelan
	if s.hour < 7.0 or s.hour > 21.0 or not p.kabar.is_empty() and kini(s) - float(p.kabar[-1][0]) < 2.6: return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed_value, s.day, int(s.hour), "dramok"])
	if rng.randf() > 0.4: return
	var a := lokasi(s, DUO[0])
	if a == "" or a != lokasi(s, DUO[1]): return
	var d := pilih(s, {"di": a, "saksi": 2, "pemain": 9999.0, "diam": 0.0, "sendiri": ""}, rng.randf)
	if not d.is_empty() and not rahasia(d): catat(s, d.id, false)


## Golongan tempat orang ini sekarang menurut jadwalnya: "halaman", "kafe", "warung", "jalan", atau "" kalau di dalam rumah.
static func lokasi(s: GameState, id: String) -> String:
	return golongan(NpcLogic.plan(s, Db.get_def("npc", id))[0])


static func golongan(at: String) -> String:
	if at.begins_with("pulang:") or at.begins_with("dalam:"): return ""
	if at.begins_with("duo_"): return "halaman"
	var p := NpcLogic.pokok(at) if not at.begins_with("@") and not at.begins_with("patroli:") else ""
	return p if p in ["kafe", "warung"] else "jalan"


# ---------------------------------------------------------------- ucapan yang mengingat
## Kalimat pembuka yang menyinggung kejadian terakhir, atau "" kalau tidak ada yang perlu dibahas.
static func ucapan(s: GameState, id: String) -> String:
	var p := siap(s)
	var x := "r" if id == DUO[0] else "l"
	var y := "l" if x == "r" else "r"
	var k: Dictionary = Db.dramok.ingat
	var kunci := ""
	var beda := int(p.bela[x]) - int(p.bela[y])
	if not p.kabar.is_empty() and kini(s) - float(p.kabar[-1][0]) < 3.0:
		var a: String = p.kabar[-1][1]
		if k.has(a) and not Layanan.sudah(s, "dramok_%s_%s" % [id, a]):
			Layanan.tandai(s, "dramok_%s_%s" % [id, a])
			return _satu(s, k[a][x], id)
	if suasana(s) == "ngambek": kunci = "ngambek"
	elif beda >= 3: kunci = "dibela"
	elif beda <= -3: kunci = "ditinggal"
	if kunci == "" or Layanan.sudah(s, "dramok_%s_%s" % [id, kunci]): return ""
	Layanan.tandai(s, "dramok_%s_%s" % [id, kunci])
	return _satu(s, k[kunci][x], id)


static func _satu(s: GameState, l: Array, id: String) -> String:
	return l[absi(hash([s.day, int(s.hour), id])) % l.size()]


## Golongan hubungan untuk reaksi: "baru", "kenal", atau "akrab".
static func tingkat(s: GameState, id: String) -> String:
	var t := Hubungan.teman(s, id)
	return "akrab" if t >= 40.0 else ("kenal" if t >= 10.0 else "baru")


## Reaksi atas pancingan pemain: {teks, raut, suara, gerak, adegan}. Berbeda menurut orangnya, kedekatannya, suasananya, dan sudah berapa kali dipancing hari ini.
static func pancing(s: GameState, id: String, apa: String) -> Dictionary:
	var x := "r" if id == DUO[0] else "l"
	var d: Dictionary = Db.dramok.pancing[apa]
	var kali := 1
	if Layanan.sudah(s, "pancing_" + id): kali += int(s.sekali.get("pancingkali_" + id, 0))
	Layanan.tandai(s, "pancing_" + id)
	s.sekali["pancingkali_" + id] = kali
	s.bump("dramok_pancing")
	if kali > 4: return {"teks": _satu(s, Db.dramok.bosan[x], id), "raut": "marah", "suara": "kesal", "gerak": "kesal", "adegan": "", "bosan": true}
	var r: Dictionary = d[x]
	var t: String = "ngambek" if suasana(s) == "ngambek" and r.has("ngambek") else tingkat(s, id)
	if not r.has(t): t = "kenal"
	nilai(s, d.get("hasil", {}))
	Hubungan.tambah(s, id, 0.8 if kali <= 2 else 0.0, 0.0)
	return {"teks": r[t][(s.day + kali) % r[t].size()], "raut": r.get("raut", "senang"), "suara": r.get("suara", "komentar"), "gerak": r.get("gerak", "tawa"), "adegan": d.get("adegan", ""), "bosan": false}


## Rapikan simpanan yang berasal dari versi lain: adegan yang sudah tidak ada dibuang.
static func rapikan(s: GameState) -> void:
	var p := siap(s)
	for k in ["nanti", "lihat"]:
		for id in p[k].keys():
			if def(id).is_empty() or not (p[k][id] is float or p[k][id] is int): p[k].erase(id)
	p.kabar = p.kabar.filter(func(x): return x is Array and x.size() >= 3 and not def(str(x[1])).is_empty())
	p.akur = clampf(float(p.akur), 0.0, 100.0)
