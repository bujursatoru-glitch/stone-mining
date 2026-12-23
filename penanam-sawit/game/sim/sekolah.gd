class_name Sekolah
extends RefCounted
## Tiga sekolah fiksi: pelajaran yang sedang berlangsung, bantuan yang diminta hari ini, sumbangan buku, dan kedekatan dengan warganya.
## `s.sekolah` = {hari, minta: {sekolah: [id urusan]}, beres: {"sekolah:urusan": hari terakhir}, dekat: {sekolah: 0..100}, buku: {sekolah: jumlah}, capai: {sekolah: tahap}}.

const EMBER := [Vector2(-1423, 1207), Vector2(-1376, 1205)]        ## ember penampung bocor di depan pintu kelas SDN 005
const MINTA := 3                    ## permintaan bantuan per sekolah setiap hari


static func def(id: String) -> Dictionary:
	return Db.get_def("sekolah", id)


static func siapkan(s: GameState) -> void:
	s.sekolah.merge({"hari": 0, "minta": {}, "beres": {}, "dekat": {}, "buku": {}, "capai": {}})
	if int(s.sekolah.hari) == s.day:
		return
	s.sekolah.hari = s.day
	s.sekolah.minta = {}
	if s.weekday() >= 5:
		return
	for d in Db.sekolah.sekolah:
		var l: Array = d.urusan.filter(func(u): return not u.get("pojok", false) or buku(s, d.id) >= int(Db.sekolah.buku[0].n))
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s:%d:%d" % [d.id, s.day, s.seed_value])
		var nilai := {}
		for u in l:                          # yang lama tidak dikerjakan didahulukan
			nilai[u.id] = rng.randf() + (0.9 if s.day - int(s.sekolah.beres.get("%s:%s" % [d.id, u.id], -9)) <= 2 else 0.0)
		l.sort_custom(func(a, b): return nilai[a.id] < nilai[b.id])
		l = l.slice(0, MINTA)
		l.sort_custom(func(a, b): return a.jam[0] < b.jam[0])
		s.sekolah.minta[d.id] = l.map(func(u): return u.id)


static func timur(id: String) -> bool:
	return id != "sd"


# ---------------------------------------------------------------- kegiatan
static func libur(s: GameState) -> bool:
	return s.weekday() >= 5


## Jadwal hari ini: [[jam mulai, jam selesai, nama, ikon], ...].
static func jadwal(s: GameState, id: String) -> Array:
	var d := def(id)
	var h := s.weekday()
	if h == 5:
		return [[float(d.ekskul.jam[0]), float(d.ekskul.jam[1]), d.ekskul.nama, "bola"]]
	if h == 6:
		return []
	var p: Array = d.pelajaran[h]
	var out := [[6.2, 7.0, Db.t("Murid berdatangan"), "sekolah"]]
	out.append([7.0, 8.4, p[0], "bendera" if h == 0 else ("sapu" if h == 4 else ("bola" if h == 3 else "buku"))])
	out.append([8.4, 9.5, p[1], "buku"])
	out.append([9.5, 10.0, Db.t("Istirahat"), "bola"])
	out.append([10.0, 11.5, p[2], "buku"])
	out.append([11.5, 12.2, Db.t("Makan siang bersama"), "mbg"])
	if float(d.pulang) > 12.5:
		out.append([12.2, float(d.pulang), Db.t("Tugas kelompok"), "buku"])
	return out


## [nama, ikon] kegiatan sekarang.
static func kegiatan(s: GameState, id: String) -> Array:
	for e in jadwal(s, id):
		if s.hour >= e[0] and s.hour < e[1]:
			return [e[2], e[3]]
	if s.weekday() == 6:
		return [Db.t("Hari Minggu libur"), "sekolah"]
	return [Db.t("Belum mulai"), "jam"] if s.hour < 6.2 else [Db.t("Sudah pulang"), "rumah"]


# ---------------------------------------------------------------- kedekatan
static func dekat(s: GameState, id: String) -> float:
	return float(s.sekolah.get("dekat", {}).get(id, 0.0))


## Tahap kedekatan yang sudah dicapai: 0..3.
static func tahap(s: GameState, id: String) -> int:
	var n := 0
	for t in Db.sekolah.tahap:
		n += int(dekat(s, id) >= float(t.n))
	return n


static func dekati(s: GameState, id: String, n: float) -> void:
	siapkan(s)
	s.sekolah.dekat[id] = clampf(dekat(s, id) + n, 0.0, 100.0)


## Penghargaan yang baru tercapai pagi ini. Kembali kabar untuk laporan.
static func _capai(s: GameState, id: String) -> Array:
	var out := []
	var lama := int(s.sekolah.capai.get(id, 0))
	for i in range(lama, tahap(s, id)):
		s.sekolah.capai[id] = i + 1
		match i:
			0:
				out.append(Db.t("Murid %s sekarang menyapamu dengan nama.") % def(id).nama)
				Reputasi.add(s, "warga", 2.0)
			1:
				var h := s.day + 1
				while (h - 1) % 7 >= 4 or Acara.hari_sibuk(s, h):          # hari sekolah yang tidak bentrok
					h += 1
				if id == "sd":
					Acara.jadwalkan(s, "kunjungan_kebun", h)
					out.append(Db.t("Murid SDN 005 akan belajar di kebunmu hari ke-%d pukul 08.36. Siapkan jawaban yang jujur.") % h)
				else:
					out.append(Db.t("%s mengundangmu menjadi pembina kegiatan.") % def(id).nama)
				Reputasi.add(s, "warga", 2.0)
			2:
				s.bump("sahabat_sekolah")
				Reputasi.add(s, "warga", 5.0)
				Economy.earn(s, 150000, "Hadiah")
				out.append(Db.t("Piagam Sahabat Sekolah dari %s, beserta uang pembinaan Rp150.000.") % def(id).nama)
	return out


# ---------------------------------------------------------------- bantuan harian
static func urusan(id: String, u: String) -> Dictionary:
	var l: Array = def(id).urusan
	var i := l.find_custom(func(x): return x.id == u)
	return l[i] if i >= 0 else {}


## Permintaan bantuan hari ini: daftar isi data/sekolah.json.
static func minta(s: GameState, id: String) -> Array:
	siapkan(s)
	return s.sekolah.minta.get(id, []).map(func(u): return urusan(id, u)).filter(func(u): return not u.is_empty())


static func sudah(s: GameState, id: String, u: String) -> bool:
	return int(s.sekolah.get("beres", {}).get("%s:%s" % [id, u], 0)) == s.day


## Alasan belum bisa mulai, atau "".
static func bisa(s: GameState, id: String, u: String) -> String:
	var d := urusan(id, u) if u != "ekskul" else def(id).ekskul as Dictionary
	if sudah(s, id, u):
		return Db.t("Sudah dibantu hari ini")
	if u == "ekskul" and s.weekday() != 5:
		return Db.t("Hanya hari Sabtu")
	if s.hour < d.jam[0] or s.hour >= d.jam[1]:
		return Db.t("Pukul %s sampai %s") % [Fmt.clock(d.jam[0]), Fmt.clock(d.jam[1])]
	if Tugas.ada(s):
		return Db.t("Selesaikan dulu pekerjaan yang sedang berjalan.")
	if s.weather in ["deras", "petir"] and _di_luar(d):
		return Db.t("Menunggu hujan reda")
	if s.energy < float(d.get("energi", 6)):
		return Db.t("Perlu energi %d") % int(d.get("energi", 6))
	return ""


static func _di_luar(d: Dictionary) -> bool:
	return d.has("gim") or d.langkah[0].k == "titik"


static func mulai(sim: Sim, id: String, u: String) -> String:
	var s := sim.s
	siapkan(s)
	var why := bisa(s, id, u)
	if why != "":
		return why
	var e := def(id)
	var d := urusan(id, u) if u != "ekskul" else e.ekskul as Dictionary
	var asal: Array = d.langkah if d.has("langkah") else [{"k": "gim", "teks": d.nama, "ikon": "bola", "di": d.di, "gim": (d.gim as String).get_slice(":", 0), "isi": (d.gim as String).get_slice(":", 1), "jam": 0.8}]
	return Tugas.buat(sim, "sekolah:%s:%s" % [id, u], d.nama, d.get("ikon", "bola"), Kerja.langkah(s, asal, hash("%s%s%d%d" % [id, u, s.day, s.seed_value])))


static func selesai(sim: Sim, id: String, u: String, nilai: float) -> Dictionary:
	var s := sim.s
	var e := def(id)
	var bintang := Kerja.bintang(nilai)
	s.sekolah.beres["%s:%s" % [id, u]] = s.day
	s.bump("bantu_sekolah")
	if u == "ekskul":
		sim.gain_xp(14 + bintang * 6)
		return {"judul": e.ekskul.nama, "ikon": "bola", "orang": e.guru[0], "bintang": bintang, "pesan": e.ekskul.teks, "hasil": Acara.hasil(sim, {"sekolah": id, "rep": {"warga": 0.8}}, bintang, e.nama)}
	var d := urusan(id, u)
	Hubungan.tambah(s, d.dari, 1.0 + bintang, 1.0 + bintang)
	Hubungan.catat(s, d.dari, "bantu")
	sim.gain_xp(float(d.xp) * (0.6 + bintang * 0.2))
	return {"judul": d.nama, "ikon": d.ikon, "orang": d.dari, "bintang": bintang, "pesan": d.kesan[clampi(bintang - 1, 0, 2)], "hasil": Acara.hasil(sim, d.hasil, bintang, e.nama)}


# ---------------------------------------------------------------- buku
static func buku(s: GameState, id: String) -> int:
	return int(s.sekolah.get("buku", {}).get(id, 0))


static func sumbang(sim: Sim, id: String, n: int) -> String:
	var s := sim.s
	siapkan(s)
	if s.bag.count("buku") < n:
		return Db.t("Belum ada buku di tasmu.")
	s.bag.take("buku", n)
	s.sekolah.buku[id] = buku(s, id) + n
	s.bump("buku_sumbang", n)
	dekati(s, id, 2.5 * n)
	Reputasi.add(s, "warga", 0.6 * n)
	sim.gain_xp(8 * n)
	sim.kabar.emit("dekor", {})
	sim.after()
	return ""


## Pojok Baca berdiri di halaman setelah cukup banyak buku terkumpul.
static func benda(s: GameState) -> Array:
	var out := []
	for d in Db.sekolah.sekolah:
		if buku(s, d.id) >= int(Db.sekolah.buku[0].n):
			out.append({"id": "pojok:" + d.id, "gbr": "pojok_baca", "at": Vector2(d.pojok[0], d.pojok[1]), "padat": Vector2(54, 16)})
	if s.basah > 0.35 and not s.flags.get("atap_sd", false):         # atap kelas masih bocor
		for i in EMBER.size():
			out.append({"id": "bocor:%d" % i, "gbr": "ember", "at": EMBER[i], "padat": Vector2.ZERO})
	return out


static func hari(s: GameState) -> Array:
	siapkan(s)
	var out := []
	for d in Db.sekolah.sekolah:
		if s.day - int(s.sekolah.get("mampir", {}).get(d.id, s.day)) > 9:           # lama tidak mampir, pelan-pelan dilupakan
			s.sekolah.dekat[d.id] = maxf(0.0, dekat(s, d.id) - 0.5)
		out.append_array(_capai(s, d.id))
	return out
