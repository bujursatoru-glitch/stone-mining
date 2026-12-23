class_name Mancing
extends RefCounted
## Memancing dengan joran sendiri di kolam, telaga, dan dermaga. Peluangnya menurut tempat, jam, cuaca, dan musim.

## tempat -> [peluang dasar, ikan terbanyak sekali tarik, titik berdiri, arah airnya]
const TEMPAT := {"kolam": [0.62, 1, Vector2(-532, 2044), Vector2.RIGHT], "telaga": [0.7, 2, Vector2(-2210, 504), Vector2.LEFT], "dermaga_desa": [0.66, 2, Vector2(3084, 1712), Vector2.RIGHT], "dermaga_nelayan": [0.78, 2, Vector2(3284, 4512), Vector2.LEFT]}
const KAIL := 6                     ## tarikan sehari sebelum ikannya jera
const ENERGI := 5.0


static func titik(id: String) -> Vector2:
	return TEMPAT[id][2]


static func arah(id: String) -> Vector2:
	return TEMPAT[id][3]


static func punya(s: GameState) -> bool:
	return s.stat("pancing") > 0


static func sisa(s: GameState) -> int:
	return KAIL - (int(s.sekali.get("kail", 0)) if int(s.sekali.get("mancing", 0)) == s.day else 0)


## Peluang ikan menyambar, 0..1.
static func peluang(s: GameState, id: String) -> float:
	var p: float = TEMPAT[id][0]
	var h := s.hour
	if h >= 5.0 and h < 8.5 or h >= 16.0 and h < 19.0:
		p += 0.18
	elif h >= 11.0 and h < 14.5:
		p -= 0.16
	p += {"hujan": 0.1, "mendung": 0.06, "deras": -0.2, "petir": -0.6, "angin": -0.08}.get(s.weather, 0.0)
	if Musim.id(s) == "kemarau" and id != "dermaga_nelayan":
		p -= 0.08
	return clampf(p, 0.08, 0.96)


static func teks(s: GameState, id: String) -> String:
	var p := peluang(s, id)
	return Db.t("Ikan sedang lahap") if p >= 0.8 else (Db.t("Ikan cukup ramai") if p >= 0.6 else (Db.t("Ikan malas") if p >= 0.4 else Db.t("Hampir tidak ada yang menyambar")))


static func bisa(s: GameState, id: String) -> String:
	if not punya(s):
		return Db.t("Belum punya pancing. Toko Bu Sari menjualnya.")
	if s.weather == "petir":
		return Db.t("Petir. Berdiri di dekat air sekarang berbahaya.")
	if sisa(s) <= 0:
		return Db.t("Ikannya sudah jera hari ini.")
	if s.energy < ENERGI:
		return Db.t("Terlalu lelah.")
	return ""


## Satu kali memancing dengan nilai permainan 0..100. Kembali {ikan, pesan}.
static func tarik(sim: Sim, id: String, nilai: float) -> Dictionary:
	var s := sim.s
	var ke := KAIL - sisa(s) + 1
	s.sekali["mancing"] = s.day
	s.sekali["kail"] = ke
	s.energy = maxf(0.0, s.energy - ENERGI)
	Layanan.lewat(sim, 0.4)
	var n := 0
	if nilai >= 45.0 and sim.rng.randf() < peluang(s, id) * (0.75 + nilai / 250.0):
		n = 1 + int(int(TEMPAT[id][1]) > 1 and nilai >= 88.0 and sim.rng.randf() < 0.45)
		s.bag.add("ikan", n)
		s.bump("ikan", n)
		sim.gain_xp(8 * n)
	sim.after()
	return {"ikan": n, "pesan": Db.t("Dapat %d ekor!") % n if n > 0 else (Db.t("Lepas di tepi. Umpannya ikut hilang.") if nilai >= 45.0 else Db.t("Talinya terlalu cepat ditarik."))}
