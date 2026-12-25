class_name Tanah
extends RefCounted
## Mutu tanah setiap petak, 0 sampai 100. Kompos dan piringan yang bersih memperbaikinya, pupuk pabrik dan panen yang rakus mengurasnya.
## `s.tanah[petak]` = mutu. Nilainya memengaruhi laju tumbuh, turunnya kesuburan, dan beberapa mutasi.

const AWAL := {"pemula": 62.0, "barat": 54.0, "tua": 44.0, "selatan": 72.0, "timur": 58.0}
const OLAH := {"pupuk": -0.25, "pupuk_super": -0.9, "kompos": 1.6, "panen": -0.12, "semprot": -0.5, "sabit": 0.12, "remaja": 6.0}


static func mutu(s: GameState, petak: String) -> float:
	return float(s.tanah.get(petak, AWAL.get(petak, 55.0)))


static func ubah(s: GameState, petak: String, n: float) -> void:
	s.tanah[petak] = snappedf(clampf(mutu(s, petak) + n, 5.0, 100.0), 0.01)


static func garap(s: GameState, petak: String, apa: String) -> void:
	ubah(s, petak, float(OLAH.get(apa, 0.0)))


## Pengali laju tumbuh: 0,88 di tanah kurus sampai 1,15 di tanah gembur.
static func laju(s: GameState, petak: String) -> float:
	return lerpf(0.88, 1.15, mutu(s, petak) / 100.0)


static func sebut(n: float) -> String:
	return Db.t("Gembur") if n >= 75.0 else (Db.t("Baik") if n >= 55.0 else (Db.t("Sedang") if n >= 35.0 else Db.t("Kurus")))


## Setiap malam tanah yang dibiarkan pulih pelan menuju keadaan asalnya. Hujan deras menghanyutkan sedikit.
static func hari(s: GameState) -> void:
	for id in s.parcels:
		var asal: float = AWAL.get(id, 55.0)
		var n := mutu(s, id)
		if n < asal:
			ubah(s, id, minf(0.4, asal - n))
		if s.weather_prev == "deras":
			ubah(s, id, -0.3)
