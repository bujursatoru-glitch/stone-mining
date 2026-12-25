class_name Kerja
extends RefCounted
## Kerja sampingan: siapa yang memberi kerja, syarat, tingkat, dan upah. Isinya dari data/kerja.json.
## Catatan pemain di `s.kerja[id]` = {n: jumlah giliran, hari: terakhir bekerja, bintang: terbaik, jumlah: total bintang}.

const TINGKAT := [{"nama": "Magang", "n": 0, "kali": 1.0}, {"nama": "Harian", "n": 2, "kali": 1.15}, {"nama": "Terampil", "n": 6, "kali": 1.35}, {"nama": "Andalan", "n": 12, "kali": 1.6}]
const DEKAT := 260.0


static func def(id: String) -> Dictionary:
	return Db.get_def("kerja", id)


static func catatan(s: GameState, id: String) -> Dictionary:
	return s.kerja.get(id, {"n": 0, "hari": 0, "bintang": 0, "jumlah": 0})


## Tingkat naik kalau sudah cukup sering bekerja dengan nilai rata-rata dua bintang.
static func tingkat(s: GameState, id: String) -> int:
	var c := catatan(s, id)
	var t := 0
	for i in TINGKAT.size():
		if int(c.n) >= int(TINGKAT[i].n) and (i == 0 or float(c.jumlah) / maxf(1.0, c.n) >= 1.5):
			t = i
	return t


static func upah(s: GameState, id: String) -> int:
	return int(snappedf(float(def(id).upah) * TINGKAT[tingkat(s, id)].kali * lowong(s, id), 500.0))


## Upah naik selama pemberi kerjanya kekurangan orang.
static func lowong(s: GameState, id: String) -> float:
	return 1.4 if Dunia.ambil(s, "lowongan").get("arg", []).has("$kerja:" + id) else 1.0


## Pekerjaan yang diberikan orang ini.
static func milik(orang: String) -> Array:
	return Db.jobs.filter(func(d): return d.bos == orang)


## Pekerjaan di tempat ini.
static func di(tempat: String) -> Array:
	return Db.jobs.filter(func(d): return d.tempat == tempat)


static func hari_kerja(s: GameState, d: Dictionary) -> bool:
	return not d.has("hari") or d.hari.any(func(h): return int(h) == s.weekday())


## Belum memenuhi syarat menetap: tingkat pemain, kepercayaan, atau jembatan. "" kalau boleh.
static func syarat(s: GameState, id: String) -> String:
	var d := def(id)
	if s.level < int(d.get("level", 1)):
		return Db.t("Perlu level %d") % int(d.level)
	if s.reputation < float(d.get("reputasi", 0.0)):
		return Db.t("Perlu reputasi %d") % int(d.reputasi)
	if d.has("percaya") and Hubungan.percaya(s, d.bos) < float(d.percaya):
		return Db.t("%s belum cukup percaya padamu") % Db.orang(d.bos).nama
	if d.get("jembatan", false) and not s.flags.get("jembatan", false):
		return Db.t("Menunggu jembatan diperbaiki")
	return ""


## Alasan belum bisa mulai sekarang, atau "".
static func tutup(s: GameState, id: String) -> String:
	var d := def(id)
	var why := syarat(s, id)
	if why != "":
		return why
	if Tugas.ada(s):
		return Db.t("Selesaikan dulu pekerjaan yang sedang berjalan.")
	if not hari_kerja(s, d):
		return Db.t("Hari %s libur.") % s.weekday_name()
	if s.hour < d.jam[0] or s.hour >= d.jam[1]:
		return Db.t("Terima pekerja pukul %s sampai %s") % [Fmt.clock(d.jam[0]), Fmt.clock(d.jam[1])]
	if int(catatan(s, id).hari) == s.day:
		return Db.t("Sudah bekerja di sini hari ini")
	if not s.sakit.is_empty() and not s.sakit.get("ringan", false):
		return Db.t("Kamu sedang sakit. Berobat dan istirahat dulu.")
	if s.energy < float(d.energi):
		return Db.t("Perlu energi %d") % int(d.energi)
	if d.get("kering", false) and s.weather in ["deras", "petir"]:
		return Db.t("Hujan terlalu deras untuk bekerja di luar")
	return ""


static func dekat(s: GameState, id: String) -> bool:
	return Tempat.titik(def(id).tempat).distance_to(s.player_pos) < DEKAT


static func mulai(sim: Sim, id: String) -> String:
	var s := sim.s
	var why := tutup(s, id)
	if why != "":
		return why
	var d := def(id)
	var g := giliran(s, id)
	var opsi := {"warna": d.get("seragam", "")}
	if g.has("dinas"):
		opsi.merge({"dinas": g.dinas, "lalin": g.get("lalin", ""), "parkir": g.parkir})
	return Tugas.buat(sim, "kerja:" + id, d.nama, d.ikon, langkah(s, g.langkah, hash("%s%d%d" % [id, s.day, s.seed_value])), opsi)


## Giliran kerja berikutnya. Isinya berganti setiap kali datang supaya tidak mengulang hal yang sama.
static func giliran(s: GameState, id: String) -> Dictionary:
	var g: Array = def(id).giliran.filter(func(e): return (not e.get("jembatan", false) or s.flags.get("jembatan", false)) and (not e.has("griya") or (int(e.griya) == 1) == (Griya.jadi(s) == Griya.banyak())))
	return g[int(catatan(s, id).n) % g.size()]


# ---------------------------------------------------------------- menyusun langkah
## Ubah langkah di data (nama tempat, sebaran acak) menjadi titik nyata.
static func langkah(s: GameState, asal: Array, bibit: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = bibit
	var out := []
	for a in asal:
		var l: Dictionary = a.duplicate(true)
		match l.k:
			"titik": l["at"] = sebar(l.di, int(l.get("n", 0)), rng, float(l.get("jari", 150.0)))
			"ke", "gim", "jaga", "iring": l["at"] = _xy(Tempat.titik(l.di))
			"bawa":
				l["dari"] = _xy(Tempat.titik(l.dari))
				l["ke"] = _xy(Tempat.titik(l.ke))
			"rute":
				var h := []
				for e in l.henti:
					if e.get("jembatan", s.flags.get("jembatan", false)) == s.flags.get("jembatan", false):
						h.append({"at": _xy(Tempat.titik(e.di)), "teks": e.teks, "ikon": e.get("ikon", l.ikon), "detik": e.get("detik", 1.2), "muat": e.get("muat", -1), "tiba": e.get("tiba", "")})
				l["henti"] = h
			"temui": l["at"] = _xy(Tempat.titik(Acara.rumah(l.orang)))     # digeser terus ke tempat orangnya berada
			"cari":
				l["at"] = l.di.map(func(e): return _xy(Tempat.titik(e)))
				l["ada"] = rng.randi() % l.at.size()
				for j in range(out.size() - 1, -1, -1):                       # petunjuknya diucapkan orang yang ditemui sebelumnya
					if out[j].k == "temui":
						out[j].kata.append(l.petunjuk[l.ada])
						break
				l.erase("petunjuk")
		l.erase("di")
		out.append(l)
	return out


static func _xy(p: Vector2) -> Array:
	return [roundf(p.x), roundf(p.y)]


## Titik kerja: daftar nama tempat apa adanya, atau `n` titik acak yang tidak berdempetan di dalam daerah itu.
static func sebar(di: Variant, n: int, rng: RandomNumberGenerator, jari: float) -> Array:
	if di is Array:
		var l: Array = (di as Array).duplicate()
		if n > 0 and n < l.size():
			for i in range(l.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var t: Variant = l[i]
				l[i] = l[j]
				l[j] = t
			l = l.slice(0, n)
		return l.map(func(e): return _xy(Tempat.titik(e)))
	var r := Rect2()
	if Db.map.area.has(di):
		var a: Array = Db.map.area[di]
		r = Rect2(a[0], a[1], a[2], a[3]).grow_individual(-18, -10, -18, -8)
	else:
		var c := Tempat.titik(di)
		r = Rect2(c - Vector2(jari, jari * 0.5), Vector2(jari * 2.0, jari))
	var out := []
	var jarak := minf(64.0, sqrt(r.get_area() / maxf(1.0, n)) * 0.72)
	for i in 400:
		if out.size() >= n:
			break
		var p := r.position + Vector2(rng.randf(), rng.randf()) * r.size
		if out.any(func(q): return Vector2(q[0], q[1]).distance_to(p) < jarak * (1.0 - i / 500.0)):
			continue
		out.append(_xy(p))
	return out


# ---------------------------------------------------------------- hasil
static func bintang(nilai: float) -> int:
	return 3 if nilai >= 88.0 else (2 if nilai >= 70.0 else (1 if nilai >= 45.0 else 0))


static func selesai(sim: Sim, id: String, nilai: float) -> Dictionary:
	var s := sim.s
	var d := def(id)
	var lama := tingkat(s, id)
	var b := bintang(nilai)
	var kabar := Griya.maju(s, Griya.KERJA) if int(giliran(s, id).get("griya", 1)) == 0 else ""
	var bayar := int(snappedf(upah(s, id) * [0.55, 0.8, 1.0, 1.2][b], 500.0))
	var c := catatan(s, id).duplicate()
	c.n = int(c.n) + 1
	c.hari = s.day
	c.bintang = maxi(int(c.bintang), b)
	c.jumlah = int(c.jumlah) + b
	s.kerja[id] = c
	Economy.earn(s, bayar, "Kerja sampingan")
	sim.gain_xp(10.0 + b * 6.0)
	s.bump("kerja")
	if b == 3:
		s.bump("kerja_hebat")
	Hubungan.tambah(s, d.bos, 1.0 + b, 1.0 + b * 1.5)
	Hubungan.catat(s, d.bos, "kerja", "$kerja:" + id)
	Reputasi.add(s, d.get("golongan", "warga"), 0.3 + 0.3 * b)
	for i in d.get("bonus", {}):
		if b >= 2:
			s.bag.add(i, int(d.bonus[i]))
	if d.has("mbg"):                                     # dapur yang dikerjakan rapi terasa di sekolah
		Mbg.senangkan(s, float(d.mbg) * b / 3.0)
	if d.get("lestari", 0) > 0:
		s.lestari = clampf(s.lestari + float(d.lestari) * (0.5 + b * 0.25), 0.0, 100.0)
	Sosial.tentang_pemain(s, "kerja", ["$kerja:" + id], d.bos)
	var baru := tingkat(s, id)
	return {"kerja": id, "bintang": b, "upah": bayar, "naik": baru if baru > lama else -1, "bonus": d.get("bonus", {}) if b >= 2 else {}, "pesan": d.kesan[2 if b == 3 else (1 if b >= 1 else 0)], "tahu": d.tahu[(int(c.n) - 1) % d.tahu.size()], "kabar": kabar}


## Ditinggal di tengah giliran: yang memberi kerja kecewa, hari ini tidak bisa mengulang.
static func ditinggal(sim: Sim, id: String) -> void:
	var c := catatan(sim.s, id).duplicate()
	c.hari = sim.s.day
	sim.s.kerja[id] = c
	if id == "mbg_antar":
		Mbg.terlambat(sim.s)
	Hubungan.tambah(sim.s, def(id).bos, -1.0, -3.0)
	Hubungan.catat(sim.s, def(id).bos, "tinggal", "$kerja:" + id)
