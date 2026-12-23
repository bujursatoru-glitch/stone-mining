class_name WeatherLogic
extends RefCounted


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


static func is_wet(w: String) -> bool:
	return w == "hujan" or w == "deras" or w == "petir"


## Keadaan lingkungan untuk Growth dan Mutation.
static func env(s: GameState) -> Dictionary:
	var d: Dictionary = Db.weather.jenis[s.weather]
	return {"air": d.air, "kering": d.kering * s.event_effect("kering"), "cuaca": s.weather, "setelah_hujan": is_wet(s.weather_prev) and not is_wet(s.weather),
		"malam": s.hour >= 19.0 or s.hour < 5.0, "purnama": s.date() == int(Db.bal.waktu.hari_purnama)}
