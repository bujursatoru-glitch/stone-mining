class_name Badan
extends RefCounted
## Kebutuhan tubuh pemain: kenyang, air, bersih, dan keadaan bajunya. Turun pelan sepanjang hari dan akibatnya ringan:
## langkah sedikit berat dan kerja sedikit lebih boros, tidak pernah sampai membuat permainan berhenti.
##
## `s.badan` = {k kenyang, a air, b bersih, j baju (0..100), siap: setelan bersih di lemari, kotor: setelan kotor, tangan: hari terakhir
##   mencuci tangan, wangi: harum sampai hari ini, jemur: [{n, siap}], cuci: pesanan laundry, no: nomor nota, langganan, kafe: pesanan kafe}

const AWAL := {"k": 82.0, "a": 82.0, "b": 100.0, "j": 100.0, "siap": 2, "kotor": 0, "tangan": 0, "wangi": 0, "jemur": [], "cuci": [], "no": 0, "langganan": 0, "kafe": {}}
const RENDAH := 14.0                ## di bawah ini akibatnya terasa
const SETELAN := 3                  ## termasuk yang sedang dipakai


static func isi(s: GameState) -> Dictionary:
	if s.badan.size() < AWAL.size():
		s.badan.merge(AWAL.duplicate(true))
	return s.badan


## Buang isi yang tidak masuk akal dari simpanan, dan pastikan jumlah setelan tetap utuh.
static func rapikan(s: GameState) -> void:
	var x := isi(s)
	for f in ["k", "a", "b", "j"]:
		x[f] = clampf(float(x[f]) if x[f] is float or x[f] is int else 80.0, 0.0, 100.0)
	for f in ["siap", "kotor", "tangan", "wangi", "no", "langganan"]:
		x[f] = maxi(0, int(x[f]) if x[f] is float or x[f] is int else 0)
	x.jemur = (x.jemur as Array).filter(func(e): return e is Dictionary and e.has("n") and e.has("siap")) if x.jemur is Array else []
	x.cuci = (x.cuci as Array).filter(func(e): return e is Dictionary and e.has_all(["no", "l", "n", "mulai", "siap"]) and not Cucian.layanan(str(e.l)).is_empty()) if x.cuci is Array else []
	if not x.kafe is Dictionary or not (x.kafe as Dictionary).is_empty() and not (x.kafe as Dictionary).has_all(["no", "m", "h"]):
		x.kafe = {}
	var luar := 0
	for e in x.jemur + x.cuci: luar += int(e.n)
	x.kotor = clampi(x.kotor, 0, maxi(0, SETELAN - 1 - luar))
	x.siap = maxi(0, SETELAN - 1 - luar - int(x.kotor))


static func nilai(s: GameState, k: String) -> float:
	return float(isi(s)[k])


static func ubah(s: GameState, k: String, n: float) -> void:
	isi(s)[k] = clampf(float(s.badan[k]) + n, 0.0, 100.0)


# ---------------------------------------------------------------- waktu dan kerja
static func jam(s: GameState) -> void:
	var panas: bool = s.weather in ["kemarau", "cerah"] and s.hour > 10.0 and s.hour < 16.0
	ubah(s, "k", -3.0)
	ubah(s, "a", -4.8 if panas else -3.4)
	ubah(s, "b", -2.4 if panas else -1.4)
	ubah(s, "j", -0.8)
	_kering(s)


## Selama tidur tubuh tetap memakai cadangannya, tetapi tidak pernah sampai membuat pagi terasa hukuman.
static func malam(s: GameState, lama: float) -> void:
	var x := isi(s)
	x.k = maxf(minf(float(x.k), 34.0), float(x.k) - lama * 2.4)
	x.a = maxf(minf(float(x.a), 30.0), float(x.a) - lama * 2.8)
	ubah(s, "b", -4.0)


## Satu tindakan di kebun: keringat, tanah di baju, dan haus.
static func kerja(s: GameState, berat := 1.0) -> void:
	ubah(s, "b", -0.9 * berat)
	ubah(s, "j", -1.2 * berat)
	ubah(s, "a", -0.5 * berat)
	ubah(s, "k", -0.25 * berat)


## Melangkah `px` di tanah. Jalan becek mencipratkan lumpur ke baju.
static func injak(s: GameState, muka: String, px: float, lari: bool) -> void:
	if s.basah < 0.35 or muka in ["a", "b", "w"]:
		return
	var k := {"l": 2.2, "p": 2.2, "t": 1.0, "u": 1.2, "k": 1.1, "s": 0.8}.get(muka, 0.35) as float
	ubah(s, "j", -px * 0.0016 * k * s.basah * (2.0 if lari else 1.0))


static func jatuh(s: GameState) -> void:
	ubah(s, "j", -22.0)
	ubah(s, "b", -14.0)
	s.energy = maxf(0.0, s.energy - 2.0)
	s.bump("tergelincir")


# ---------------------------------------------------------------- akibat
static func laju(s: GameState) -> float:
	return 1.0 - (0.05 if nilai(s, "k") < RENDAH else 0.0) - (0.05 if nilai(s, "a") < RENDAH else 0.0)


static func boros(s: GameState) -> float:
	return 1.0 + (0.08 if nilai(s, "k") < RENDAH else 0.0) + (0.08 if nilai(s, "a") < RENDAH else 0.0)


## Pengali peluang demam: tubuh yang kotor lebih rawan, tangan yang dicuci hari ini lebih aman.
static func rawan(s: GameState) -> float:
	return (1.5 if nilai(s, "b") < 20.0 else 1.0) * (0.6 if int(isi(s).tangan) == s.day else 1.0)


## Yang paling perlu diurus: lapar, haus, kotor, atau "".
static func butuh(s: GameState) -> String:
	if nilai(s, "a") < 22.0: return "haus"
	if nilai(s, "k") < 22.0: return "lapar"
	if nilai(s, "b") < 22.0 or nilai(s, "j") < 18.0: return "kotor"
	return ""


## Seberapa kotor bajunya terlihat, 0..1.
static func noda(s: GameState) -> float:
	return clampf((72.0 - nilai(s, "j")) / 72.0, 0.0, 1.0)


static func wangi(s: GameState) -> bool:
	return int(isi(s).wangi) >= s.day and nilai(s, "j") > 55.0


# ---------------------------------------------------------------- merawat diri
## Masuk ke perut: [kenyang, air, gerak].
static func telan(s: GameState, isi_: Array) -> void:
	ubah(s, "k", float(isi_[0]))
	ubah(s, "a", float(isi_[1]))


static func makanan(id: String) -> Array:
	return Db.badan.makanan.get(id, [])


## Hidangan yang dimakan di tempat: dari daftar warung, atau diperkirakan dari energinya.
static func hidangan(id: String, energi: float) -> Array:
	return Db.badan.warung.get(id, [clampf(energi * 0.9, 6.0, 56.0), 10.0, "makan_s" if energi >= 40.0 else "ngemil"])


## Masih ada tempat di perut untuk makanan ini, atau tenaganya belum penuh.
static func muat(s: GameState, m: Array) -> bool:
	return s.energy < s.max_energy() - 0.5 or not m.is_empty() and (float(m[0]) >= 8.0 and nilai(s, "k") < 92.0 or float(m[1]) >= 8.0 and nilai(s, "a") < 92.0)


static func mandi(s: GameState) -> void:
	isi(s).b = 100.0
	s.badan.tangan = s.day
	if Layanan.sudah(s, "mandi"): return
	Layanan.tandai(s, "mandi")
	s.energy = minf(s.max_energy(), s.energy + 5.0)
	s.bump("mandi")


## Air putih: gratis di rumah dan di sumur.
static func minum_air(s: GameState) -> void:
	ubah(s, "a", 32.0)
	s.bump("minum_air")


static func cuci_tangan(s: GameState) -> void:
	isi(s).tangan = s.day
	ubah(s, "b", 6.0)
	s.bump("cuci_tangan")


## Ganti dengan setelan bersih dari lemari. "" bila berhasil.
static func ganti(s: GameState) -> String:
	var x := isi(s)
	if float(x.j) > 92.0:
		return Db.t("Bajumu masih bersih")
	if int(x.siap) < 1:
		return Db.t("Tidak ada baju bersih di lemari. Cuci dulu yang kotor.")
	x.siap = int(x.siap) - 1
	x.kotor = int(x.kotor) + 1
	x.j = 100.0
	s.bump("ganti_baju")
	return ""


## Mencuci sendiri di rumah: gratis, melelahkan, dan baru kering besok. Hujan memperlambatnya.
static func cuci_sendiri(sim: Sim) -> String:
	var s := sim.s
	var x := isi(s)
	if int(x.kotor) < 1:
		return Db.t("Tidak ada cucian kotor")
	if s.energy < 12.0:
		return Db.t("Energi habis")
	s.energy -= 8.0
	x.jemur.append({"n": int(x.kotor), "siap": Kejadian.sekarang(s) + (14.0 if not WeatherLogic.is_wet(s.weather) else 20.0)})
	x.kotor = 0
	s.bump("cuci_sendiri")
	Layanan.lewat(sim, 0.75)
	sim.after()
	return ""


static func _kering(s: GameState) -> void:
	var x := isi(s)
	for e in (x.jemur as Array).duplicate():
		if Kejadian.sekarang(s) >= float(e.siap):
			x.siap = int(x.siap) + int(e.n)
			x.jemur.erase(e)
