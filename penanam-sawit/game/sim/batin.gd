class_name Batin
extends RefCounted
## Isi hati setiap warga: sifat dan cita-cita yang tetap, kebutuhan yang naik turun, perasaan yang datang dan reda, serta ingatan.
## Setiap seperempat jam seseorang menimbang keinginannya (utility AI): makan, minum, beristirahat, mencari teman, menenangkan diri,
## atau meneruskan pekerjaannya. Yang menang menjadi `mau`, dan NpcLogic.plan menjalankannya sampai selesai.
##
## `s.batin[id]` = {l lapar, h haus, c capek, b bosan (0..100), e perasaan, k kuatnya 0..1, u reda pada jam ini, j kesal kepada pemain,
##   t jam terakhir berpikir, m: [tempat, kegiatan, sampai, alasan, rujukan], i: [[hari, macam, rujukan]], a: acara yang sedang dihadiri}

const JEDA := 0.25                 ## jam antara dua kali berpikir
const JANGKAU := 950.0             ## sejauh ini orang mau berjalan demi keinginannya
const LAJU := 2080.0               ## pixel berjalan kaki dalam satu jam permainan
const IKAT := 0.36                 ## daya tarik pekerjaan bagi orang yang paling santai
const INGAT_MAKS := 6
const TETAP := ["murid_sd", "murid_smp", "murid_sma", "guru", "satpam", "kantin", "mbg", "kopdes", "medis", "pedagang", "polisi", "damkar", "sopir", "toko", "ronda", "tamu"]     ## tidak meninggalkan tempatnya: makan bekal
const ANTRE := ["puskesmas", "rumah_sakit"]                 ## yang menunggu diperiksa tidak pergi karena bosan: ia mengobrol di tempat
const PERINTAH := {"bantu": "bantu", "misi": "bantu", "janji": "bantu", "ingkar": "ingkar", "kecewa": "ingkar", "tinggal": "ingkar"}

static var _giliran := 0
static var _sisa := 0.0
static var _teman := {}            ## id -> [hari, sahabat]; mencarinya menghitung semua orang


# ---------------------------------------------------------------- yang tidak berubah
static func _acak(id: String, garam: String) -> float:
	return float(absi((id + "~" + garam).hash()) % 1000) / 1000.0


static func _dasar(id: String) -> Dictionary:
	return Db.batin.orang.get(id, Db.batin.gaya.get(NpcLogic.gaya(Db.orang(id)), Db.batin.gaya.petani))


## Sifat 0..1: ramah, ceria, marah, takut, rajin, usil.
static func sifat(id: String, k: String) -> float:
	var d := _dasar(id)
	var tepat: bool = Db.batin.orang.has(id) and d.sifat.has(k)
	return clampf(float(d.sifat.get(k, 0.5 if k != "marah" else 0.35)) + (0.0 if tepat else (_acak(id, k) - 0.5) * 0.44), 0.0, 1.0)


static func umur(id: String) -> int:
	var u: Variant = _dasar(id).umur
	return int(u) if not u is Array else int(u[0]) + int(_acak(id, "umur") * (int(u[1]) - int(u[0]) + 1))


static func _pilih(id: String, k: String) -> String:
	var v: Variant = _dasar(id)[k]
	return Db.t(v if v is String else v[int(_acak(id, k) * v.size()) % v.size()])


## Dua sifat yang paling menonjol, dalam kata.
static func watak(id: String) -> Array:
	var l := []
	for k in Db.batin.sifat:
		var v := sifat(id, k) - (0.5 if k != "marah" else 0.35)
		l.append([absf(v), Db.batin.sifat[k][1 if v > 0.0 else 0]])
	l.sort_custom(func(a, b): return a[0] > b[0])
	return [l[0][1], l[1][1]]


## Orang yang tinggal serumah.
static func keluarga(id: String) -> Array:
	var r := Sosial.rumah_dari(id)
	if r == id or r in ["barak", "barak_riski", "apartemen", "sasana"]:
		return []
	return Sosial._semua().filter(func(d): return d.id != id and Sosial.rumah_dari(d.id) == r).map(func(d): return d.id)


static func profil(id: String) -> Dictionary:
	return {"umur": umur(id), "watak": watak(id), "hobi": _pilih(id, "hobi"), "benci": _pilih(id, "benci"), "cita": _pilih(id, "cita"), "uang": Db.batin.uang[_dasar(id).uang], "keluarga": keluarga(id)}


# ---------------------------------------------------------------- keadaan
static func isi(s: GameState, id: String) -> Dictionary:
	if not s.batin.has(id):
		s.batin[id] = {"l": 10.0 + roundf(_acak(id, "l") * 30.0), "h": roundf(_acak(id, "h") * 40.0), "c": roundf(_acak(id, "c") * 30.0), "b": roundf(_acak(id, "b") * 50.0), "e": "", "k": 0.0, "u": 0.0, "j": 0.0, "t": Kejadian.sekarang(s), "m": [], "i": []}
	return s.batin[id]


## Warga ini sedang sakit: beristirahat di rumah, atau berobat pada pagi pertamanya.
static func sakit(s: GameState, id: String) -> bool:
	return Kejadian.sekarang(s) < float(s.batin.get(id, {}).get("s", 0.0))


## Tokoh cerita dan tamu tidak ikut sakit, supaya tugas dan toko tetap berjalan.
static func jatuh_sakit(s: GameState, id: String, hari_ := 2) -> void:
	if not Db.get_def("npc", id).is_empty() or Db.orang(id).is_empty() or NpcLogic.gaya(Db.orang(id)) == "tamu":
		return
	isi(s, id)["s"] = float((s.day + hari_ - 1) * 24) + 20.0


## Hari pertamanya sakit, saat ia pergi berobat.
static func sakit_awal(s: GameState, id: String) -> bool:
	return float(s.batin.get(id, {}).get("s", 0.0)) - Kejadian.sekarang(s) > 24.0


## Sembuh lebih cepat sesudah dijenguk.
static func jenguk(s: GameState, id: String) -> void:
	isi(s, id)["s"] = minf(float(isi(s, id).get("s", 0.0)), float(s.day * 24) + 20.0)
	ingat(s, id, "hibur", "", 0.8)
	Hubungan.tambah(s, id, 4.0, 4.0)
	Hubungan.catat(s, id, "hibur")


static func rasa(s: GameState, id: String, e: String, kuat := 0.6, jam := -1.0) -> void:
	if Db.orang(id).is_empty() or NpcLogic.gaya(Db.orang(id)) == "tamu":
		return
	var x := isi(s, id)
	var now := Kejadian.sekarang(s)
	if x.e != "" and now < float(x.u) and float(x.k) > kuat + 0.15 and x.e != e:
		return                                         # perasaan yang lebih kuat belum reda
	x.e = e
	x.k = clampf(kuat, 0.0, 1.0)
	x.u = snappedf(now + (float(Db.batin.emosi[e].lama) if jam < 0.0 else jam) * (0.6 + kuat * 0.7), 0.01)


## Perasaan yang sedang berlaku, atau "".
static func emosi(s: GameState, id: String) -> String:
	var x: Dictionary = s.batin.get(id, {})
	return x.e if not x.is_empty() and x.e != "" and Kejadian.sekarang(s) < float(x.u) else ""


## Kebutuhan yang paling mendesak: lapar, haus, capek, bosan, atau "".
static func butuh(s: GameState, id: String) -> String:
	var x: Dictionary = s.batin.get(id, {})
	var top := 66.0
	var out := ""
	for e in [["lapar", "l"], ["haus", "h"], ["capek", "c"], ["bosan", "b"]]:
		if float(x.get(e[1], 0.0)) > top:
			top = x[e[1]]
			out = e[0]
	return out


## [nama, ikon] suasana hati sekarang.
static func suasana(s: GameState, id: String) -> Array:
	var e := emosi(s, id)
	if e != "":
		return [Db.batin.emosi[e].nama, Db.batin.emosi[e].ikon]
	var b := butuh(s, id)
	return [Db.batin.butuh[b].nama, Db.batin.butuh[b].ikon] if b != "" else [Db.t("Biasa saja"), "bicara"]


# ---------------------------------------------------------------- ingatan
static func ingat(s: GameState, id: String, macam: String, arg := "", kuat := 0.6) -> void:
	if Db.orang(id).is_empty() or NpcLogic.gaya(Db.orang(id)) == "tamu":
		return
	var x := isi(s, id)
	var l: Array = x.i
	for e in l:
		if e[1] == macam and e[2] == arg:
			l.erase(e)
			break
	l.append([s.day, macam, arg])
	if l.size() > INGAT_MAKS:
		l.pop_front()
	rasa(s, id, Db.batin.ingat[macam].emosi, kuat)


static func punya(s: GameState, id: String, macam: String) -> bool:
	return s.batin.get(id, {}).get("i", []).any(func(e): return e[1] == macam and s.day - int(e[0]) <= int(Db.batin.ingat[macam].lama))


## Kalimat yang lahir dari ingatannya, terbaru lebih dulu.
static func kenang(s: GameState, id: String) -> Array:
	var out := []
	for e in s.batin.get(id, {}).get("i", []):
		var m: Dictionary = Db.batin.ingat.get(e[1], {})
		if m.is_empty() or s.day - int(e[0]) > int(m.lama):
			continue
		out.push_front((m.ujar[int(e[0]) % m.ujar.size()] as String).format([Sosial.sebut(s, e[2])]))
	return out


## Kalimat menurut perasaan atau kebutuhan sekarang, atau "".
static func ujar(s: GameState, id: String) -> String:
	if Dunia.bisa_ucap(s, id):
		return Db.dunia.ultah.minta[absi(id.hash()) % Db.dunia.ultah.minta.size()]
	var e := emosi(s, id)
	var l: Array = Db.batin.emosi[e].ujar if e != "" else []
	if l.is_empty() and butuh(s, id) != "":
		l = Db.batin.butuh[butuh(s, id)].ujar
	return "" if l.is_empty() else l[(s.day + absi(id.hash()) + int(s.hour / 4.0)) % l.size()]


# ---------------------------------------------------------------- terhadap pemain
## Ditabrak pemain. Kembali {emosi, kata, jatuh}. Yang sabar memaklumi, yang cepat panas mengomel, dan yang diganggu terus menjauh.
static func tabrak(s: GameState, id: String, lari: bool, kendaraan := false) -> Dictionary:
	var x := isi(s, id)
	var kecil: bool = NpcLogic.gaya(Db.orang(id)) in NpcLogic.ANAK
	x.j = minf(10.0, float(x.j) + (2.0 if lari or kendaraan else 1.0))
	var panas := float(x.j) * (0.55 + sifat(id, "marah"))
	var out := {"emosi": "terkejut", "kata": "biasa", "jatuh": lari and _acak(id, str(s.day) + str(int(s.hour * 6.0))) < 0.35}
	if kendaraan:
		out.kata = "kendaraan"
		out.emosi = "takut" if sifat(id, "takut") > 0.6 else "marah"
	elif panas >= 3.4:
		out.kata = "marah" if not kecil else "anak"
		out.emosi = "marah" if not kecil else "sedih"
	elif kecil:
		out.kata = "anak"
	elif Hubungan.teman(s, id) >= 45.0:
		out.kata = "akrab"
		out.emosi = "tertawa"
	elif lari:
		out.kata = "lari"
		out.emosi = "tersinggung" if sifat(id, "marah") > 0.45 else "terkejut"
	if panas >= 3.4:
		ingat(s, id, "ganggu", "", 0.8)
		if Hubungan.kenal(s, id):
			Hubungan.tambah(s, id, -2.0, -2.5)
	elif lari and out.kata != "akrab":
		ingat(s, id, "tabrak")
	rasa(s, id, out.emosi, 0.5 + minf(0.4, panas * 0.1))
	return out


## Sedang tidak mau diajak bicara oleh pemain.
static func menolak(s: GameState, id: String) -> bool:
	return float(s.batin.get(id, {}).get("j", 0.0)) * (0.55 + sifat(id, "marah")) >= 3.4


## Meminta maaf. Yang cepat panas butuh waktu atau lebih dari sekali.
static func maaf(s: GameState, id: String) -> bool:
	var x := isi(s, id)
	x.j = float(x.j) - (4.0 - 2.4 * sifat(id, "marah"))
	if menolak(s, id):
		return false
	x.j = maxf(0.0, minf(float(x.j), 1.0))
	ingat(s, id, "maaf", "", 0.4)
	x.i = x.i.filter(func(e): return not e[1] in ["ganggu", "tabrak"])
	return true


static func bisa_dihibur(s: GameState, id: String) -> bool:
	return emosi(s, id) in ["sedih", "kecewa", "takut", "marah"] and not menolak(s, id)


static func hibur(s: GameState, id: String) -> void:
	ingat(s, id, "hibur", "", 0.7)
	isi(s, id).b = 0.0
	Hubungan.tambah(s, id, 3.0, 3.0)
	Hubungan.catat(s, id, "hibur")


# ---------------------------------------------------------------- keinginan
## Keinginan yang sedang dijalankan: [tempat atau "", kegiatan, sampai, alasan, rujukan], atau [].
static func mau(s: GameState, id: String) -> Array:
	var m: Array = s.batin.get(id, {}).get("m", [])
	return m if not m.is_empty() and Kejadian.sekarang(s) < float(m[2]) else []


## Mengapa ia berada di tempatnya sekarang, dalam kata.
static func alasan(s: GameState, id: String) -> String:
	var m := mau(s, id)
	var a: String = m[3] if not m.is_empty() else "kerja"
	return (Db.batin.alasan[a] as String).format([Sosial.sebut(s, m[4]) if not m.is_empty() else ""])


## Beberapa orang berpikir setiap saat, sehingga dalam seperempat jam semuanya sudah dapat giliran.
static func cicil(s: GameState, jam: float) -> void:
	var tokoh := Db.npcs.size()
	var semua: int = tokoh + Db.folk.orang.size()
	_sisa = minf(_sisa + jam / JEDA * semua, float(semua))
	var n := mini(int(_sisa), 24)
	_sisa -= n
	for i in n:
		_giliran = (_giliran + 1) % semua
		pikir(s, Db.npcs[_giliran] if _giliran < tokoh else Db.folk.orang[_giliran - tokoh], _giliran < tokoh)


## Bangun pagi: segar, sedikit lapar, dan kesalnya berkurang.
static func hari(s: GameState) -> void:
	for id in s.batin.keys():
		if Db.orang(id).is_empty():
			s.batin.erase(id)
			continue
		var x: Dictionary = s.batin[id]
		x.merge({"l": 25.0 + _acak(id, "p%d" % s.day) * 25.0, "h": 20.0, "c": 5.0, "b": minf(float(x.b), 40.0), "m": [], "j": maxf(0.0, float(x.j) - 3.0), "t": Kejadian.sekarang(s)}, true)
		x.i = x.i.filter(func(e): return Db.batin.ingat.has(e[1]) and s.day - int(e[0]) <= int(Db.batin.ingat[e[1]].lama))
		if x.has("s") and float(x.s) <= Kejadian.sekarang(s): x.erase("s")
	if s.day > 3:                                      # masuk angin sesudah hujan, atau memang gilirannya
		var peluang := 0.022 if s.weather_prev in ["deras", "petir", "hujan"] else 0.008
		for d in Db.folk.orang:
			if _acak(d.id, "s%d" % s.day) < peluang: jatuh_sakit(s, d.id)


static func pikir(s: GameState, d: Dictionary, tokoh: bool) -> void:
	var id: String = d.id
	var x := isi(s, id)
	var now := Kejadian.sekarang(s)
	var dt := clampf(now - float(x.t), 0.0, 3.0)
	x.t = snappedf(now, 0.01)
	var e := NpcLogic._entri(s, NpcLogic.jadwal(s, d, tokoh), s.hour)
	var at: String = NpcLogic.plan(s, d, tokoh)[0]
	_hadir(s, id, x, at)
	var rumah: bool = at.begins_with("pulang:")
	_berubah(s, id, x, dt, rumah, e[2] if e.size() > 2 else "")
	if x.e != "" and now >= float(x.u):
		x.e = ""
		x.k = 0.0
	if not x.m.is_empty():
		if now >= float(x.m[2]):
			x.m = []
		return
	if rumah or at.get_slice(":", 0) in ["acara", "tonton", "kejadian", "janji", "kendara", "patroli", "keliling"] or s.hour < 6.0 or s.hour > 20.0 or NpcLogic.gaya(d) == "tamu":
		return
	var pilihan := timbang(s, id, x)
	if pilihan != "kerja":
		_putuskan(s, d, x, pilihan, at)


static func _berubah(s: GameState, id: String, x: Dictionary, dt: float, rumah: bool, kegiatan: String) -> void:
	var rajin := sifat(id, "rajin")
	var panas := 1.8 if s.weather in ["kemarau", "cerah"] and s.hour > 10.0 and s.hour < 16.0 else 1.0
	var v := {"l": -45.0, "h": -70.0, "c": -13.0, "b": -4.0} if rumah else {"l": 7.5, "h": 9.0 * panas, "c": (6.0 if kegiatan in ["cangkul", "bawa", "kotak", "palu", "panen", "dorong"] else 4.0) * (1.25 - rajin * 0.4) * lerpf(1.0, panas, 0.4), "b": 9.0 * (1.35 - rajin * 0.6)}
	if not x.m.is_empty():
		match x.m[3]:
			"lapar", "bekal": v.merge({"l": -170.0, "h": -120.0}, true)
			"haus": v.h = -260.0
			"capek": v.c = -110.0
			"bosan", "ramai", "cerita": v.b = -130.0
	for k in v:
		x[k] = snappedf(clampf(float(x[k]) + v[k] * dt, 0.0, 100.0), 0.1)
	x.j = snappedf(maxf(0.0, float(x.j) - dt * 0.5), 0.01)
	if x.e == "" and dt > 0.0:                          # suasana hati juga datang dari dalam
		var r := _acak(id, "%d.%d" % [s.day, int(s.hour * 4.0)])
		if float(x.b) > 88.0 and r < 0.3: rasa(s, id, "bosan", 0.5)
		elif float(x.l) > 88.0 and r < 0.2 + sifat(id, "marah") * 0.4: rasa(s, id, "marah", 0.4)
		elif r < 0.010 * (0.3 + sifat(id, "ceria")): rasa(s, id, "senang", 0.6)
		elif r > 0.9965: rasa(s, id, "sedih", 0.55)
		elif r > 0.994: rasa(s, id, "bingung", 0.4)


## Menghadiri acara atau lokasi kejadian meninggalkan ingatan begitu ia pergi dari sana.
static func _hadir(s: GameState, id: String, x: Dictionary, at: String) -> void:
	var a := at.get_slice(":", 1) if at.begins_with("acara:") or at.begins_with("tonton:") else ""
	var b := at.get_slice(":", 1) if at.begins_with("kejadian:") else ""
	var kini := "$acara:" + a if a != "" else ("#" + str(Db.get_def("lokasi", b).tempat) if b != "" else "")
	var lama: String = x.get("a", "")
	if kini == lama:
		return
	if lama != "":
		ingat(s, id, "acara" if lama.begins_with("$") else "bencana", lama, 0.5)
	if kini == "": x.erase("a")
	else: x["a"] = kini


## Nilai setiap keinginan. Yang terbesar menang, dan pekerjaan menahan orang yang rajin lebih lama.
static func nilai(s: GameState, id: String, x: Dictionary) -> Dictionary:
	var jam_makan := 1.45 if s.hour > 11.4 and s.hour < 13.6 or s.hour > 17.4 and s.hour < 19.4 else 1.0
	var k := float(x.k) if emosi(s, id) != "" else 0.0
	return {
		"kerja": IKAT + 0.30 * sifat(id, "rajin"),
		"lapar": pow(float(x.l) / 100.0, 2.0) * jam_makan,
		"haus": pow(float(x.h) / 100.0, 2.0) * 0.85,
		"capek": pow(float(x.c) / 100.0, 2.0) * (1.25 - 0.4 * sifat(id, "rajin")),
		"bosan": pow(float(x.b) / 100.0, 2.0) * (0.55 + 0.5 * sifat(id, "ramah")),
		"sedih": k * 0.95 if x.e in ["sedih", "kecewa"] else 0.0,
		"marah": k * 0.9 if x.e == "marah" else 0.0,
		"cerita": k * 0.95 * sifat(id, "ramah") if x.e in ["senang", "bangga"] and float(x.b) > 25.0 else 0.0,
	}


static func timbang(s: GameState, id: String, x: Dictionary) -> String:
	var v := nilai(s, id, x)
	var out := "kerja"
	for k in v:
		if v[k] > v[out]:
			out = k
	return out


static func _putuskan(s: GameState, d: Dictionary, x: Dictionary, k: String, at: String) -> void:
	var id: String = d.id
	var now := Kejadian.sekarang(s)
	var dalam := at.begins_with("dalam:")
	var bebas: bool = not NpcLogic.gaya(d) in TETAP and (dalam or not at.contains(":")) and not s.weather in ["deras", "petir"] \
		and not at in ANTRE
	var di := Tempat.titik(at if at.begins_with("@") else NpcLogic.pokok(at.trim_prefix("dalam:")))
	var ke := []                                      # [tempat, jarak]
	match k:
		"lapar":
			if bebas and (_dasar(id).uang != "sederhana" or _acak(id, "w%d" % s.day) < 0.45):
				ke = terdekat(s, "makan", di)
			if ke.is_empty():
				if dalam: x.l = 12.0                   # makan bekal di dalam ruangan
				else: x.m = ["", "makan", snappedf(now + 0.5, 0.01), "bekal", ""]
				return
			x.m = [ke[0], "makan", snappedf(now + ke[1] / LAJU + 0.7, 0.01), "lapar", ""]
		"haus":
			if bebas and float(x.b) > 45.0: ke = terdekat(s, "minum", di)
			if ke.is_empty():
				if dalam: x.h = 0.0
				else: x.m = ["", "minum", snappedf(now + 0.3, 0.01), "haus", ""]
				return
			x.m = [ke[0], "ngopi" if ke[0] == "kafe" else "minum", snappedf(now + ke[1] / LAJU + 0.5, 0.01), "haus", ""]
		"capek":
			if dalam: x.c = 20.0
			else: x.m = ["", "duduk", snappedf(now + 0.7, 0.01), "capek", ""]
		"bosan", "cerita":
			var f := sahabat(s, id)
			if f != "" and bebas:
				var q: String = NpcLogic.plan(s, Db.orang(f), Db.has_def("npc", f))[0]
				if not q.contains(":") and not q.begins_with("@") and q != at:
					ke = _jarak(q, di)
			if not ke.is_empty():
				x.m = [ke[0], "bicara", snappedf(now + ke[1] / LAJU + 0.7, 0.01), k, "@" + f]
				return
			if bebas and k == "bosan": ke = terdekat(s, "main" if NpcLogic.gaya(d) in NpcLogic.ANAK else "ramai", di)
			if ke.is_empty() or ke[0] == at: x.b = 35.0            # mengobrol dengan yang ada di dekatnya
			else: x.m = [ke[0], "lari" if NpcLogic.gaya(d) in NpcLogic.ANAK else "", snappedf(now + ke[1] / LAJU + 0.8, 0.01), "ramai", ""]
		"sedih", "marah":
			if bebas: ke = terdekat(s, "tenang", di)
			if not ke.is_empty(): x.m = [ke[0], "duduk", snappedf(now + ke[1] / LAJU + 1.0, 0.01), k, ""]
			elif not dalam: x.m = ["", "duduk", snappedf(now + 0.8, 0.01), k, ""]
			x.k = snappedf(float(x.k) * 0.55, 0.01)       # sesudah menyendiri, bebannya berkurang


static func sahabat(s: GameState, id: String) -> String:
	var c: Array = _teman.get(id, [-1, ""])
	if c[0] != s.day * 31 + s.seed_value % 31:
		c = [s.day * 31 + s.seed_value % 31, Sosial.terdekat(s, id)]
		_teman[id] = c
	return c[1]


## Tempat golongan ini yang paling dekat, sedang buka, dan di sisi sungai yang sama: [tempat, jarak] atau [].
static func terdekat(s: GameState, golongan: String, di: Vector2) -> Array:
	var best := []
	for t: String in Db.batin.tempat[golongan]:
		var j := _jarak(t, di)
		if j.is_empty() or not best.is_empty() and j[1] >= best[1]:
			continue
		var b: Array = Db.places.get(t, {}).get("buka", [0, 24])
		if s.hour >= float(b[0]) and s.hour < float(b[1]) - 0.5:
			best = j
	return best


static func _jarak(t: String, di: Vector2) -> Array:
	var p := Tempat.titik(t)
	var j := p.distance_to(di)
	return [t, j] if j < JANGKAU and sisi(p) == sisi(di) else []


## Tepi barat (0) atau timur (1) Sungai Sotek. Jembatannya bisa saja masih putus.
static func sisi(p: Vector2) -> int:
	var l: Array = Db.map.sungai
	return int(p.x > float(l[clampi(int(p.y / 64.0), 0, l.size() - 1)][0]))


# ---------------------------------------------------------------- kabar
## Sikapnya terhadap sebuah kabar: yakin, katanya, ragu, tidak, atau basi.
static func percaya_kabar(s: GameState, id: String, g: Dictionary) -> String:
	if s.day - int(g.h) >= 4:
		return "basi"
	if int(g.get("s", 0)) != 0:
		return "yakin" if int(g.s) > 0 else "tidak"
	if g.t[0] == id and g.k != "desas":
		return "yakin"
	var v := 0.5 + (sifat(id, "usil") - 0.5) * 0.6 - 0.16 * int(g.n) - (0.12 if g.k == "desas" else -0.12) + (_acak(id, str(g.a) + str(g.h)) - 0.5) * 0.5
	for a: String in g.a:
		if a.begins_with("@") and a != Sosial.PEMAIN and g.k in ["cekcok", "curi", "tuduh"] and Sosial.akrab(s, id, a.substr(1)) >= Sosial.AKRAB:
			v -= 0.3                                   # tidak mudah percaya hal buruk tentang sahabatnya
	if g.a.has(Sosial.PEMAIN) and g.k == "tuduh":
		v -= (Hubungan.percaya(s, id) - 30.0) / 90.0
	return "yakin" if v > 0.82 else ("katanya" if v > 0.46 else ("ragu" if v > 0.24 else "tidak"))


## Kabar ini menurut mulutnya, lengkap dengan seberapa yakin ia.
static func cerita(s: GameState, id: String, g: Dictionary) -> String:
	var l: Array = Db.batin.percaya[percaya_kabar(s, id, g)]
	var t := Sosial.teks(s, g)
	var depan: String = l[int(_acak(id, str(g.a)) * l.size()) % l.size()]
	return depan + (t if depan.strip_edges().ends_with(".") or depan.strip_edges().ends_with(":") or not _boleh_kecil(t) else t.left(1).to_lower() + t.substr(1))


## Huruf pertamanya boleh dikecilkan kecuali kalau kalimatnya dimulai dengan nama.
static func _boleh_kecil(t: String) -> bool:
	var k := t.get_slice(" ", 0)
	return k in ["Harga", "Kiriman", "Atap", "Balai", "Ada", "Buaya", "Jalan", "Sekolah", "Fruit", "This", "The", "Goats", "There", "School"]


## Keadaan sebuah kabar untuk pemain.
static func status_kabar(s: GameState, g: Dictionary) -> String:
	var k := "saksi"
	if int(g.get("s", 0)) != 0: k = "benar" if int(g.s) > 0 else "keliru"
	elif s.day - int(g.h) >= 4: k = "lama"
	elif int(g.n) > 0: k = "tambah"
	elif g.k == "desas": k = "desas"
	return Db.batin.status[k]


static func desas(id: String) -> Dictionary:
	for e in Db.batin.desas:
		if e.id == id:
			return e
	return {}


## Desas-desus baru yang belum tentu benar. Kebenarannya sudah ada sejak awal, hanya belum ada yang memeriksanya.
static func desas_hari(s: GameState) -> void:
	for g in s.gosip:
		if g.k == "desas" and int(g.get("s", 0)) == 0 and s.day - int(g.h) >= 3:
			sahkan(s, g)
	if s.gosip.any(func(g): return g.k == "desas" and int(g.get("s", 0)) == 0) or _acak("desas", "%d.%d" % [s.seed_value, s.day]) > 0.5:
		return
	var pernah: Dictionary = s.dunia.get_or_add("desas", {})
	var l: Array = Db.batin.desas.filter(func(e): return s.day - int(pernah.get(e.id, -99)) > 14)
	if l.is_empty():
		return
	var e: Dictionary = l[int(_acak("pilih", "%d.%d" % [s.seed_value, s.day]) * l.size()) % l.size()]
	pernah[e.id] = s.day
	var mulut: Array = Sosial._semua().filter(func(d): return sifat(d.id, "usil") > 0.62 and not d.id in e.cek)
	Sosial.kabar(s, "desas", ["$desas:" + e.id], mulut[absi((e.id + str(s.day)).hash()) % mulut.size()].id)
	if s.gosip[-1].k == "desas":
		s.gosip[-1]["b"] = float(s.market.arah) > 0.0 if e.peluang is String else _acak(e.id, "b%d.%d" % [s.seed_value, s.day]) < float(e.peluang)


static func sahkan(s: GameState, g: Dictionary) -> void:
	g["s"] = 1 if g.get("b", true) else -1
	g.n = 0 if g.s > 0 else g.n


## Desas-desus yang bisa ditanyakan langsung kepada orang ini, atau {}.
static func bisa_dicek(s: GameState, id: String) -> Dictionary:
	for g in s.gosip:
		if g.k == "desas" and int(g.get("s", 0)) == 0 and id in desas(g.a[0].get_slice(":", 1)).get("cek", []):
			return g
	return {}
