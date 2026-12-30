class_name Acara
extends RefCounted
## Kegiatan bersama yang punya hari, tempat, dan peserta: rapat koperasi, Jumat bersih, posyandu, pasar malam, pentas sekolah. Isinya dari data/acara.json.
## `s.acara` = {hari, id: [acara hari ini], usai: [yang sudah selesai hari ini], ikut: {id: hari terakhir ikut}, n: {id: berapa kali ikut}, putus: {topik: {pilih, hari}}}.
## `s.agenda` = acara yang dijadwalkan cerita atau kejadian: [{id, hari}].
##
## Peserta (`siapa`): id orang, "peran:<profil>", "gaya:<golongan>", "barat", "timur", atau "semua". Peran boleh punya `jam` sendiri.
## Letaknya salah satu dari
##   at      bentuk tempat jadwal biasa, misalnya "lapangan_desa:kerja"
##   titik   [[x, y, arah?], ...] satu titik per orang
##   baris   [x, y, kolom, jarak x, jarak y], berpusat di x dan bertambah ke belakang
##   lingkar [x, y, jari x, jari y]
## Awalan "$" pada `siapa` diganti orang dari topiknya, misalnya "$juru". Acara berpawai punya jam `arak`: sebelum itu perannya menunggu di baris `kumpul`.
## `tonton` = {di: [tempat], daerah: [[x, y, w, h], ...]}: yang biasanya berada di tempat itu menonton dari daerah ini, tidak berkeliaran di tengah acara.
## `rekaan` menandai acara yang seluruhnya karangan: catatannya tampil di setiap halaman dan kabarnya (sim/kunjungan.gd).
## `konvoi` = {awal, pulang, mobil: [[kendaraan, x, y, sirene, [penumpang]]]}: rombongan yang datang dengan kendaraan, dijalankan world/keramaian.gd.
## `bekal` = {kunci: {teks, ikon, benda, hasil, dampak, jajan, lomba, tutup}}: yang bertambah kalau pemain menyiapkannya lewat sebuah misi (Cerita.bekal).
## Peran dengan `bekal` yang sama hanya datang saat itu. `tutup` = titik di jalan yang dikosongkan dari kendaraan selama acaranya.

const SEMPADAN_MISI := 8            ## titik sempadan yang diperlukan misi "Kebun yang Lestari"
const SIAP := 0.8                  ## perlengkapan dipasang sekian jam sebelum mulai
const BERES := 0.4
const BERANGKAT := 0.35            ## peserta mulai berjalan sebelum acaranya mulai
const JALAN_JAM := 2600.0          ## jarak yang ditempuh warga dalam satu jam permainan, berjalan kaki atau naik motor sendiri
const LAMPU := [Vector2(-1968, 1160), Vector2(-1900, 1232), Vector2(-1968, 1304), Vector2(-1900, 1376)]     ## lampu gang hasil musyawarah

const ATAP := 2000000              ## biaya atap SDN 005, dikumpulkan dari laga amal

static var _hadir := {}            ## "benih:hari:id" -> {orang: [peran, urutan]}
static var naik := {}              ## penumpang rombongan -> tempatnya: "janji:..." menuju kendaraan, "kendara:..." di dalamnya


static func def(id: String) -> Dictionary:
	return Db.get_def("acara", id)


## Acara beserta topik bulan ini. Musyawarah membahas hal yang berbeda setiap bulan.
static func lengkap(s: GameState, id: String) -> Dictionary:
	var a := def(id)
	return a.merged(topik(s, a), true) if a.has("topik") or a.has("rancang") else a


## Yang disiapkan pemain untuk acara ini, atau {}.
static func tambahan(s: GameState, id: String) -> Dictionary:
	var k := Cerita.bekal(s, id)
	return def(id).get("bekal", {}).get(k, {}) if k != "" else {}


## Titik jalan yang sedang bebas kendaraan karena acara. Dibuka lagi kalau ada keadaan darurat di dekatnya.
static func tutup(s: GameState) -> Array:
	var out := []
	for id in hari_ini(s):
		var a := def(id)
		if not a.has("bekal") or s.hour < a.jam[0] - 0.6 or s.hour >= a.jam[1] + 0.1 or tertunda(s, a):
			continue
		for q in tambahan(s, id).get("tutup", []):
			var p := Vector2(q[0], q[1])
			if not Array(Kejadian.lokasi(s)).any(func(x): return p.distance_to(x) < 900.0):
				out.append(p)
	return out


static func topik(s: GameState, a: Dictionary) -> Dictionary:
	if a.has("rancang"):
		return Dunia.topik(s, a)
	var t: Dictionary = a.topik[(s.month() + s.seed_value) % a.topik.size()]
	var pilih: String = s.acara.get("bahas", {}).get(a.id, "")               # aksi damai: topiknya dari alasan yang sedang terjadi
	for e in a.topik:
		if e.id == pilih:
			t = e
	return {"bahas": t, "naskah": t.naskah}


# ---------------------------------------------------------------- jadwal
static func _cocok(daftar: Array, n: int) -> bool:
	return daftar.any(func(x): return int(x) == n)


## Acara ini jatuh pada hari itu, menurut tanggal tetapnya atau karena dijadwalkan.
static func jatuh(s: GameState, a: Dictionary, hari: int) -> bool:
	if s.agenda.any(func(g): return g.id == a.id and int(g.hari) == hari):
		return true
	if a.get("jadwal", "") == "kopdes":
		return Kopdes.hari_rapat(hari) == hari
	if not a.has("pekan") and not a.has("tanggal"):
		return false
	var bulan := int(Db.bal.waktu.hari_per_bulan)
	return (not a.has("pekan") or _cocok(a.pekan, (hari - 1) % 7)) and (not a.has("tanggal") or _cocok(a.tanggal, (hari - 1) % bulan + 1)) and (not a.has("bulan") or _cocok(a.bulan, int((hari - 1) / float(bulan)) % 12))


## Semua acara pada satu hari. Acara mingguan mengalah kalau acara bertanggal pada jam yang sama memakai tempat atau pengurusnya.
static func pada(s: GameState, hari: int) -> Array:
	var l: Array = Db.acara.filter(func(a): return jatuh(s, a, hari) and boleh(s, a))
	return l.filter(func(a): return not a.has("pekan") or not l.any(func(b): return b.id != a.id and not b.has("pekan") and b.jam[0] - SIAP < a.jam[1] and b.jam[1] + BERES > a.jam[0] and (b.tempat == a.tempat or bernama(a).any(func(x): return x in bernama(b)))))


## Orang yang disebut namanya di daftar peserta, bukan dipilih dari golongannya.
static func bernama(a: Dictionary) -> Array:
	var out := []
	for p in a.get("peran", []):
		if not p.has("bekal"):
			out.append_array(p.siapa.filter(func(x): return not golongan(x)))
	return out


static func golongan(x: String) -> bool:
	return x.contains(":") or x.begins_with("$") or x in ["barat", "timur", "semua"]


## Acara hari ini. Ditetapkan sekali setiap pagi supaya tidak berubah di tengah hari.
static func hari_ini(s: GameState) -> Array:
	if int(s.acara.get("hari", 0)) != s.day:
		s.acara["hari"] = s.day
		s.acara["id"] = pada(s, s.day).map(func(a): return a.id)
		s.acara["usai"] = []
		s.agenda = s.agenda.filter(func(g): return int(g.hari) >= s.day)
	return s.acara.id


static func boleh(s: GameState, a: Dictionary) -> bool:
	return not a.has("syarat") or NpcLogic.matches(s, a.syarat, "")


## Jadwalkan acara untuk hari tertentu. Yang jatuh hari ini langsung masuk daftar.
static func jadwalkan(s: GameState, id: String, hari: int) -> void:
	if s.agenda.any(func(g): return g.id == id and int(g.hari) == hari):
		return
	s.agenda.append({"id": id, "hari": hari})
	if hari == s.day and not id in hari_ini(s):
		s.acara.id.append(id)


## [[hari, acara], ...] mulai hari ini, untuk kalender dan papan agenda. Kegiatan rutin sekolah tidak ikut kecuali diminta.
static func mendatang(s: GameState, n: int, rutin := false) -> Array:
	var out := []
	for h in range(s.day, s.day + n):
		for a in (hari_ini(s).map(func(id): return def(id)) if h == s.day else pada(s, h)):
			if rutin or not a.get("rutin", false):
				out.append([h, a])
	return out


## Acara ini jatuh antara `dari` dan `sampai` hari lagi.
static func dekat(s: GameState, id: String, dari: int, sampai: int) -> bool:
	for h in range(s.day + dari, s.day + sampai + 1):
		if pada(s, h).any(func(a): return a.id == id):
			return true
	return false


## Pagi sampai siang hari itu sudah terpakai acara lain, jadi jangan menjadwalkan yang baru.
static func hari_sibuk(s: GameState, hari: int) -> bool:
	return pada(s, hari).any(func(a): return not a.get("rutin", false) and a.jam[0] < 11.0 and a.jam[1] > 8.0)


## Acara bertanggal lain hari itu tidak bertabrakan dengan acara ini: jamnya berbeda, atau tempat dan pengurusnya berbeda.
## `sepi` meminta tidak ada acara bertanggal sama sekali pada jam itu, di mana pun.
static func lengang(s: GameState, id: String, hari: int, sepi := false) -> bool:
	var a := def(id)
	return not pada(s, hari).any(func(b): return b.id != id and not b.has("pekan") and not b.get("rutin", false) and b.jam[0] - SIAP < a.jam[1] and b.jam[1] + BERES > a.jam[0] and (sepi or b.tempat == a.tempat or bernama(a).any(func(x): return x in bernama(b))))


## Hujan deras membuat acara di luar ruangan berhenti sampai reda.
static func tertunda(s: GameState, a: Dictionary) -> bool:
	return s.weather in ["deras", "petir"] and not a.get("dalam", false)


static func berlangsung(s: GameState, id: String) -> bool:
	var a := def(id)
	return id in hari_ini(s) and s.hour >= a.jam[0] and s.hour < a.jam[1] and not tertunda(s, a)


static func kini(s: GameState) -> Array:
	return hari_ini(s).filter(func(id): return berlangsung(s, id))


static func di(a: Dictionary) -> String:
	return a.get("di", Tempat.nama(a.tempat))


# ---------------------------------------------------------------- peserta
## Rencana orang ini kalau ia sedang ditunggu di sebuah acara: [tempat, kegiatan]. Kosong kalau tidak.
static func panggil(s: GameState, id: String, jam: float) -> Array:
	if naik.has(id):
		return [naik[id], ""]
	for k in hari_ini(s):
		var a := def(k)
		if jam < a.jam[0] - 1.7 or jam >= a.jam[1] + 0.1 or not a.has("peran") or tertunda(s, a):
			continue
		var h: Array = peserta(s, a).get(id, [])
		if h.is_empty():
			continue
		var p: Dictionary = a.peran[h[0]]
		var rombongan: bool = a.has("konvoi") and a.konvoi.mobil.any(func(m): return id in m[4])      # penumpang datang dan pulang dengan kendaraannya
		var jam_: Array = p.get("jam", a.jam)
		var dulu := maxf(BERANGKAT, float(a.get("berangkat", 0.0)) * (0.5 if p.has("jam") else 1.0))
		if jam >= jam_[1] + (0.1 if rombongan and not p.has("jam") else 0.0) or jam < jam_[0] - (float(a.konvoi.awal) if rombongan else maxf(dulu, _perjalanan(id, a))):
			continue
		var at: String = p.at if p.has("at") else "acara:%s:%d:%d" % [k, h[0], h[1]]
		return [at + ":kumpul" if p.has("kumpul") and jam < float(a.arak) else at, p.get("keg", "")]
	return _titah(s, id, jam)


## Lama perjalanan dari rumahnya dalam jam. Yang tinggal jauh berangkat lebih awal supaya sampai tepat waktu.
static func _perjalanan(id: String, a: Dictionary) -> float:
	var r := Tempat.titik(rumah(id))
	return minf(r.distance_to(pusat(a)) / JALAN_JAM, 1.6) if r.is_finite() else 0.0


static var _penonton := {}         ## "benih:hari:acara" -> {orang: urutan}


## Yang biasanya berada di tempat acara ikut menonton dari pinggir: [tempat, kegiatan], atau [] kalau tempatnya sedang tidak dipakai.
## Sesudah daerah menontonnya penuh, dan untuk anak-anak saat warga beraksi, jawabannya pulang.
static func tonton(s: GameState, id: String, at: String, anak: bool) -> Array:
	var p := NpcLogic.pokok(at)
	for k in hari_ini(s):
		var a := def(k)
		if not a.has("tonton") or not p in a.tonton.di or s.hour < a.jam[0] - 0.6 or s.hour >= a.jam[1] + 0.1 or tertunda(s, a):
			continue
		var kunci := "%d:%d:%s" % [s.seed_value, s.day, k]
		if not _penonton.has(kunci):
			if _penonton.size() > 12:
				_penonton.clear()
			_penonton[kunci] = {}
		var l: Dictionary = _penonton[kunci]
		if not l.has(id):
			l[id] = l.size()
		return ["rumah", ""] if anak and a.get("aksi", false) or int(l[id]) >= _muat(a.tonton.daerah) else ["tonton:%s:%d" % [k, l[id]], "tepuk" if int(l[id]) % 3 == 0 else ""]
	return []


static func _muat(daerah: Array) -> int:
	return daerah.reduce(func(n, r): return n + int(float(r[2]) / 30.0) * int(float(r[3]) / 20.0), 0)


## Siapa saja yang datang: {orang: [peran, urutan]}. Sama sepanjang hari.
static func peserta(s: GameState, a: Dictionary) -> Dictionary:
	var bahas: Dictionary = topik(s, a).bahas if a.has("topik") or a.has("rancang") else {}
	var bekal := Cerita.bekal(s, a.id)
	var kunci := "%d:%d:%s:%s:%s:%s" % [s.seed_value, s.day, a.id, s.flags.get("jembatan", false), bahas.get("id", ""), bekal]
	if _hadir.has(kunci):
		return _hadir[kunci]
	if _hadir.size() > 24:
		_hadir.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kunci)
	var timur := di_timur(a)
	var sibuk := {}                                          # sudah ditunggu di acara lain pada jam yang sama
	var urut: int = hari_ini(s).find(a.id)
	for i in hari_ini(s).size():
		var b := def(s.acara.id[i])
		if b.id == a.id or b.jam[0] - BERANGKAT >= a.jam[1] or b.jam[1] <= a.jam[0] - BERANGKAT:
			continue
		for id in bernama(b) + (peserta(s, b).keys() if i < urut else []):
			sibuk[id] = true
	var out := {}
	var peran: Array = a.get("peran", [])
	var giliran := range(peran.size()).filter(func(i): return bekal != "" and peran[i].get("bekal", "") == bekal)      # yang dijemput pemain didahulukan
	for i: int in giliran + range(peran.size()).filter(func(i): return not peran[i].has("bekal")):
		var p: Dictionary = peran[i]
		var calon := []
		var siapa := []
		for x: String in p.siapa:
			siapa.append_array(bahas.siapa.get(x.substr(1), []) if x.begins_with("$") else [x])
		for x: String in siapa:
			var l := _cari(x)
			if golongan(x):                                          # yang datang berganti-ganti, dari sisi sungai yang sama
				for j in range(l.size() - 1, 0, -1):
					var k := rng.randi_range(0, j)
					var t: String = l[j]
					l[j] = l[k]
					l[k] = t
				l = l.filter(func(id): return not sibuk.has(id) and Tempat.timur(Tempat.titik(rumah(id))) == timur and luang(s, id, a))
			calon.append_array(l)
		if p.has("bekal"):
			calon = calon.filter(func(id): return not sibuk.has(id))
		var n := 0
		for id in calon:
			if n >= int(p.get("maks", 99)):
				break
			if not out.has(id) and not id in p.get("kecuali", []) and (s.flags.get("jembatan", false) or Tempat.timur(Tempat.titik(rumah(id))) == timur):
				out[id] = [i, n]
				n += 1
	_hadir[kunci] = out
	return out


static func rumah(id: String) -> String:
	return Db.folk.rumah.get(id, "") if Db.has_def("npc", id) else Db.orang(id).get("rumah", "")


static func di_timur(a: Dictionary) -> bool:
	return Tempat.timur(Tempat.titik(a.tempat))


static func _cari(x: String) -> Array:
	if Db.has_def("orang", x) or Db.has_def("npc", x):
		return [x]
	var nilai := x.get_slice(":", 1)
	var l: Array = Db.folk.orang.duplicate()
	match x.get_slice(":", 0):
		"peran": l = l.filter(func(d): return d.get("peran", "") == nilai)
		"gaya": l = (l + Db.npcs).filter(func(d): return NpcLogic.gaya(d) == nilai)
		"barat": l = l.filter(func(d): return not Tempat.timur(Tempat.titik(d.rumah)) and not NpcLogic.gaya(d) in NpcLogic.ANAK)
		"timur": l = l.filter(func(d): return Tempat.timur(Tempat.titik(d.rumah)) and not NpcLogic.gaya(d) in NpcLogic.ANAK)
	return l.map(func(d): return d.id)


## Tidak sedang bertugas di jam acaranya: bukan sopir, petugas jaga, atau orang yang memang tetap di tempat kerjanya.
static func luang(s: GameState, id: String, a: Dictionary) -> bool:
	var tokoh := Db.has_def("npc", id)
	var d := Db.get_def("npc" if tokoh else "orang", id)
	if d.get("malam", false):
		return false
	var at: String = NpcLogic._entri(s, NpcLogic.jadwal(s, d, tokoh), (float(a.jam[0]) + float(a.jam[1])) * 0.5)[1]
	return not at.get_slice(":", 0) in ["kendara", "patroli", "keliling"]


# ---------------------------------------------------------------- letak di dunia
static func pusat(a: Dictionary) -> Vector2:
	return Vector2(a.pusat[0], a.pusat[1]) if a.has("pusat") else Tempat.titik(a.tempat)


## [titik berdiri, titik yang dipandang, perannya] dari bentuk tempat "acara:<id>:<peran>:<urutan>".
static func letak(at: String) -> Array:
	var b := at.split(":")
	var a := def(b[1])
	if b[0] == "tonton":
		var n := int(b[2])
		for r in a.tonton.daerah:
			var kol := int(float(r[2]) / 30.0)
			var muat := kol * int(float(r[3]) / 20.0)
			if n < muat:
				var geser := Vector2(at.hash() % 9 - 4, at.hash() / 9 % 7 - 3)
				return [Vector2(r[0] + (n % kol + 0.5) * float(r[2]) / kol, r[1] + 8.0 + floori(n / float(kol)) * 20.0) + geser, pusat(a), {}]
			n -= muat
	var p: Dictionary = a.peran[int(b[2])]
	var j := int(b[3])
	var q := pusat(a)
	var h: Array = p.get("hadap", [])
	if b.size() > 4:                                         # masih menunggu berangkat berpawai
		q = _baris(p.kumpul, j)
		h = [pusat(a).x, pusat(a).y]
	elif p.has("titik"):
		var t: Array = p.titik[j % p.titik.size()]
		q = Vector2(t[0], t[1]) + Vector2(0, 22) * floori(j / float(p.titik.size()))
		if t.size() > 2:                                     # arah 0 bawah, 2 kanan, 4 atas, 6 kiri
			var v := q + Vector2.from_angle(PI * 0.5 - float(t[2]) * PI * 0.25) * 60.0
			h = [v.x, v.y]
	elif p.has("baris"):
		var r: Array = p.baris
		q = _baris(r, j)
		if h.is_empty():                                     # barisan memandang lurus ke depan, bukan semua ke satu titik
			h = [q.x + (float(r[0]) - q.x) * 0.3, q.y - 80.0]
	elif p.has("lingkar"):
		var r: Array = p.lingkar
		var n: int = maxi(1, int(p.get("maks", 6)))
		q = Vector2(r[0], r[1]) + Vector2(cos(j * TAU / n + 0.5) * r[2], sin(j * TAU / n + 0.5) * r[3])
		if h.is_empty():
			h = [r[0], r[1]]
	return [q, Vector2(h[0], h[1]) if not h.is_empty() else pusat(a), p]


static func _baris(r: Array, j: int) -> Vector2:
	var kol := int(r[2])
	return Vector2(r[0] + (j % kol - (kol - 1) * 0.5) * r[3], r[1] + floori(j / float(kol)) * r[4])


static var _dipakai := {}          ## {kunci, titik}: hasil `lokasi` hari ini


## Semua titik yang ditempati acara hari ini, supaya tidak ada yang memarkir kendaraan di sana.
static func lokasi(s: GameState) -> PackedVector2Array:
	var kunci := "%d:%d:%s" % [s.seed_value, s.day, hari_ini(s).map(func(id): return id + Cerita.bekal(s, id))]
	if _dipakai.get("kunci", "") != kunci:
		var l := PackedVector2Array()
		for id in hari_ini(s):
			var a := def(id)
			var p := peserta(s, a)
			l.append(pusat(a))
			for o in p:
				if not a.peran[p[o][0]].has("at"):
					l.append(letak("acara:%s:%d:%d" % [id, p[o][0], p[o][1]])[0])
			for b in a.get("benda", []) + tambahan(s, id).get("benda", []):
				l.append(Vector2(b[1], b[2]))
			for m in a.get("konvoi", {}).get("mobil", []):             # tempat rombongan menepi disisihkan
				for x in [-40.0, 0.0, 40.0]:
					l.append(Vector2(m[1] + x, m[2]))
		_dipakai = {"kunci": kunci, "titik": l}
	return _dipakai.titik


## Perlengkapan yang sedang terpasang: [{id, gbr, at, padat}].
static func benda(s: GameState) -> Array:
	var out := []
	for k in hari_ini(s):
		var a := def(k)
		if s.hour < a.jam[0] - SIAP or s.hour >= a.jam[1] + BERES:
			continue
		var barang: Array = a.get("benda", []) + tambahan(s, k).get("benda", [])
		for i in barang.size():
			var b: Array = barang[i]
			out.append({"id": "acara:%s:%d" % [k, i], "gbr": b[0], "at": Vector2(b[1], b[2]), "padat": Vector2(b[3], b[4]) if b.size() > 4 else Vector2.ZERO, "geser": float(b[5]) if b.size() > 5 else 0.0})
	for i in mini(LAMPU.size(), int(s.flags.get("lampu_gang", 0))):
		out.append({"id": "lampu_gang:%d" % i, "gbr": "lampu", "at": LAMPU[i], "padat": Vector2(8, 5)})
	return out


# ---------------------------------------------------------------- akhir acara
## Setiap jam: acara yang baru berakhir meninggalkan akibat, ada atau tidak ada pemain di sana.
static func jam(sim: Sim) -> void:
	var s := sim.s
	for id in hari_ini(s):
		var a := def(id)
		if s.hour < a.jam[1] or id in s.acara.usai:
			continue
		s.acara.usai.append(id)
		if tertunda(s, a):
			continue
		var t := tambahan(s, id)
		if not t.is_empty():
			Cerita.efek(sim, t.get("dampak", {}))
			(s.acara.bekal[id] as Array).append(s.day)          # sudah terpakai: acara berikutnya kembali seperti biasa
		var d: Dictionary = a.get("dampak", {})
		if d.has("gosip"):
			_sebar(s, peserta(s, a).keys(), int(d.gosip))
		for i in int(d.get("sempadan", 0)):
			_tanam(s)
		if d.has("bersih"):
			s.acara["bersih"] = s.day
		s.lestari = clampf(s.lestari + float(d.get("lestari", 0)), 0.0, 100.0)
		s.lapor["siaga"] = clampf(Kejadian.siaga(s) + float(d.get("siaga", 0)), 0.0, 100.0)
		s.lapor["amal"] = int(s.lapor.get("amal", 0)) + int(d.get("amal", 0))
		if a.has("topik"):
			var u: Dictionary = lengkap(s, id).bahas
			if int(s.acara.get("putus", {}).get(u.id, {}).get("hari", 0)) != s.day:      # tidak ada pemain, desa tetap memutuskan
				putuskan(s, u.id, u.putus.keys()[hash("%s%d%d" % [u.id, s.day, s.seed_value]) % u.putus.size()])
		Dunia.usai_acara(sim, id)


## Kabar yang diketahui salah satu yang hadir didengar oleh semuanya.
static func _sebar(s: GameState, hadir: Array, n: int) -> void:
	for g in Sosial.terbaru(s):
		if n > 0 and hadir.any(func(id): return g.t.has(id)):
			for id in hadir:
				if not g.a.has("@" + id):
					Sosial.dengar(g, id)
			n -= 1


## Satu pohon di titik sempadan yang masih kosong.
static func _tanam(s: GameState) -> void:
	if Db.map.sempadan.size() - s.bank.size() <= SEMPADAN_MISI - int(s.stat("sempadan")): return      # sisakan titik untuk misi pemain
	for i in Db.map.sempadan.size():
		if not s.bank.has(str(i)):
			s.bank[str(i)] = s.day
			return


## Kabar pagi: acara hari ini dan keputusan musyawarah semalam.
static func hari(s: GameState) -> Array:
	var out := []
	var p: Dictionary = s.acara.get("putus", {})
	for t in p:
		if int(p[t].hari) == s.day - 1:
			out.append(_bahas(t).putus[p[t].pilih].kabar)
	for t in p:                                              # keputusan yang bekerja sedikit demi sedikit setiap hari
		var h: Dictionary = _bahas(t).putus[putusan(s, t)].get("harian", {}) if putusan(s, t) != "" else {}
		s.lestari = clampf(s.lestari + float(h.get("lestari", 0.0)), 0.0, 100.0)
		s.lapor["siaga"] = clampf(Kejadian.siaga(s) + float(h.get("siaga", 0.0)), 0.0, 100.0)
	if int(s.lapor.get("amal", 0)) >= ATAP and not s.flags.get("atap_sd", false):
		s.flags["atap_sd"] = true
		Sekolah.dekati(s, "sd", 6.0)
		out.append(Db.t("Donasinya cukup! Atap SDN 005 sudah diganti seng baru. Embernya pensiun dengan hormat."))
	for id in hari_ini(s):
		var a := def(id)
		if not a.get("rutin", false) and not a.get("rekaan", false):
			out.append(Db.t("Hari ini pukul %s: %s di %s.") % [Fmt.clock(a.jam[0]), a.nama, di(a)])
		if not tambahan(s, id).is_empty():
			out.append(tambahan(s, id).teks)
	return out


# ---------------------------------------------------------------- keputusan musyawarah
static func _bahas(t: String) -> Dictionary:
	return Db.get_def("aksi", t)


static func putuskan(s: GameState, t: String, pilih: String) -> void:
	(s.acara.get_or_add("putus", {}) as Dictionary)[t] = {"pilih": pilih, "hari": s.day}
	if t == "lampu" and pilih != "parit":                    # tiangnya berdiri seterusnya
		s.flags["lampu_gang"] = mini(LAMPU.size(), int(s.flags.get("lampu_gang", 0)) + (4 if pilih == "lampu" else 2))
	if t == "lampu" and pilih != "lampu":
		s.acara["bersih"] = s.day
	if t == "tambang" and pilih == "jalur":                  # juru ukurnya sudah bekerja: dipakai cerita jalur tambang
		s.flags["jalur_tambang"] = maxi(1, int(s.flags.get("jalur_tambang", 0)))


## Keputusan yang sedang berlaku untuk satu urusan, atau "". Berlaku sebulan sejak besoknya.
static func putusan(s: GameState, t: String) -> String:
	var p: Dictionary = s.acara.get("putus", {}).get(t, {})
	return p.pilih if not p.is_empty() and s.day > int(p.hari) and s.day <= int(p.hari) + int(Db.bal.waktu.hari_per_bulan) else ""


## Pengaruh keputusan yang sedang berlaku pada satu hal, dikalikan. Yang bukan angka 1 berarti ada keputusan tentang hal itu.
static func efek(s: GameState, k: String) -> float:
	var f := 1.0
	for t in s.acara.get("putus", {}):
		var p := putusan(s, t)
		if p != "":
			f *= float(_bahas(t).putus[p].get("efek", {}).get(k, 1.0))
	return f


## Keputusan yang masih berlaku: [{nama, kabar}, ...] untuk papan kegiatan.
static func berlaku(s: GameState) -> Array:
	var out := []
	for t in s.acara.get("putus", {}):
		var p := putusan(s, t)
		if p != "":
			out.append(_bahas(t).putus[p])
	return out


## Orang yang jadwalnya berubah karena keputusan itu: penjaga penyeberangan, peronda baru, atau pedagang yang pindah.
static func _titah(s: GameState, id: String, jam_: float) -> Array:
	for t in s.acara.get("putus", {}):
		var p := putusan(s, t)
		if p == "":
			continue
		var e := _bahas(t)
		var a: Array = e.get("atur", {}).get(p, {}).get(id, [])
		if a.is_empty() or jam_ < a[0] or jam_ >= a[1] or a.size() > 4 and not _cocok(a[4], s.weekday()) or t == "lampu" and s.day > int(s.acara.putus[t].hari) + 2:
			continue
		if s.weather in ["deras", "petir"]:
			continue
		return [a[2], a[3]]
	return []


## Truk kebun menunggu dulu di jam berangkat dan pulang sekolah.
static func truk_menunggu(s: GameState) -> bool:
	return s.weekday() < 5 and putusan(s, "truk") == "henti" and (s.hour >= 5.9 and s.hour < 7.1 or s.hour >= 11.9 and s.hour < 12.7)


# ---------------------------------------------------------------- pemain ikut
static func sudah(s: GameState, id: String) -> bool:
	return int(s.acara.get("ikut", {}).get(id, 0)) == s.day


static func kali(s: GameState, id: String) -> int:
	return int(s.acara.get("n", {}).get(id, 0))


## Alasan belum bisa ikut, atau "".
static func bisa(s: GameState, id: String) -> String:
	var a := def(id)
	if not a.has("ikut"):
		return Db.t("Acara ini cukup ditonton.")
	if not berlangsung(s, id):
		return Db.t("Dilanjutkan begitu hujan reda.") if tertunda(s, a) and id in hari_ini(s) else Db.t("Acaranya sedang tidak berlangsung.")
	if sudah(s, id):
		return Db.t("Kamu sudah ikut hari ini.")
	var lagi := int(s.acara.get("ikut", {}).get(id, -99)) + int(a.ikut.get("jeda", 0))
	if a.ikut.has("jeda") and lagi > s.day:
		return Db.t("Badanmu perlu jeda. Boleh ikut lagi hari ke-%d.") % lagi
	if Tugas.ada(s):
		return Db.t("Selesaikan dulu pekerjaan yang sedang berjalan.")
	if s.energy < float(a.ikut.get("energi", 0.0)):
		return Db.t("Perlu energi %d") % int(a.ikut.energi)
	if s.money < int(a.ikut.get("biaya", 0)):
		return Db.t("Uangmu kurang.")
	return ""


static func ikut(sim: Sim, id: String) -> String:
	var s := sim.s
	var why := bisa(s, id)
	if why != "":
		return why
	var a := lengkap(s, id)
	if int(a.ikut.get("biaya", 0)) > 0:
		Economy.pay(s, int(a.ikut.biaya), "Kegiatan warga")
	return Tugas.buat(sim, "acara:" + id, a.nama, a.ikon, Kerja.langkah(s, a.bahas.langkah if a.get("bahas", {}).has("langkah") else a.ikut.langkah, hash("%s%d%d" % [id, s.day, s.seed_value])), {"warna": a.ikut.get("seragam", "")})


## Bagian pemain selesai. Kembali isi halaman hasilnya.
static func selesai(sim: Sim, id: String, nilai: float) -> Dictionary:
	var s := sim.s
	var a := def(id)
	var bintang := Kerja.bintang(nilai)
	(s.acara.get_or_add("ikut", {}) as Dictionary)[id] = s.day
	(s.acara.get_or_add("n", {}) as Dictionary)[id] = kali(s, id) + 1
	s.bump("acara")
	var h: Variant = a.ikut.get("hasil", {})
	if h is Array:                                               # lomba: hadiahnya menurut juara
		h = h[clampi(bintang, 0, h.size() - 1)]
	var out := {"judul": a.nama, "ikon": a.ikon, "orang": a.get("pemimpin", ""), "bintang": bintang, "pesan": a.ikut.kesan[clampi(bintang - 1, 0, a.ikut.kesan.size() - 1)], "hasil": hasil(sim, h, bintang if not a.ikut.get("hasil") is Array else 2, a.nama)}
	if tambahan(s, id).has("hasil"):
		out.hasil += hasil(sim, tambahan(s, id).hasil, bintang, a.nama)
	for k in peserta(s, a):                                     # yang hadir mengingat bantuanmu
		Hubungan.tambah(s, k, 0.6 * bintang, 0.5 * bintang)
	if a.has("pemimpin"):
		Hubungan.tambah(s, a.pemimpin, 1.5 * bintang, 1.5 * bintang)
		Hubungan.catat(s, a.pemimpin, "bantu")
	sim.gain_xp(int(a.ikut.get("xp", 20)) * (1 + bintang) / 2)
	return out


## Terapkan hasil umum: uang, reputasi, lestari, barang, nilai cerita. Kembali daftar [ikon, keterangan] untuk ditampilkan.
static func hasil(sim: Sim, h: Dictionary, bintang: int, _nama: String) -> Array:
	var s := sim.s
	var kuat := [0.5, 0.7, 1.0, 1.25][clampi(bintang, 0, 3)] as float
	var out := []
	for k in h:
		match k:
			"uang":
				var n := int(snappedf(float(h.uang) * kuat, 500.0))
				Economy.earn(s, n, "Kegiatan warga")
				out.append(["koin", "+" + Fmt.rp(n)])
			"rep":
				for g in h.rep:
					Reputasi.add(s, g, float(h.rep[g]) * kuat)
				out.append(["percaya", Db.t("Nama baikmu naik")])
			"relasi":
				for o in h.relasi:
					Hubungan.tambah(s, o, float(h.relasi[o]), float(h.relasi[o]))
					out.append(["hati" if float(h.relasi[o]) > 0.0 else "seru", (Db.t("%s makin akrab denganmu") if float(h.relasi[o]) > 0.0 else Db.t("%s agak kecewa")) % Db.orang(o).nama])
			"lestari":
				s.lestari = clampf(s.lestari + float(h.lestari) * kuat, 0.0, 100.0)
				out.append(["daun", Db.t("Lestari +%d") % int(ceilf(float(h.lestari) * kuat))])
			"barang":
				for i in h.barang:
					s.bag.add(i, int(h.barang[i]))
					out.append([i if Art.has("ikon/" + i) else "tas", "%d %s" % [int(h.barang[i]), Db.items[i].nama]])
			"energi":
				s.energy = minf(s.max_energy(), s.energy + float(h.energi))
				out.append(["energi", Db.t("Energi +%d") % int(h.energi)])
			"siaga":
				s.lapor["siaga"] = clampf(Kejadian.siaga(s) + float(h.siaga) * kuat, 0.0, 100.0)
				out.append(["apar", Db.t("Kesiapan warga +%d%%") % int(ceilf(float(h.siaga) * kuat))])
			"amal":
				var n := int(snappedf(float(h.amal) * kuat, 5000.0))
				s.lapor["amal"] = int(s.lapor.get("amal", 0)) + n
				out.append(["uang", Db.t("Donasi terkumpul %s") % Fmt.rp(n)])
			"stat": s.bump(h.stat)
			"flag": s.flags[h.flag] = true
			"sekolah":
				Sekolah.dekati(s, h.sekolah, 5.0 * kuat)
				out.append(["sekolah", Db.t("%s makin mengenalmu") % Db.get_def("sekolah", h.sekolah).nama])
			"bersih": s.acara["bersih"] = s.day                  # parit bersih: genangan lebih cepat surut
			"sempadan":
				for i in int(h.sempadan):
					_tanam(s)
			"gosip":
				var n := int(h.gosip)
				for g in Sosial.terbaru(s):
					if n > 0 and not g.a.has(Sosial.PEMAIN):
						out.append(["gosip", Sosial.teks(s, g)])
						n -= 1
			"putus": putuskan(s, h.putus[0], h.putus[1])
			"jadwal": jadwalkan(s, h.jadwal[0], s.day + int(h.jadwal[1]))
			_: push_error("Hasil acara tidak dikenal: " + k)
	return out


# ---------------------------------------------------------------- jajan dan permainan di acara
static func harga_jajan(s: GameState, id: String, i: int) -> int:
	return int(snappedf(float(def(id).jajan[i][1]) * float(tambahan(s, id).get("jajan", 1.0)), 500.0))


static func jajan(sim: Sim, id: String, i: int) -> String:
	var s := sim.s
	if not berlangsung(s, id):
		return Db.t("Acaranya sedang tidak berlangsung.")
	var j: Array = def(id).jajan[i]
	if not Economy.pay(s, harga_jajan(s, id, i), "Belanja"):
		return Db.t("Uang belum cukup")
	s.bag.add(j[0], 1)
	s.bump("belanja")
	sim.after()
	return ""


## Sisa kesempatan main hari ini, paling banyak tiga kali.
static func sisa_main(s: GameState, id: String) -> int:
	return 3 - (int(s.sekali.get("main_kali", 0)) if int(s.sekali.get("main_" + id, 0)) == s.day else 0)


static func main(sim: Sim, id: String) -> String:
	var s := sim.s
	var m: Dictionary = def(id).main
	if not berlangsung(s, id):
		return Db.t("Acaranya sedang tidak berlangsung.")
	if sisa_main(s, id) <= 0:
		return Db.t("Mas Eko bilang cukup tiga kali. Yang lain mau coba juga.")
	if not Economy.pay(s, int(m.harga), "Kegiatan warga"):
		return Db.t("Uang belum cukup")
	s.sekali["main_kali"] = 4 - sisa_main(s, id)
	s.sekali["main_" + id] = s.day
	return ""


## Hadiah menurut nilai permainannya: [barang, jumlah] atau [].
static func hadiah(sim: Sim, id: String, nilai: float) -> Array:
	for h in def(id).main.hadiah:
		if nilai >= float(h[0]):
			sim.s.bag.add(h[1], int(h[2]))
			sim.s.bump("menang_main")
			sim.after()
			return [h[1], int(h[2])]
	return []


# ---------------------------------------------------------------- lomba tandan
## Nilai satu tandan di mata juri: berat rata-rata, mutu, dan mutasinya.
static func nilai_tandan(l: Dictionary) -> float:
	return snappedf(float(l.kg) / maxf(1.0, l.n) * float(Db.bal.pasar.mutu[l.q]) * pow(Mutation.multiplier(l.m), 0.25), 0.1)


## Lot terbaik di tas pemain, atau {}.
static func tandan(s: GameState) -> Dictionary:
	var best := {}
	for l in s.bag.lots:
		if best.is_empty() or nilai_tandan(l) > nilai_tandan(best):
			best = l
	return best


static func lomba(s: GameState, id: String) -> Dictionary:
	return (def(id).lomba as Dictionary).merged(tambahan(s, id).get("lomba", {}), true)


## Urutan peserta lomba: [[orang, nilai], ...] dari yang tertinggi. Pemain ikut sebagai "" sesudah mendaftar.
static func papan_lomba(s: GameState, id: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%d%d" % [id, s.day, s.seed_value])
	var out := []
	for e in lomba(s, id).saingan:
		var n := snappedf(rng.randf_range(float(e[1]), float(e[2])), 0.1)
		if s.flags.get("jembatan", false) or not Tempat.timur(Tempat.titik(rumah(e[0]))):
			out.append([e[0], n])
	if int(s.sekali.get("lomba_" + id, 0)) == s.day:
		out.append(["", float(s.sekali.get("lomba_nilai", 0.0))])
	out.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else a[0] == "")
	return out


## Ikutkan tandan terbaik. Tandannya hanya dipajang, jadi kembali ke tas. Kembali alasan gagal atau "".
static func ikut_lomba(sim: Sim, id: String) -> String:
	var s := sim.s
	if not berlangsung(s, id):
		return Db.t("Acaranya sedang tidak berlangsung.")
	if int(s.sekali.get("lomba_" + id, 0)) == s.day:
		return Db.t("Kamu sudah ikut hari ini.")
	var l := tandan(s)
	if l.is_empty():
		return Db.t("Bawa tandan hasil panenmu dulu.")
	s.sekali["lomba_" + id] = s.day
	s.sekali["lomba_nilai"] = nilai_tandan(l)
	s.bump("lomba")
	var h: Array = lomba(s, id).hadiah
	var j := juara(s, id)
	if j <= h.size():
		hasil(sim, h[j - 1], 2, "")
		if j == 1:
			s.bump("juara_tandan")
			Sosial.tentang_pemain(s, "lomba")
	sim.gain_xp(20 if j > h.size() else 50 - 10 * j)
	sim.after()
	return ""


## Peringkat pemain di lomba hari ini, mulai dari 1. 0 kalau belum ikut.
static func juara(s: GameState, id: String) -> int:
	return papan_lomba(s, id).find_custom(func(e): return e[0] == "") + 1


## Titik ikut serta yang bisa ditekan di dunia.
static func sasaran(s: GameState) -> Array:
	var out := []
	if Tugas.ada(s):
		return out
	for id in kini(s):
		var a := def(id)
		out.append({"jenis": "acara", "id": id, "pos": pusat(a), "r": 58.0, "teks": a.nama, "ikon": a.ikon})
	return out
