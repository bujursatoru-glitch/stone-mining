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
	return maxf(0.0, s.basah - {"kemarau": 0.2, "kabut": 0.05, "angin": 0.12}.get(s.weather, 0.06 if Musim.id(s) == "hujan" else 0.09))


## Keadaan lingkungan untuk Growth dan Mutation.
static func env(s: GameState) -> Dictionary:
	var d: Dictionary = Db.weather.jenis[s.weather]
	return {"air": d.air, "kering": d.kering * s.event_effect("kering") * float(Musim.def(s).kering), "cuaca": s.weather, "tumbuh": Musim.def(s).tumbuh * float(TUMBUH.get(s.weather, 1.0)), "lestari": s.lestari, "gulma": Musim.def(s).gulma, "setelah_hujan": is_wet(s.weather_prev) and not is_wet(s.weather),
		"malam": s.hour >= 19.0 or s.hour < 5.0, "purnama": s.date() == int(Db.bal.waktu.hari_purnama)}
