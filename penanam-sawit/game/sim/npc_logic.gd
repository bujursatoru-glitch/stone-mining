class_name NpcLogic
extends RefCounted
## Jadwal dan kalimat warga. Rencana seseorang ditentukan oleh jam, hari, cuaca, jembatan, dan acara desa.
##
## Bentuk tempat dalam jadwal:
##   "pasar_baru"          berdiri di sekitar tempat itu
##   "@x,y"                titik tertentu
##   "rumah" / "@rumah"    di dalam rumahnya / di halaman rumahnya
##   "dalam:sd_kelas"      masuk ke bangunan itu
##   "taman:lingkar"       duduk melingkar; juga :baris, :pimpin, :main, :kerja, dan :layan (melayani yang menunggu di sana)
##   "patroli:kota"        berkeliling menurut daftar rute
##   "keliling:desa"       berjualan keliling menurut daftar rute
##   "kendara:mbg"         ikut di kendaraan
##   "tonton:festival:4"  penonton ke-4 di pinggir sebuah acara
##   "acara:rapat:0:3"     peserta ke-3 peran ke-0 sebuah acara, lihat sim/acara.gd
##   "janji:10,20:30,20"   berdiri di titik pertama sambil memandang titik kedua, lihat sim/siaga.gd; ":lari" datang berlari, ":t33" di atas panggung
##   "kejadian:api_pasar:api:0:2"  yang datang ke lokasi kejadian, lihat sim/kejadian.gd

const ANAK := ["murid_sd", "murid_smp", "murid_sma", "kecil"]
const GELAR := ["Pak", "Bu", "Bang", "Mbak", "Mas", "Kak", "Ners", "Bidan", "Kai", "Mang", "Nek", "Mbah", "Mbok", "Mak", "Bude", "Uda", "Koh", "Cak", "Acil", "Om", "Daeng", "Mandor", "Tante"]
const SAPAAN := {"afan": "Dok", "ariski": "Pak", "briptu_sari": "Bu", "bripka_dodi": "Pak", "aipda_marwan": "Pak", "danton_iwan": "Pak"}


## Jadwal yang berlaku hari ini: hari libur, sesudah jembatan terbuka, atau hari biasa.
static func jadwal(s: GameState, d: Dictionary, tokoh := true) -> Array:
	var p: Dictionary = d if tokoh or not d.has("peran") else Db.folk.profil[d.peran]
	for e in p.get("jadwal_flag", []):                       # [penanda, jadwal, lama hari]: kebiasaannya berubah sesudah sebuah cerita
		if Cerita.berlaku(s, e[0], int(e[2]) - 1 if e.size() > 2 else 99999):
			return e[1]
	if p.has("jadwal_libur") and _hari(s, p.get("libur", [])):
		return p.jadwal_libur
	if p.has("jadwal_jembatan") and s.flags.get("jembatan", false):
		return p.jadwal_jembatan
	return p.jadwal


static func _hari(s: GameState, list: Array) -> bool:
	var h := s.weekday()
	for x in list:
		if int(x) == h:
			return true
	return false


static func place(s: GameState, npc: Dictionary) -> String:
	return _entri(s, jadwal(s, npc), s.hour)[1]


static func _entri(s: GameState, list: Array, jam: float) -> Array:
	var out: Array = list[-1]
	for e in list:
		if jam >= e[0] and (e.size() < 4 or _hari(s, e[3])):
			out = e
	return out


## Nama tempat tanpa susunannya: "taman:lingkar" -> "taman".
static func pokok(at: String) -> String:
	if at.begins_with("acara:") or at.begins_with("tonton:"):
		return Acara.def(at.get_slice(":", 1)).tempat
	return Db.get_def("lokasi", at.get_slice(":", 1)).tempat if at.begins_with("kejadian:") else at.get_slice(":", 0)


## [titik berdiri, titik yang dipandang, perannya] untuk tempat di sebuah acara atau lokasi kejadian.
static func letak(at: String) -> Array:
	if at.begins_with("janji:"):
		var sisa := at.get_slice(":", 3) if at.get_slice_count(":") > 3 else ""
		return [Tempat.titik("@" + at.get_slice(":", 1)), Tempat.titik("@" + at.get_slice(":", 2)), {"lari": true} if sisa == "lari" else ({"tinggi": float(sisa.substr(1))} if sisa != "" else {})]
	return Kejadian.letak(at) if at.begins_with("kejadian:") else Acara.letak(at)


## Rencana lengkap saat ini: [tempat, kegiatan]. `geser` membuat tiap orang berangkat sedikit lebih awal atau lambat.
static func plan(s: GameState, d: Dictionary, tokoh := true, geser := 0.0) -> Array:
	var undangan := Kejadian.panggil(s, d.id, s.hour)
	if undangan.is_empty():
		undangan = Siaga.panggil(s, d.id)
	if undangan.is_empty():
		undangan = Suara.panggil(s, d.id)
	if undangan.is_empty():
		undangan = Cerita.panggil(s, d.id)
	if undangan.is_empty():
		undangan = Hp.panggil(s, d.id)
	if undangan.is_empty():
		undangan = Acara.panggil(s, d.id, fposmod(s.hour + geser, 24.0))
	if undangan.is_empty():
		undangan = Dunia.panggil(s, d.id)
	if undangan.is_empty():
		undangan = Latihan.panggil(s, d.id)
	if not undangan.is_empty():
		return undangan
	if not tokoh and Batin.sakit(s, d.id):
		if s.hour > 8.3 and s.hour < 10.6 and Tempat.terjangkau(s, Tempat.titik("puskesmas")) and Batin.sakit_awal(s, d.id):
			return ["puskesmas", "batuk"]
		return ["pulang:" + str(d.rumah), ""]
	var e := _entri(s, jadwal(s, d, tokoh), fposmod(s.hour + geser, 24.0))
	var at: String = e[1]
	var act: String = e[2] if e.size() > 2 else ""
	if tokoh and act == "":                                  # kebiasaannya di tempat itu
		act = Db.folk.kegiatan.get(d.id, {}).get(at, "")
	if at == "peron_desa":
		at = "lapak"
	var rumah: String = Db.folk.rumah.get(d.id, "") if tokoh else d.rumah
	var malam: bool = d.get("malam", false) or not tokoh and d.has("peran")       # jadwalnya sudah mengatur malam sendiri
	if rumah != "" and not malam and (s.hour >= (21.5 if tokoh else 20.0) or s.hour < 5.0):
		return ["pulang:" + rumah, ""]
	if at == "rumah":
		return ["pulang:" + rumah, ""]
	if at == "@rumah":
		at = "@" + _depan(rumah)
	var ingin := Batin.mau(s, d.id)
	if not ingin.is_empty() and (ingin[0] == "" or at.begins_with("dalam:") or not at.contains(":")):       # upacara dan regu kerja tidak ditinggalkan
		if ingin[0] != "": at = ingin[0]
		if not at.begins_with("dalam:"): act = ingin[1]
	var sadar := Dunia.cuaca(s, d, tokoh, at, act, rumah)
	if not sadar.is_empty():
		return sadar
	if s.weather in ["deras", "petir"]:
		var p := pokok(at)
		if Db.folk.teduh.has(p):
			at = Db.folk.teduh[p]
			act = Db.folk.kegiatan.get(d.id, {}).get(at, "") if tokoh else "duduk"
		elif at.ends_with(":layan") or not tokoh and p in ["puskesmas", "rumah_sakit"]:
			at = "dalam:" + p                        # pelayanan di teras pindah ke dalam
			act = ""
		elif at.begins_with("@") or p == "keliling" or not tokoh and p in ["kebun_inti", "peron", "dermaga_desa", "menara", "hutan", "sumur"]:
			return ["pulang:" + rumah, ""]
	var t := Acara.tonton(s, d.id, at, gaya(d) in ANAK)
	if not t.is_empty():
		return ["pulang:" + rumah, ""] if t[0] == "rumah" else t
	return [at, act]


## Halaman rumah: sedikit di samping pintu.
static func _depan(rumah: String) -> String:
	var b := Db.get_def("bangunan", rumah)
	return "%d,%d" % [int(b.pintu[0]) + 30, int(b.pintu[1]) + 20]


## Sebutan pekerjaan warga biasa.
static func sebutan(d: Dictionary) -> String:
	return d.get("sebutan", _profil(d).get("sebutan", ""))


## Keterangan pekerjaan siapa saja, untuk papan nama dan daftar.
static func jabatan(d: Dictionary) -> String:
	return sebutan(d) if Db.has_def("orang", d.get("id", "")) else d.get("peran", "")


## Panggilan singkat untuk orang ini: "Bu", "Pak", "Dok", atau namanya kalau tidak bergelar. Anak-anak menambahkan "Kak".
static func sapa(d: Dictionary, oleh_anak := false) -> String:
	if SAPAAN.has(d.id):
		return SAPAAN[d.id]
	var depan := (d.nama as String).get_slice(" ", 0)
	if depan in GELAR:
		return depan
	return "Kak " + d.nama if oleh_anak and not gaya(d) in ANAK else d.nama


## Golongan bicara: menentukan kalimat dan obrolan yang cocok.
static func gaya(d: Dictionary) -> String:
	return d.get("gaya", _profil(d).get("ujar", ""))


## Profil pekerjaan warga biasa. Tokoh cerita tidak punya.
static func _profil(d: Dictionary) -> Dictionary:
	return Db.folk.profil.get(d.get("peran", ""), {})


static func is_open(s: GameState, npc: Dictionary) -> bool:
	if not npc.has("buka"):
		return true
	return s.hour >= npc.buka[0] and s.hour < npc.buka[1]


static func matches(s: GameState, c: Dictionary, npc_id: String, di_ := "") -> bool:
	for k in c:
		var v: Variant = c[k]
		var ok := true
		match k:
			"hari_maks": ok = s.day <= int(v)
			"hari_min": ok = s.day >= int(v)
			"cuaca": ok = (v as Array).has(s.weather)
			"musim": ok = (v as Array).has(Musim.id(s))
			"jam": ok = s.hour >= v[0] and s.hour < v[1]
			"pekan": ok = _hari(s, v)
			"di":
				var d := Db.orang(npc_id)
				ok = (v as Array).has(di_ if di_ != "" else di(d, plan(s, d, Db.has_def("npc", npc_id))[0]))
			"relasi": ok = s.relations.get(npc_id, 0.0) >= v
			"relasi_maks": ok = s.relations.get(npc_id, 0.0) < v
			"percaya": ok = Hubungan.percaya(s, npc_id) >= v
			"energi_maks": ok = s.energy <= v
			"harga_min": ok = Economy.price_index(s) >= v
			"harga_maks": ok = Economy.price_index(s) <= v
			"stat": ok = s.stat(v[0]) >= v[1]
			"purnama": ok = s.date() == int(Db.bal.waktu.hari_purnama)
			"dex": ok = s.dex_count() >= int(v)
			"kendaraan": ok = s.vehicles.has(v)
			"flag": ok = s.flags.get(v, false)
			"flag_tidak": ok = not s.flags.get(v, false)
			"level": ok = s.level >= int(v)
			"reputasi": ok = s.reputation >= v
			"pajak": ok = int(s.tax.tagihan) > 0
			"lestari": ok = s.lestari >= v
			"lestari_maks": ok = s.lestari <= v
			"pekerja": ok = s.workers.size() >= int(v)
			"kontrak": ok = not s.contract.is_empty()
			"event": ok = s.events.any(func(e): return e.id == v)
			"sakit": ok = not s.sakit.is_empty()
			"cerita": ok = Cerita.cocok(s, v)
			"kejadian": ok = Kejadian.ada(s, v)
			"usai": ok = Cerita.usai(s, v) if v is String else Cerita.usai(s, v[0], v.slice(1))
			"usai_tidak": ok = not Cerita.usai(s, v) if v is String else not Cerita.usai(s, v[0], v.slice(1))
			"memilih": ok = Cerita.pernah(s, v[0], v[1])
			"uang": ok = s.money >= int(v)
			"barang": ok = s.bag.count(v[0]) >= int(v[1])
			"akrab": ok = Sosial.akrab(s, v[0], v[1]) >= float(v[2])
			"acara_dekat": ok = Acara.dekat(s, v[0], int(v[1]), int(v[2]))
			"siaga": ok = Kejadian.siaga(s) >= float(v)
			"putusan": ok = Acara.putusan(s, v[0]) == v[1]
			_: push_error("Syarat dialog tidak dikenal: " + k)
		if not ok:
			return false
	return true


## Nama pendek sebuah tempat untuk memilih kalimat: halaman rumah sendiri, rute patroli, atau tempatnya.
static func di(d: Dictionary, at: String) -> String:
	if at.begins_with("@"):
		var rumah: String = d.get("rumah", Db.folk.rumah.get(d.id, ""))
		return "rumah" if Db.has_def("bangunan", rumah) and at == "@" + _depan(rumah) else at
	return "patroli_" + at.get_slice(":", 1) if at.begins_with("patroli:") else pokok(at)


const GENTING := ["sakit", "kejadian", "cerita", "event", "acara_dekat", "siaga", "energi_maks"]           ## lebih dulu dibicarakan
const KINI := ["cuaca", "musim", "jam", "pekan", "di", "harga_min", "harga_maks", "purnama", "pajak", "kontrak"]
const INGATAN := 16                                    ## sebanyak ini kalimat terakhir tiap tokoh diingat


## Kalimat tokoh yang pantas diucapkan sekarang, [kunci, teks], yang terbaik di depan. Yang menyangkut saat ini didahulukan,
## dan yang baru didengar pemain turun ke belakang, jadi tidak ada tokoh yang membuka percakapan dengan kalimat sama tiap hari.
static func urutan(s: GameState, npc: Dictionary, di_ := "") -> Array:
	var ingat: Array = s.dengar.get(npc.id, [])
	var calon := {}                                    # kunci -> [teks, bobot]
	var segar := Cerita.kenangan(s, npc.id, 6)
	for t: String in Cerita.kenangan(s, npc.id):
		var k := "k" + String.num_int64(t.hash(), 36)
		calon[k] = [t, 30.0 if t in segar and not k in ingat else 3.0]
	var hati := Batin.ujar(s, npc.id)
	if hati != "":
		calon["h" + String.num_int64(hati.hash(), 36)] = [hati, 9.0]
	for t: String in Batin.kenang(s, npc.id):
		calon["k" + String.num_int64(t.hash(), 36)] = [t, 11.0]
	for i in npc.dialog.size():
		var d: Dictionary = npc.dialog[i]
		if not d.has("jika"):
			calon[str(i)] = [d.teks, 0.0]
		elif matches(s, d.jika, npc.id, di_):
			var syarat: Array = d.jika.keys()
			calon[str(i)] = [d.teks, 12.0 if syarat.any(func(k): return k in GENTING) else (5.0 if syarat.any(func(k): return k in KINI) else 2.0)]
	var out := []
	var jeda := mini(4, calon.size() - 1)              # sebanyak ini kalimat lain dulu sebelum kalimat yang sama
	for k: String in calon:
		var lama := ingat.rfind(k)                      # sudah berapa kalimat sejak ini terakhir terdengar
		var umur := float(ingat.size() - 1 - lama) if lama >= 0 else INGATAN + 8.0
		if umur < jeda: umur -= 60.0
		out.append([k, calon[k][0], umur + float(calon[k][1]) + float(absi((k + npc.id + str(s.day)).hash()) % 100) * 0.03])
	out.sort_custom(func(a, b): return a[2] > b[2])
	return out


static func line(s: GameState, npc: Dictionary, turn: int, di_ := "") -> String:
	var l := urutan(s, npc, di_)
	return l[turn % l.size()][1]


## Catat kalimat yang baru didengar pemain.
static func ingat(s: GameState, npc_id: String, kunci: String) -> void:
	var l: Array = s.dengar.get_or_add(npc_id, [])
	l.erase(kunci)
	l.append(kunci)
	if l.size() > INGATAN:
		l.pop_front()


static func bond_name(v: float) -> String:
	return Db.t("Sahabat") if v >= 75.0 else (Db.t("Akrab") if v >= 40.0 else (Db.t("Kenal") if v >= 10.0 else Db.t("Baru kenal")))


static func discount(s: GameState, npc_id: String) -> float:
	return 1.0 - 0.1 * clampf((s.relations.get(npc_id, 0.0) - 30.0) / 70.0, 0.0, 1.0)
