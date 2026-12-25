class_name Kejadian
extends RefCounted
## Kejadian di dunia: kebakaran, kecelakaan, jalan rusak, listrik padam, dan banjir. Masing-masing punya sebab, tahap, akibat, dan pemulihan,
## dan tetap berjalan walaupun pemain tidak datang. Isi, peran warga, dan lokasinya dari data/kejadian.json.
##
## `s.kejadian` = [{id, jenis, di, tahap, t0, t, u, lapor, oleh, tim, hadir, bantu, rusak, ...}], waktunya dalam jam sejak hari ke-0.
##   lapor  jam dilaporkan (0 = belum ada yang tahu), oleh = "pemain" atau "warga"
##   tim    {kendaraan: {st: siap|jalan|tiba|pulang, eta, t, kru}}
##   hadir  {orang: [kunci peran, peran, urutan]}, ditetapkan setiap tahap berganti
##   ttk    kuat api tiap titik: -1 belum terbakar, 0 sudah padam
## `s.lapor` = {urut, ember, siaga, terakhir, tmp, rencana, riwayat, kabar, ...}: catatan pos siaga desa.

const AWAL := {"api": "asap", "laka": "baru", "jalan": "rusak", "listrik": "putus", "banjir": "siaga", "tumbang": "rusak", "longsor": "rusak"}
const BESAR := ["api", "laka", "listrik", "banjir"]          ## paling banyak satu yang sedang gawat
const TENANG := ["pulih", "rawat", "kerja", "rusak", "lumpur"]
const DUDUK_DIAM := ["lansia"]
const PETUGAS := ["polisi", "damkar", "medis", "sopir"]       ## sudah punya bagian sendiri, tidak dihitung sebagai warga yang datang
const EMBER := 3
const LUAP := 0.76                                          ## muka sungai yang mulai bisa membanjiri
const KAPAN := {"api": [0.5, 1.0], "laka": [0.5, 1.0], "listrik": [0.6, 1.4], "jalan": [3.0, 9.0], "banjir": [0.0, 0.0], "tumbang": [0.6, 1.6], "longsor": [0.6, 2.0]}     ## jam sampai warga melapor sendiri: siang, malam
const LAJU_API := 1.3              ## kuat api bertambah per jam di tiap titik
const RAMBAT := 0.2                ## jam sampai titik berikutnya terbakar
const GOSONG := 6.0                ## kerusakan per jam untuk tiap satuan api
const BARISAN := 0.7               ## kuat api yang dipadamkan satu warga dengan ember per jam
const SELANG := 13.0

static var dunia := false          ## dunia sedang berjalan, jadi kendaraan petugas benar-benar menempuh jalannya


static func sekarang(s: GameState) -> float:
	return s.day * 24.0 + s.hour


static func ada(s: GameState, jenis_: String) -> bool:
	return s.kejadian.any(func(k): return k.jenis == jenis_ and not k.has("usai"))


static func ambil(s: GameState, id: String) -> Dictionary:
	for k in s.kejadian:
		if k.id == id:
			return k
	return {}


static func jenis(k: Dictionary) -> Dictionary:
	return Db.kejadian.jenis[k.jenis]


static func lok(k: Dictionary) -> Dictionary:
	return Db.get_def("lokasi", k.di)


static func pusat(k: Dictionary) -> Vector2:
	return _v(lok(k).pusat)


static func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


static func gawat(k: Dictionary) -> bool:
	return k.tahap in jenis(k).bahaya


## Sudah diketahui umum: ada yang melapor atau tahapnya memang terlihat semua orang.
static func umum(k: Dictionary) -> bool:
	return float(k.lapor) > 0.0


static func nama(k: Dictionary) -> String:
	return Db.t("%s di %s") % [jenis(k).nama, lok(k).nama]


static func _isi(k: Dictionary) -> Dictionary:
	var c := karena(k)
	return {"korban": Db.orang(k.korban).nama if k.get("korban", "") != "" else "", "nama": Db.orang(k.pelaku).nama if k.get("pelaku", "") != "" else "", "genset": Tempat.nama(lok(k).get("genset", "")), "sebab": c.get("teks", ""), "saksi": c.get("saksi", ""), "fakta": c.get("fakta", "")}


static func teks(k: Dictionary) -> String:
	return (jenis(k).tahap[k.tahap].teks as String).format(_isi(k)).strip_edges()


# ---------------------------------------------------------------- penyebab
## Penyebab kejadian selain kebakaran. Kebakaran punya penyelidikannya sendiri (`sebab`).
static func karena(k: Dictionary) -> Dictionary:
	for c in Db.kejadian.karena.get(k.jenis, []):
		if c.id == k.get("karena", ""):
			return c
	return {}


## Warga masih ingat penyebab yang sama dari kejadian yang dulu ditangani bersama pemain.
static func waspada(s: GameState, sebab_: String) -> bool:
	return s.day - int(s.lapor.get("waspada", {}).get(sebab_, -99)) <= 40


## Dipilih menurut keadaan: cuaca, jam, jalan yang sedang rusak, parit, dan sempadan. Yang sudah diwaspadai warga jarang terulang.
static func _pilih_karena(s: GameState, k: Dictionary) -> String:
	var bobot := {}
	for c in Db.kejadian.karena[k.jenis]:
		var b := 1.0
		match c.get("bila", ""):
			"basah": b = 5.0 if WeatherLogic.is_wet(s.weather) or s.basah > 0.5 else 0.0
			"rusak": b = 6.0 if ada(s, "jalan") else 0.0
			"gelap": b = 5.0 if s.hour >= 18.3 or s.hour < 5.5 else 0.0
			"desa": b = 0.8 if lok(k).sisi == "barat" else 0.0
			"angin": b = 5.0 if s.weather in ["angin", "deras", "petir"] else 0.0
			"petir": b = 6.0 if s.weather == "petir" else 0.0
			"parit": b = 0.2 if s.day - int(s.acara.get("bersih", -99)) <= 8 else 1.4
			"gundul": b = 1.8 * (1.0 - clampf(s.bank.size() / 12.0, 0.0, 1.0))
		if b > 0.0:
			bobot[c.id] = b * (0.2 if waspada(s, c.id) else 1.0)
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.seed_value, k.id, k.di, s.day])
	return _pilih(r, bobot)


## [nama, penjelasan] yang sudah boleh diketahui pemain, atau [] kalau belum ada yang tahu.
static func penyebab(k: Dictionary) -> Array:
	if k.jenis == "api":
		return [Db.kejadian.sebab[k.sebab].nama, ""] if k.has("putus") else []
	var c := karena(k)
	return [] if c.is_empty() or k.jenis == "laka" and k.tahap == "baru" else [c.nama, c.teks]


static func siaga(s: GameState) -> float:
	return float(s.lapor.get("siaga", 0.0))


# ---------------------------------------------------------------- memulai
static func mulai(sim: Sim, jenis_: String, di: String, opsi := {}) -> Dictionary:
	var s := sim.s
	var t := sekarang(s)
	s.lapor["urut"] = int(s.lapor.get("urut", 0)) + 1
	s.lapor["tmp"] = di
	var k := {"id": "k%d" % s.lapor.urut, "jenis": jenis_, "di": di, "tahap": "", "t0": t, "t": t, "u": t, "lapor": 0.0, "oleh": "", "tim": {}, "hadir": {}, "bantu": [], "rusak": 0.0, "sisa": 0.0, "jasa": 0.0}
	var l := lok(k)
	match jenis_:
		"api":
			k["sebab"] = l.sebab[sim.rng.randi() % l.sebab.size()]
			k["ttk"] = l.titik.map(func(_e): return -1.0)
			k.merge({"rambat": 0.0, "evak": [], "padamkan": 0})
			if Db.kejadian.sebab[k.sebab].has("oleh"):
				var calon: Array = Db.kejadian.oleh[l.oleh]
				k["pelaku"] = calon[sim.rng.randi() % calon.size()]
		"laka":
			var o := _dekat(s, k, 2600.0)
			var bebas := o.filter(_tidak_melayani)
			k["korban"] = bebas[0] if not bebas.is_empty() else "bang_somad"
			o.erase(k.korban)
			k["saksi"] = o[0] if not o.is_empty() else "mang_ujang"
		"jalan": k.sisa = 2.0
		"listrik": k.sisa = 2.6
		"tumbang": k.sisa = 1.4
		"longsor": k.sisa = 2.8
	if jenis_ != "api":
		k["karena"] = opsi.get("karena", _pilih_karena(s, k))
		k.sisa = float(k.sisa) * float(karena(k).get("lama", 1.0))
	k.merge(opsi, true)
	s.kejadian.append(k)
	_ganti(sim, k, AWAL[jenis_])
	if jenis_ == "banjir":
		lapor(sim, k, "warga")
	return k


## Pindah ke tahap berikutnya dan tentukan siapa yang datang.
static func _ganti(sim: Sim, k: Dictionary, tahap_: String) -> void:
	var lama: String = k.tahap
	k.tahap = tahap_
	k.t = k.u
	_hadirkan(sim.s, k)
	if lama != "":
		_ambil_alih(sim, k)
	sim.kabar.emit("kejadian", {"apa": "tahap", "id": k.id, "tahap": tahap_})


## Bantuan pemain untuk tahap yang sudah lewat ditutup dengan nilai yang sudah terkumpul.
static func _ambil_alih(sim: Sim, k: Dictionary) -> void:
	var t: Dictionary = sim.s.tugas
	if t.is_empty() or not (t.id as String).begins_with("kejadian:%s:" % k.id) or t.id.get_slice(":", 2) == k.tahap:
		return
	Tugas.tutup(sim)


## Kejadiannya selesai. `akhir` = cara berakhirnya; kalimatnya disusun saat ditampilkan supaya ikut berganti bahasa.
static func _usai(sim: Sim, k: Dictionary, akhir: String) -> void:
	var s := sim.s
	k["usai"] = true
	k.hadir = {}
	for u in k.tim.keys():
		_pulangkan(k, u)
	var r: Array = s.lapor.get_or_add("riwayat", [])
	var e := {"jenis": k.jenis, "di": k.di, "hari": int(k.t0 / 24.0), "akhir": akhir, "orang": k.get("korban", ""), "jasa": k.jasa > 0.0, "karena": k.get("karena", ""), "sebab": k.get("sebab", "") if k.has("putus") else ""}
	if k.jasa > 0.0 and k.get("karena", "") != "":     # yang ditangani bersama tidak mudah dilupakan
		(s.lapor.get_or_add("waspada", {}) as Dictionary)[k.karena] = s.day
	r.push_front(e)
	if r.size() > 12:
		r.resize(12)
	(s.lapor.get_or_add("kabar", []) as Array).append(e)
	_ambil_alih(sim, k.merged({"tahap": "-"}, true))
	sim.kabar.emit("kejadian", {"apa": "usai", "id": k.id})
	sim.kabar.emit("toast", {"teks": teks_akhir(e), "ikon": jenis(k).ikon})


## Kalimat penutup sebuah catatan kejadian.
static func teks_akhir(e: Dictionary) -> String:
	var di: String = lok(e).get("nama", "")
	match e.get("akhir", ""):
		"kecil": return Db.t("Api kecil di %s cepat dipadamkan. Tidak ada yang rusak berarti.") % di
		"buka": return Db.t("%s sudah pulih dan buka lagi.") % Fmt.awal(di)
		"hijau": return Db.t("%s sudah hijau lagi. Semaknya ditanami ulang.") % Fmt.awal(di)
		"asap": return Db.t("Asap di %s kamu matikan sebelum sempat membesar.") % di
		"pulang": return Db.t("%s sudah boleh pulang. Motornya masih di bengkel.") % Db.orang(e.orang).get("nama", "")
		"angkat": return Db.t("Pohon tumbang di %s sudah disingkirkan. Kayunya dibagi untuk warga.") % di
		"keruk": return Db.t("Longsoran di %s sudah dikeruk. Tebingnya ditahan karung pasir.") % di
		"tambal": return Db.t("Lubang di %s sudah ditambal. Truk bisa lewat normal.") % di
		"nyala": return Db.t("Listrik di %s sudah menyala lagi.") % di
		"bersih": return Db.t("Lumpur di %s sudah bersih. Semua kembali beraktivitas.") % di
	return e.get("teks", "")


## Tambahan " Penyebabnya ..." untuk catatan yang penyebabnya sudah diketahui.
static func teks_sebab(e: Dictionary) -> String:
	var n: String = Db.kejadian.sebab[e.sebab].nama if Db.kejadian.sebab.has(e.get("sebab", "")) else karena(e).get("nama", "")
	return " " + Db.t("Penyebabnya %s.") % n if n != "" else ""


# ---------------------------------------------------------------- siapa yang datang
static func _peran(k: Dictionary) -> String:
	var p: Dictionary = jenis(k).peran
	return k.tahap + "+" if p.has(k.tahap + "+") and k.tim.values().any(func(e): return e.st == "tiba") else k.tahap


static func _hadirkan(s: GameState, k: Dictionary) -> void:
	var kunci := _peran(k)
	var out := {}
	var dekat := []
	var sudah := false
	for i in jenis(k).peran.get(kunci, []).size():
		var p: Dictionary = jenis(k).peran[kunci][i]
		var n := 0
		for x: String in p.siapa:
			var calon: Array = [x]
			match x:
				"dekat":
					if not sudah:                                    # yang tadi sudah datang tidak berganti orang
						sudah = true
						var lama: Array = k.hadir.keys().filter(func(o): return not _anak(o) and not _tua(o) and not _petugas(o))
						dekat = lama + _dekat(s, k, 2600.0).filter(func(o): return not o in lama)
					calon = dekat
				"anak": calon = _dekat(s, k, 620.0, "anak")
				"lansia": calon = _dekat(s, k, 1100.0, "lansia")
				"@tim": calon = _kru(k, "")
				"@medis": calon = _kru(k, "ambulans")
				"@polisi": calon = _kru(k, "polisi")
				"@korban": calon = [k.korban]
				"@penyidik": calon = [penyidik(s, k)]
				_:
					if not s.flags.get("jembatan", false) and Tempat.timur(Tempat.titik(Acara.rumah(x))) != (lok(k).sisi == "timur"):
						calon = []
			for o in calon:
				if n >= int(p.get("maks", 99)):
					break
				if out.has(o) or o == k.get("korban", "") and x != "@korban" or _di_tempat_lain(s, k, o):
					continue
				out[o] = [kunci, i, n]
				n += 1
	k.hadir = out


static func _di_tempat_lain(s: GameState, k: Dictionary, o: String) -> bool:
	return s.kejadian.any(func(e): return e.id != k.id and e.hadir.has(o))


static func _kru(k: Dictionary, awalan: String) -> Array:
	var out := []
	for u: String in k.tim:
		if k.tim[u].st == "tiba" and u.begins_with(awalan):
			out.append_array(k.tim[u].kru)
	return out


static func penyidik(s: GameState, k: Dictionary) -> String:
	return "danton_iwan" if s.flags.get("jembatan", false) or lok(k).sisi == "timur" else "pak_leman"


static func _gaya(o: String) -> String:
	return NpcLogic.gaya(Db.get_def("npc", o) if Db.has_def("npc", o) else Db.orang(o))


## Bukan tokoh, pemberi kerja, atau pedagang: tidak ada layanan yang ikut berhenti kalau ia harus istirahat.
static func _tidak_melayani(o: String) -> bool:
	return not Db.has_def("npc", o) and not Db.jobs.any(func(j): return j.bos == o) and not Db.vendors.has(o) and not _gaya(o) in ["mbg", "kopdes", "toko", "kantin", "guru", "remaja"]


static func _anak(o: String) -> bool:
	return _gaya(o) in NpcLogic.ANAK


static func _tua(o: String) -> bool:
	return _gaya(o) == "lansia"


static func _petugas(o: String) -> bool:
	return _gaya(o) in PETUGAS


## Letak orang ini menurut jadwalnya. INF kalau ia sedang berkeliling atau bekerja di dalam gedung.
static func _di_mana(s: GameState, d: Dictionary, tokoh: bool) -> Vector2:
	var at: String = NpcLogic._entri(s, NpcLogic.jadwal(s, d, tokoh), s.hour)[1]
	var rumah: String = Acara.rumah(d.id)
	if at in ["rumah", "@rumah"] or not d.get("malam", false) and (s.hour >= 20.5 or s.hour < 5.0):
		return Tempat.titik(rumah)
	if at.get_slice(":", 0) in ["kendara", "patroli", "keliling", "dalam"]:
		return Vector2.INF
	return Tempat.titik(NpcLogic.pokok(at))


## Orang di sekitar kejadian, yang terdekat lebih dulu. `golongan`: "" dewasa biasa, "anak", atau "lansia".
static func _dekat(s: GameState, k: Dictionary, jauh: float, golongan := "") -> Array:
	var c := pusat(k)
	var timur: bool = lok(k).sisi == "timur"
	var l := []
	for d: Dictionary in Db.folk.orang + Db.npcs:
		var g := NpcLogic.gaya(d)
		var cocok := g in NpcLogic.ANAK if golongan == "anak" else (g == "lansia" if golongan == "lansia" else not g in NpcLogic.ANAK and g != "lansia" and not g in PETUGAS)
		if not cocok:
			continue
		var p := _di_mana(s, d, Db.has_def("npc", d.id))
		if p == Vector2.INF or not p.is_finite() or Tempat.timur(p) != timur or p.distance_to(c) > jauh:
			continue
		l.append([p.distance_to(c), d.id])
	l.sort_custom(func(a, b): return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
	return l.map(func(e): return e[1])


## Rencana orang ini karena sebuah kejadian: [tempat, kegiatan]. Kosong kalau tidak ada urusannya.
static func panggil(s: GameState, id: String, jam_: float) -> Array:
	for k in s.kejadian:
		for u in k.tim:
			if id in k.tim[u].kru and k.tim[u].st != "tiba" or k.tim[u].get("bawa", "") == id:
				return ["kendara:" + u, ""]
		if k.get("korban", "") == id and k.tahap in ["bersih", "rawat"]:
			return ["dalam:" + rawat(k), ""]
		var h: Array = k.hadir.get(id, [])
		if h.is_empty():
			continue
		var p: Dictionary = jenis(k).peran[h[0]][int(h[1])]
		if p.has("jam") and (jam_ < p.jam[0] or jam_ >= p.jam[1] or s.weather in ["deras", "petir"]):
			continue
		if p.get("at", "") == "pulang":
			return ["pulang:" + Acara.rumah(id), ""]
		if p.has("panik") and id in k.evak:
			return ["kejadian:%s:aman:0:%d" % [k.di, k.evak.find(id)], ""]
		return ["kejadian:%s:%s:%d:%d" % [k.di, h[0], h[1], h[2]], p.get("keg", "")]
	return []


static func rawat(k: Dictionary) -> String:
	return "rumah_sakit" if lok(k).sisi == "timur" else "puskesmas"


## [titik berdiri, titik yang dipandang, perannya] dari bentuk tempat "kejadian:<lokasi>:<kunci>:<peran>:<urutan>".
static func letak(at: String) -> Array:
	var b := at.split(":")
	var l := Db.get_def("lokasi", b[1])
	var j := int(b[4])
	var c := _v(l.pusat)
	if b[2] == "aman":
		return [_v(l.kumpul) + Vector2(cos(j * 2.1) * 26.0, sin(j * 2.1) * 13.0), c, {}]
	var p: Dictionary = Db.kejadian.jenis[l.jenis].peran[b[2]][int(b[3])]
	var o := c
	var di: String = p.get("di", "pusat")
	if di in ["titik", "tepi"] and l.has(di):
		var n: int = l[di].size()
		o = _v(l[di][j % n]) + Vector2(12, 12) * floori(j / float(n))
	elif l.has(di):
		o = _v(l[di])
	var q := o
	if p.has("geser"):
		q += _v(p.geser)
	if p.has("busur"):                                       # setengah lingkaran di depan lokasi: kiri, kanan, lalu ke tengah, supaya kejadiannya tetap terlihat
		var n: int = maxi(1, int(p.get("maks", 6))) + int(p.get("lewati", 0))              # `lewati`: tengahnya dibiarkan kosong
		var ke := j / 2 if j % 2 == 0 else n - 1 - j / 2
		var sudut := lerpf(PI * 0.03, PI * 0.97, (ke + 0.5) / n)
		q += Vector2(cos(sudut) * p.busur[0], sin(sudut) * p.busur[1])
	elif p.has("lingkar"):
		var n: int = maxi(1, int(p.get("maks", 6)))
		q += Vector2(cos(j * TAU / n + 0.4) * p.lingkar[0] * (1.0 + 0.25 * (j % 2)), sin(j * TAU / n + 0.4) * p.lingkar[1] * (1.0 + 0.25 * (j % 2)))
	elif p.has("jarak"):
		q += Vector2(float(p.jarak) * j, 5.0 * (j % 2))
	var h := c
	match p.get("hadap", ""):
		"titik": h = o
		"korban": h = c + Vector2(26, 34)
	return [q, h, p]


# ---------------------------------------------------------------- melapor dan petugas
## Kendaraan yang bisa dikirim ke sana. Sebelum jembatan terbuka, desa hanya punya ambulans puskesmas dan barisan ember.
static func regu(s: GameState, k: Dictionary) -> Array:
	var timur: bool = lok(k).sisi == "timur"
	var bisa: bool = timur or s.flags.get("jembatan", false)
	match k.jenis:
		"api": return (["damkar", "damkar2"] if nyala(k) >= 4 else ["damkar"]) if bisa else []
		"laka": return (["ambulans"] if timur else ["ambulans_desa"]) + (["polisi"] if bisa else [])
	return []


## Tempat berhenti kendaraan ini. Yang kedua di sisi seberang lokasi supaya tidak bertumpuk.
static func henti(k: Dictionary, u: String) -> Vector2:
	var t := _v(lok(k).truk)
	if k.tim.keys().find(u) <= 0:
		return t
	return 2.0 * pusat(k) - t if k.jenis == "laka" else t + Vector2(128, 0)


## Lokasi yang harus dibiarkan kosong oleh kendaraan parkir.
static func lokasi(s: GameState) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in s.kejadian:
		if not k.has("usai") and k.tahap not in ["rawat", "pulih"]:
			out.append(pusat(k))
	return out


static func _awak(s: GameState, u: String) -> Array:
	var siang := s.hour >= 6.5 and s.hour < 18.0
	match u:
		"damkar": return ["danton_iwan", "bang_roni"]
		"damkar2": return ["bang_ewin"]
		"ambulans": return ["ners_yoga", "ners_lia"] if siang else ["ners_bayu"]
		"ambulans_desa": return ["ners_dian", "bidan_ros"]
		"polisi": return ["bripka_dodi", "briptu_sari"] if siang else ["aipda_marwan"]
	return []


static func lapor(sim: Sim, k: Dictionary, oleh: String) -> void:
	if umum(k):
		return
	var s := sim.s
	k.lapor = k.u
	k.oleh = oleh
	Hp.darurat(s, k)
	for u in regu(s, k):
		_kirim(s, k, u)
	_hadirkan(s, k)
	if oleh == "pemain":
		s.bump("lapor")
		k.jasa += 1.0
		Reputasi.add(s, "warga", 0.8)
		sim.gain_xp(8)
	sim.kabar.emit("kejadian", {"apa": "lapor", "id": k.id, "oleh": oleh})


static func _kirim(s: GameState, k: Dictionary, u: String) -> void:
	var p: Array = Db.map.parkir[u]
	k.tim[u] = {"st": "siap", "eta": k.u + 0.15 + Vector2(p[0], p[1]).distance_to(_v(lok(k).truk)) * 1.2 / 5200.0, "t": k.u, "kru": _awak(s, u)}


## Petugas sampai di lokasi.
static func tiba(sim: Sim, k: Dictionary, u: String) -> void:
	if not k.tim.has(u) or k.tim[u].st == "tiba":
		return
	k.tim[u].st = "tiba"
	k.tim[u].t = k.u
	if k.jenis == "laka" and k.tahap == "baru" and u.begins_with("ambulans"):
		_ganti(sim, k, "tangani")
	else:
		_hadirkan(sim.s, k)
	sim.kabar.emit("kejadian", {"apa": "tiba", "id": k.id, "unit": u})


static func _pulangkan(k: Dictionary, u: String, bawa := "") -> void:
	if k.tim.has(u) and k.tim[u].st != "pulang":
		k.tim[u].st = "pulang"
		k.tim[u].t = k.u
		if bawa != "":
			k.tim[u]["bawa"] = bawa


## Tidak ada dunia yang menjalankan kendaraan: sedang tidur, atau simulasi tanpa tampilan.
static func _sendiri(sim: Sim) -> bool:
	return sim._tidur or not dunia


# ---------------------------------------------------------------- berjalannya waktu
static func maju(sim: Sim) -> void:
	var s := sim.s
	var r: Dictionary = s.lapor.get("rencana", {})
	if not r.is_empty() and s.hour >= float(r.jam):
		s.lapor.erase("rencana")
		if int(r.hari) == s.day and s.hour < float(r.jam) + 1.5 and not s.kejadian.any(func(k): return k.di == r.di or gawat(k)):
			mulai(sim, r.jenis, r.di)
	if s.kejadian.is_empty():
		return
	var now := sekarang(s)
	var bersih := false
	for k: Dictionary in s.kejadian.duplicate():
		if now - float(k.u) < 0.02:
			continue
		while float(k.u) < now - 0.0001 and not k.has("usai"):
			var dt := minf(0.1, now - float(k.u))
			k.u = float(k.u) + dt
			_langkah(sim, k, dt)
		bersih = bersih or k.has("usai")
	if bersih:
		s.kejadian = s.kejadian.filter(func(k): return not k.has("usai") or k.tim.values().any(func(e): return e.st == "pulang") and not _sendiri(sim) and now - float(k.u) < 2.0)


static func _langkah(sim: Sim, k: Dictionary, dt: float) -> void:
	for u in k.tim.keys():
		var e: Dictionary = k.tim[u]
		if e.st in ["siap", "jalan"] and k.u >= float(e.eta) + (0.0 if _sendiri(sim) else 0.9):
			tiba(sim, k, u)
		elif e.st == "pulang" and k.u >= float(e.t) + (0.5 if _sendiri(sim) else 1.8):
			k.tim.erase(u)
	var h := fmod(k.u, 24.0)
	if not umum(k) and k.tahap != "asap" and k.u - float(k.t) >= float(KAPAN[k.jenis][0 if h >= 6.0 and h < 20.0 else 1]):
		lapor(sim, k, "warga")
	match k.jenis:
		"api": _api(sim, k, dt, h)
		"laka": _laka(sim, k)
		"jalan": _jalan(sim, k, dt, h)
		"listrik": _listrik(sim, k, dt, h)
		"banjir": _banjir(sim, k, dt, h)
		"tumbang", "longsor": _halangan(sim, k, dt, h)


# ---------------------------------------------------------------- kebakaran
static func nyala(k: Dictionary) -> int:
	return k.get("ttk", []).reduce(func(n, v): return n + (1 if float(v) > 0.0 else 0), 0)


static func kuat(k: Dictionary) -> float:
	return k.get("ttk", []).reduce(func(n, v): return n + maxf(0.0, float(v)), 0.0)


## Kekuatan regu yang sudah ada di tempat, dalam satuan kuat api per jam.
static func pemadaman(k: Dictionary) -> float:
	if not umum(k) or k.u < float(k.lapor) + 0.2:
		return 0.0
	var out: float = SELANG * k.tim.keys().filter(func(u): return u.begins_with("damkar") and k.tim[u].st == "tiba").size()
	return out + BARISAN * k.hadir.values().filter(func(h): return h[0] == "api" and int(h[1]) == 0).size()


static func _api(sim: Sim, k: Dictionary, dt: float, h: float) -> void:
	var s := sim.s
	match k.tahap:
		"asap":
			if k.u - float(k.t) >= 0.65:
				k.ttk[0] = 0.7
				_ganti(sim, k, "api")
		"api":
			var g := LAJU_API * clampf(0.7 + 0.3 * Musim.bahaya_api(s), 0.7, 1.6) - float({"hujan": 0.7, "deras": 5.0, "petir": 5.0}.get(s.weather, 0.0))
			if k.rusak >= 100.0:
				g = -3.0                                     # sudah tidak ada lagi yang bisa terbakar
			var sisa := pemadaman(k) * dt
			var urut := range(k.ttk.size())
			urut.sort_custom(func(a, b): return float(k.ttk[a]) < float(k.ttk[b]))
			var jumlah := 0.0
			for i in urut:
				if float(k.ttk[i]) <= 0.0:
					continue
				var v := minf(3.0, float(k.ttk[i]) + g * dt)
				var p := minf(sisa, maxf(0.0, v))
				sisa -= p
				k.ttk[i] = maxf(0.0, v - p)
				jumlah += k.ttk[i]
			k.rusak = minf(100.0, k.rusak + jumlah * dt * GOSONG)
			k.rambat = float(k.rambat) + dt
			if k.rambat >= RAMBAT and jumlah >= 0.8 and g > 0.0 and k.rusak < 100.0:
				k.rambat = 0.0
				var baru: int = k.ttk.find(-1.0)
				if baru >= 0:
					k.ttk[baru] = 0.5
			if jumlah <= 0.0:
				_padam(sim, k)
		"padam":
			if k.u - float(k.t) >= 0.7:
				for u in k.tim.keys():
					_pulangkan(k, u)
				if k.rusak < 3.0:
					_catat_jasa(sim, k)
					_usai(sim, k, "kecil")
				else:
					_ganti(sim, k, "periksa")
		"periksa":
			if k.u >= (floorf(float(k.t) / 24.0) + 1.0) * 24.0 + 12.0:                  # besok siang petugas selesai memeriksa sendiri
				usut(sim, k, -1)
		"pulih":
			if h >= 8.0 and h < 16.0:
				k.sisa = float(k.sisa) - 0.4 * dt
				if k.sisa <= 0.0:
					_pulih(sim, k)


static func _padam(sim: Sim, k: Dictionary) -> void:
	_ganti(sim, k, "padam")
	sim.s.bump("kebakaran")
	if k.jasa >= 2.0:
		var bintang := 3 if k.rusak < 14.0 else (2 if k.rusak < 40.0 else 1)
		var r := {"judul": Db.t("Api padam"), "ikon": "pemadam", "orang": k.hadir.keys()[0] if not k.hadir.is_empty() else penyidik(sim.s, k), "bintang": bintang,
			"pesan": Db.t("Hampir tidak ada yang hangus. Kamu datang di waktu yang tepat.") if bintang == 3 else (Db.t("Sebagian besar selamat. Terima kasih sudah ikut mengangkat ember.") if bintang == 2 else Db.t("Yang penting semua orang selamat. Sisanya kita bangun lagi.")),
			"hasil": Acara.hasil(sim, {"rep": {"warga": 2.0}}, bintang, "")}
		sim.gain_xp(20 + 10 * bintang)
		for o in k.hadir:
			Hubungan.tambah(sim.s, o, 1.2, 1.6)
			Hubungan.catat(sim.s, o, "bantu")
		Sosial.tentang_pemain(sim.s, "bantu", ["#" + lok(k).tempat], r.orang)
		sim.kabar.emit("kejadian", {"apa": "hasil", "id": k.id, "hasil": r})


## Penyebabnya ketemu. `i` = usul pemain, -1 kalau diputuskan warga sendiri.
static func usut(sim: Sim, k: Dictionary, i: int) -> void:
	var s := sim.s
	var b: Dictionary = Db.kejadian.sebab[k.sebab]
	var p: Dictionary = b.pilihan[maxi(i, 0)]
	k["putus"] = maxi(i, 0)
	if i >= 0:
		s.lapor["siaga"] = clampf(siaga(s) + float(p.get("siaga", 0)), 0.0, 100.0)
		s.lestari = clampf(s.lestari + float(p.get("lestari", 0)), 0.0, 100.0)
		if p.has("patuh"):
			Reputasi.add(s, "patuh", float(p.patuh))
		if p.has("relasi") and k.get("pelaku", "") != "":
			Hubungan.tambah(s, k.pelaku, float(p.relasi), float(p.relasi))
	k.sisa = maxf(1.5, 3.0 + k.rusak / 9.0 - float(p.get("pulih", 0)))
	k["total"] = k.sisa
	(s.lapor.get_or_add("kabar", []) as Array).append(Db.t("Penyebab kebakaran di %s: %s.") % [lok(k).nama, b.nama])
	_ganti(sim, k, "pulih")


static func _pulih(sim: Sim, k: Dictionary) -> void:
	_catat_jasa(sim, k)
	_usai(sim, k, "buka" if lok(k).has("tutup") else "hijau")


## Warga yang tadinya ragu ikut percaya kalau pemain banyak membantu.
static func _catat_jasa(sim: Sim, k: Dictionary) -> void:
	if k.jasa >= 3.0:
		Reputasi.add(sim.s, "warga", 1.5)


## Puntung atau bara dimatikan sebelum menjalar.
static func cegah(sim: Sim, k: Dictionary) -> void:
	if k.tahap != "asap":
		return
	var s := sim.s
	s.bump("cegah")
	s.lapor["siaga"] = clampf(siaga(s) + 4.0, 0.0, 100.0)
	Reputasi.add(s, "warga", 1.5)
	sim.gain_xp(20)
	k.jasa += 1.0
	_usai(sim, k, "asap")
	sim.after()


static func ember(s: GameState) -> int:
	return int(s.lapor.get("ember", 0))


static func isi_ember(s: GameState) -> void:
	s.lapor["ember"] = EMBER


## Satu ember air ke titik api ini. Kembali true kalau titiknya padam.
static func siram(sim: Sim, k: Dictionary, i: int) -> bool:
	var s := sim.s
	if ember(s) <= 0 or k.tahap != "api" or float(k.ttk[i]) <= 0.0:
		return false
	s.lapor["ember"] = ember(s) - 1
	s.energy = maxf(0.0, s.energy - 1.0)
	return _tekan(sim, k, i, 1.05)


static func _tekan(sim: Sim, k: Dictionary, i: int, n: float) -> bool:
	k.ttk[i] = maxf(0.0, float(k.ttk[i]) - n)
	k.jasa += 0.5
	if k.ttk[i] > 0.0:
		return false
	k.padamkan = int(k.padamkan) + 1
	if nyala(k) == 0:
		_padam(sim, k)
	return true


## APAR memadamkan semua titik di dekatnya sekaligus. Kembali jumlah titik yang kena.
static func apar(sim: Sim, k: Dictionary, at: Vector2) -> int:
	if k.tahap != "api" or not sim.s.bag.take("apar", 1):
		return 0
	var n := 0
	for i in k.ttk.size():
		if k.tahap == "api" and float(k.ttk[i]) > 0.0 and _v(lok(k).titik[i]).distance_to(at) < 92.0:
			n += 1
			_tekan(sim, k, i, 2.4)
	return n


## Ajak orang yang kebingungan ke titik kumpul.
static func ajak(sim: Sim, k: Dictionary, o: String) -> void:
	if o in k.evak:
		return
	k.evak.append(o)
	k.jasa += 0.7
	Hubungan.tambah(sim.s, o, 2.5, 3.0)
	Hubungan.catat(sim.s, o, "bantu")
	sim.s.bump("evakuasi")


## Orang yang masih bertahan di dekat api.
static func panik(k: Dictionary) -> Array:
	if k.jenis != "api" or k.tahap != "api":
		return []
	return k.hadir.keys().filter(func(o): return not o in k.evak and jenis(k).peran[k.hadir[o][0]][int(k.hadir[o][1])].has("panik"))


## Sumbangan untuk membangun lagi. Kembali alasan gagal atau "".
static func sumbang(sim: Sim, k: Dictionary, n: int) -> String:
	if k.tahap != "pulih":
		return Db.t("Belum waktunya. Penyebabnya masih dicari.")
	if not Economy.pay(sim.s, n, "Sumbangan"):
		return Db.t("Uang belum cukup")
	k.sisa = float(k.sisa) - n / 25000.0
	k.jasa += 1.0
	Reputasi.add(sim.s, "warga", n / 40000.0)
	sim.after()
	return ""


# ---------------------------------------------------------------- kecelakaan
static func _laka(sim: Sim, k: Dictionary) -> void:
	var lama: float = k.u - float(k.t)
	match k.tahap:
		"baru":
			if umum(k) and regu(sim.s, k).is_empty() and k.u - float(k.lapor) > 1.0:
				_ganti(sim, k, "tangani")
		"tangani":
			if lama >= (0.55 if "baru" in k.bantu else 0.8):
				for u in k.tim.keys():
					if u.begins_with("ambulans"):
						_pulangkan(k, u, k.korban)
				_ganti(sim, k, "bersih")
		"bersih":
			if lama >= 0.9 or "bersih" in k.bantu:
				for u in k.tim.keys():
					_pulangkan(k, u)
				_ganti(sim, k, "rawat")
		"rawat":
			if lama >= (14.0 if "baru" in k.bantu else 24.0) * Cerita.pengali(sim.s, "rawat"):  # stok darah yang cukup mempercepat pulang
				_catat_jasa(sim, k)
				_usai(sim, k, "pulang")


## Orang yang sedang dirawat di tempat ini karena kecelakaan.
static func pasien(s: GameState, tempat: String) -> Dictionary:
	for k in s.kejadian:
		if k.jenis == "laka" and k.tahap in ["bersih", "rawat"] and rawat(k) == tempat:
			return k
	return {}


static func jenguk(sim: Sim, k: Dictionary, bawa := "") -> String:
	var s := sim.s
	if int(k.get("jenguk", 0)) == s.day:
		return Db.t("Kamu sudah menjenguk hari ini. Biarkan ia istirahat.")
	if bawa != "" and not s.bag.take(bawa, 1):
		return Db.t("Barangnya tidak ada di tas.")
	k["jenguk"] = s.day
	Hubungan.tambah(s, k.korban, 3.0 if bawa == "" else 6.0, 3.0)
	Hubungan.catat(s, k.korban, "bantu")
	s.bump("jenguk")
	sim.after()
	return ""


# ---------------------------------------------------------------- jalan rusak
static func _jalan(sim: Sim, k: Dictionary, dt: float, h: float) -> void:
	if k.sisa <= 0.0:
		sim.s.events = sim.s.events.filter(func(e): return e.id != "jalan_rusak")
		_catat_jasa(sim, k)
		_usai(sim, k, "tambal")
		return
	match k.tahap:
		"rusak":
			if umum(k) and floorf(k.u / 24.0) > floorf(float(k.t0) / 24.0) and h >= 7.5 and h < 15.0:
				_ganti(sim, k, "kerja")
		"kerja":
			if h >= 7.5 and h < 16.0 and not sim.s.weather in ["deras", "petir"]:
				k.sisa = float(k.sisa) - 0.32 * dt * Acara.efek(sim.s, "tambal")


## Pohon tumbang dan longsoran: yang di dekatnya segera turun tangan, tetapi tidak ada yang mengeruk tebing saat hujan deras.
static func _halangan(sim: Sim, k: Dictionary, dt: float, h: float) -> void:
	var longsor: bool = k.jenis == "longsor"
	if k.sisa <= 0.0:
		_catat_jasa(sim, k)
		_usai(sim, k, "keruk" if longsor else "angkat")
	elif h < (7.0 if longsor else 6.0) or h >= (17.0 if longsor else 18.5) or sim.s.weather in ["deras", "petir"]:
		return
	elif k.tahap == "kerja":
		k.sisa = float(k.sisa) - (0.3 if longsor else 0.55) * dt
	elif umum(k) and k.u - float(k.lapor) >= (1.6 if longsor else 0.7):
		_ganti(sim, k, "kerja")


# ---------------------------------------------------------------- listrik padam
static func _listrik(sim: Sim, k: Dictionary, dt: float, h: float) -> void:
	match k.tahap:
		"putus":
			if umum(k) and k.u - float(k.lapor) >= (1.4 if "putus" in k.bantu else 2.4) and h >= 6.0 and h < 19.0:
				_ganti(sim, k, "kerja")
		"kerja":
			k.sisa = float(k.sisa) - dt
			if k.sisa <= 0.0:
				_catat_jasa(sim, k)
				_usai(sim, k, "nyala")


## Lampu di titik ini padam karena kabel putus.
static func gelap(s: GameState, p: Vector2) -> bool:
	for k in s.kejadian:
		if k.jenis == "listrik" and not k.has("usai"):
			var g: Array = lok(k).gelap
			if Rect2(g[0], g[1], g[2], g[3]).has_point(p):
				return true
	return false


# ---------------------------------------------------------------- banjir
## Tinggi air 0..1 di daerah banjir.
static func air(k: Dictionary) -> float:
	var lama: float = k.u - float(k.t)
	match k.tahap:
		"naik": return clampf(lama / 2.5, 0.0, 1.0)
		"genang": return 1.0
		"surut": return clampf(1.0 - lama / 4.0, 0.0, 1.0)
	return 0.0


static func _banjir(sim: Sim, k: Dictionary, dt: float, h: float) -> void:
	var s := sim.s
	var lama: float = k.u - float(k.t)
	match k.tahap:
		"siaga":
			if lama >= 2.0: _ganti(sim, k, "naik")
		"naik":
			if lama >= 2.5: _ganti(sim, k, "genang")
		"genang":
			var tahan := 9.0 * float(karena(k).get("lama", 1.0)) - (3.0 if "siaga" in k.bantu or "naik" in k.bantu else 0.0) - (2.5 if s.day - int(s.acara.get("bersih", -99)) <= 8 else 0.0)
			if lama >= tahan and not s.weather in ["deras", "petir"] or lama > 30.0:
				_ganti(sim, k, "surut")
		"surut":
			if lama >= 4.0:
				k.sisa = 7.0
				k["total"] = 7.0
				s.events = s.events.filter(func(e): return e.id != "banjir")
				_ganti(sim, k, "lumpur")
		"lumpur":
			if h >= 6.5 and h < 16.0:
				k.sisa = float(k.sisa) - 0.75 * dt
			if k.sisa <= 0.0:
				_catat_jasa(sim, k)
				_usai(sim, k, "bersih")


## Dalamnya genangan di titik ini, 0..1.
static func genangan(s: GameState, p: Vector2) -> float:
	for k in s.kejadian:
		if k.jenis == "banjir":
			var a: Array = lok(k).luas
			if Rect2(a[0], a[1], a[2], a[3]).has_point(p):
				return air(k)
	return 0.0


# ---------------------------------------------------------------- akibat pada tempat dan dunia
## Alasan tempat ini tutup karena kejadian, atau "".
static func tutup(s: GameState, id: String) -> String:
	for k in s.kejadian:
		if id in lok(k).get("tutup", []) and not k.has("usai") and not k.tahap in ["asap", "siaga"] and not (k.jenis == "api" and k.rusak < 3.0 and k.tahap != "api"):
			return Db.t("Tutup sementara karena kebakaran. Warga sedang memulihkannya.") if k.jenis == "api" else Db.t("Tutup sementara karena banjir.")
	return ""


## Pintu yang sedang tidak boleh didekati: bangunannya terbakar atau masih digenangi air.
static func terlarang(s: GameState, id: String) -> bool:
	return s.kejadian.any(func(k): return k.tahap in ["api", "padam", "naik", "genang"] and id in lok(k).get("tutup", []) and not k.has("usai"))


## Bangunan yang hangus, 0..1, untuk warna dindingnya.
static func hangus(s: GameState) -> Dictionary:
	var out := {}
	for k in s.kejadian:
		if k.jenis == "api" and k.rusak > 0.0 and lok(k).has("bangunan"):
			var n := clampf(k.rusak / 45.0, 0.0, 1.0) * (float(k.sisa) / maxf(0.1, float(k.get("total", 1.0))) if k.tahap == "pulih" else 1.0)
			for b in lok(k).bangunan:
				out[b] = clampf(n, 0.0, 1.0)
	return out


## Perlengkapan yang terlihat di lokasi: [{id, gbr, at, padat}].
static func benda(s: GameState) -> Array:
	var out := []
	for k in s.kejadian:
		if k.has("usai"):
			continue
		var l := lok(k)
		match k.jenis:
			"api": _benda_api(out, k, l)
			"laka": _benda_laka(out, k, l)
			"jalan": _benda_jalan(out, k, l)
			"listrik": _benda_listrik(out, k, l)
			"banjir": _benda_banjir(out, k, l)
			"tumbang", "longsor": _benda_halangan(out, k, l)
	return out


static func _taruh(out: Array, k: Dictionary, nama_: String, gbr: String, at: Vector2, padat := Vector2.ZERO) -> void:
	out.append({"id": "%s:%s" % [k.id, nama_], "gbr": gbr, "at": at, "padat": padat})


static func _benda_api(out: Array, k: Dictionary, l: Dictionary) -> void:
	if k.tahap == "asap":
		return
	var kena: Array = range(k.ttk.size()).filter(func(i): return float(k.ttk[i]) >= 0.0)
	if k.tahap in ["api", "padam"]:
		_taruh(out, k, "drum", "drum", _v(l.air), Vector2(14, 7))
		_taruh(out, k, "ember", "ember", _v(l.air) + Vector2(26, 6))
	for i in kena:
		var v := float(k.ttk[i])
		if v > 0.0:
			_taruh(out, k, "api%d" % i, "api_besar" if v >= 1.7 else "api", _v(l.titik[i]), Vector2(24, 9))
	var sisa: int = kena.size()
	if k.tahap == "pulih":
		sisa = ceili(kena.size() * clampf(float(k.sisa) / maxf(0.1, float(k.get("total", 1.0))), 0.0, 1.0))
	if k.rusak >= 3.0 or k.tahap == "api":
		for j in sisa:
			if k.ttk[kena[j]] <= 0.0:
				_taruh(out, k, "gosong%d" % kena[j], "gosong", _v(l.titik[kena[j]]) + Vector2(0, 6))
	if k.tahap in ["padam", "periksa"]:
		for i in [0, 3, 5]:
			if i < l.titik.size():
				_taruh(out, k, "garis%d" % i, "garis_polisi", _v(l.titik[i]) + Vector2(0, 30), Vector2(34, 5))
	if k.tahap == "pulih":
		_taruh(out, k, "bata", "bata1", _v(l.kerja) + Vector2(62, 4), Vector2(56, 12))
		_taruh(out, k, "papan", "papan_proyek", _v(l.kerja) + Vector2(-70, 6), Vector2(54, 6))


static func _benda_laka(out: Array, k: Dictionary, l: Dictionary) -> void:
	if k.tahap in ["baru", "tangani"]:
		_taruh(out, k, "motor", "motor_rebah", _v(l.pusat), Vector2(40, 14))
		_taruh(out, k, "peti", "peti", _v(l.pusat) + Vector2(-34, 16), Vector2(24, 10))
	elif k.tahap == "bersih":
		_taruh(out, k, "motor", "motor_rebah", _v(l.pusat) + Vector2(10, 40), Vector2(40, 14))
	if k.tahap in ["tangani", "bersih"] or k.tahap == "baru" and k.has("aman"):
		for i in l.tanda.size():
			_taruh(out, k, "kerucut%d" % i, "kerucut", _v(l.tanda[i]), Vector2(9, 5))


static func _benda_jalan(out: Array, k: Dictionary, l: Dictionary) -> void:
	for i in l.titik.size():
		if i < ceili(float(k.sisa) * 1.5):
			_taruh(out, k, "lubang%d" % i, "lubang_jalan", _v(l.titik[i]))
	_taruh(out, k, "batu", "bata", _v(l.air), Vector2(30, 12))
	if k.tahap == "kerja" or k.has("aman"):
		for i in 2:
			_taruh(out, k, "kerucut%d" % i, "kerucut", _v(l.tanda[i]), Vector2(9, 5))
	if k.tahap == "kerja":
		_taruh(out, k, "papan", "papan_proyek", _v(l.air) + Vector2(70, 2), Vector2(54, 6))


static func _benda_halangan(out: Array, k: Dictionary, l: Dictionary) -> void:
	var longsor: bool = k.jenis == "longsor"
	_taruh(out, k, "halang", "longsor" if longsor else "pohon_tumbang", _v(l.pusat), Vector2(70, 12) if longsor else Vector2(92, 10))
	if longsor:
		_taruh(out, k, "karung", "karung_pasir", _v(l.air), Vector2(60, 10))
	if k.tahap == "kerja" or k.has("aman"):
		for i in 2:
			_taruh(out, k, "kerucut%d" % i, "kerucut", _v(l.tanda[i]), Vector2(9, 5))


static func _benda_listrik(out: Array, k: Dictionary, l: Dictionary) -> void:
	_taruh(out, k, "tiang", "tiang_tumbang", _v(l.pusat), Vector2(84, 10))
	if k.tahap == "putus" or k.sisa > 1.3:
		_taruh(out, k, "pohon", "pohon_tumbang", _v(l.pusat) + Vector2(16, -16), Vector2(56, 10))
	if k.tahap == "kerja" or k.has("aman"):
		for i in l.jauh.size():
			_taruh(out, k, "garis%d" % i, "garis_polisi" if i < 2 else "kerucut", _v(l.jauh[i]), Vector2(30 if i < 2 else 9, 5))


static func _benda_banjir(out: Array, k: Dictionary, l: Dictionary) -> void:
	var tumpuk: int = {"siaga": 3, "naik": 5, "genang": 5, "surut": 3}.get(k.tahap, 0)
	if "siaga" in k.bantu or "naik" in k.bantu:
		tumpuk = l.tepi.size() if k.tahap != "lumpur" else 0
	for i in mini(tumpuk, l.tepi.size()):
		_taruh(out, k, "karung%d" % i, "karung_pasir", _v(l.tepi[i]) + Vector2(0, 12), Vector2(60, 10))
	if k.tahap in ["siaga", "naik"]:
		_taruh(out, k, "tumpukan", "karung_pasir", _v(l.air), Vector2(60, 10))
	if k.tahap in ["naik", "genang", "surut"]:
		for i in 2:
			_taruh(out, k, "tenda%d" % i, "tenda_darurat", _v(l.kumpul) + Vector2(-60 + i * 84, -26), Vector2(66, 12))
		_taruh(out, k, "dapur", "meja_hidang", _v(l.dapur), Vector2(58, 10))
	if k.tahap == "lumpur":
		for i in l.titik.size():
			if i < ceili(float(k.sisa)):
				_taruh(out, k, "lumpur%d" % i, "genangan%d" % (i % 2), _v(l.titik[i]))
				out[-1]["warna"] = "b0764a"


# ---------------------------------------------------------------- pemain membantu
## Bantuan yang ditawarkan di tahap ini, atau {}.
static func bantuan(k: Dictionary) -> Dictionary:
	return jenis(k).get("bantu", {}).get(k.tahap, {})


## Alasan belum bisa membantu, atau "".
static func bisa_bantu(s: GameState, k: Dictionary) -> String:
	var b := bantuan(k)
	if b.is_empty():
		return Db.t("Untuk sekarang, cukup beri ruang bagi petugas.")
	if Tugas.ada(s):
		return Db.t("Selesaikan dulu pekerjaan yang sedang berjalan.")
	if _cap(s, k) in k.bantu:
		return Db.t("Bagianmu hari ini sudah selesai. Yang lain melanjutkan.")
	if b.has("jam") and (s.hour < b.jam[0] or s.hour >= b.jam[1]):
		return Db.t("Dilanjutkan pukul %s sampai %s.") % [Fmt.clock(b.jam[0]), Fmt.clock(b.jam[1])]
	if k.tahap == "periksa" and floorf(sekarang(s) / 24.0) <= floorf(float(k.t) / 24.0):
		return Db.t("Petugas memeriksa besok pagi, sesudah lokasinya dingin.")
	if s.energy < float(b.energi):
		return Db.t("Perlu energi %d") % int(b.energi)
	return ""


## Pekerjaan pemulihan boleh diulang keesokan harinya, bantuan darurat cukup sekali.
static func _cap(s: GameState, k: Dictionary) -> String:
	return "%s:%d" % [k.tahap, s.day] if k.tahap in ["pulih", "lumpur", "rusak", "kerja"] else k.tahap


static func bantu(sim: Sim, k: Dictionary) -> String:
	var s := sim.s
	var why := bisa_bantu(s, k)
	if why != "":
		return why
	var b := bantuan(k)
	var isi := _isi(k)
	var langkah: Array = _sebab(s, k) if b.langkah is String else _siap(lok(k), b.langkah.duplicate(true), k)
	for l in langkah:
		l.teks = (l.teks as String).format(isi)
		if l.has("kata"): l.kata = l.kata.map(func(t): return (t as String).format(isi))
		for p in l.get("pilihan", []): p.teks = (p.teks as String).format(isi)
	return Tugas.buat(sim, "kejadian:%s:%s" % [k.id, k.tahap], b.judul, jenis(k).ikon, Kerja.langkah(s, langkah, hash("%s%s%d" % [k.id, k.tahap, s.day])))


## Penanda "=titik", "=air", dan sebangsanya diganti letak di lokasi ini.
static func _siap(l: Dictionary, langkah: Array, k: Dictionary) -> Array:
	var xy := func(a: Array) -> String: return "@%d,%d" % [int(a[0]), int(a[1])]
	var ganti := func(x: Variant) -> Variant:
		if not x is String or not x.begins_with("="):
			return x
		var n: String = x.substr(1)
		match n:
			"korban": return "@%d,%d" % [int(l.pusat[0]) + 26, int(l.pusat[1]) + 52]
			"genset": return l.genset
			"titik0": return xy.call(l.titik[0])
			"tepi0": return "@%d,%d" % [int(l.tepi[0][0]), int(l.tepi[0][1]) + 26]
		return l[n].map(func(e): return xy.call(e)) if l[n][0] is Array else xy.call(l[n])
	for e in langkah:
		for f in ["di", "dari", "ke"]:
			if e.has(f):
				e[f] = ganti.call(e[f])
		if e.get("orang", "") == "=saksi":
			e.orang = k.saksi
	return langkah


## Penyelidikan: periksa tiga sudut, lalu bicarakan temuannya dengan petugas.
static func _sebab(s: GameState, k: Dictionary) -> Array:
	var l := lok(k)
	var b: Dictionary = Db.kejadian.sebab[k.sebab]
	var di := []
	for i in 3:
		di.append("@%d,%d" % [int(l.titik[i * 2][0]), int(l.titik[i * 2][1]) + 22])
	return [{"k": "cari", "teks": Db.t("Periksa bekas kebakaran bersama petugas"), "ikon": "periksa", "di": di, "nama": l.bukti, "petunjuk": ["", "", ""], "dapat": b.bukti, "kosong": [Db.t("Hanya abu. Cari di tempat lain."), Db.t("Hangus merata, bukan dari sini asalnya.")], "anim": "ambil", "detik": 1.1, "suara": "tabur"},
		{"k": "temui", "teks": Db.t("Bicarakan temuannya dengan %s") % Db.orang(penyidik(s, k)).nama, "ikon": "bicara", "orang": penyidik(s, k), "kata": b.kata.map(func(t): return t.format(_isi(k))), "pilihan": b.pilihan.map(func(p): return {"teks": p.teks, "jawab": p.jawab.format(_isi(k)), "nilai": p.nilai, "hasil": {}})}]


## Bantuan pemain selesai. Kembali isi halaman hasilnya.
static func selesai(sim: Sim, id: String, tahap_: String, nilai: float) -> Dictionary:
	var s := sim.s
	var k := ambil(s, id)
	if k.is_empty():
		return {}
	var b: Dictionary = jenis(k).bantu[tahap_]
	var bintang := Kerja.bintang(nilai)
	k.bantu.append(_cap(s, k) if k.tahap == tahap_ else tahap_)
	k.jasa += 1.5
	var out := {"judul": b.judul, "ikon": jenis(k).ikon, "orang": _pengucap(s, k), "bintang": bintang, "pesan": (b.kesan[clampi(bintang - 1, 0, 2)] as String).format(_isi(k)), "hasil": Acara.hasil(sim, {"rep": {"warga": 1.4}}, bintang, "")}
	sim.gain_xp(int(b.xp) * (1 + bintang) / 2)
	s.bump("bantu_kejadian")
	for o in k.hadir:
		if not _anak(o):
			Hubungan.tambah(s, o, 0.5 * bintang, 0.6 * bintang)
	match [k.jenis, tahap_]:
		["laka", "baru"]:
			Hubungan.tambah(s, k.korban, 4.0, 6.0)
			Hubungan.catat(s, k.korban, "bantu")
		["api", "periksa"]:
			if k.tahap == "periksa":
				usut(sim, k, int(k.get("usul", 0)))
	if b.has("maju") and k.tahap == tahap_:
		k.sisa = maxf(0.0, float(k.sisa) - float(b.maju) * (0.6 + 0.2 * bintang))
		if k.jenis == "api" and k.tahap == "pulih" and k.sisa <= 0.0:
			_pulih(sim, k)
	sim.after()
	return out


static func _pengucap(s: GameState, k: Dictionary) -> String:
	for o in k.hadir:
		if not _anak(o) and o != k.get("korban", ""):
			return o
	return penyidik(s, k)


## Langkah bantuan yang baru dikerjakan langsung terlihat di lokasi: tanda terpasang, usul dicatat.
static func langkah_usai(s: GameState, id: String, i: int, pilih := -1) -> void:
	var k := ambil(s, id)
	if k.is_empty():
		return
	if pilih >= 0:
		k["usul"] = pilih
	elif i == 0:
		k["aman"] = true


# ---------------------------------------------------------------- papan keterangan
## Yang perlu diketahui pemain sekarang: [[teks, selesai], ...] untuk papan misi dan halaman kejadian.
static func papan(s: GameState, k: Dictionary) -> Array:
	var out := []
	if not umum(k) and k.jenis != "banjir":
		out.append([Db.t("Lapor %s") % jenis(k).nomor if k.tahap != "asap" else Db.t("Cari sumber asapnya"), false])
	if k.jenis == "api" and k.tahap == "api":
		out.append([Db.t("Titik api tersisa: %d") % nyala(k), false])
		out.append([Db.t("Ember terisi %d dari %d") % [ember(s), EMBER] if ember(s) > 0 else Db.t("Isi ember di drum air"), false])
		var p := panik(k)
		if not p.is_empty():
			out.append([Db.t("Ajak %s menjauh") % Db.orang(p[0]).nama, false])
	elif umum(k):
		out.append([jenis(k).tahap[k.tahap].nama, false])
	for u in k.tim:
		var e: Dictionary = k.tim[u]
		if e.st in ["siap", "jalan"]:
			out.append([Db.t("%s tiba sekitar %s") % [Db.t(NAMA_TIM[u]), Fmt.clock(fmod(float(e.eta), 24.0))], false])
		elif e.st == "tiba" and k.tahap in ["api", "tangani"]:
			out.append([Db.t("%s sudah di lokasi") % Db.t(NAMA_TIM[u]), true])
	return out


const NAMA_TIM := {"damkar": "Mobil pemadam", "damkar2": "Mobil pemadam kedua", "ambulans": "Ambulans rumah sakit", "ambulans_desa": "Ambulans puskesmas", "polisi": "Mobil polisi"}


## Kejadian terdekat yang sedang perlu perhatian, untuk papan di layar.
static func di_dekat(s: GameState, p: Vector2, jauh := 620.0) -> Dictionary:
	var best := {}
	for k in s.kejadian:
		if k.has("usai") or k.tahap in ["periksa", "rawat"] or not umum(k) and p.distance_to(pusat(k)) > 380.0:
			continue
		var d := p.distance_to(pusat(k))
		if d < jauh * (1.0 if gawat(k) or k.tahap in ["padam", "tangani", "siaga"] else 0.55):
			jauh = d
			best = k
	return best


# ---------------------------------------------------------------- hari baru
## Kabar pagi tentang kejadian yang belum selesai, lalu rencana hari ini.
static func hari(sim: Sim) -> Array:
	var s := sim.s
	var out: Array = s.lapor.get("kabar", []).map(func(e): return teks_akhir(e) if e is Dictionary else e)
	s.lapor["kabar"] = []
	for k in s.kejadian:
		if not k.has("usai") and umum(k):
			out.append("%s: %s" % [nama(k), teks(k)])
	s.lapor["siaga"] = maxf(0.0, siaga(s) - 2.0)
	if not _luapan(sim, out):
		_rencana(sim)
	return out


## Banjir datang dari sungai: hujan berhari-hari menaikkan mukanya, dan di atas ambang ini airnya bisa masuk ke pasar atau kampung nelayan.
## Sempadan yang ditanami menahan sampai separuh peluangnya.
static func peluang_banjir(s: GameState) -> float:
	if not WeatherLogic.is_wet(s.weather):
		return 0.0
	return clampf((s.sungai - LUAP) * 5.0, 0.0, 0.6) * (1.0 - 0.5 * clampf(s.bank.size() / 12.0, 0.0, 1.0))


static func _luapan(sim: Sim, out: Array) -> bool:
	var s := sim.s
	if s.day < 12 or s.sungai < LUAP or s.day - int(s.lapor.get("banjir", -99)) < 15 or absi(s.day - Kunjungan.hari_ke(s)) <= 1 or s.kejadian.any(func(k): return k.jenis in BESAR and not k.tahap in TENANG):
		return false
	if sim.rng.randf() >= peluang_banjir(s):
		if s.day - int(s.lapor.get("awas_air", -99)) >= 4:
			s.lapor["awas_air"] = s.day
			out.append(Db.t("Air sungai tinggi. Kalau hujan terus, Pasar Sotek dan kampung nelayan bisa tergenang."))
		return false
	s.lapor["banjir"] = s.day
	s.lapor["terakhir"] = s.day
	var e := Db.get_def("event", "banjir")
	if e.banjir.any(func(x): return s.parcels.has(x)) and not s.events.any(func(x): return x.id == "banjir"):
		sim._start_event(e)                            # kebun pemain di tepi sungai ikut terendam
		s.events[-1].sisa = int(s.events[-1].sisa) + 1      # sisanya dikurangi lagi pagi ini juga
	else:
		dari_peristiwa(sim, "banjir")
	return true


## Pilih kejadian untuk hari ini. Jarang: paling cepat tiga hari sekali, dan tidak pernah dua yang gawat bersamaan.
static func _rencana(sim: Sim) -> void:
	var s := sim.s
	s.lapor.erase("rencana")
	if s.day < 4 or s.day - int(s.lapor.get("terakhir", 0)) < 3 or s.kejadian.any(func(k): return k.jenis in BESAR and not k.tahap in TENANG):
		return
	if sim.rng.randf() > 0.45 + 0.12 * (s.day - int(s.lapor.get("terakhir", 0)) - 3):
		return
	var bobot := {"api": 3.0 * Musim.bahaya_api(s) * (1.0 - siaga(s) / 130.0), "laka": (3.6 if WeatherLogic.is_wet(s.weather) else 2.4) * (1.5 if ada(s, "jalan") else 1.0), "listrik": 4.0 if s.weather in ["angin", "petir", "deras"] else 1.0, "jalan": (1.6 if s.basah > 0.5 else 0.6) * Acara.efek(s, "rusak") * Cerita.pengali(s, "rusak")}
	bobot["tumbang"] = {"angin": 5.0, "petir": 4.0, "deras": 3.0}.get(s.weather, 0.3)
	bobot["longsor"] = 4.5 * (s.basah - 0.45) if s.basah > 0.55 and WeatherLogic.is_wet(s.weather) else 0.0
	for x in Db.kejadian.karena:                           # penyebab yang sudah diwaspadai menurunkan peluangnya
		if bobot.has(x) and Db.kejadian.karena[x].any(func(c): return waspada(s, c.id)):
			bobot[x] *= 0.75
	var j := _pilih(sim.rng, bobot)
	var timur := Tempat.timur(s.player_pos)
	if s.flags.get("jembatan", false) and sim.rng.randf() < 0.4:
		timur = not timur
	var calon: Array = Db.kejadian.lokasi.filter(func(l): return l.jenis == j and l.sisi == ("timur" if timur else "barat") and l.id != s.lapor.get("tmp", "") and not (l.has("kering") and (WeatherLogic.is_wet(s.weather) or s.gersang < 0.35)))
	if calon.is_empty() or ada(s, j):
		return
	var l: Dictionary = calon[sim.rng.randi() % calon.size()]
	var jam_: Array = l.get("jam", [7.5, 17.0])
	for coba in 6:
		var t := snappedf(sim.rng.randf_range(maxf(7.5, jam_[0]), jam_[1]), 0.05)
		if not _bentrok(s, l, t):
			s.lapor["rencana"] = {"jenis": j, "di": l.id, "jam": t, "hari": s.day}
			s.lapor["terakhir"] = s.day
			return


static func _pilih(rng: RandomNumberGenerator, bobot: Dictionary) -> String:
	var n := 0.0
	for j in bobot:
		n += bobot[j]
	var r := rng.randf() * n
	for j in bobot:
		r -= bobot[j]
		if r <= 0.0:
			return j
	return bobot.keys()[0]


## Ada acara warga di dekat sana pada jam yang sama.
static func _bentrok(s: GameState, l: Dictionary, t: float) -> bool:
	return Acara.hari_ini(s).any(func(id):
		var a := Acara.def(id)
		return Acara.pusat(a).distance_to(_v(l.pusat)) < 900.0 and t > a.jam[0] - 2.5 and t < a.jam[1] + 0.5)


## Kejadian yang lahir dari cuaca dan peristiwa ekonomi: jalan rusak dan banjir.
static func dari_peristiwa(sim: Sim, id: String) -> void:
	var j: String = {"jalan_rusak": "jalan", "banjir": "banjir"}.get(id, "")
	if j == "" or ada(sim.s, j):
		return
	var timur := Tempat.timur(sim.s.player_pos)
	if j == "banjir" and sim.s.flags.get("jembatan", false) and sim.rng.randf() < 0.35:
		timur = not timur
	var calon: Array = Db.kejadian.lokasi.filter(func(l): return l.jenis == j and l.sisi == ("timur" if timur else "barat"))
	if not calon.is_empty():
		mulai(sim, j, calon[sim.rng.randi() % calon.size()].id)


## Simpanan memuat kejadian yang lokasinya masih ada.
static func sah(k: Variant) -> bool:
	return k is Dictionary and Db.has_def("lokasi", str(k.get("di", ""))) and Db.kejadian.jenis.has(k.get("jenis", "")) and jenis(k).tahap.has(k.get("tahap", "")) and k.get("tim") is Dictionary and k.get("hadir") is Dictionary
