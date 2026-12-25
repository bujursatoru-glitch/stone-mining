class_name Dunia
extends RefCounted
## Dunia yang berjalan sendiri: peristiwa harian yang lahir dari keadaan, dan acara yang digagas warga.
## Isinya dari data/dunia.json. Kejadian besar (api, banjir, longsor) tetap di sim/kejadian.gd; di sini yang sehari-hari.
##
## `s.dunia` memuat
##   kini     [{id, u mulai, sampai, sebab, orang, titik, arg, st}]   yang sedang berlangsung, jam sejak hari 0
##   rencana  [{id acara, hari, oleh, topik, siap}]                    acara gagasan warga yang sudah dijadwalkan
##   jeda     {kunci: hari terakhir}                                   supaya tidak berulang
##   riwayat  [{k, hari, sebab, akhir, arg}]                           yang sudah lewat, terbaru di belakang
##   nikah    [id pasangan]

const RIWAYAT_MAKS := 40
const RENCANA_MAKS := 2
const DUA := ["pernikahan", "pernikahan_kota"]
const ULTAH := ["ulang_tahun", "ulang_tahun_kota"]
const SERUNG := ["cangkul", "bawa", "kotak", "palu", "panen", "dorong", "pupuk", "sabit", "tanam", "ember"]      ## pekerjaan yang berat di bawah terik
const TERPAL := [[-557, 1700], [-467, 1700], [-371, 1703], [-352, 1840], [-653, 1833]]                              ## dagangan yang ditutup saat hujan

static var _lahir := {}            ## hari dalam setahun -> [id]


static func siap(s: GameState) -> Dictionary:
	if not s.dunia.has("kini"):
		s.dunia.merge({"kini": [], "rencana": [], "jeda": {}, "riwayat": [], "nikah": []})
	return s.dunia


static func def(id: String) -> Dictionary:
	for d in Db.dunia.peristiwa:
		if d.id == id:
			return d
	return {}


static func gagasan(acara: String) -> Dictionary:
	for d in Db.dunia.prakarsa:
		if d.acara == acara:
			return d
	return {}


static func ambil(s: GameState, id: String) -> Dictionary:
	for k in siap(s).kini:
		if k.id == id:
			return k
	return {}


static func _acak(s: GameState, garam: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.seed_value, s.day, garam])
	return r


static func _lama(s: GameState, kunci: String) -> int:
	return s.day - int(siap(s).jeda.get(kunci, -60))


# ---------------------------------------------------------------- keadaan yang memicu
## Syarat sebuah penyebab. Tidak ada yang terjadi tanpa alasan di dunia.
static func _bila(s: GameState, k: String) -> bool:
	match k:
		"": return true
		"basah": return WeatherLogic.is_wet(s.weather) or WeatherLogic.is_wet(s.weather_prev)
		"petir": return "petir" in [s.weather, s.weather_prev]
		"angin": return "angin" in [s.weather, s.weather_prev]
		"listrik", "jalan": return Kejadian.ada(s, k) or k == "jalan" and (Kejadian.ada(s, "tumbang") or Kejadian.ada(s, "longsor"))
		"harga": return s.event_effect("pupuk") > 1.05 or Economy.price_index(s) > 1.1
		"gosip": return not s.gosip.is_empty()
		"libur": return s.weekday() >= 5
	return false


## Seberapa besar kemungkinan peristiwa ini hari ini, menurut keadaan dunia.
static func bobot(s: GameState, id: String) -> float:
	var d := def(id)
	if s.day < int(d.mulai) or _lama(s, id) < int(d.jeda) or not ambil(s, id).is_empty() or id == "cekcok":
		return 0.0
	if d.buruk and (s.kejadian.any(func(k): return not k.has("usai")) or siap(s).kini.any(func(k): return def(k.id).buruk)):
		return 0.0                                          # satu kesusahan saja pada satu waktu
	var basah := _bila(s, "basah")
	match id:
		"pabrik": return 1.0 + (2.0 if _bila(s, "listrik") else 0.0) + (0.8 if basah else 0.0)
		"pupuk": return 1.0 + (2.5 if _bila(s, "jalan") else 0.0)
		"rugi": return 1.4 + (1.4 if basah else 0.0) + (0.8 if _bila(s, "harga") else 0.0)
		"lowongan": return 1.8
		"kering": return 7.0 * (s.gersang - 0.55) if s.gersang > 0.62 and not basah else 0.0
		"atap": return 6.0 if "deras" in [s.weather_prev, s.weather] or "petir" in [s.weather_prev, s.weather] or s.weather_prev == "angin" else 0.0
		"kambing": return 1.3 + (1.6 if _bila(s, "petir") else 0.0)
		"umpet": return 2.0 if not basah else 0.0
		"kucing": return 1.2 + (1.2 if _bila(s, "petir") else 0.0) if not s.weather in ["deras", "petir"] else 0.0
	return 1.0


static func _pilih(r: RandomNumberGenerator, b: Dictionary) -> String:
	var n := 0.0
	for k in b: n += float(b[k])
	var x := r.randf() * n
	for k in b:
		x -= float(b[k])
		if x <= 0.0:
			return k
	return ""


# ---------------------------------------------------------------- hari dan jam
## Pagi hari: yang lewat ditutup, lalu dunia menimbang apa yang terjadi berikutnya.
static func hari(sim: Sim) -> Array:
	var s := sim.s
	siap(s)
	var out := []
	for k in s.dunia.kini.duplicate():
		if Kejadian.sekarang(s) >= float(k.sampai):
			out.append(selesaikan(sim, k, "sendiri"))
	s.dunia.rencana = s.dunia.rencana.filter(func(e): return int(e.hari) >= s.day)
	var r := _acak(s, "peristiwa")
	if r.randf() < 0.62 and s.dunia.kini.size() < 3:
		var b := {}
		for d in Db.dunia.peristiwa:
			var v := bobot(s, d.id)
			if v > 0.0: b[d.id] = v
		var id := _pilih(r, b)
		if id != "":
			var k := mulai(sim, id)
			if not k.is_empty() and id != "umpet":
				out.append(teks(s, k))
	var g := _gagas(sim)
	if g != "":
		out.append(g)
	return out


## Setiap jam: yang sudah selesai ditutup, juga saat pemain tidur.
static func jam(sim: Sim) -> void:
	for k in siap(sim.s).kini.duplicate():
		if Kejadian.sekarang(sim.s) >= float(k.sampai):
			selesaikan(sim, k, "sendiri")


## Mulai sebuah peristiwa. `opsi`: orang, titik, sebab, arg.
static func mulai(sim: Sim, id: String, opsi := {}) -> Dictionary:
	var s := sim.s
	siap(s)
	var d := def(id)
	var r := _acak(s, id)
	var k := {"id": id, "u": snappedf(Kejadian.sekarang(s), 0.01), "sampai": float((s.day + maxi(0, int(d.hari) - 1)) * 24) + float(d.jam[1]), "sebab": "", "orang": [], "titik": -1, "arg": [], "st": ""}
	var sebab: Array = d.sebab.filter(func(x): return _bila(s, x.get("bila", "")))
	var khusus := sebab.filter(func(x): return x.has("bila"))
	k.sebab = (khusus if not khusus.is_empty() and r.randf() < 0.75 else sebab)[r.randi() % (khusus if not khusus.is_empty() else sebab).size()].id if not sebab.is_empty() else ""
	if not d.titik.is_empty():
		var l := range(d.titik.size()).filter(func(i): return s.flags.get("jembatan", false) or Tempat.timur(_v(d.titik[i].at)) == Tempat.timur(s.player_pos))
		if l.is_empty():
			return {}
		k.titik = int(l[r.randi() % l.size()])
	k.merge(opsi, true)
	if id == "lowongan" and k.arg.is_empty():
		var kerja := Db.jobs.filter(func(j): return Tempat.terjangkau(s, Tempat.titik(j.tempat)) and s.level >= int(j.get("level", 0)))
		if kerja.is_empty():
			return {}
		var j: Dictionary = kerja[r.randi() % kerja.size()]
		k.arg = ["@" + j.bos, "$kerja:" + j.id]
	if k.orang.is_empty():
		k.orang = _undang(s, d, k, r)
	if d.has("peran") and not d.peran.is_empty() and k.orang.is_empty():
		return {}
	if k.arg.is_empty() and not k.orang.is_empty():
		k.arg = ["@" + k.orang[0]]
	s.dunia.kini.append(k)
	s.dunia.jeda[id] = s.day
	if d.has("efek"):
		s.events.append({"id": d.efek, "sisa": int(d.hari) + 1})
	for o in k.orang.slice(0, 2):
		if d.has("rasa"): Batin.rasa(s, o, d.rasa, 0.7)
	if d.buruk and not k.orang.is_empty():
		Sosial.kabar(s, "peristiwa", ["$peristiwa:" + id], k.orang[0])
	return k


## Siapa yang datang: nama yang disebut, golongan, atau warga yang rumahnya dekat.
static func _undang(s: GameState, d: Dictionary, k: Dictionary, r: RandomNumberGenerator) -> Array:
	var out := []
	var at := pusat(k)
	for p in d.peran:
		var calon := []
		for x: String in p.siapa:
			if x == "$":
				calon.append_array(d.titik[k.titik].tokoh)
			elif x == "dekat":
				calon.append_array(_tetangga(at, r))
			else:
				var l := Acara._cari(x)
				if Acara.golongan(x):
					for i in range(l.size() - 1, 0, -1):
						var j := r.randi_range(0, i)
						var t: String = l[i]
						l[i] = l[j]
						l[j] = t
				calon.append_array(l.filter(func(o): return Tempat.titik(Acara.rumah(o)).distance_to(at) < 3600.0))       # tidak dipanggil dari ujung peta
		var n := 0
		for o in calon:
			if n >= int(p.maks):
				break
			if not o in out and Acara.panggil(s, o, float(d.jam[0]) + 0.5).is_empty() and (s.flags.get("jembatan", false) or Tempat.timur(Tempat.titik(Acara.rumah(o))) == Tempat.timur(at)):
				out.append(o)
				n += 1
	return out


static func _tetangga(at: Vector2, r: RandomNumberGenerator) -> Array:
	var l := Sosial._semua().filter(func(d): return not NpcLogic.gaya(d) in NpcLogic.ANAK and NpcLogic.gaya(d) != "tamu" and Tempat.titik(Acara.rumah(d.id)).distance_to(at) < 1000.0).map(func(d): return d.id)
	for i in range(l.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t: String = l[i]
		l[i] = l[j]
		l[j] = t
	return l


## Tutup sebuah peristiwa. Yang terlibat mengingatnya, akibatnya dicabut, dan riwayatnya disimpan. Kembali kalimat penutupnya.
static func selesaikan(sim: Sim, k: Dictionary, akhir: String) -> String:
	var s := sim.s
	var d := def(k.id)
	s.dunia.kini.erase(k)
	if d.has("efek"):
		s.events = s.events.filter(func(e): return e.id != d.efek)
	for o in k.orang:
		if akhir == "sendiri" or akhir == "reda":
			if d.buruk and k.id != "cekcok" and k.orang.find(o) < 2: Batin.rasa(s, o, "kecewa", 0.4)
		elif k.orang.find(o) < 3:
			Batin.ingat(s, o, "bantu", "", 0.6)
	if d.has("titik") and k.id == "cekcok":
		for o in k.orang.slice(2): Batin.ingat(s, o, "rusuh", "", 0.4)
	catat(s, "p:" + k.id, akhir, k.sebab, k.arg)
	return (d.damai if akhir == "damai" else d.beres as String).format(k.arg.map(func(x): return Sosial.sebut(s, x)))


# ---------------------------------------------------------------- keterangan
static func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


static func pusat(k: Dictionary) -> Vector2:
	if k.has("at"):
		return _v(k.at)
	return _v(def(k.id).titik[int(k.titik)].at) if int(k.titik) >= 0 else Vector2.INF


static func _isi(s: GameState, t: String, k: Dictionary) -> String:
	return t.format(k.arg.map(func(x): return Sosial.sebut(s, x)))


static func teks(s: GameState, k: Dictionary) -> String:
	return _isi(s, def(k.id).teks, k)


static func penyebab(s: GameState, k: Dictionary) -> String:
	for x in def(k.id).sebab:
		if x.id == k.sebab:
			return _isi(s, x.teks, k)
	return ""


## Sampai kapan, dalam kata.
static func sampai(s: GameState, k: Dictionary) -> String:
	var h := int(float(k.sampai) / 24.0)
	return Db.t("Sampai %s pukul %s.") % [HalAgenda.nama_hari(s, h).to_lower(), Fmt.clock(fposmod(float(k.sampai), 24.0))]


static func di(k: Dictionary) -> String:
	if k.has("tempat"):
		return Tempat.nama(k.tempat)
	return Tempat.nama(def(k.id).titik[int(k.titik)].di) if int(k.titik) >= 0 else ""


## Orangnya sedang berada di sana, menurut jam dan cuaca.
static func ramai(s: GameState, k: Dictionary) -> bool:
	var j: Array = def(k.id).jam
	return pusat(k).is_finite() and s.hour >= float(j[0]) and s.hour < float(j[1]) and (not s.weather in ["deras", "petir"] or k.id in ["cekcok", "atap"])


## Yang bisa didatangi sambil menunggu pohon tumbuh: acara hari ini yang belum lewat, lalu peristiwa. [[ikon, judul, teks, tempat]].
static func selagi(s: GameState) -> Array:
	var out := []
	for id in Acara.hari_ini(s):
		var a := Acara.def(id)
		if not a.get("rutin", false) and a.has("ikut") and s.hour < float(a.jam[1]) - 0.3 and not Acara.sudah(s, id) and (s.flags.get("jembatan", false) or Acara.di_timur(a) == Tempat.timur(s.player_pos)):
			out.append([a.ikon, a.nama, Db.t("Pukul %s, %s.") % [Fmt.clock(a.jam[0]), Acara.di(a)], Acara.pusat(a)])
	for k in siap(s).kini:
		var d := def(k.id)
		if d.has("bantu") and pusat(k).is_finite() and s.hour < float(d.jam[1]) - 0.3:
			out.append([d.ikon, d.nama, teks(s, k), pusat(k)])
	return out


static func riwayat_teks(s: GameState, r: Dictionary) -> Array:
	var b: PackedStringArray = (r.k as String).split(":")
	match b[0]:
		"p":
			var d := def(b[1])
			if d.is_empty(): return []
			var t: String = {"bantu": Db.t("Selesai berkat bantuanmu."), "damai": d.get("damai", ""), "reda": d.beres}.get(r.akhir, d.beres)
			return [d.ikon, d.nama, t.format(r.arg.map(func(x): return Sosial.sebut(s, x)))]
		"a":
			var a := Acara.def(b[1])
			if a.is_empty(): return []
			return [a.ikon, a.nama, Db.t("Untuk %s, di %s.") % [", ".join(r.arg.map(func(x): return Sosial.sebut(s, x))), Acara.di(a)] if not r.arg.is_empty() else Acara.di(a)]
		"e":
			var e := Db.get_def("event", b[1])
			return [] if e.is_empty() else ["seru", e.nama, e.teks]
	return []


static func catat(s: GameState, k: String, akhir := "", sebab := "", arg: Array = []) -> void:
	var l: Array = siap(s).riwayat
	l.append({"k": k, "hari": s.day, "akhir": akhir, "sebab": sebab, "arg": arg})
	while l.size() > RIWAYAT_MAKS:
		l.pop_front()


## Semua yang pernah terjadi, termasuk kejadian besar: [[hari, ikon, judul, teks]], terbaru lebih dulu.
static func riwayat(s: GameState) -> Array:
	var out := []
	for r in siap(s).riwayat:
		var t := riwayat_teks(s, r)
		if not t.is_empty(): out.append([int(r.hari)] + t)
	for r in s.lapor.get("riwayat", []):
		out.append([int(r.hari), Db.kejadian.jenis[r.jenis].ikon, Db.kejadian.jenis[r.jenis].nama, Kejadian.teks_akhir(r) + Kejadian.teks_sebab(r)])
	out.reverse()
	out.sort_custom(func(a, b): return a[0] > b[0])
	return out


# ---------------------------------------------------------------- di dunia
## Tempat orang ini selama peristiwanya: "janji:<berdiri>:<memandang>", atau [].
static func panggil(s: GameState, id: String) -> Array:
	for k in siap(s).kini:
		var i: int = k.orang.find(id)
		if i < 0 or not ramai(s, k):
			continue
		var c := pusat(k)
		var q := berdiri(k, i)
		return ["janji:%d,%d:%d,%d" % [int(q.x), int(q.y), int(c.x), int(c.y + (0.0 if i > 0 or k.id == "cekcok" else 60.0))], peran(k, i).keg]
	return []


static func berdiri(k: Dictionary, i: int) -> Vector2:
	var c := pusat(k)
	if k.id == "cekcok":
		return c + (Vector2(-17 + 34 * i, 0) if i < 2 else Vector2([-58, 60, 4][(i - 2) % 3], [14, 12, 40][(i - 2) % 3]))
	if i == 0:
		return c + Vector2(-26, 0)
	return c + [Vector2(28, 2), Vector2(-60, 14), Vector2(62, 16), Vector2(-30, 34), Vector2(34, 36), Vector2(-88, 26)][(i - 1) % 6]


## Peran orang ke-i, menurut urutan undangannya.
static func peran(k: Dictionary, i: int) -> Dictionary:
	var d := def(k.id)
	for p in d.peran:
		if i < int(p.maks):
			return p
		i -= int(p.maks)
	return d.peran[-1]


## Kalimat orang ini di tempat peristiwanya, atau [].
static func ujar(s: GameState, id: String) -> Array:
	for k in siap(s).kini:
		var i: int = k.orang.find(id)
		if i >= 0 and ramai(s, k):
			return peran(k, i).ujar
	return []


static func benda(s: GameState) -> Array:
	var out := []
	for k in siap(s).kini:
		if k.id == "kucing" and s.hour >= 7.0 and s.hour < 17.0:
			out.append({"id": "dunia:kucing", "gbr": "pohon_rambutan0", "at": pusat(k) + Vector2(0, -16), "padat": Vector2(14, 8), "atas": "kucing/duduk/0", "naik": 46.0})
	if WeatherLogic.is_wet(s.weather):
		for i in TERPAL.size():
			out.append({"id": "dunia:terpal%d" % i, "gbr": "terpal", "at": _v(TERPAL[i]), "padat": Vector2.ZERO})
	return out


static func sasaran(s: GameState) -> Array:
	var out := []
	if Tugas.ada(s):
		return out
	for k in siap(s).kini:
		if ramai(s, k):
			var d := def(k.id)
			out.append({"jenis": "peristiwa", "id": k.id, "pos": pusat(k) + Vector2(0, 20), "r": 50.0, "teks": d.nama, "ikon": d.ikon})
	return out


# ---------------------------------------------------------------- pemain membantu
static func bisa_bantu(s: GameState, id: String) -> String:
	var k := ambil(s, id)
	if k.is_empty() or not def(id).has("bantu"):
		return Db.t("Sudah selesai")
	if not ramai(s, k):
		return Db.t("Orangnya sedang tidak di sana. Datang antara pukul %s dan %s.") % [Fmt.clock(def(id).jam[0]), Fmt.clock(def(id).jam[1])]
	if Tugas.ada(s):
		return Db.t("Selesaikan dulu pekerjaan yang sedang berjalan.")
	if s.energy < float(def(id).bantu.energi):
		return Db.t("Perlu energi %d") % int(def(id).bantu.energi)
	return ""


## Langkah dengan letak "=dx,dy" dihitung dari pusat peristiwanya.
static func _langkah(l: Array, c: Vector2) -> Array:
	var geser := func(v: String) -> String:
		return "@%d,%d" % [int(c.x + float(v.substr(1).get_slice(",", 0))), int(c.y + float(v.get_slice(",", 1)))] if v.begins_with("=") else v
	return l.map(func(a):
		var b: Dictionary = a.duplicate(true)
		for f in ["di", "dari", "ke"]:
			if b.has(f): b[f] = (b[f] as Array).map(geser) if b[f] is Array else geser.call(b[f])
		return b)


static func bantu(sim: Sim, id: String) -> String:
	var s := sim.s
	var why := bisa_bantu(s, id)
	if why != "":
		return why
	var b: Dictionary = def(id).bantu
	return Tugas.buat(sim, "dunia:" + id, b.judul, def(id).ikon, Kerja.langkah(s, _langkah(b.langkah, pusat(ambil(s, id))), hash([id, s.day, s.seed_value])))


## Tugas "dunia:<peristiwa>" atau "siap:<acara>" selesai.
static func selesai(sim: Sim, id: String, nilai: float) -> Dictionary:
	var s := sim.s
	var k := ambil(s, id)
	var d := def(id)
	if k.is_empty():
		return {}
	var n := Kerja.bintang(nilai)
	var kesan := _isi(s, d.bantu.kesan[clampi(n - 1, 0, 2)], k)
	s.energy = maxf(0.0, s.energy - float(d.bantu.energi) * 0.5)
	var hasil := Acara.hasil(sim, d.bantu.hasil, n, d.nama)
	for o in k.orang:
		Hubungan.tambah(s, o, 1.4 * maxi(1, n), 1.6 * maxi(1, n))
	Hubungan.catat(s, k.orang[0], "bantu")
	Sosial.tentang_pemain(s, "bantu", ["@" + k.orang[0]], k.orang[-1])
	s.bump("peristiwa")
	sim.gain_xp(int(d.bantu.xp) * (1 + n) / 2)
	hasil.append(["bintang", "+%d XP" % (int(d.bantu.xp) * (1 + n) / 2)])
	selesaikan(sim, k, "bantu")
	return {"judul": d.nama, "ikon": d.ikon, "orang": k.orang[0], "bintang": n, "pesan": kesan, "hasil": hasil}


# ---------------------------------------------------------------- pertengkaran
## Dua orang baru saja berselisih. Kalau tempatnya terbuka dan belum lama ini ada yang ribut, pertengkarannya terlihat.
static func cekcok(s: GameState, a: String, b: String, tempat: String) -> void:
	var d := def("cekcok")
	if tempat == "" or s.hour < float(d.jam[0]) or s.hour > 18.2 or _lama(s, "cekcok") < int(d.jeda) or not ambil(s, "cekcok").is_empty():
		return
	var at := Tempat.titik(tempat)
	if not at.is_finite() or Db.map.area.has(tempat) and tempat.contains("sawah"):
		return
	for x in [a, b]:
		if NpcLogic.gaya(Db.orang(x)) in NpcLogic.ANAK or Tempat.timur(Tempat.titik(Acara.rumah(x))) != Tempat.timur(at) and not s.flags.get("jembatan", false):
			return
	at += Vector2(38, 34)
	var tonton := Sosial._semua().filter(func(o): return not o.id in [a, b] and not NpcLogic.gaya(o) in NpcLogic.ANAK and NpcLogic.pokok(NpcLogic.plan(s, o, Db.has_def("npc", o.id))[0].trim_prefix("dalam:")) == tempat).map(func(o): return o.id)
	var sebab: Array = d.sebab.filter(func(x): return _bila(s, x.get("bila", "")))
	siap(s).kini.append({"id": "cekcok", "u": snappedf(Kejadian.sekarang(s), 0.01), "sampai": snappedf(Kejadian.sekarang(s) + 1.1, 0.01), "sebab": sebab[hash(a + b + str(s.day)) % sebab.size()].id, "orang": [a, b] + tonton.slice(0, 3), "titik": -1, "arg": ["@" + a, "@" + b], "st": "", "at": [roundi(at.x), roundi(at.y)], "tempat": tempat})
	s.dunia.jeda["cekcok"] = s.day


## Pemain melerai. Cara yang cocok dengan sifat mereka mendamaikan, yang lain cuma menghentikan ributnya. Kembali [berhasil, jawabannya].
static func lerai(sim: Sim, i: int) -> Array:
	var s := sim.s
	var k := ambil(s, "cekcok")
	if k.is_empty():
		return [false, Db.t("Sudah selesai")]
	var c: Dictionary = Db.dunia.lerai[i]
	var a: String = k.orang[0]
	var b: String = k.orang[1]
	var cocok := cara_lerai(k) == i
	if cocok:
		Sosial.ubah(s, a, b, 10.0 - Sosial.akrab(s, a, b), str(k.get("tempat", "")))
		Reputasi.add(s, "warga", 1.2)
		Sosial.tentang_pemain(s, "bantu", ["@" + a], b)
		s.bump("rukun")
		sim.gain_xp(24)
	for o in [a, b]:
		Hubungan.tambah(s, o, 4.0 if cocok else -0.5, 5.0 if cocok else 0.0)
		if cocok: Hubungan.catat(s, o, "bantu")
	selesaikan(sim, k, "damai" if cocok else "reda")
	sim.after()
	return [cocok, c.jawab if cocok else c.gagal]


## Cara yang paling mempan untuk pasangan ini, dari sifat mereka yang paling menonjol. Bisa ditebak dari wataknya.
static func cara_lerai(k: Dictionary) -> int:
	var best := 0
	var top := -1.0
	for i in Db.dunia.lerai.size():
		var f: String = Db.dunia.lerai[i].cocok
		var v := Batin.sifat(k.orang[0], f) + Batin.sifat(k.orang[1], f) + (0.3 if f == "marah" else 0.0)
		if v > top:
			top = v
			best = i
	return best


# ---------------------------------------------------------------- ulang tahun
## Hari lahirnya dalam setahun, tetap untuk setiap orang.
static func lahir(id: String) -> int:
	return absi(("lahir~" + id).hash()) % (12 * int(Db.bal.waktu.hari_per_bulan))


static func _tanggal(hari_: int) -> int:
	return (hari_ - 1) % (12 * int(Db.bal.waktu.hari_per_bulan))


static func ulang_tahun(s: GameState, id: String) -> bool:
	return lahir(id) == _tanggal(s.day)


static func yang_lahir(hari_: int) -> Array:
	if _lahir.is_empty():
		for d in Sosial._semua():
			if NpcLogic.gaya(d) != "tamu":
				(_lahir.get_or_add(lahir(d.id), []) as Array).append(d.id)
	return _lahir.get(_tanggal(hari_), [])


static func bisa_ucap(s: GameState, id: String) -> bool:
	return ulang_tahun(s, id) and int(s.sekali.get("ultah_" + id, 0)) != s.day


static func ucapkan(sim: Sim, id: String) -> String:
	var s := sim.s
	s.sekali["ultah_" + id] = s.day
	Batin.ingat(s, id, "ultah", "", 0.8)
	Hubungan.tambah(s, id, 5.0, 3.0)
	sim.after()
	var l: Array = Db.dunia.ultah.terima
	return l[absi(id.hash()) % l.size()]


# ---------------------------------------------------------------- acara gagasan warga
static func rencana(s: GameState, acara: String) -> Dictionary:
	for e in siap(s).rencana:
		if e.id == acara:
			return e
	return {}


static func pasangan(id: String) -> Dictionary:
	for p in Db.dunia.pasangan:
		if p.id == id:
			return p
	return {}


## Yang sedang dirayakan di acara ini: {id, ikon, judul, teks, siapa} dan naskahnya. Bentuknya sama dengan topik musyawarah.
static func topik(s: GameState, a: Dictionary) -> Dictionary:
	var pilih: String = s.acara.get("bahas", {}).get(a.id, "")
	if a.rancang == "pasangan":
		var p := pasangan(pilih)
		if p.is_empty() or p.acara != a.id:
			p = Db.dunia.pasangan.filter(func(x): return x.acara == a.id)[0]
		var dekat: Array = Batin.keluarga(p.pria) + Batin.keluarga(p.wanita)
		var wali: String = a.peran[2].siapa[0]
		return _naskah({"id": p.id, "ikon": "hati", "judul": p.judul, "teks": p.cerita, "siapa": {"pria": [p.pria], "wanita": [p.wanita], "dekat": dekat}}, Db.dunia.naskah.nikah, p.judul, {"$pria": p.pria, "$wanita": p.wanita, "$wali": wali})
	var id := pilih
	if Db.orang(id).is_empty():
		id = "bu_ningsih" if a.id == "ulang_tahun" else "bu_shinta"
	var teman := _sahabat(s, id)
	return _naskah({"id": id, "ikon": "kue", "judul": Db.orang(id).nama, "teks": NpcLogic.jabatan(Db.orang(id)), "siapa": {"tokoh": [id], "dekat": teman}}, Db.dunia.naskah.ultah, Db.orang(id).nama, {"$tokoh": id, "$teman": teman[0] if not teman.is_empty() else "bu_kasih"})


static func _naskah(bahas: Dictionary, l: Array, nama: String, siapa: Dictionary) -> Dictionary:
	return {"bahas": bahas, "naskah": l.map(func(e): return [siapa.get(e[0], e[0]), (e[1] as String).format([nama])])}


## Orang-orang terdekatnya di sisi sungai yang sama: serumah dulu, lalu yang paling akrab.
static func _sahabat(s: GameState, id: String) -> Array:
	var timur := Tempat.timur(Tempat.titik(Acara.rumah(id)))
	var l := []
	for d in Sosial._semua():
		if d.id != id and NpcLogic.gaya(d) != "tamu" and Tempat.timur(Tempat.titik(Acara.rumah(d.id))) == timur:
			l.append([Sosial.akrab(s, id, d.id) + (100.0 if Sosial.rumah_dari(d.id) == Sosial.rumah_dari(id) else 0.0), d.id])
	l.sort_custom(func(a, b): return a[0] > b[0])
	return l.slice(0, 8).map(func(e): return e[1])


## Dorongan 0..1 yang membuat acara ini terasa perlu, dibaca dari keadaan warga dan desa.
static func dorongan(s: GameState, k: String, orang: Array) -> float:
	match k:
		"bosan":
			var n := 0.0
			for o in orang: n += float(s.batin.get(o, {}).get("b", 40.0))
			return clampf(n / maxf(1.0, orang.size()) / 70.0, 0.0, 1.0)
		"sepi": return clampf(0.35 + (0.4 if _bila(s, "basah") else 0.0) + (0.4 if _lama(s, "rugi") < 6 else 0.0), 0.0, 1.0)
		"hama":
			var n := 0.0
			for p: Palm in s.palms.values(): n += p.pests
			return clampf(0.35 + n / maxf(1.0, s.palms.size()) / 40.0 + (0.3 if s.gersang > 0.6 or s.basah > 0.6 else 0.0), 0.0, 1.0)
		"untung": return clampf(0.3 + (Economy.price_index(s) - 0.9) * 2.0, 0.0, 1.0)
		"anak": return 0.55 + (0.3 if s.weekday() in [3, 4] else 0.0)
		"panen": return clampf((Economy.price_index(s) - 0.92) * 4.0, 0.0, 1.0)
		"cinta", "lahir": return 0.8
	return 0.5


## Setiap pagi warga menimbang gagasannya. Yang dorongannya paling kuat dan harinya masih kosong menjadi rencana.
static func _gagas(sim: Sim) -> String:
	var s := sim.s
	if s.dunia.rencana.size() >= RENCANA_MAKS or _lama(s, "gagasan") < 3:
		return ""
	var r := _acak(s, "gagasan")
	var best := {}
	var top := 1.0                                          # di bawah ini tidak ada yang cukup terdorong
	for g in Db.dunia.prakarsa:
		if s.day < int(g.mulai) or _lama(s, "a:" + g.acara) < int(g.jeda) or not rencana(s, g.acara).is_empty():
			continue
		var t := _calon(s, g, r)
		if t == "-":
			continue
		var h := _hari_kosong(s, g.acara, t)
		if h < 0:
			continue
		var oleh := _oleh(s, g, t)
		var rasa := Batin.emosi(s, oleh)
		var v := dorongan(s, g.dorong, _orang(s, g, t)) * 0.8 + Batin.sifat(oleh, "ramah") * 0.25 + (0.25 if rasa in ["senang", "bangga", "tertawa"] else (-0.35 if rasa in ["sedih", "marah", "takut"] else 0.0)) + minf(0.3, (_lama(s, "a:" + g.acara) - int(g.jeda)) * 0.02) + r.randf() * 0.35
		if v > top:
			top = v
			best = {"id": g.acara, "hari": h, "oleh": oleh, "topik": t, "siap": false}
	if best.is_empty():
		return ""
	s.dunia.jeda["gagasan"] = s.day
	s.dunia.rencana.append(best)
	if best.topik != "":
		(s.acara.get_or_add("bahas", {}) as Dictionary)[best.id] = best.topik
	Acara.jadwalkan(s, best.id, best.hari)
	Sosial.kabar(s, "undangan", ["@" + best.oleh, "$acara:" + best.id], best.oleh)
	if Hp.punya(s, best.oleh):
		s.dunia["hp_acara_" + best.id] = s.day
		Hp._pagi(s, best.oleh, "undang", ["$acara:" + best.id, "hari:%d" % best.hari, "jam:%s" % Acara.def(best.id).jam[0]], 3.0)
	return ajakan(s, best)


static func ajakan(s: GameState, e: Dictionary) -> String:
	var g := gagasan(e.id)
	return "%s %s, %s." % [(g.ajak as String).format([_judul(s, e)]), HalAgenda.nama_hari(s, e.hari), Fmt.clock(Acara.def(e.id).jam[0])]


static func _judul(_s: GameState, e: Dictionary) -> String:
	if e.id in DUA:
		return pasangan(e.topik).get("judul", "")
	return Db.orang(e.topik).get("nama", "") if e.id in ULTAH else ""


## Topik untuk gagasan ini: pasangan yang siap menikah, atau yang berulang tahun. "" kalau tidak perlu, "-" kalau tidak ada.
static func _calon(s: GameState, g: Dictionary, r: RandomNumberGenerator) -> String:
	if g.acara in DUA:
		var l: Array = Db.dunia.pasangan.filter(func(p): return p.acara == g.acara and not p.id in s.dunia.nikah and Sosial.akrab(s, p.pria, p.wanita) > Sosial.MUSUH)
		return l[r.randi() % l.size()].id if not l.is_empty() else "-"
	if g.acara in ULTAH:
		var timur: bool = g.acara == "ulang_tahun_kota"
		for h in [s.day + 1, s.day + 2, s.day + 3]:
			var l := yang_lahir(h).filter(func(id): return Tempat.timur(Tempat.titik(Acara.rumah(id))) == timur and not Kejadian.ada(s, "laka"))
			l.sort_custom(func(a, b): return Hubungan.teman(s, a) > Hubungan.teman(s, b))
			if not l.is_empty():
				return l[0]
		return "-"
	return ""


## Hari kosong terdekat, satu sampai tiga hari lagi. Ulang tahun tidak bisa digeser.
static func _hari_kosong(s: GameState, acara: String, t: String) -> int:
	for h in range(s.day + 1, s.day + 4):
		if acara in ULTAH and lahir(t) != _tanggal(h):
			continue
		if Acara.lengang(s, acara, h) and not Acara.pada(s, h).any(func(b): return b.get("digagas", false) or b.get("rekaan", false)):
			return h
	return -1


static func _oleh(s: GameState, g: Dictionary, t: String) -> String:
	match g.oleh[0]:
		"$pria": return pasangan(t).pria
		"$teman":
			var l := _sahabat(s, t).filter(func(o): return not NpcLogic.gaya(Db.orang(o)) in NpcLogic.ANAK)
			return l[0] if not l.is_empty() else t
	return g.oleh[(s.day + g.acara.length()) % g.oleh.size()]


static func _orang(_s: GameState, g: Dictionary, t: String) -> Array:
	if g.acara in DUA:
		return [pasangan(t).pria, pasangan(t).wanita]
	return [t] if g.acara in ULTAH else g.orang


## Acaranya baru saja selesai: tuan rumahnya senang, pasangannya resmi, dan harinya masuk riwayat.
static func usai_acara(sim: Sim, id: String) -> void:
	var s := sim.s
	var a := Acara.def(id)
	if a.get("rutin", false):
		return
	var e := rencana(s, id)
	var arg := []
	siap(s).jeda["a:" + id] = s.day
	if a.has("rancang"):
		var b: Dictionary = topik(s, a).bahas
		if a.rancang == "pasangan":
			var p := pasangan(b.id)
			arg = ["@" + p.pria, "@" + p.wanita]
			if not b.id in s.dunia.nikah:
				s.dunia.nikah.append(b.id)
			Sosial.ubah(s, p.pria, p.wanita, 100.0)
			Batin.ingat(s, p.pria, "nikah", "@" + p.wanita, 0.9)
			Batin.ingat(s, p.wanita, "nikah", "@" + p.pria, 0.9)
		else:
			arg = ["@" + b.id]
			Batin.rasa(s, b.id, "senang", 0.9)
			for o in b.siapa.dekat.slice(0, 4): Sosial.ubah(s, b.id, o, 4.0)
	elif not e.is_empty():
		Batin.rasa(s, e.oleh, "bangga", 0.8)
	if a.get("digagas", false):                              # duduk bersama melunakkan yang renggang
		var l := Acara.peserta(s, a).keys()
		for i in range(1, mini(l.size(), 12)):
			Sosial.ubah(s, l[i - 1], l[i], 2.0)
	s.dunia.rencana.erase(e)
	catat(s, "a:" + id, "", "", arg)


## Orang yang bisa dibantu menyiapkan acaranya: pemrakarsanya. Kembali rencananya atau {}.
static func bisa_siap(s: GameState, orang: String) -> Dictionary:
	for e in siap(s).rencana:
		if e.oleh == orang and not e.siap and (int(e.hari) > s.day or s.hour < float(Acara.def(e.id).jam[0]) - 0.8):
			return e
	return {}


static func siapkan(sim: Sim, e: Dictionary) -> String:
	var g: Dictionary = gagasan(e.id).siap
	if sim.s.energy < float(g.energi):
		return Db.t("Perlu energi %d") % int(g.energi)
	return Tugas.buat(sim, "siap:" + e.id, g.judul, Acara.def(e.id).ikon, Kerja.langkah(sim.s, g.langkah, hash([e.id, sim.s.day])))


static func siap_usai(sim: Sim, acara: String, nilai: float) -> Dictionary:
	var s := sim.s
	var e := rencana(s, acara)
	if e.is_empty():
		return {}
	var n := Kerja.bintang(nilai)
	e.siap = true
	(s.acara.get_or_add("bekal", {}) as Dictionary)[acara] = ["siap", s.day]
	var g: Dictionary = gagasan(acara).siap
	s.energy = maxf(0.0, s.energy - float(g.energi) * 0.5)
	Hubungan.tambah(s, e.oleh, 3.0 * maxi(1, n), 3.0 * maxi(1, n))
	Hubungan.catat(s, e.oleh, "bantu")
	Batin.ingat(s, e.oleh, "bantu", "", 0.7)
	sim.gain_xp(int(g.xp))
	var a := Acara.def(acara)
	return {"judul": g.judul, "ikon": a.ikon, "orang": e.oleh, "bintang": n, "pesan": a.bekal.siap.teks, "hasil": [["hati", Db.t("%s makin akrab denganmu") % Db.orang(e.oleh).nama], ["kalender", "%s, %s" % [HalAgenda.nama_hari(s, e.hari), Fmt.clock(a.jam[0])]], ["bintang", "+%d XP" % int(g.xp)]]}


# ---------------------------------------------------------------- sadar cuaca dan lingkungan
## Rencana yang disesuaikan dengan cuaca hari ini, atau [] kalau tidak ada yang berubah.
static func cuaca(s: GameState, d: Dictionary, tokoh: bool, at: String, act: String, rumah: String) -> Array:
	if at.begins_with("dalam:") or at.begins_with("pulang:"):
		return []
	var p := NpcLogic.pokok(at)
	var anak: bool = NpcLogic.gaya(d) in NpcLogic.ANAK
	if Kejadian.ada(s, "banjir") and Kejadian.genangan(s, Tempat.titik(p if not at.begins_with("@") else at)) > 0.2:
		return ["pulang:" + rumah, ""]                       # tidak ada yang menerobos air
	if s.weather == "hujan":
		if anak or p == "keliling":
			if Db.folk.teduh.has(p):
				return [Db.folk.teduh[p], ""]
			return ["pulang:" + rumah, ""] if at.begins_with("@") or p in ["keliling", "main"] else []
		return []
	if s.weather in ["kemarau", "cerah"] and s.hour >= 10.6 and s.hour < 15.2 and act in SERUNG and Db.folk.teduh.has(p):
		var capek := float(s.batin.get(d.id, {}).get("c", 0.0))
		var giliran := absi((d.id + str(int(s.hour * 1.25))).hash()) % 100
		if giliran < (55 if s.weather == "kemarau" else 22) + int(capek * 0.3):
			return [Db.folk.teduh[p], ["minum", "duduk"][giliran % 2]]
	if s.hour < 8.6 and s.weather_prev in ["deras", "petir"] and not WeatherLogic.is_wet(s.weather) and act in SERUNG:
		return [at, "periksa"]                               # lihat dulu apa yang rusak semalam
	return []


## Pengaruh jalan yang terhalang pada harga di pembeli yang jauh.
static func akses(s: GameState) -> float:
	var f := 1.0
	for k in s.kejadian:
		if not k.has("usai") and k.jenis in ["tumbang", "longsor", "jalan", "banjir"]:
			f *= 0.94 if k.jenis in ["longsor", "banjir"] else 0.97
	return maxf(f, 0.86)


# ---------------------------------------------------------------- simpanan
static func rapikan(s: GameState) -> void:
	siap(s)
	for k in ["kini", "rencana", "riwayat", "nikah"]:
		if not s.dunia[k] is Array: s.dunia[k] = []
	if not s.dunia.jeda is Dictionary: s.dunia.jeda = {}
	s.dunia.kini = s.dunia.kini.filter(func(k): return k is Dictionary and not def(str(k.get("id", ""))).is_empty() and k.get("orang") is Array and k.get("arg") is Array and k.has("sampai") and k.orang.all(func(o): return not Db.orang(o).is_empty()) and (k.get("at") is Array or int(k.get("titik", -1)) < def(k.id).titik.size()))
	s.dunia.rencana = s.dunia.rencana.filter(func(e): return e is Dictionary and Db.has_def("acara", str(e.get("id", ""))) and not Db.orang(str(e.get("oleh", ""))).is_empty() and not gagasan(e.id).is_empty())
	s.dunia.riwayat = s.dunia.riwayat.filter(func(r): return r is Dictionary and r.has("k") and r.get("arg") is Array)
