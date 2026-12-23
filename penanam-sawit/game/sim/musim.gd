class_name Musim
extends RefCounted
## Musim Kalimantan: hujan, peralihan, kemarau, dan masa cuaca ekstrem. Sungai, tanah, dan bahaya api bergerak perlahan mengikutinya.

const JENIS := {
	"hujan": {"nama": "Musim hujan", "ikon": "w_hujan", "sungai": 0.62, "tumbuh": 1.04, "gulma": 1.2, "kering": 0.92, "kerja": 0.95,
		"teks": "Air melimpah dan gulma cepat naik. Jalan tanah berlumpur, sungai bisa meluap."},
	"peralihan": {"nama": "Masa peralihan", "ikon": "w_kabut", "sungai": 0.45, "tumbuh": 1.0, "gulma": 1.0, "kering": 1.0, "kerja": 1.0,
		"teks": "Cuaca mudah berubah. Badai petir sore hari dan kabut pagi sering datang."},
	"kemarau": {"nama": "Musim kemarau", "ikon": "w_kemarau", "sungai": 0.2, "tumbuh": 0.95, "gulma": 0.75, "kering": 1.12, "kerja": 1.0,
		"teks": "Tanah cepat kering dan rumput menguning. Bahaya kebakaran lahan naik, sungai surut."}}
const PER_BULAN := ["hujan", "hujan", "hujan", "peralihan", "peralihan", "kemarau", "kemarau", "kemarau", "kemarau", "peralihan", "hujan", "hujan"]
const EKSTREM := {
	"hujan_lebat": {"nama": "Hujan ekstrem", "musim": ["hujan"], "hari": [2, 4], "cuaca": {"deras": 6, "petir": 4}, "ikon": "w_deras",
		"teks": "Stasiun cuaca kabupaten memperingatkan hujan ekstrem beberapa hari. Jauhi tepi sungai dan periksa parit kebun."},
	"kering_panjang": {"nama": "Kering panjang", "musim": ["kemarau"], "hari": [4, 6], "cuaca": {"kemarau": 8, "cerah": 2}, "ikon": "w_kemarau",
		"teks": "Stasiun cuaca kabupaten memperingatkan kering panjang. Jangan menyalakan api di lahan, dan siram pohon muda."},
	"angin_ribut": {"nama": "Angin ribut", "musim": ["peralihan"], "hari": [2, 3], "cuaca": {"angin": 5, "petir": 5}, "ikon": "w_angin",
		"teks": "Stasiun cuaca kabupaten memperingatkan angin ribut. Dahan bisa jatuh dan listrik bisa padam."}}


static func id(s: GameState) -> String:
	return PER_BULAN[s.month()]


static func def(s: GameState) -> Dictionary:
	return JENIS[id(s)]


static func nama(s: GameState) -> String:
	return Db.t(EKSTREM[s.ekstrem.id].nama) if not s.ekstrem.is_empty() else Db.t(def(s).nama)


static func ikon(s: GameState) -> String:
	return EKSTREM[s.ekstrem.id].ikon if not s.ekstrem.is_empty() else def(s).ikon


static func teks(s: GameState) -> String:
	return Db.t(EKSTREM[s.ekstrem.id].teks) if not s.ekstrem.is_empty() else Db.t(def(s).teks)


## Cuaca besok: biasanya dari peluang bulan ini, selama masa ekstrem dari peluangnya sendiri.
static func cuaca(s: GameState, rng: RandomNumberGenerator) -> String:
	if s.ekstrem.is_empty():
		return WeatherLogic.pick(s.month(), rng)
	var w: Dictionary = EKSTREM[s.ekstrem.id].cuaca
	var n := rng.randi() % 10
	for k in w:
		n -= int(w[k])
		if n < 0:
			return k
	return s.weather


## Sekali sehari: masa ekstrem mulai atau berakhir. Kembali kabar untuk laporan pagi.
static func hari(s: GameState, rng: RandomNumberGenerator) -> Array:
	var out := []
	if (s.day - 1) % int(Db.bal.waktu.hari_per_bulan) == 0 and PER_BULAN[s.month()] != PER_BULAN[(s.month() + 11) % 12]:
		out.append("%s. %s" % [Db.t(def(s).nama), Db.t(def(s).teks)])
	if not s.ekstrem.is_empty():
		s.ekstrem.sisa = int(s.ekstrem.sisa) - 1
		if int(s.ekstrem.sisa) <= 0 or not id(s) in EKSTREM[s.ekstrem.id].musim:
			out.append(Db.t("%s sudah berlalu.") % Db.t(EKSTREM[s.ekstrem.id].nama))
			s.ekstrem = {}
			s.flags["ekstrem_akhir"] = s.day
	elif s.day > 12 and s.day - int(s.flags.get("ekstrem_akhir", 0)) > 12 and rng.randf() < 0.07:
		for k in EKSTREM:
			if id(s) in EKSTREM[k].musim:
				s.ekstrem = {"id": k, "sisa": rng.randi_range(EKSTREM[k].hari[0], EKSTREM[k].hari[1])}
				out.append(Db.t(EKSTREM[k].teks))
	return out


## Setiap jam: muka sungai dan kekeringan lahan bergerak pelan menuju keadaan musim dan cuaca.
static func jam(s: GameState) -> void:
	var naik: float = {"hujan": 0.1, "deras": 0.34, "petir": 0.24, "kemarau": -0.1}.get(s.weather, 0.0)
	s.sungai = clampf(lerpf(s.sungai, clampf(float(def(s).sungai) + naik, 0.05, 1.0), 0.028), 0.0, 1.0)
	var arah: float = {"hujan": 0.0, "deras": 0.0, "petir": 0.05, "kabut": 0.25, "kemarau": 1.0, "angin": 0.75}.get(s.weather, 0.5 if id(s) == "kemarau" else 0.3)
	s.gersang = clampf(lerpf(s.gersang, arah, 0.05 if arah < s.gersang else 0.02), 0.0, 1.0)


## Bahaya api 0..3 dari kekeringan, angin, dan gulma yang dibiarkan di kebun pemain.
static func bahaya_api(s: GameState) -> int:
	var weeds := 0.0
	for p: Palm in s.palms.values():
		weeds += p.weeds
	weeds /= maxf(1.0, s.palms.size())
	var v := s.gersang * 2.4 + (0.7 if s.weather == "angin" else 0.0) + (0.7 if weeds > 40.0 else 0.0) - s.basah * 1.6
	return clampi(int(v), 0, 3)


static func bahaya_nama(n: int) -> String:
	return [Db.t("rendah"), Db.t("sedang"), Db.t("tinggi"), Db.t("sangat tinggi")][n]


static func sungai_nama(s: GameState) -> String:
	if s.sungai > 0.85: return Db.t("meluap")
	if s.sungai > 0.65: return Db.t("tinggi")
	if s.sungai > 0.3: return Db.t("sedang")
	return Db.t("surut")


## Perahu berhenti saat arus terlalu kuat.
static func perahu_jalan(s: GameState) -> bool:
	return s.sungai <= 0.88
