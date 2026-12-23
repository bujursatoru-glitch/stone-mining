class_name Mbg
extends RefCounted
## Dapur Makan Bergizi Sotek: menu harian, tahap kerja, bahan dari warga, pengantaran ke sekolah, kepuasan murid, dan kotak saran.
## `s.mbg` = {bahan: {item: n} untuk hari masak berikutnya, pakai: {item: n} yang dimasak hari ini, tiba: {tujuan: jam}, puas: {sekolah: 0..100},
## saran: {id, hari, jawab}, dijawab: [id saran], warga: jumlah bahan warga sepanjang permainan}. Semua angkanya rancangan permainan.

const SEKOLAH := ["sd", "smp", "sma"]
const MAKAN := 11.6                 ## bel makan siang: kotaknya harus sudah sampai
const BERES := 12.6
const JEDA_SARAN := 3               ## saran baru setiap sekian hari masak
## Kotak makan yang ditaruh di sekolah setelah van tiba.
const LETAK := {"sd": [Vector2(-1268, 1402), Vector2(-1222, 1402)], "smp": [Vector2(3684, 2052), Vector2(3730, 2052)], "sma": [Vector2(6462, 806), Vector2(6508, 806)]}


static func siapkan(s: GameState) -> void:
	s.mbg.merge({"bahan": {}, "pakai": {}, "tiba": {}, "puas": {"sd": 64.0, "smp": 60.0, "sma": 57.0}, "saran": {}, "dijawab": [], "warga": 0})


# ---------------------------------------------------------------- jadwal dan menu
static func masak(hari: int) -> bool:
	return Db.mbg.hari.any(func(h): return int(h) == (hari - 1) % 7)


## Hari masak berikutnya sesudah hari ini. Bahan yang disetor sekarang dipakai pada hari itu.
static func berikut(s: GameState) -> int:
	var h := s.day + 1
	while not masak(h):
		h += 1
	return h


static func menu(hari: int) -> Dictionary:
	var ke: int = floori((hari - 1) / 7.0) * Db.mbg.hari.size() + (hari - 1) % 7
	return Db.mbg.menu[ke % Db.mbg.menu.size()]


## Urutan tahap yang sedang berjalan, atau -1 kalau dapur tutup.
static func tahap(s: GameState) -> int:
	if not masak(s.day):
		return -1
	return Db.mbg.tahap.find_custom(func(t): return s.hour >= t.jam[0] and s.hour < t.jam[1])


## Tujuan pengantaran sekarang: sekolah di seberang baru terjangkau setelah jembatan terbuka.
static func tujuan(s: GameState) -> Array:
	return SEKOLAH if s.flags.get("jembatan", false) else ["sd", "balai", "puskesmas"]


static func porsi(s: GameState) -> int:
	return tujuan(s).reduce(func(n, t): return n + int(Db.mbg.porsi[t]), 0)


# ---------------------------------------------------------------- bahan dari warga
static func harga(s: GameState, item: String) -> int:
	return int(round(Db.items[item].harga * float(Db.mbg.harga[item]) * Kopdes.efek(s, "pangan", 1.0) / 100.0)) * 100


## [{item, perlu, ada, harga}] untuk hari masak berikutnya.
static func butuh(s: GameState) -> Array:
	siapkan(s)
	var b: Dictionary = menu(berikut(s)).bahan
	return b.keys().map(func(i): return {"item": i, "perlu": int(b[i]), "ada": mini(int(b[i]), int(s.mbg.bahan.get(i, 0))), "harga": harga(s, i)})


## Jual bahan ke dapur. Kembali jumlah uang yang diterima, 0 kalau tidak ada yang bisa dijual.
static func setor(sim: Sim, item: String, n: int) -> int:
	var s := sim.s
	for b in butuh(s):
		if b.item != item:
			continue
		n = mini(n, mini(int(b.perlu) - int(b.ada), int(s.bag.count(item))))
		if n <= 0 or not s.bag.take(item, n):
			return 0
		terima(s, item, n)
		var uang := int(b.harga) * n
		if int(b.ada) + n >= int(b.perlu):                   # satu bahan lengkap dari warga
			uang += int(Db.mbg.bonus) * int(b.perlu)
			Reputasi.add(s, "warga", 1.0)
		Economy.earn(s, uang, "Hasil pekarangan")
		s.bump("mbg_bahan", n)
		Reputasi.add(s, "warga", 0.05 * n)
		Hubungan.tambah(s, "bu_yati", 0.1 * n, 0.15 * n)
		sim.gain_xp(1 + n * 0.5)
		sim.after()
		return uang
	return 0


static func terima(s: GameState, item: String, n: int) -> void:
	siapkan(s)
	s.mbg.bahan[item] = int(s.mbg.bahan.get(item, 0)) + n
	s.mbg.warga = int(s.mbg.warga) + n


## Bagian bahan menu ini yang datang dari warga, 0..1.
static func lokal(bahan: Dictionary, m: Dictionary) -> float:
	var perlu := 0.0
	var ada := 0.0
	for i in m.bahan:
		perlu += float(m.bahan[i])
		ada += minf(float(m.bahan[i]), float(bahan.get(i, 0)))
	return ada / maxf(1.0, perlu)


# ---------------------------------------------------------------- pengantaran
## Van berhenti di sebuah tujuan, misalnya "smp_gerbang".
static func tiba(s: GameState, tempat: String) -> void:
	var t := tempat.trim_suffix("_gerbang")
	siapkan(s)
	if masak(s.day) and t in tujuan(s) and not s.mbg.tiba.has(t):
		s.mbg.tiba[t] = s.hour


## Jam tiba yang sebenarnya, atau perkiraan kalau vannya tidak sempat tercatat (misalnya sesudah tidur). -1 berarti belum sampai.
static func jam_tiba(s: GameState, t: String) -> float:
	if not masak(s.day):
		return -1.0
	if s.mbg.get("tiba", {}).has(t):
		return float(s.mbg.tiba[t]) if s.hour >= float(s.mbg.tiba[t]) else -1.0
	return MAKAN - 0.2 if s.hour >= MAKAN else -1.0


## Pengantarnya berhenti di tengah jalan: sisa tujuan baru sampai sesudah bel makan lewat.
static func terlambat(s: GameState) -> void:
	siapkan(s)
	for t in tujuan(s):
		if not s.mbg.tiba.has(t):
			s.mbg.tiba[t] = maxf(s.hour, MAKAN) + 0.7


static func senangkan(s: GameState, n: float) -> void:
	siapkan(s)
	for t in SEKOLAH:
		if t in tujuan(s):
			s.mbg.puas[t] = clampf(float(s.mbg.puas[t]) + n, 5.0, 100.0)


static func status(s: GameState, t: String) -> String:
	if not masak(s.day):
		return Db.t("Libur")
	var j := jam_tiba(s, t)
	if j >= 0.0:
		return Db.t("Sampai pukul %s") % Fmt.clock(j)
	return Db.t("Dalam perjalanan") if s.hour >= Db.mbg.tahap[3].jam[0] else Db.t("Belum berangkat")


## Kotak makan yang terlihat di sekolah, dari van tiba sampai selesai makan.
static func benda(s: GameState) -> Array:
	var out := []
	if not masak(s.day) or s.hour >= BERES:
		return out
	for t in SEKOLAH:
		if t in tujuan(s) and jam_tiba(s, t) >= 0.0:
			for i in LETAK[t].size():
				out.append({"id": "mbg:%s:%d" % [t, i], "gbr": "kotak_mbg", "at": LETAK[t][i], "padat": Vector2(34, 10)})
	return out


# ---------------------------------------------------------------- suara murid
static func puas(s: GameState, sekolah: String) -> float:
	siapkan(s)
	return float(s.mbg.puas[sekolah])


## Celetukan murid hari ini, berganti menurut sekolah dan hari.
static func suara(s: GameState, sekolah: String) -> String:
	var p := puas(s, sekolah)
	var l: Array = Db.mbg.suara["senang" if p >= 70.0 else ("biasa" if p >= 48.0 else "kurang")]
	return l[(s.day + SEKOLAH.find(sekolah)) % l.size()]


## Saran yang menunggu dijawab hari ini, atau {}.
static func saran(s: GameState) -> Dictionary:
	siapkan(s)
	var id: String = s.mbg.saran.get("id", "")
	var i: int = Db.mbg.saran.find_custom(func(e): return e.id == id)
	return Db.mbg.saran[i] if i >= 0 and not s.mbg.saran.has("jawab") else {}


## Jawab isi kotak saran. Akibatnya terasa di sekolah mulai besok pagi.
static func jawab(sim: Sim, i: int) -> String:
	var s := sim.s
	var e := saran(s)
	if e.is_empty():
		return Db.t("Kotak sarannya sedang kosong.")
	var p: Dictionary = e.pilihan[i]
	if int(p.get("biaya", 0)) > 0 and not Economy.pay(s, int(p.biaya), "Kegiatan warga"):
		return Db.t("Uang belum cukup")
	s.mbg.saran["jawab"] = i
	s.mbg.saran["hari"] = s.day
	s.mbg.dijawab.append(e.id)
	s.bump("saran_mbg")
	Reputasi.add(s, "warga", 0.8 if int(p.get("biaya", 0)) == 0 else 2.0)
	Hubungan.tambah(s, "mbak_fitri", 1.5, 2.0)
	sim.gain_xp(12)
	sim.after()
	return ""


## Hari berganti: nilai makan siang kemarin, akibat jawaban saran, lalu bahan warga masuk dapur.
static func hari(s: GameState) -> Array:
	siapkan(s)
	var m := s.mbg
	var out := []
	var kemarin := s.day - 1
	if masak(kemarin):
		var segar := lokal(m.pakai, menu(kemarin))
		for t in SEKOLAH:
			if not t in tujuan(s):
				continue
			var telat := maxf(0.0, float(m.tiba.get(t, MAKAN - 0.2)) - MAKAN)
			m.puas[t] = clampf(lerpf(float(m.puas[t]), 60.0, 0.05) + segar * 4.0 - telat * 9.0, 5.0, 100.0)
	if m.saran.has("jawab") and int(m.saran.hari) < s.day:
		var i: int = Db.mbg.saran.find_custom(func(x): return x.id == m.saran.id)
		if i >= 0:
			var p: Dictionary = Db.mbg.saran[i].pilihan[int(m.saran.jawab)]
			for t in p.puas:
				m.puas[t] = clampf(float(m.puas[t]) + float(p.puas[t]), 5.0, 100.0)
			s.lestari = clampf(s.lestari + float(p.get("lestari", 0)), 0.0, 100.0)
			out.append(p.kabar)
		m.saran = {}
	m.tiba = {}
	m.pakai = {}
	if masak(s.day):
		if not m.bahan.is_empty():
			m.pakai = m.bahan
			m.bahan = {}
			if lokal(m.pakai, menu(s.day)) >= 0.25:
				out.append(Db.t("Dapur MBG memasak dengan bahan dari pekarangan warga hari ini: %s.") % (menu(s.day).nama as String).to_lower())
		var ke := floori((s.day - 1) / 7.0) * 5 + (s.day - 1) % 7
		if m.saran.is_empty() and ke % JEDA_SARAN == 1:
			var sisa: Array = Db.mbg.saran.filter(func(e): return not e.id in m.dijawab and (e.dari == "sd" or s.flags.get("jembatan", false)))
			if sisa.is_empty():
				m.dijawab = []
			else:
				m.saran = {"id": sisa[(s.day + s.seed_value) % sisa.size()].id, "hari": s.day}
	return out
