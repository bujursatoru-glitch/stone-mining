class_name Ternak
extends RefCounted
## Hewan peliharaan di kandang: makan, minum, umur, rasa senang, sakit, hasil, dan anak. Datanya di data/ternak.json.
##
## `s.ternak` = {hewan: [{no, j, nama, rupa, umur, lapar, haus, senang, sakit, siap, ke, elus}], pakan, air, bersih, no}
## lapar dan haus 0 kenyang sampai 100. `siap` = hasil yang menunggu diambil.


static func siap(s: GameState) -> Dictionary:
	if s.ternak.is_empty():
		s.ternak = {"hewan": [], "pakan": 0, "air": 100.0, "bersih": 100.0, "no": 1}
	return s.ternak


static func jenis(id: String) -> Dictionary:
	return Db.get_def("ternak", id)


static func ruang(s: GameState) -> int:
	return 0 if not s.has_fac("kandang") else int(Db.ternak.ruang[int(s.fac("kandang").lv)])


static func terisi(s: GameState) -> int:
	var n := 0
	for h in siap(s).hewan:
		n += int(jenis(h.j).ruang)
	return n


static func cari(s: GameState, no: int) -> Dictionary:
	for h in siap(s).hewan:
		if int(h.no) == no:
			return h
	return {}


static func dewasa(h: Dictionary) -> bool:
	return int(h.umur) >= int(jenis(h.j).dewasa)


static func punya(s: GameState, id: String) -> int:
	return siap(s).hewan.filter(func(h): return h.j == id and dewasa(h)).size()


## Pakan yang habis dalam sehari.
static func butuh(s: GameState) -> int:
	var n := 0
	for h in siap(s).hewan:
		n += int(jenis(h.j).pakan)
	return n


static func alasan(s: GameState, id: String) -> String:
	var j := jenis(id)
	if not s.has_fac("kandang"):
		return Db.t("Bangun kandang dulu")
	if s.level < int(j.level):
		return Db.t("Perlu level %d") % int(j.level)
	if terisi(s) + int(j.ruang) > ruang(s):
		return Db.t("Kandangnya penuh")
	return "" if s.money >= int(j.harga) else Db.t("Uang belum cukup")


static func beli(sim: Sim, id: String) -> String:
	var s := sim.s
	var why := alasan(s, id)
	if why != "":
		return why
	Economy.pay(s, int(jenis(id).harga), "Ternak")
	_lahir(s, id, sim.rng, 1)
	s.bump("ternak_beli")
	sim.kabar.emit("ternak", {})
	sim.after()
	return ""


static func _lahir(s: GameState, id: String, rng: RandomNumberGenerator, umur: int) -> Dictionary:
	var t := siap(s)
	var dipakai: Array = t.hewan.map(func(h): return h.nama)
	var nama: Array = Db.ternak.nama.filter(func(n): return not n in dipakai)
	var sp: Array = jenis(id).sprite
	var h := {"no": int(t.no), "j": id, "nama": nama[rng.randi() % nama.size()] if not nama.is_empty() else "%s %d" % [jenis(id).nama, int(t.no)], "rupa": sp[rng.randi() % sp.size()], "umur": umur, "lapar": 20.0, "haus": 20.0, "senang": 60.0, "sakit": 0, "siap": 0, "ke": 0, "elus": 0}
	t.no = int(t.no) + 1
	t.hewan.append(h)
	return h


# ---------------------------------------------------------------- merawat
static func beli_pakan(sim: Sim, n: int) -> String:
	if not Economy.pay(sim.s, int(Db.ternak.pakan) * n, "Ternak"):
		return Db.t("Uang belum cukup")
	siap(sim.s).pakan = int(sim.s.ternak.pakan) + n
	sim.after()
	return ""


static func beri_makan(sim: Sim) -> String:
	var t := siap(sim.s)
	var lapar: Array = t.hewan.filter(func(h): return float(h.lapar) > 15.0)
	if lapar.is_empty():
		return Db.t("Semuanya masih kenyang")
	if int(t.pakan) <= 0:
		return Db.t("Pakannya habis")
	lapar.sort_custom(func(a, b): return a.lapar > b.lapar)
	for h in lapar:
		var n := int(jenis(h.j).pakan)
		if int(t.pakan) < n:
			break
		t.pakan = int(t.pakan) - n
		h.lapar = 0.0
		h.senang = minf(100.0, float(h.senang) + 4.0)
	sim.gain_xp(3)
	sim.s.bump("ternak_makan")
	sim.kabar.emit("ternak", {"apa": "makan"})
	return ""


static func isi_air(sim: Sim) -> String:
	var t := siap(sim.s)
	if float(t.air) > 95.0:
		return Db.t("Palungnya masih penuh")
	if sim.s.energy < 2.0:
		return Db.t("Terlalu lelah.")
	sim.s.energy -= 2.0
	t.air = 100.0
	sim.gain_xp(2)
	return ""


static func bersihkan(sim: Sim) -> String:
	var t := siap(sim.s)
	if float(t.bersih) > 92.0:
		return Db.t("Kandangnya masih bersih")
	if sim.s.energy < 4.0:
		return Db.t("Terlalu lelah.")
	sim.s.energy -= 4.0
	var n := int((100.0 - float(t.bersih)) / 30.0)
	t.bersih = 100.0
	if n > 0:
		sim.s.bag.add("kompos", n)
	sim.gain_xp(4)
	sim.s.bump("kandang_bersih")
	return ""


static func elus(sim: Sim, no: int) -> String:
	var h := cari(sim.s, no)
	if h.is_empty():
		return ""
	if int(h.elus) == sim.s.day:
		return Db.t("%s sudah kamu elus hari ini") % h.nama
	h.elus = sim.s.day
	h.senang = minf(100.0, float(h.senang) + 12.0)
	sim.gain_xp(2)
	sim.s.bump("elus")
	return ""


static func ambil(sim: Sim, no: int) -> int:
	var h := cari(sim.s, no)
	if h.is_empty() or int(h.siap) <= 0:
		return 0
	var n := int(h.siap)
	h.siap = 0
	sim.s.bag.add(jenis(h.j).hasil.item, n)
	sim.s.bump("ternak_hasil", n)
	sim.gain_xp(3)
	sim.after()
	return n


## Ambil semua hasil sekaligus. Kembali {item: jumlah}.
static func ambil_semua(sim: Sim) -> Dictionary:
	var out := {}
	for h in siap(sim.s).hewan:
		var n := ambil(sim, int(h.no))
		if n > 0:
			out[jenis(h.j).hasil.item] = int(out.get(jenis(h.j).hasil.item, 0)) + n
	return out


static func obati(sim: Sim, no: int) -> String:
	var h := cari(sim.s, no)
	if h.is_empty() or int(h.sakit) <= 0:
		return Db.t("Tidak sedang sakit")
	if not sim.s.bag.take("obat", 1):
		return Db.t("Belum punya %s.") % Db.items.obat.nama
	h.sakit = 0
	h.senang = minf(100.0, float(h.senang) + 6.0)
	sim.s.bump("ternak_sembuh")
	sim.after()
	return ""


static func harga(h: Dictionary) -> int:
	var j := jenis(h.j)
	var k := clampf(float(h.umur) / float(j.dewasa), 0.35, 1.0) * lerpf(0.7, 1.1, float(h.senang) / 100.0) * (0.6 if int(h.sakit) > 0 else 1.0)
	return int(float(j.jual) * k / 1000.0) * 1000


static func jual(sim: Sim, no: int) -> String:
	var h := cari(sim.s, no)
	if h.is_empty() or harga(h) <= 0:
		return Db.t("Yang ini keluarga, bukan dagangan")
	Economy.earn(sim.s, harga(h), "Ternak")
	sim.s.ternak.hewan.erase(h)
	sim.s.bump("ternak_jual")
	sim.kabar.emit("ternak", {})
	sim.after()
	return ""


# ---------------------------------------------------------------- waktu
static func jam(s: GameState) -> void:
	if s.ternak.is_empty() or s.ternak.hewan.is_empty():
		return
	var t := s.ternak
	var malam := s.hour < 5.0 or s.hour >= 20.0
	for h in t.hewan:
		h.lapar = minf(100.0, float(h.lapar) + (1.4 if malam else 4.2))
		h.haus = minf(100.0, float(h.haus) + (1.5 if malam else 5.0) * (1.5 if s.weather == "kemarau" else 1.0))
		if float(h.haus) > 30.0 and float(t.air) > 0.0:
			var n := minf(float(t.air), 0.6 * float(jenis(h.j).ruang))
			t.air = float(t.air) - n
			h.haus = 0.0
		if WeatherLogic.is_wet(s.weather) and h.j == "bebek":
			h.senang = minf(100.0, float(h.senang) + 0.5)
	if WeatherLogic.is_wet(s.weather):
		t.air = minf(100.0, float(t.air) + 6.0)
	t.bersih = maxf(0.0, float(t.bersih) - 0.12 * terisi(s))


static func hari(s: GameState, rng: RandomNumberGenerator) -> Array:
	var out := []
	var t := siap(s)
	if t.hewan.is_empty():
		return out
	for h: Dictionary in t.hewan.duplicate():
		var j := jenis(h.j)
		var terawat := float(h.lapar) < 75.0 and float(h.haus) < 75.0
		h.umur = int(h.umur) + 1
		h.senang = clampf(float(h.senang) + (3.0 if terawat else -14.0) + (0.0 if float(t.bersih) > 35.0 else -6.0), 0.0, 100.0)
		if int(h.umur) == int(j.dewasa):
			out.append(Db.t("%s sudah dewasa.") % h.nama)
		if int(h.sakit) > 0:
			h.sakit = int(h.sakit) - (1 if terawat else 0)
			h.senang = maxf(0.0, float(h.senang) - 5.0)
			if int(h.sakit) > 0 and not terawat and float(h.senang) <= 0.0:
				t.hewan.erase(h)
				out.append(Db.t("%s dibawa petugas ke klinik hewan karena lama tidak dirawat, dan tidak kembali ke kandangmu.") % h.nama)
			continue
		if rng.randf() < (0.02 if terawat else 0.12) + (0.0 if float(t.bersih) > 35.0 else 0.08):
			h.sakit = int(Db.ternak.sakit_hari)
			out.append(Db.t("%s kelihatan lesu. Beri obat atau rawat baik-baik.") % h.nama)
			continue
		if j.has("hasil") and dewasa(h) and terawat and float(h.senang) >= 30.0:
			h.ke = int(h.ke) + 1
			if int(h.ke) >= int(j.hasil.hari):
				h.ke = 0
				h.siap = mini(int(j.hasil.n) * 4, int(h.siap) + int(j.hasil.n) + int(float(h.senang) > 85.0))
	for j in Db.ternak.jenis:
		var induk: Array = t.hewan.filter(func(h): return h.j == j.id and dewasa(h) and float(h.senang) >= 60.0 and int(h.sakit) == 0)
		if induk.size() >= 2 and rng.randf() < float(j.anak) and terisi(s) + int(j.ruang) <= ruang(s):
			var b := _lahir(s, j.id, rng, 0)
			b.rupa = induk[rng.randi() % induk.size()].rupa
			s.bump("ternak_lahir")
			out.append(Db.t("Ada anggota baru di kandang: %s, anak %s.") % [b.nama, (j.nama as String).to_lower()])
	var hasil := 0
	for h in t.hewan:
		hasil += int(h.siap)
	if hasil > 0:
		out.append(Db.t("Ada %d hasil ternak yang bisa diambil di kandang.") % hasil)
	if int(t.pakan) < butuh(s):
		out.append(Db.t("Pakan ternak tinggal %d, sehari butuh %d.") % [int(t.pakan), butuh(s)])
	return out


## Kucing menekan hama, anjing menakuti pencuri: pengali peluang 0,4 sampai 1.
static func jasa(s: GameState, apa: String) -> float:
	if s.ternak.is_empty():
		return 1.0
	var n := 0
	for h in s.ternak.hewan:
		if jenis(h.j).get("jasa", "") == apa and dewasa(h) and int(h.sakit) == 0 and float(h.senang) >= 35.0:
			n += 1
	return [1.0, 0.65, 0.5, 0.4][mini(n, 3)]
