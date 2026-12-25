class_name Istirahat
extends RefCounted
## Tidur, kantuk, dan utang tidur. Malam yang pendek terasa besoknya; siang tidak bisa dilompati dengan tidur berulang.

const MULAI := 19.5                ## paling awal boleh tidur malam
const BUTUH := 7.0                 ## jam tidur yang memulihkan penuh
const AMBRUK := 2.0                ## lewat jam ini pemain tertidur di mana saja
const TEMPAT := {"rumah": 1.0, "losmen": 1.0, "apartemen": 1.0, "vila": 1.0, "pos_hutan": 0.8, "surau": 0.75}


static func malam(s: GameState) -> bool:
	return s.hour >= MULAI or s.hour < 5.0


## Alasan belum bisa tidur sampai pagi, atau "".
static func tolak(s: GameState) -> String:
	if malam(s):
		return ""
	return Db.t("Belum mengantuk. Kamu bisa tidur mulai pukul %s.") % Fmt.clock(MULAI)


## Alasan belum bisa rebahan siang, atau "".
static func tolak_siang(s: GameState) -> String:
	if malam(s):
		return Db.t("Sudah malam, sekalian tidur saja.")
	if s.hour < 10.0:
		return Db.t("Baru bangun. Istirahat siang mulai pukul 10.00.")
	if s.rehat == s.day:
		return Db.t("Hari ini sudah istirahat siang.")
	return ""


## Rebahan satu setengah jam, sekali sehari. Waktu berjalan seperti biasa.
static func siang(sim: Sim) -> Dictionary:
	var s := sim.s
	var why := tolak_siang(s)
	if why != "":
		return {"ok": false, "pesan": why}
	s.rehat = s.day
	var e := s.energy
	for i in 6:
		sim.advance(float(Db.bal.waktu.detik_per_hari) / 24.0 * 0.25, 1 << 30)
	s.energy = minf(s.max_energy(), s.energy + 28.0)
	s.jaga = maxf(0.0, s.jaga - 3.0)
	s.bump("rehat")
	return {"ok": true, "pesan": Db.t("Segar lagi. Energi +%d") % int(s.energy - e)}


## Jam bangun kalau tidur sekarang: pukul 6, atau lebih siang kalau tidurnya larut sekali.
static func bangun(s: GameState) -> float:
	var b := float(Db.bal.waktu.jam_bangun)
	if s.hour < 5.0:
		return clampf(ceilf(s.hour + 6.0), b, 9.0)
	return b


## Hitung akibat tidur. `lama` jam, `mutu` tempat 0..1.
static func pulih(s: GameState, lama: float, mutu: float, ambruk: bool) -> Dictionary:
	var cukup := clampf(lama / BUTUH, 0.0, 1.0)
	var before := s.utang
	if cukup >= 0.98 and not ambruk:
		s.utang = maxf(0.0, s.utang - 1.0)
	else:
		s.utang = minf(3.0, s.utang + (1.0 - cukup) * 2.0 + (0.6 if ambruk else 0.0))
	var k := lerpf(0.5, 1.0, cukup) * mutu * (0.55 if ambruk else 1.0)
	s.energy = s.max_energy() * k
	s.jaga = 0.0
	return {"lama": lama, "utang": s.utang, "naik": s.utang > before, "mutu": k}


## Setiap jam permainan selama pemain terjaga.
static func jam(s: GameState) -> void:
	s.jaga += 1.0
	if s.hour >= 22.0 or s.hour < 5.0:
		s.energy = maxf(0.0, s.energy - 3.0)


## segar, ngantuk, atau kurang tidur. Dipakai HUD dan laju jalan.
static func kantuk(s: GameState) -> int:
	if s.jaga >= 18.0 or (s.hour < 5.0 and s.jaga > 6.0):
		return 2
	if s.jaga >= 15.5 or s.utang >= 1.5:
		return 1
	return 0


static func laju(s: GameState) -> float:
	return [1.0, 0.94, 0.85][kantuk(s)]


static func utang_teks(s: GameState) -> String:
	if s.utang < 0.5:
		return Db.t("Tidurmu cukup")
	if s.utang < 1.5:
		return Db.t("Kurang tidur sedikit")
	if s.utang < 2.5:
		return Db.t("Kurang tidur")
	return Db.t("Sangat kurang tidur")
