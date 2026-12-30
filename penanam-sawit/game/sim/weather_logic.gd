class_name WeatherLogic
extends RefCounted

## Cuaca yang disukai sawit. Hujan sedang paling cepat, kabut dan kemarau paling lambat.
const TUMBUH := {"hujan": 1.08, "deras": 1.02, "petir": 0.98, "kabut": 0.95, "kemarau": 0.92}


static func pick(month: int, rng: RandomNumberGenerator) -> String:
	var w: Dictionary = Db.weather.peluang[month]
	var total := 0.0
	for k in w:
		total += w[k]
	var r := rng.randf() * total
	for k in w:
		r -= w[k]
		if r <= 0.0:
			return k
	return "cerah"


## Ikon cuaca saat ini. Langit cerah pada malam hari bergambar bulan, bukan matahari.
static func ikon(s: GameState) -> String:
	if s.weather in ["cerah", "kemarau"] and (s.hour >= 18.4 or s.hour < 5.5):
		return "w_bulan"
	return Db.weather.jenis[s.weather].ikon


static func is_wet(w: String) -> bool:
	return w == "hujan" or w == "deras" or w == "petir"


## Kebasahan tanah 0..1: naik selama hujan, turun pelan setelah reda, lebih cepat saat kemarau.
static func wetness(s: GameState) -> float:
	var up: float = {"hujan": 0.22, "deras": 0.5, "petir": 0.4}.get(s.weather, 0.0)
	var top := 0.72 if s.weather == "hujan" else 1.0
	if up > 0.0:
		return minf(maxf(top, s.basah), s.basah + up)
	return maxf(0.0, s.basah - {"kemarau": 0.2, "kabut": 0.05, "mendung": 0.04, "angin": 0.12}.get(s.weather, 0.06 if Musim.id(s) == "hujan" else 0.09))


## Hujan jarang turun sehari penuh. Dari jenis hujan hari ini ditentukan apakah paginya mendung dulu dan apakah sorenya
## reda. Acaknya dari nomor hari, bukan dari undian permainan, jadi hari yang sama selalu berlangsung sama.
static func rencana(s: GameState) -> void:
	s.langit = {}
	if not is_wet(s.weather): return
	var h := absi(hash([s.seed_value, s.day, "langit"]))
	var mulai := 9.0 + float(h / 100 % 6) if h % 100 < 55 else 0.0
	var reda := maxf(mulai + 2.0, 15.0 + float(h / 700 % 3)) if h / 7 % 100 < 60 else 24.0
	s.langit = {"jenis": s.weather, "mulai": mulai, "reda": reda, "turun": mulai <= 0.0}
	if mulai > 0.0: s.weather = "mendung"


## Dipanggil tiap jam. Kembali "turun" saat rintik pertama, "reda" saat hujannya selesai, atau "".
static func jam(s: GameState) -> String:
	if s.langit.is_empty(): return ""
	if not s.langit.turun:
		if s.weather != "mendung":                       # langitnya sudah diatur cerita lain
			s.langit = {}
		elif s.hour >= s.langit.mulai:
			s.langit.turun = true
			s.weather = s.langit.jenis
			return "turun"
	elif s.weather == s.langit.jenis and s.hour >= s.langit.reda and s.hour < 24.0:
		s.weather = "cerah" if absi(hash([s.day, s.seed_value])) % 3 > 0 else "mendung"
		return "reda"
	return ""


## Jam hujan pertama turun hari ini, atau -1 kalau sudah turun atau tidak ada.
static func nanti(s: GameState) -> float:
	return -1.0 if s.langit.is_empty() or s.langit.turun or s.weather != "mendung" else float(s.langit.mulai)


## Cuaca yang mewakili hari ini, untuk dicatat sebagai cuaca kemarin saat hari berganti.
static func tadi(s: GameState) -> String:
	return s.langit.jenis if not s.langit.is_empty() and s.langit.turun else s.weather


static func rapikan(s: GameState) -> void:
	var l: Variant = s.langit
	if not l is Dictionary or l.is_empty() or not Db.weather.jenis.has(l.get("jenis")) or not l.get("turun") is bool:
		s.langit = {}
		return
	s.langit = {"jenis": str(l.jenis), "mulai": clampf(float(l.get("mulai", 0.0)), 0.0, 24.0), "reda": clampf(float(l.get("reda", 24.0)), 0.0, 24.0), "turun": l.turun}


## Keadaan lingkungan untuk Growth dan Mutation.
static func env(s: GameState) -> Dictionary:
	var d: Dictionary = Db.weather.jenis[s.weather]
	return {"air": d.air, "kering": d.kering * s.event_effect("kering") * float(Musim.def(s).kering), "cuaca": s.weather, "tumbuh": Musim.def(s).tumbuh * float(TUMBUH.get(s.weather, 1.0)), "lestari": s.lestari, "gulma": Musim.def(s).gulma, "setelah_hujan": is_wet(s.weather_prev) and not is_wet(s.weather),
		"malam": s.hour >= 19.0 or s.hour < 5.0, "purnama": s.date() == int(Db.bal.waktu.hari_purnama)}
