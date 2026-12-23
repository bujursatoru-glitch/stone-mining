class_name Suara
extends RefCounted
## Aksi damai warga. Alasannya diambil dari keadaan permainan yang sebenarnya, diberitahukan lebih dulu ke polisi, dan berakhir dengan
## keputusan yang berlaku sebulan (Acara.putusan). Kalau pemain mempertemukan kedua pihak sebelum harinya, aksinya tidak perlu terjadi.
## `s.lapor.suara` = {topik, acara, hari, st: rencana | damai | usai}

const MULAI := 9                   ## hari pertama aksi boleh direncanakan
const JEDA := 12                   ## hari paling sedikit di antara dua aksi
const PERCAYA := 20.0              ## kepercayaan juru bicara supaya mau diajak bertemu dulu


static func rencana(s: GameState) -> Dictionary:
	var r: Dictionary = s.lapor.get("suara", {})
	return r if r.get("st", "") == "rencana" else {}


static func topik(id: String) -> Dictionary:
	return Acara._bahas(id)


## Seberapa kuat alasannya hari ini, 0 sampai 1.
static func kuat(s: GameState, id: String) -> float:
	match id:
		"jalan":
			var n: int = s.lapor.get("riwayat", []).filter(func(r): return r.jenis == "jalan" and s.day - int(r.hari) <= 20).size()
			return clampf(n * 0.35 + (0.4 if Kejadian.ada(s, "jalan") else 0.0) + (0.3 if s.event_effect("jalan") < 0.95 else 0.0), 0.0, 1.0)
		"pupuk": return clampf((s.event_effect("pupuk") - 1.0) * 2.6, 0.0, 1.0)
		"klinik": return 0.3 + (0.3 if s.lapor.get("riwayat", []).any(func(r): return r.jenis == "laka" and s.day - int(r.hari) <= 15) else 0.0) + (0.0 if s.sakit.is_empty() else 0.3)
		"harga": return clampf((0.95 - Economy.price_index(s)) * 5.0, 0.0, 1.0)
		"tambang": return clampf(0.25 + (55.0 - s.lestari) / 90.0, 0.0, 1.0)
		"lahan": return 0.3 if s.day > 20 else 0.0
	return 0.0


## Setiap pagi: ingatkan yang sudah direncanakan, atau rencanakan yang baru kalau alasannya cukup kuat.
static func hari(sim: Sim) -> Array:
	var s := sim.s
	var r: Dictionary = s.lapor.get("suara", {})
	if r.get("st", "") == "rencana":
		if s.day > int(r.hari):
			r["st"] = "usai"
			if int(s.acara.get("putus", {}).get(r.topik, {}).get("hari", 0)) < int(r.hari):      # kemarin hujan deras seharian: cari hari lain
				return jadwalkan(s, r.topik)
		elif s.day == int(r.hari) - 1:
			return [Db.t("Besok pukul %s ada aksi damai di %s: %s.") % [Fmt.clock(Acara.def(r.acara).jam[0]), Acara.di(Acara.def(r.acara)), topik(r.topik).judul]]
		return []
	if s.day < MULAI or s.day - int(r.get("hari", -99)) < JEDA:
		return []
	var bobot := {}
	var puncak := 0.0
	for a in Db.acara:
		if not a.get("aksi", false) or Tempat.timur(Acara.pusat(a)) and not s.flags.get("jembatan", false):
			continue
		for t in a.topik:
			var k := kuat(s, t.id)
			if k >= 0.2 and Acara.putusan(s, t.id) == "" and t.id != r.get("topik", ""):
				bobot[t.id] = k
				puncak = maxf(puncak, k)
	if bobot.is_empty() or sim.rng.randf() > 0.06 + 0.3 * puncak:
		return []
	return jadwalkan(s, Kejadian._pilih(sim.rng, bobot))


## Pasang aksinya pada hari kerja terdekat yang masih lengang, paling cepat lusa. Kembali kabarnya.
static func jadwalkan(s: GameState, id: String) -> Array:
	var a := {}
	for x in Db.acara:
		if x.get("aksi", false) and x.topik.any(func(t): return t.id == id):
			a = x
	for h in range(s.day + 2, s.day + 14):
		if (h - 1) % 7 > 4 or not Acara.lengang(s, a.id, h, true) or h == Kunjungan.hari_ke(s):
			continue
		s.lapor["suara"] = {"topik": id, "acara": a.id, "hari": h, "st": "rencana"}
		(s.acara.get_or_add("bahas", {}) as Dictionary)[a.id] = id
		Acara.jadwalkan(s, a.id, h)
		var t := topik(id)
		Sosial.kabar(s, "aksi", ["@" + t.siapa.juru[0], "$aksi:" + id], t.siapa.juru[0])
		return [Db.t("%s berencana menggelar aksi damai hari ke-%d di %s: %s. Pemberitahuannya sudah diterima polisi.") % [Db.orang(t.siapa.juru[0]).nama, h, Acara.di(a), t.judul]]
	return []


# ---------------------------------------------------------------- mempertemukan kedua pihak lebih dulu
## Orang ini juru bicara aksi yang masih direncanakan.
static func juru(s: GameState, orang: String) -> bool:
	var r := rencana(s)
	return not r.is_empty() and topik(r.topik).siapa.juru[0] == orang


## Alasan belum bisa mempertemukan, atau "".
static func bisa_temu(s: GameState) -> String:
	var r := rencana(s)
	if r.is_empty():
		return Db.t("Tidak ada aksi yang direncanakan.")
	if s.day >= int(r.hari):
		return Db.t("Aksinya hari ini. Datang dan dengarkan langsung.")
	if Tugas.ada(s):
		return Db.t("Selesaikan dulu pekerjaan yang sedang berjalan.")
	if Hubungan.percaya(s, topik(r.topik).siapa.juru[0]) < PERCAYA:
		return Db.t("%s belum cukup percaya kepadamu.") % Db.orang(topik(r.topik).siapa.juru[0]).nama
	return ""


static func temu(sim: Sim) -> String:
	var s := sim.s
	var why := bisa_temu(s)
	if why != "":
		return why
	var r := rencana(s)
	var t := topik(r.topik)
	var l: Array = t.langkah.filter(func(x): return x.k == "temui").map(func(x): return (x as Dictionary).duplicate(true))
	for x in l:
		x["at"] = t.temu[x.orang].slice(0, 2)
	for k in ["juru", "lawan"]:                           # cara mendengarkan ikut menentukan hasilnya
		for x in l:
			if x.orang == t.siapa[k][0] and x.get("pilihan", []).is_empty():
				x["pilihan"] = Db.kasus.suara[k].duplicate(true)
	return Tugas.buat(sim, "suara:" + r.topik, Db.t("Pertemukan dulu: %s") % t.judul, "jabat", l)


## Ketiganya menunggu di tempat yang disepakati selama urusannya belum selesai.
static func panggil(s: GameState, id: String) -> Array:
	var t := s.tugas
	if t.is_empty() or not (t.id as String).begins_with("suara:") or s.hour < 6.5 or s.hour >= 20.0:
		return []
	var q: Array = topik(t.id.get_slice(":", 1)).temu.get(id, [])
	if q.is_empty() or not t.langkah.slice(int(t.i)).any(func(l): return l.orang == id):
		return []
	return ["janji:%d,%d:%d,%d" % [q[0], q[1], q[2], q[3]], ""]


## Kedua pihak sudah didengar dan jalan tengahnya dipilih: aksinya dibatalkan karena tidak perlu lagi.
static func selesai(sim: Sim, id: String, nilai: float) -> Dictionary:
	var s := sim.s
	var r: Dictionary = s.lapor.get("suara", {})
	var t := topik(id)
	var n := Siaga.bintang(nilai)
	if r.get("topik", "") == id and r.get("st", "") == "rencana":
		r["st"] = "damai"
		s.agenda = s.agenda.filter(func(g): return g.id != r.acara)
		s.acara["id"] = Acara.hari_ini(s).filter(func(g): return g != r.acara)
	s.bump("musyawarah")
	Reputasi.add(s, "warga", 1.2 * n)
	for o in [t.siapa.juru[0], t.siapa.lawan[0], t.siapa.pejabat[0]]:
		Hubungan.tambah(s, o, 1.5 * n, 2.0 * n)
		Hubungan.catat(s, o, "bantu")
	Sosial.tentang_pemain(s, "bantu", ["@" + t.siapa.juru[0]], t.siapa.juru[0])
	sim.gain_xp(18 + 9 * n)
	return {"judul": t.judul, "ikon": "jabat", "orang": t.siapa.juru[0], "bintang": n, "pesan": t.damai, "hasil": [["jabat", Db.t("Aksi tidak jadi digelar karena sudah ada jalan keluar")], ["percaya", Db.t("Nama baikmu naik")]]}
