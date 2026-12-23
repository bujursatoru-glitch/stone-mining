class_name Siaga
extends RefCounted
## Keamanan dan kerukunan sehari-hari: ronda malam, latihan alat pemadam, barang yang tercecer, dan warga yang berselisih.
## Catatannya menumpang di `s.lapor`:
##   ronda, latih, rukun   hari terakhir ikut ronda, berlatih, dan menengahi
##   temuan                {jenis, di, at, hari, siapa, bawa, kata}

const KUMPUL := 20.5                ## jam ronda berkumpul
const LARUT := 2.0                  ## lewat jam ini ronda sudah bubar
const TEMU := ["pos_ronda", "halte_desa", "lapangan", "lapangan_desa", "warung", "taman", "alun_alun", "halte"]
const JEDA_LATIH := 3
const UMUR_TEMUAN := 4              ## hari sebelum pemiliknya menemukan sendiri barangnya


## Rencana orang yang sedang ditemani pemain, atau [].
static func panggil(s: GameState, id: String) -> Array:
	var t := s.tugas
	if t.is_empty() or not (t.id as String).begins_with("siaga:"):
		return []
	if t.get("teman", "") == id:
		var i := int(t.i)
		if i == 0:
			return ["pos_ronda", ""]
		var l: Dictionary = t.langkah[1]
		var j: int = l.st.find_custom(func(x): return int(x) == 0) if i == 1 else l.at.size() - 1
		var q := Vector2(l.at[j][0], l.at[j][1])
		return ["janji:%d,%d:%d,%d:lari" % [q.x + 30, q.y + 8, q.x, q.y + 40], ""]
	if id in t.get("pihak", []) and int(t.i) >= 2 and s.hour >= 5.5 and s.hour < 21.0:
		var c := Vector2(t.langkah[2].at[0], t.langkah[2].at[1])
		var sisi := -26 if id == t.pihak[0] else 26
		return ["janji:%d,%d:%d,%d" % [c.x + sisi, c.y - 14, c.x - sisi, c.y - 14], "bicara"]
	return []


static func selesai(sim: Sim, jenis: String, nilai: float, t: Dictionary) -> Dictionary:
	return _ronda_usai(sim, nilai, t) if jenis == "ronda" else _rukun_usai(sim, nilai, t)


# ---------------------------------------------------------------- ronda malam
## Lewat tengah malam masih terhitung malam kemarin.
static func malam(s: GameState) -> int:
	return s.day if s.hour >= 12.0 else s.day - 1


## Alasan belum bisa ikut ronda, atau "".
static func bisa_ronda(s: GameState) -> String:
	if s.hour < KUMPUL and s.hour >= LARUT:
		return Db.t("Ronda berkumpul pukul %s.") % Fmt.clock(KUMPUL)
	if int(s.lapor.get("ronda", 0)) >= malam(s):
		return Db.t("Malam ini kamu sudah ikut ronda.")
	if s.weather in ["deras", "petir"]:
		return Db.t("Hujan lebat. Malam ini ronda diliburkan.")
	if Tugas.ada(s):
		return Db.t("Selesaikan dulu pekerjaan yang sedang berjalan.")
	if s.energy < 12.0:
		return Db.t("Kamu terlalu lelah untuk berkeliling.")
	return ""


static func ronda(sim: Sim) -> String:
	var s := sim.s
	var why := bisa_ronda(s)
	if why != "":
		return why
	var m := malam(s)
	var teman: String = ["bang_somad", "pak_leman"][m % 2]
	var r: Dictionary = Db.kasus.ronda
	var e: Dictionary = r.kejadian[(m / 2 + m) % r.kejadian.size()]
	var pos := Tempat.titik("pos_ronda")
	return Tugas.buat(sim, "siaga:ronda", Db.t("Ronda malam"), "senter", [
		{"k": "temui", "teks": Db.t("Temui %s di pos ronda") % Db.orang(teman).nama, "ikon": "lonceng", "orang": teman, "at": [pos.x, pos.y], "kata": [r.buka[m % r.buka.size()]]},
		{"k": "titik", "teks": Db.t("Keliling empat titik ronda"), "aksi": Db.t("Periksa sekitar"), "ikon": "senter", "at": r.titik.map(func(x): var p := Tempat.titik(x); return [p.x, p.y]), "anim": "catat", "detik": 1.1, "suara": "ketik", "urut": true, "energi": 1.5},
		{"k": "temui", "teks": Db.t("Dengarkan %s") % Db.orang(teman).nama, "ikon": "seru", "orang": teman, "at": [pos.x, pos.y], "kata": e.kata.duplicate(), "pilihan": e.pilihan.duplicate(true), "raut": "cemas"}], {"teman": teman})


static func _ronda_usai(sim: Sim, nilai: float, t: Dictionary) -> Dictionary:
	var s := sim.s
	s.lapor["ronda"] = malam(s)
	s.bump("ronda")
	Kasus.tenang(s, 10.0 + nilai * 0.14)
	var b := bintang(nilai)
	for o in ["bang_somad", "pak_leman"]:
		Hubungan.tambah(s, o, 1.0 + b, 2.0 + b * (2.0 if o == t.teman else 1.0))
	Hubungan.catat(s, t.teman, "bantu")
	Reputasi.add(s, "warga", 0.6 + b * 0.5)
	Reputasi.add(s, "patuh", 0.3 * b)
	sim.gain_xp(18 + b * 8)
	return {"judul": Db.t("Ronda malam"), "ikon": "senter", "orang": t.teman, "bintang": b, "pesan": Db.kasus.ronda.kesan[b - 1], "hasil": [["percaya", Db.t("Kebun sekitar sini lebih aman")], ["teman", Db.t("Lebih akrab dengan %s") % Db.orang(t.teman).nama], ["bintang", "+%d XP" % (18 + b * 8)]]}


static func bintang(nilai: float) -> int:
	return 3 if nilai >= 88.0 else (2 if nilai >= 62.0 else 1)


# ---------------------------------------------------------------- latihan alat pemadam
static func bisa_latih(s: GameState) -> String:
	var sisa := int(s.lapor.get("latih", -99)) + JEDA_LATIH - s.day
	return Db.t("Latihan berikutnya %d hari lagi.") % sisa if sisa > 0 else ""


## Hasil latihan 0..100. Warga yang tahu caranya memadamkan api kecil sebelum membesar.
static func latih(sim: Sim, nilai: float) -> int:
	var s := sim.s
	if bisa_latih(s) != "":
		return 0
	s.lapor["latih"] = s.day
	var n := int(roundf(4.0 + nilai * 0.08))
	s.lapor["siaga"] = clampf(Kejadian.siaga(s) + n, 0.0, 100.0)
	s.bump("latih")
	Hubungan.tambah(s, "danton_iwan", 2.0, 2.0)
	sim.gain_xp(10 + int(nilai * 0.15))
	Layanan.lewat(sim, 0.7)
	sim.after()
	return n


## Kebun yang gulmanya cukup tebal untuk terbakar: [[nama, rata-rata gulma]], yang terparah lebih dulu.
static func gulma(s: GameState) -> Array:
	var out := []
	for id in s.parcels:
		var n := 0
		var g := 0.0
		for p: Palm in s.palms.values():
			if p.parcel == id:
				n += 1
				g += p.weeds
		if n > 0:
			out.append([Db.get_def("petak", id).nama, g / n])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return out


# ---------------------------------------------------------------- barang yang tercecer
static func temuan(s: GameState) -> Dictionary:
	return s.lapor.get("temuan", {})


static func barang(id: String) -> Dictionary:
	for b in Db.kasus.temuan:
		if b.id == id:
			return b
	return {}


static func _cecer(sim: Sim) -> Array:
	var s := sim.s
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed_value, s.day, "temuan"])
	if s.day < 3 or s.day - int(s.lapor.get("cecer", -9)) < 3 or rng.randf() > 0.42:
		return []
	var timur: bool = s.flags.get("jembatan", false) and rng.randf() < 0.45
	var b: Dictionary = Db.kasus.temuan[rng.randi() % Db.kasus.temuan.size()]
	var punya: Array = Db.folk.orang.filter(func(d): return NpcLogic.gaya(d) in b.siapa and Tempat.timur(Tempat.titik(d.rumah)) == timur)
	if punya.is_empty():
		return []
	var di: String = Db.kasus.temuan_di["timur" if timur else "barat"][rng.randi() % 8]
	var o: Dictionary = punya[rng.randi() % punya.size()]
	var c := Tempat.titik(di)
	s.lapor["cecer"] = s.day
	s.lapor["temuan"] = {"jenis": b.id, "di": di, "at": [c.x + rng.randf_range(34.0, 62.0) * (1.0 if rng.randf() < 0.5 else -1.0), c.y + rng.randf_range(4.0, 16.0)], "hari": s.day, "siapa": o.id, "bawa": false}
	return [Db.t("%s mencari %s yang tercecer, mungkin di sekitar %s.") % [o.nama, (b.nama as String).to_lower(), Tempat.nama(di)]]


static func benda(s: GameState) -> Array:
	var t := temuan(s)
	var out := [{"id": "kentongan", "gbr": "kentongan", "at": Vector2(-2076, 1441), "padat": Vector2(22, 6)}]
	return out if t.is_empty() or t.bawa else out + [{"id": "temuan", "gbr": barang(t.jenis).gbr, "at": Vector2(t.at[0], t.at[1]), "padat": Vector2.ZERO}]


static func sasaran(s: GameState) -> Array:
	var t := temuan(s)
	return [] if t.is_empty() or t.bawa else [{"jenis": "perkara", "id": "temuan", "pos": Vector2(t.at[0], t.at[1]), "r": 42.0, "teks": Db.t("Ambil barang tercecer"), "ikon": barang(t.jenis).ikon}]


static func ambil(sim: Sim) -> String:
	var s := sim.s
	var t := temuan(s)
	if t.is_empty() or t.bawa:
		return ""
	t.bawa = true
	Lacak.pasang(s, "temuan")
	sim.after()
	return Db.t("%s milik %s. Kembalikan langsung, atau titipkan di %s.") % [barang(t.jenis).nama, Db.orang(t.siapa).nama, Tempat.nama(Kasus.loket(s))]


## Barang yang dibawa pemain memang milik orang ini.
static func milik(s: GameState, id: String) -> bool:
	return temuan(s).get("bawa", false) and temuan(s).siapa == id


## Kembalikan ke pemiliknya. Kembali kalimat terima kasihnya.
static func kembalikan(sim: Sim, id: String) -> String:
	var s := sim.s
	if not milik(s, id):
		return ""
	var b := barang(temuan(s).jenis)
	var anak := NpcLogic.gaya(Db.orang(id)) in NpcLogic.ANAK
	_selesai_temuan(s)
	Hubungan.tambah(s, id, 7.0, 9.0)
	Hubungan.catat(s, id, "bantu")
	Reputasi.add(s, "warga", 1.2)
	Sosial.tentang_pemain(s, "bantu", ["@" + id], id)
	sim.gain_xp(16)
	var terima := ""
	if not anak and s.bag.count("pisang") < 20:
		s.bag.add("pisang", 1)
		terima = " " + Db.t("Ini, pisang dari kebun. Jangan ditolak.")
	sim.after()
	return b.kata[s.day % b.kata.size()] + terima


## Titipkan di loket. Pemiliknya dihubungi petugas, terima kasihnya sampai ke desa tetapi tidak sehangat bertemu langsung.
static func titip(sim: Sim) -> String:
	var s := sim.s
	var t := temuan(s)
	if not t.get("bawa", false):
		return Db.t("Tidak ada barang untuk dititipkan.")
	Hubungan.tambah(s, t.siapa, 2.0, 3.0)
	Reputasi.add(s, "warga", 0.5)
	Reputasi.add(s, "patuh", 0.7)
	_selesai_temuan(s)
	sim.gain_xp(8)
	sim.after()
	return ""


static func _selesai_temuan(s: GameState) -> void:
	s.bump("temuan")
	s.lapor.erase("temuan")
	Lacak.lepas(s, "temuan")


static func pelacak(s: GameState) -> Dictionary:
	var t := temuan(s)
	return {"judul": barang(t.jenis).nama, "ikon": barang(t.jenis).ikon, "papan": [[Db.t("Kembalikan ke %s") % Db.orang(t.siapa).nama, false], [Db.t("atau titipkan di %s") % Tempat.nama(Kasus.loket(s)), false]], "tuju": "orang:" + t.siapa}


# ---------------------------------------------------------------- warga yang berselisih
## Alasan belum bisa menengahi `a` dan lawannya, atau "".
static func bisa_rukun(s: GameState, a: String) -> String:
	var b := Sosial.lawan(s, a)
	if b == "":
		return Db.t("Mereka sudah berbaikan.")
	if Tugas.ada(s):
		return Db.t("Selesaikan dulu pekerjaan yang sedang berjalan.")
	if s.hour < 6.0 or s.hour >= 17.5:
		return Db.t("Sudah terlalu sore. Besok pagi saja.")
	if Tempat.timur(Tempat.titik(Sosial.rumah_dari(a))) != Tempat.timur(Tempat.titik(Sosial.rumah_dari(b))) and not s.flags.get("jembatan", false):
		return Db.t("%s tinggal di seberang sungai.") % Db.orang(b).nama
	return ""


## Dua tokoh yang berselisih karena ceritanya sendiri tidak selesai dengan obrolan biasa.
static func bisa_dibantu(a: String, b: String) -> bool:
	return b != "" and not (Db.has_def("npc", a) and Db.has_def("npc", b)) and not NpcLogic.gaya(Db.orang(a)) in NpcLogic.ANAK and not NpcLogic.gaya(Db.orang(b)) in NpcLogic.ANAK


static func rukun(sim: Sim, a: String) -> String:
	var s := sim.s
	var why := bisa_rukun(s, a)
	if why != "":
		return why
	var b := Sosial.lawan(s, a)
	var k: Dictionary = Db.kasus.rujuk[absi(hash(Sosial.kunci(a, b))) % Db.kasus.rujuk.size()]
	var nama := {"a": Db.orang(a).nama, "b": Db.orang(b).nama}
	var isi := func(l: Array, x: String) -> Array: return l.map(func(t): return (t as String).format({"b": nama[x]}))
	var pa := Tempat.titik(Sosial.rumah_dari(a))
	var pb := Tempat.titik(Sosial.rumah_dari(b))
	var di := ""
	for t in TEMU:                                              # tempat netral yang paling dekat dari keduanya
		var q := Tempat.titik(t)
		if Tempat.timur(q) == Tempat.timur(pa) and (di == "" or q.distance_to(pa) + q.distance_to(pb) < Tempat.titik(di).distance_to(pa) + Tempat.titik(di).distance_to(pb)):
			di = t
	var c := Tempat.titik(di) + Vector2(0, 26)
	return Tugas.buat(sim, "siaga:rukun", Db.t("Menengahi %s dan %s") % [nama.a, nama.b], "jabat", [
		{"k": "temui", "teks": Db.t("Dengarkan cerita %s") % nama.a, "ikon": "bicara", "orang": a, "at": [pa.x, pa.y], "kata": isi.call(k.kisah_a, "b"), "pilihan": Db.kasus.dengar.duplicate(true), "raut": "cemas"},
		{"k": "temui", "teks": Db.t("Dengarkan cerita %s") % nama.b, "ikon": "bicara", "orang": b, "at": [pb.x, pb.y], "kata": isi.call(k.kisah_b, "a"), "pilihan": Db.kasus.sampaikan.duplicate(true), "raut": "cemas"},
		{"k": "ke", "teks": Db.t("Tunggu keduanya di %s") % Tempat.nama(di), "aksi": Db.t("Tunggu di sini"), "ikon": "istirahat", "at": [c.x, c.y], "anim": "bicara", "detik": 0.6, "suara": "langkah", "energi": 0.0},
		{"k": "temui", "teks": Db.t("Bantu mereka mencari jalan keluar"), "ikon": "jabat", "orang": a, "bersama": b, "at": [c.x, c.y], "kata": [k.temu[0], [b, k.temu[1]]], "pilihan": k.pilihan.duplicate(true)}], {"pihak": [a, b]})


static func _rukun_usai(sim: Sim, nilai: float, t: Dictionary) -> Dictionary:
	var s := sim.s
	var a: String = t.pihak[0]
	var b: String = t.pihak[1]
	var n := bintang(nilai)
	s.lapor["rukun"] = s.day
	var hasil := []
	if n >= 2:
		Sosial.ubah(s, a, b, -Sosial.akrab(s, a, b) + (34.0 if n == 3 else 12.0))
		s.bump("rukun")
		Reputasi.add(s, "warga", 0.8 * n)
		Sosial.tentang_pemain(s, "bantu", ["@" + a], b)
		hasil.append(["jabat", Db.t("%s dan %s berbaikan") % [Db.orang(a).nama, Db.orang(b).nama]])
	else:
		Sosial.ubah(s, a, b, maxf(0.0, -12.0 - Sosial.akrab(s, a, b)))
		hasil.append(["bicara", Db.t("Belum berbaikan, tetapi sudah mau saling sapa")])
	for o in [a, b]:
		Hubungan.tambah(s, o, 2.0 * n, 3.0 * n)
		Hubungan.catat(s, o, "bantu")
	sim.gain_xp(14 * n)
	hasil.append(["bintang", "+%d XP" % (14 * n)])
	var pesan := [Db.t("Tidak semudah itu. Tapi terima kasih sudah mencoba."), Db.t("Ya, begini lebih baik. Terima kasih sudah repot-repot."), Db.t("Sudah lama kami tidak tertawa berdua. Terima kasih, ya.")]
	return {"judul": Db.t("Menengahi warga"), "ikon": "jabat", "orang": a, "bintang": n, "pesan": pesan[n - 1], "hasil": hasil}


# ---------------------------------------------------------------- hari baru
static func hari(sim: Sim) -> Array:
	var s := sim.s
	var t := temuan(s)
	if t.is_empty():
		return _cecer(sim)
	if not t.bawa and s.day - int(t.hari) >= UMUR_TEMUAN:
		s.lapor.erase("temuan")
	return []


## Simpanan memuat barang temuan yang masih dikenal.
static func sah(t: Dictionary) -> bool:
	return not barang(str(t.get("jenis", ""))).is_empty() and Db.has_def("orang", str(t.get("siapa", ""))) and t.get("at") is Array and t.at.size() == 2 and t.has("bawa") and t.has("hari")
