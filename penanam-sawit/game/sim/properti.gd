class_name Properti
extends RefCounted
## Aset di luar kebun: bangunan yang disewakan, modal di usaha orang lain, dan armada yang disewa Bayu Energi.
##
## `s.aset` = {properti: {id: {hari, kondisi, total}}, modal: [{id, n, sampai}], armada: {kendaraan: hari terakhir}}


static func siap(s: GameState) -> Dictionary:
	if s.aset.is_empty():
		s.aset = {"properti": {}, "modal": [], "armada": {}}
	return s.aset


static func def(id: String) -> Dictionary:
	return Db.get_def("properti", id)


static func punya(s: GameState, id: String) -> bool:
	return siap(s).properti.has(id)


static func alasan(s: GameState, id: String) -> String:
	if s.level < int(def(id).level):
		return Db.t("Perlu level %d") % int(def(id).level)
	return "" if s.money >= int(def(id).harga) else Db.t("Uang belum cukup")


static func beli(sim: Sim, id: String) -> String:
	var s := sim.s
	if punya(s, id):
		return Db.t("Sudah punya")
	var why := alasan(s, id)
	if why != "":
		return why
	Economy.pay(s, int(def(id).harga), "Properti")
	siap(s).properti[id] = {"hari": s.day, "kondisi": 100.0, "total": 0}
	s.bump("properti")
	Hubungan.tambah(s, "iky", 2.0, 3.0)
	sim.after()
	return ""


static func harga_jual(s: GameState, id: String) -> int:
	var p: Dictionary = siap(s).properti[id]
	return int(float(def(id).harga) * (0.6 + 0.28 * float(p.kondisi) / 100.0) / 1000.0) * 1000


static func jual(sim: Sim, id: String) -> String:
	if not punya(sim.s, id):
		return Db.t("Bukan milikmu")
	Economy.earn(sim.s, harga_jual(sim.s, id), "Properti")
	sim.s.aset.properti.erase(id)
	sim.after()
	return ""


static func biaya_rawat(s: GameState, id: String) -> int:
	return int(ceil((100.0 - float(siap(s).properti[id].kondisi)) / 10.0)) * int(def(id).rawat)


static func rawat(sim: Sim, id: String) -> String:
	if biaya_rawat(sim.s, id) <= 0:
		return Db.t("Masih bagus")
	if not Economy.pay(sim.s, biaya_rawat(sim.s, id), "Perawatan"):
		return Db.t("Uang belum cukup")
	sim.s.aset.properti[id].kondisi = 100.0
	sim.after()
	return ""


## Seberapa ramai penyewanya hari ini, 0 sampai 1,2.
static func ramai(s: GameState, id: String) -> float:
	var k := 0.0
	match def(id).musim:
		"wisata":
			k = (1.05 if s.weekday() >= 4 else 0.62) * (0.45 if WeatherLogic.is_wet(s.weather) else 1.0)
		"usaha":
			k = clampf(0.35 + 0.6 * s.market.d, 0.4, 1.15)
		_:
			k = 0.95
	if Kejadian.tutup(s, def(id).tempat) != "":
		k *= 0.3
	return k * clampf(float(siap(s).properti[id].kondisi) / 70.0, 0.2, 1.0)


static func sewa(s: GameState, id: String) -> int:
	return int(float(def(id).sewa) * ramai(s, id) / 1000.0) * 1000


# ---------------------------------------------------------------- modal di usaha orang
static func usaha(id: String) -> Dictionary:
	return Db.get_def("modal", id)


static func berjalan(s: GameState, id: String) -> Dictionary:
	for m in siap(s).modal:
		if m.id == id:
			return m
	return {}


static func tanam(sim: Sim, id: String, n: int) -> String:
	var s := sim.s
	if not berjalan(s, id).is_empty():
		return Db.t("Modalmu di usaha ini masih berjalan")
	if n < int(usaha(id).min) or n > int(usaha(id).maks):
		return Db.t("Di luar batas modalnya")
	if s.money < n:
		return Db.t("Uang belum cukup")
	Economy.pindah(s, -n, "Modal usaha")
	s.aset.modal.append({"id": id, "n": n, "sampai": s.day + int(usaha(id).hari)})
	s.bump("modal")
	Hubungan.tambah(s, "iky", 1.0, 2.0)
	sim.after()
	return ""


## Peluang rugi. Nasihat Iky baru jujur sepenuhnya kepada orang yang ia percaya.
static func risiko(s: GameState, id: String) -> float:
	return clampf(float(usaha(id).gagal) - Hubungan.percaya(s, "iky") * 0.001 + (0.06 if s.market.d < 0.88 else 0.0), 0.02, 0.6)


# ---------------------------------------------------------------- armada
static func upah_armada(s: GameState, id: String) -> int:
	return int(float(Db.modal.armada[id]) * (1.0 + minf(0.3, Hubungan.percaya(s, "bayu") * 0.004)) / 1000.0) * 1000


static func armada_block(s: GameState, id: String) -> String:
	if not s.vehicles.has(id):
		return Db.t("Belum punya")
	var v: Dictionary = s.vehicles[id]
	if siap(s).armada.has(id):
		return Db.t("Sedang disewa sampai besok")
	if s.active_vehicle == id:
		return Db.t("Sedang kamu kendarai")
	if v.get("mogok", false) or float(v.kondisi) < 45.0:
		return Db.t("Servis dulu. Kondisinya di bawah 45%")
	if not (v.get("lots", []) as Array).is_empty():
		return Db.t("Kosongkan dulu baknya")
	return ""


static func sewakan(sim: Sim, id: String) -> String:
	var why := armada_block(sim.s, id)
	if why != "":
		return why
	siap(sim.s).armada[id] = sim.s.day
	sim.s.bump("armada")
	return ""


static func disewa(s: GameState, id: String) -> bool:
	return s.aset.get("armada", {}).has(id)


# ---------------------------------------------------------------- setiap pagi
static func hari(s: GameState, rng: RandomNumberGenerator) -> Array:
	siap(s)
	var out := []
	var total := 0
	for id in s.aset.properti:
		var p: Dictionary = s.aset.properti[id]
		var n := sewa(s, id)
		p.total = int(p.total) + n
		total += n
		p.kondisi = maxf(0.0, float(p.kondisi) - rng.randf_range(0.5, 1.6) * (1.8 if s.weather_prev in ["deras", "petir"] else 1.0))
		if float(p.kondisi) < 40.0 and s.day % 3 == 0:
			out.append(Db.t("%s mulai rusak. Penyewanya mengeluh.") % def(id).nama)
	if total > 0:
		Economy.earn(s, total, "Sewa properti")
		out.append(Db.t("Uang sewa propertimu masuk %s.") % Fmt.rp(total))
	for id in s.aset.armada.keys():
		if not s.vehicles.has(id):
			s.aset.armada.erase(id)
			continue
		Economy.earn(s, upah_armada(s, id), "Sewa armada")
		var v: Dictionary = s.vehicles[id]
		v.kondisi = maxf(5.0, float(v.kondisi) - float(Db.modal.armada.aus))
		v.bbm = maxf(0.0, float(v.get("bbm", 0.0)))
		Hubungan.tambah(s, "bayu", 0.6, 1.0)
		out.append(Db.t("%s pulang dari ladang minyak. Bayu Energi membayar %s.") % [Db.get_def("vehicle", id).nama, Fmt.rp(upah_armada(s, id))])
		s.aset.armada.erase(id)
	for m in s.aset.modal.duplicate():
		if s.day < int(m.sampai):
			continue
		s.aset.modal.erase(m)
		var u := usaha(m.id)
		var rugi := rng.randf() < risiko(s, m.id)
		var k := -rng.randf_range(0.25, 0.6) if rugi else rng.randf_range(float(u.hasil[0]), float(u.hasil[1]))
		var hasil := int(float(m.n) * (1.0 + k) / 500.0) * 500
		Economy.pindah(s, mini(hasil, int(m.n)), "Modal usaha")
		if hasil > int(m.n):
			Economy.earn(s, hasil - int(m.n), "Bagi hasil usaha")
			s.bump("modal_untung")
		s.bump("modal_selesai")
		out.append("%s %s" % [u.buruk if rugi else u.baik, Db.t("Modal %s kembali %s.") % [Fmt.rp(int(m.n)), Fmt.rp(hasil)]])
	return out
