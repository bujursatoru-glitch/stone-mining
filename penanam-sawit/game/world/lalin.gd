class_name Lalin
extends Node
## Lalu lintas dunia. Setiap kendaraan punya tugas dari data/lalin.json: rute, jam, muatan, dan tempat parkir. Warga yang punya
## kendaraan pribadi memakainya untuk bepergian jauh. Yang dekat layar melaju lengkap: lajur kiri, lampu merah, jarak aman,
## mendahului, dan klakson. Yang jauh hanya dimajukan beberapa kali sedetik.

const REM := 230.0
const GAS := 95.0
const JEDA_JAUH := 0.25
const JAUH := 1.6                    ## di luar layar perjalanan dipersingkat
const PANDANG := [2.0, 16.0, 34.0, 54.0, 76.0, 100.0, 126.0, 154.0]
const KAKI := 900.0                  ## lebih dekat dari ini warga berjalan kaki saja
## Awalan nama gambar -> [laju wajar, suara mesin, setengah lebar]
const SIFAT := {
	"sepeda": [84.0, "", 7.0], "motor_kebun": [104.0, "motor", 8.0], "motor": [150.0, "motor", 7.0],
	"truk_tambang": [96.0, "diesel", 15.0], "truk": [118.0, "diesel", 14.0], "traktor": [58.0, "diesel", 13.0],
	"bus": [124.0, "diesel", 14.0], "damkar": [150.0, "diesel", 14.0], "van": [132.0, "mobil", 12.0], "ambulans": [168.0, "mobil", 12.0],
	"angkot": [136.0, "mobil", 12.0], "pickup": [130.0, "mobil", 12.0], "polisi": [150.0, "mobil", 12.0], "dinas": [146.0, "mobil", 12.0],
	"mobil": [150.0, "mobil", 12.0], "perahu": [62.0, "perahu", 10.0]}
const SISI := [36.0, 24.0, 52.0, -30.0]      ## geseran yang dicoba sopir untuk melewati yang menghalangi, dari yang paling biasa
const BOSAN := 8.0                ## sesudah tertahan selama ini sopir puas dengan celah yang lebih sempit
const HALAMAN := 520.0             ## halaman parkir terjauh dari jalan yang masih masuk akal
const TEPI_PETA := {"utara": Vector2(3968, -60), "barat": Vector2(-3130, 1517), "timur": Vector2(9088, -60), "kebun_timur": Vector2(8570, 4301)}

var cars: Array[Mobil] = []
var sopir: Awak                    ## sopir yang turun bekerja di singgahannya
var _licin := 1.0                  ## laju di jalan yang sedang rusak, dihitung sekali per bingkai
var per_id := {}
var w: World
var grid: WorldGrid
var jalan: Jaringan
var halang := []                     ## [titik, jari-jari] benda di jalan akibat kejadian
var tampak: Array[Mobil] = []
var _simpang := PackedVector2Array() ## tengah persimpangan yang berlampu
var _giliran := 0
var _pintu := []                     ## titik yang tidak boleh tertutup kendaraan parkir
var _halte := PackedVector2Array()   ## titik jalan tempat angkot, bus, dan mobil dinas singgah: tepinya dibiarkan kosong
var _cek_bebas := 0.0


func siapkan(world: World) -> void:
	w = world
	grid = w.grid
	jalan = w.penduduk.jalan
	sopir = Awak.new(self)
	var merah: Array = Db.map.benda.filter(func(b): return (b[0] as String).begins_with("lampu_merah"))
	for i in range(0, merah.size() - 1, 2):
		_simpang.append(Vector2(merah[i][1] + merah[i + 1][1], merah[i][2] + merah[i + 1][2]) * 0.5)
	for k in Db.map.tempat:
		_pintu.append(Vector2(Db.map.tempat[k][0], Db.map.tempat[k][1]))
	for d in Db.traffic.tugas:
		_buat(d.id, d, d.varian if d.varian is String else d.varian[0])
		if not d.has("sungai"):
			for h: String in d.get("henti", []) + d.get("antar", []) + d.get("jembatan", []):
				var x := jalan.dekat(_letak(h), true)
				if not x.is_empty() and not _halte.has(x.titik): _halte.append(x.titik)
	for n in w.penduduk.semua:
		var k: String = Db.traffic.pribadi.get(n.id, "")
		if k != "":
			_buat("w:" + n.id, {"id": "w:" + n.id, "varian": k}, k)


func _buat(id: String, d: Dictionary, varian: String) -> Mobil:
	var m := Mobil.new()
	m.id = id
	m.def = d
	m.node = Kendaraan.new(varian, Vector2.ZERO)
	m.node.visible = false
	w.sorted.add_child(m.node)
	_ganti(m, varian)
	if d.has("parkir"):
		var p: Array = Db.map.parkir[d.parkir]
		m.pulang = Vector2(p[0], p[1])
		m.pulang_ang = Kemudi.dari16(int(p[2]))
	cars.append(m)
	per_id[id] = m
	return m


## Ganti jenis kendaraan: gambar, laju, suara, dan ukuran badannya.
func _ganti(m: Mobil, varian: String) -> void:
	m.varian = varian
	m.diam = varian
	for a in [varian + "p", varian + "_p", varian.get_slice("_", 0) + "_p"]:
		if (varian.begins_with("motor") or varian.begins_with("sepeda") or varian.begins_with("traktor")) and Art.has("k/%s/4/0" % a):
			m.diam = a
			break
	m.isi = m.def.get("isi", "")
	for k in SIFAT:
		if varian.begins_with(k):
			m.wajar = m.def.get("laju", SIFAT[k][0])
			m.suara = SIFAT[k][1]
			m.badan = Vector2(Art.rect("k/%s/4/0" % varian).size.x * 0.46, SIFAT[k][2])
			break
	_gambar(m)


func _gambar(m: Mobil) -> void:
	m.node.varian = m.diam if m.st in ["parkir", "luar"] else (m.isi if m.muatan and m.isi != "" else m.varian)


# ---------------------------------------------------------------- waktu dan tugas
## Semua kendaraan ditempatkan menurut jam sekarang: sesudah memuat, tidur, atau jembatan dibuka.
## Kendaraan dinas dan angkutan kembali ke rute atau pangkalannya, sebelum orang ditempatkan. Kendaraan pribadi menyusul lewat atur_pribadi().
func atur_ulang() -> void:
	sopir.bubar()
	for m in cars:
		if m.st == "pinjam":
			continue
		_angkat(m)
		m.penumpang.clear()
		m.st = "luar"
		m.line = PackedVector2Array()                # rute lamanya tidak berlaku lagi: kalau tersisa, ia bisa terlempar ke sana saat dimundurkan
		m.at = 0.0
		m.v = 0.0
		m.salip = 0.0
		m.mau_salip = 0.0
		m.muatan = false
		m.selesai = -1
		m.sela = false
		m.perintah = {}
		m.sirene = ""
		m.node.visible = false
	for m in cars:
		if m.st == "pinjam" or m.id.begins_with("w:"):
			continue
		var j := _jendela(m)
		if m.def.has("sungai") or m.def.has("tepi"):
			m.wait = randf_range(0.0, 14.0)
		elif j < 0 or m.def.get("sekali", false) and w.sim.s.hour > float(m.def.jam[j][0]) + 0.7:
			if j >= 0:
				m.selesai = w.sim.s.day * 10 + j
			_ke_parkir(m)
		elif m.def.get("sekali", false):
			_ke_parkir(m)
		else:                                          # sudah di tengah rutenya
			m.henti = _daftar(m, j)
			if m.henti.is_empty():
				_ke_parkir(m)
				continue
			if not _di_rute(m):
				_ke_parkir(m)
				continue
			m.st = "singgah"
			m.wait = randf_range(0.5, 6.0)
			_gambar(m)


## Kendaraan pribadi diparkir di dekat pemiliknya.
func atur_pribadi() -> void:
	for m in cars:
		if m.id.begins_with("w:") and m.st != "pinjam":
			_taruh_pribadi(m)


## Letakkan di lajur kiri dekat salah satu singgahannya yang belum terisi kendaraan lain.
func _di_rute(m: Mobil) -> bool:
	var awal := randi() % m.henti.size()
	for i in m.henti.size():
		m.ke = (awal + i) % m.henti.size()
		var c := jalan.dekat(_letak(m.henti[m.ke]), true)
		if c.is_empty():
			continue
		var r: Jaringan.Ruas = c.r
		var u := (Jaringan.titik_di(r, c.at + 9.0) - Jaringan.titik_di(r, c.at - 9.0)).normalized() * (1.0 if randf() < 0.5 else -1.0)
		m.ang = u.angle()
		m.pos = c.titik + Vector2(u.y, -u.x) * (Jaringan.LAJUR[r.tipe] + 12.0)
		if not cars.any(func(o): return o != m and (o as Mobil).st == "singgah" and (o as Mobil).kotak().grow(20).intersects(m.kotak())):
			return true
	return false


func buka_jembatan() -> void:
	for m in cars:
		if m.st == "singgah" and m.def.has("jembatan"):
			m.henti = []


## Kendaraan pribadi diparkir di tepi jalan dekat pemiliknya.
func _taruh_pribadi(m: Mobil) -> void:
	_angkat(m)
	var n: Warga = w.penduduk.per_id[m.id.substr(2)]
	var t := cari_tepi(n.pos, m)
	if t.is_empty():
		m.st = "luar"
		m.node.visible = false
		return
	m.pos = t.pos
	m.ang = t.ang
	_parkirkan(m)


## Jendela jam yang sedang berlaku untuk tugas ini, atau -1.
func _jendela(m: Mobil) -> int:
	var s := w.sim.s
	if m.def.has("hari") and not m.def.hari.any(func(h): return int(h) == s.weekday()):
		return -1
	if s.weather in ["deras", "petir"] and (m.varian.begins_with("sepeda") or m.def.get("kering", false)):
		return -1
	if m.def.has("flag") and not s.flags.get(m.def.flag, false):
		return -1
	if s.hour < 10.0 and m.varian.begins_with("truk_tambang") and Acara.efek(s, "tambang_siang") != 1.0:
		return -1                                      # hasil aksi damai: tidak lewat pada jam sibuk pagi
	for i in m.def.jam.size():
		if s.hour >= m.def.jam[i][0] and s.hour < m.def.jam[i][1]:
			return i
	return -1


## Daftar singgah: rute biasa, rute sesudah jembatan terbuka, atau rute sore yang dibalik.
func _daftar(m: Mobil, j: int) -> Array:
	var l: Array = m.def.jembatan if m.def.has("jembatan") and w.sim.s.flags.get("jembatan", false) else m.def.get("henti", [])
	if m.def.has("antar"):                             # muat di pangkalannya, lalu mengantar ke beberapa alamat yang berbeda setiap jalan
		var a := (m.def.antar as Array).filter(func(k): return Tempat.terjangkau(w.sim.s, _letak(k)))
		a.shuffle()
		return l + a.slice(0, int(m.def.get("alamat", 3)))
	if m.def.get("balik", false) and j % 2 == 1:
		l = l.duplicate()
		l.reverse()
	return l


func _letak(at: String) -> Vector2:
	return Penduduk.titik(at)


## Tempat menunggu kendaraan `k` yang paling dekat dari titik ini.
func tunggu(k: String, dari: Vector2) -> Vector2:
	var m: Mobil = per_id.get(k)
	if m == null:
		return dari
	var best := m.pulang if m.pulang != Vector2.INF else dari
	for h in _daftar(m, 0):
		var q := _letak(h)
		if q.distance_to(dari) < best.distance_to(dari):
			best = q
	return best


# ---------------------------------------------------------------- parkir
func _parkirkan(m: Mobil) -> void:
	m.st = "parkir"
	m.v = 0.0
	m.salip = 0.0
	m.mau_salip = 0.0
	m.muatan = false
	m.sirene = ""
	m.solid = m.kotak()
	grid.add_solid(m.solid)
	grid.refresh_path(m.solid.grow(10))
	if w.player != null and w.player.pos.distance_squared_to(m.pos) < 14400.0 and w.tumpang != null and w.tumpang.m == null: w.player.lepaskan()
	_gambar(m)
	_tampil(m, 0.0, true)


func _angkat(m: Mobil) -> void:
	if m.solid.size == Vector2.ZERO:
		return
	grid.remove_solid(m.solid)
	grid.refresh_path(m.solid.grow(10))
	m.solid = Rect2()


func _ke_parkir(m: Mobil) -> void:
	if m.pulang == Vector2.INF:
		m.st = "luar"
		return
	m.pos = m.pulang
	m.ang = m.pulang_ang
	_parkirkan(m)


## Tempat kosong di tepi jalan dekat tujuan: {pos, ang}. {} kalau tidak ada.
func cari_tepi(ke: Vector2, m: Mobil) -> Dictionary:
	var x := jalan.dekat(ke, true, 1000.0)
	if x.is_empty():
		return {}
	var r: Jaringan.Ruas = x.r
	var dekat := (_pintu + Array(Acara.lokasi(w.sim.s))).filter(func(q): return absf(q.x - ke.x) < 760.0 and absf(q.y - ke.y) < 760.0)
	var lain := cars.filter(func(o): return o != m and o.st == "parkir" and o.pos.distance_to(ke) < 860.0)
	var gawat := Array(Kejadian.lokasi(w.sim.s))
	var halte := Array(_halte).filter(func(q): return absf(q.x - ke.x) < 860.0 and absf(q.y - ke.y) < 860.0)
	var ruang := 62.0 + m.badan.x
	for i in 30:
		var s: float = x.at + ceilf(i / 2.0) * 44.0 * (1.0 if i % 2 == 1 else -1.0)
		if s < 96.0 or s > r.panjang - 96.0:
			continue
		var c := Jaringan.titik_di(r, s)
		var u := (Jaringan.titik_di(r, s + 9.0) - Jaringan.titik_di(r, s - 9.0)).normalized()
		if u.rotated(-PI * 0.5).dot(ke - c) < 0.0:
			u = -u
		if halte.any(func(p): return absf((p - c).dot(u)) < ruang and absf((p - c).dot(u.orthogonal())) < 40.0):
			continue
		for sisi in 2:
			var q := c + Vector2(u.y, -u.x) * float(Jaringan.TEPI[r.tipe])
			var b := m.kotak(q, u.angle())
			if gawat.any(func(p): return q.distance_to(p) < 215.0):
				u = -u
				continue
			if not grid.blocked(q, b.size * 0.5 + Vector2(2, 2)) and _tersambung(c, q) and not dekat.any(func(p): return b.grow(26).has_point(p)) and not lain.any(func(o): return (o as Mobil).kotak().grow(12).intersects(b)):
				return {"pos": q, "ang": u.angle()}
			u = -u
	return {}


## Dari jalan ke titik parkir ini tidak terhalang pagar atau dinding.
func _tersambung(c: Vector2, q: Vector2) -> bool:
	var n := ceili(c.distance_to(q) / 7.0)
	for i in range(1, n):
		if grid.blocked(c.lerp(q, float(i) / n), Vector2(7, 5)):
			return false
	return true


# ---------------------------------------------------------------- lintasan
## Jalan masuk dari halaman ke jalan raya: lurus kalau lapang, kalau tidak lewat petak.
func _halaman(a: Vector2, b: Vector2) -> PackedVector2Array:
	var n := int(ceil(a.distance_to(b) / 14.0))
	var bebas := true
	for i in range(2, n):
		if grid.blocked(a.lerp(b, float(i) / n), Vector2(12, 8)):
			bebas = false
			break
	if bebas:
		return PackedVector2Array([a, b])
	var l := grid.path(a, b)
	if l.is_empty() or l[-1].distance_to(b) > 60.0:
		return PackedVector2Array([a, b])
	var out := PackedVector2Array([a])
	for i in range(2, l.size() - 1, 3):
		out.append(l[i])
	out.append(b)
	return out


## Susun perjalanan dari tempatnya sekarang ke `ke`. `singgah` berhenti di tepi jalan; kalau tidak, masuk sampai ke titik parkirnya.
func _berangkat(m: Mobil, ke: Vector2, singgah: bool, ang_akhir := NAN) -> bool:
	var l := _sungai(m, ke) if m.def.has("sungai") else jalan.lajur(m.pos, ke, grid)
	if l.size() < 2:
		return false
	if not singgah and l[-1].distance_to(ke) > (60.0 if m.def.has("tepi") else HALAMAN) or m.def.has("tepi") and m.st == "luar" and l[0].distance_to(m.pos) > 60.0:
		return false                                   # jalannya sedang ditutup: jangan memotong lewat lahan
	var awal := PackedVector2Array([m.pos])
	var masuk := m.pos.distance_to(l[0])
	if masuk > 90.0:                                   # keluar dari halaman
		awal = _halaman(m.pos, l[0])
		awal.remove_at(awal.size() - 1)
	else:
		var dir := (l[1] - l[0]).normalized()
		if m.st != "parkir" and m.depan().dot(dir) < -0.35:       # putar balik di jalan
			var f := m.depan()
			var kanan := Vector2(-f.y, f.x)
			var lebar := maxf(26.0, (l[0] - m.pos).dot(kanan))
			for t in [0.25, 0.5, 0.75]:
				awal.append(m.pos + f * sin(t * PI) * lebar * 0.75 + kanan * lebar * (0.5 - 0.5 * cos(t * PI)))
		else:                                          # masuk ke lajur sedikit demi sedikit
			while l.size() > 2 and l[0].distance_to(m.pos) < 170.0 and (l[0].distance_to(m.pos) < 60.0 or (l[0] - m.pos).dot(dir) < 20.0) and l[0].distance_to(l[1]) < 90.0:      # hanya titik di dekatnya: jalan yang berbelok balik tidak ikut terpangkas
				l.remove_at(0)
			if l[0].distance_to(m.pos) < 60.0:
				l[0] = l[0].move_toward(l[1], 60.0)
	awal.append_array(l)
	l = awal
	if singgah:
		if not m.def.has("sungai"):
			_menepi(l, _pinggir(m, l[-1]))
	elif l[-1].distance_to(ke) > 12.0:
		var h := _halaman(ke, l[-1])
		h.reverse()
		l.append_array(h.slice(1))
		if not is_nan(ang_akhir) and h.size() == 2 and l[-2].distance_to(ke) > 40.0:       # masuk searah dengan arah parkirnya
			l.insert(l.size() - 1, ke - Vector2.from_angle(ang_akhir) * minf(34.0, l[-2].distance_to(ke) * 0.45))
	m.pasang(Jaringan.rapikan(l), REM)
	_garis_henti(m)
	_angkat(m)
	m.st = "jalan"
	m.salip = 0.0
	m.mau_salip = 0.0
	m.macet = 0.0
	m.tahan = 0.0
	m.celah = INF
	_gambar(m)
	return true


## Seberapa jauh ia menepi di `di`. Di depan acara yang kerucut atau panggungnya sampai ke tepi jalan, ia berhenti di lajurnya saja.
func _pinggir(m: Mobil, di: Vector2) -> float:
	if m.pinggir >= 0.0:
		return m.pinggir
	for b in Acara.benda(w.sim.s):
		if absf(b.at.x - di.x) < 150.0 and absf(b.at.y - di.y) < 44.0:
			return 0.0
	return float(m.def.get("tepi_px", 15.0))


## Titik terakhir digeser ke kiri supaya kendaraan yang singgah tidak menutup lajur.
static func _menepi(l: PackedVector2Array, px: float) -> void:
	var n := l.size()
	var u := (l[n - 1] - l[n - 2]).normalized()
	if l[n - 1].distance_to(l[n - 2]) > 84.0:
		l.insert(n - 1, l[n - 1] - u * 74.0)
	l[-1] += Vector2(u.y, -u.x) * px


## Jarak garis henti setiap lampu merah yang dilewati.
func _garis_henti(m: Mobil) -> void:
	for c in _simpang:
		var r := Rect2(c - Vector2(139, 139), Vector2(278, 278))        # garis henti sebelum zebra cross
		for i in range(1, m.line.size()):
			var a := m.line[i - 1]
			var b := m.line[i]
			if Geometry2D.get_closest_point_to_segment(c, a, b).distance_squared_to(c) > 9801.0:
				continue
			var n := maxi(1, int(a.distance_to(b) / 8.0))
			var kena := -1.0
			for k in n + 1:
				if r.has_point(a.lerp(b, float(k) / n)):
					kena = float(k) / n
					break
			if kena >= 0.0:
				if i > 1 or kena > 0.0:
					m.lampu.append([lerpf(m.jarak[i - 1], m.jarak[i], kena) - m.badan.x, absf(b.y - a.y) > absf(b.x - a.x)])
				break


## Alur sungai dari baris terdekat ke baris tujuan, sedikit ke kiri dari tengah.
func _sungai(m: Mobil, ke: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var a := clampi(int(m.pos.y / 64.0), 0, Db.map.sungai.size() - 1)
	var b := clampi(int(ke.y / 64.0), 0, Db.map.sungai.size() - 1)
	var i := a
	while i != b:
		out.append(Vector2(Db.map.sungai[i][0] + (26.0 if b < a else -26.0) * -1.0, i * 64.0 + 32.0))
		i += signi(b - a)
	return out


# ---------------------------------------------------------------- tiap bingkai
func tick(delta: float, view: Rect2) -> void:
	_cek_bebas -= delta
	if _cek_bebas <= 0.0:
		_cek_bebas = 1.0
		_kosongkan()
	var near := view.grow(170)
	_licin = lerpf(1.0, w.sim.s.event_effect("jalan"), 0.4)
	var baru: Array[Mobil] = []
	tampak.clear()
	for m in cars:
		var dulu := m.dekat
		m.dekat = m.st != "luar" and m.st != "pinjam" and (near.has_point(m.pos) or w._t < m.lekat)
		if m.dekat:
			tampak.append(m)
			if not dulu and m.st in ["jalan", "singgah"] and m.line.size() > 1: baru.append(m)
		elif m.node.visible:
			m.node.visible = false
	sopir.tick(delta)
	for m in baru:
		_beri_jarak(m)
		m.lekat = w._t + 6.0                         # yang dimundurkan sampai keluar layar jangan langsung dianggap baru lagi: ia akan mundur terus
	for m in tampak:
		_maju(m, delta)
		m.lewat = w._t
	for i in mini(cars.size(), ceili(cars.size() * delta / (JEDA_JAUH if Settings.tier() > 0 else JEDA_JAUH * 1.7))):
		_giliran = (_giliran + 1) % cars.size()
		var m := cars[_giliran]
		if not m.dekat:
			_maju(m, minf(w._t - m.lewat, 1.5))
			m.lewat = w._t


## Jalan yang dikosongkan untuk acara. Yang akan lewat sana memutar, yang sudah di dalamnya dibiarkan keluar.
func _kosongkan() -> void:
	var l := Acara.tutup(w.sim.s)
	if jalan.bebaskan(l) and not l.is_empty():
		for m in cars:
			if m.st == "jalan" and not m.def.has("sungai") and _lewat_bebas(m):
				_alihkan(m)
			elif m.st == "singgah" and m.perintah.is_empty() and m.ke != -2:      # sedang berhenti di dalamnya: selesaikan dulu, jangan parkir di tengah acara
				var x := jalan.dekat(m.pos, true, 90.0, true)
				if not x.is_empty() and (x.r as Jaringan.Ruas).larang: m.wait = minf(m.wait, 0.5)


## Sisa perjalanannya masih memasuki ruas yang dikosongkan.
func _lewat_bebas(m: Mobil) -> bool:
	var x := jalan.dekat(m.pos, true, 90.0, true)
	if not x.is_empty() and (x.r as Jaringan.Ruas).larang:
		return false
	for i in range(m.seg, m.line.size()):
		var y := jalan.dekat(m.line[i], true, 44.0, true)
		if not y.is_empty() and (y.r as Jaringan.Ruas).larang and minf(y.at, (y.r as Jaringan.Ruas).panjang - y.at) > 70.0:
			return true
	return false


func _alihkan(m: Mobil) -> void:
	if not m.perintah.is_empty():
		_berangkat(m, m.perintah.ke, true)
	elif m.def.has("tepi"):
		for t in [m.henti[0]] + m.def.tepi:            # ujung jalannya tertutup: keluar lewat ujung lain
			if _berangkat(m, TEPI_PETA[t], false):
				m.henti = [t]
				break
	elif m.ke >= 0 and m.ke < m.henti.size() and not m.id.begins_with("w:"):
		_berangkat(m, _letak(m.henti[m.ke]), true)


## Kendaraan yang baru masuk layar dimundurkan kalau menumpuk dengan yang sudah ada.
func _beri_jarak(m: Mobil) -> void:
	for i in 14:
		var b := m.kotak().grow(34)
		if m.at < 40.0 or not tampak.any(func(o): return o != m and (o as Mobil).st != "parkir" and b.intersects((o as Mobil).kotak())):
			break
		m.at -= 24.0
		m.seg = 1
		_letakkan(m, 0.0, true)
	_lihat(m)
	m.v = minf(m.v, sqrt(2.0 * REM * 0.6 * maxf(0.0, m.celah - 12.0)))


func _maju(m: Mobil, delta: float) -> void:
	match m.st:
		"parkir", "luar":
			m.cek -= delta
			if m.cek <= 0.0:
				m.cek = randf_range(0.5, 1.1)
				_tugas(m)
			if m.st == "parkir" and m.dekat:
				m.node.visible = true
		"singgah":
			m.wait -= delta
			if m.wait <= 0.0:
				_lanjut(m)
			_tampil(m, delta, false)
		"jalan":
			_laju(m, delta)
			_tampil(m, delta, false)


## Yang terparkir memeriksa apakah sudah waktunya berangkat.
func _tugas(m: Mobil) -> void:
	if m.id.begins_with("w:"):
		return
	if not m.perintah.is_empty():
		if _berangkat(m, m.perintah.ke, true):
			m.ke = -2
		return
	if m.def.has("sungai"):
		_layar(m)
		return
	var j := _jendela(m)
	if j < 0 or m.varian.begins_with("truk") and Acara.truk_menunggu(w.sim.s):
		return
	if m.def.has("tepi"):
		_melintas(m)
		return
	if m.def.get("sekali", false) and m.selesai == w.sim.s.day * 10 + j:
		return
	var sopir: Array = w.penduduk.kendara.get(m.id, [])
	if sopir.is_empty() and m.def.get("sopir", false) and w.sim.s.hour < float(m.def.jam[j][0]) + 0.6:
		return                                         # menunggu sopirnya datang
	m.henti = _daftar(m, j)
	m.ke = -1
	if m.pulang == Vector2.INF:                        # tidak punya pangkalan: muncul di singgahan pertama, di luar layar
		var c := jalan.dekat(_letak(m.henti[0]), true)
		if c.is_empty() or w.view.grow(260).has_point(c.titik):
			m.cek = 2.0
			return
		m.pos = c.titik
		m.ke = 0
	m.selesai = w.sim.s.day * 10 + j
	_naikkan(m)
	_lanjut(m)


## Perahu warga: menyusuri sungai bolak-balik lalu singgah di dermaga.
func _layar(m: Mobil) -> void:
	if _jendela(m) < 0:
		m.st = "luar"
		return
	var y: Array = m.def.sungai
	if m.st == "luar":
		m.pos = Vector2(Db.map.sungai[int(y[0] / 64.0)][0], y[0])
		m.ang = PI * 0.5
	m.ke = 1 if absf(m.pos.y - y[0]) < absf(m.pos.y - y[1]) else 0
	if not _berangkat(m, Vector2(m.pos.x, y[m.ke]), true):
		m.st = "luar"


## Kendaraan yang hanya lewat: masuk dari satu tepi peta, keluar di tepi lain.
func _melintas(m: Mobil) -> void:
	m.wait -= 0.8
	if m.wait > 0.0:
		return
	var l: Array = m.def.tepi.duplicate()
	if not w.sim.s.flags.get("jembatan", false):
		l.erase("barat" if l.size() > 2 else "")
	l.shuffle()
	if m.def.varian is Array:
		_ganti(m, m.def.varian[randi() % m.def.varian.size()])
	m.pos = TEPI_PETA[l[0]]
	m.ang = 0.0
	m.muatan = false
	m.ke = 0
	m.henti = [l[1]]
	if not _berangkat(m, TEPI_PETA[l[1]], false):
		m.wait = 20.0
		return
	m.ang = (m.line[1] - m.line[0]).angle()
	m.v = m.wajar * 0.8


## Selesai di satu tempat: ke tempat berikutnya, mengulang, atau pulang.
func _lanjut(m: Mobil) -> void:
	if not m.perintah.is_empty() or m.ke == -2:
		m.wait = 0.4
		return
	if m.sela:
		m.sela = false
		if m.ke >= 0 and m.ke < m.henti.size() and _berangkat(m, _letak(m.henti[m.ke]), true):
			return
	if m.def.has("sungai"):
		m.st = "parkir"
		_layar(m)
		return
	if m.def.has("tepi"):
		m.st = "luar"
		m.node.visible = false
		m.wait = randf_range(6.0, 26.0)
		return
	_naikkan(m)                                        # yang baru sampai di halte masih sempat ikut
	var j := _jendela(m)
	var muat: Array = m.def.get("muat", [])
	m.ke += 1
	if m.ke >= m.henti.size():
		m.henti = _daftar(m, maxi(0, j))
		m.ke = 0 if not m.def.get("sekali", false) and j >= 0 and not m.henti.is_empty() else -1
	elif j < 0 and not m.def.get("sekali", false):
		m.ke = -1
	if m.ke < 0:
		_pulang(m)
		return
	if not muat.is_empty():
		m.muatan = muat.any(func(k): return int(k) == posmod(m.ke - 1, m.henti.size()))
	if not _berangkat(m, _letak(m.henti[m.ke]), true):
		_pulang(m)


func _pulang(m: Mobil) -> void:
	m.ke = -1
	if m.pulang == Vector2.INF:
		if m.dekat:                                    # jangan menghilang di depan mata
			m.wait = 3.0
			m.ke = 0
			m.st = "singgah"
			return
		_turunkan(m, true)
		m.st = "luar"
		m.node.visible = false
		return
	if m.pos.distance_to(m.pulang) < 14.0:
		m.ang = m.pulang_ang
		_turunkan(m, true)
		_parkirkan(m)
		return
	if not _berangkat(m, m.pulang, false, m.pulang_ang):
		_turunkan(m, true)
		_ke_parkir(m)


func _tiba(m: Mobil) -> void:
	m.v = 0.0
	if m.id.begins_with("w:"):
		_tiba_pribadi(m)
		return
	if not m.perintah.is_empty():
		m.st = "singgah"
		m.wait = 1.0
		var cb: Callable = m.perintah.get("sampai", Callable())
		m.perintah = {}
		m.ke = -2
		m.sirene = m.sirene if m.sirene == "" else m.sirene + "-"          # lampu tetap berputar, suaranya dimatikan
		if cb.is_valid():
			cb.call(m)
		return
	if m.def.has("tepi"):
		_lanjut(m)
		return
	if m.ke == -1:
		_turunkan(m, true)
		m.ang = m.pulang_ang if absf(angle_difference(m.ang, m.pulang_ang)) < 0.9 else m.ang
		_parkirkan(m)
		return
	m.st = "singgah"
	if m.id == "mbg":                                  # kotak makannya diturunkan di sini
		Mbg.tiba(w.sim.s, m.henti[m.ke])
	m.wait = float(m.def.get("lama", 5.0)) * randf_range(0.8, 1.2) * (1.0 if m.dekat else 0.6)
	if Db.has_def("umum", m.id) and w.player.visible and w.player.pos.distance_to(m.pos) < 300.0:
		m.wait = maxf(m.wait, 9.0)                     # pemain di halte sempat naik
	_turunkan(m, false)
	_naikkan(m)
	if not m.sela and m.ke >= 0 and m.ke < m.henti.size(): sopir.singgah(m, m.henti[m.ke])
	if m.dekat and m.varian.begins_with("bus") or m.varian.begins_with("angkot"):
		w.suara_di("klakson", m.pos, 0.25)


# ---------------------------------------------------------------- melaju
func _laju(m: Mobil, delta: float) -> void:
	var s := w.sim.s
	var r := m.titik(m.at, m.seg)
	m.seg = r[2]
	var top := m.wajar * (0.74 if s.weather in ["deras", "petir"] else 1.0)
	if m.sirene != "":
		top *= 1.45
	if not m.def.has("sungai"):
		var muka: Dictionary = Db.ground(grid.surface(m.pos))
		top *= 0.72 + 0.28 * lerpf(muka.laju, muka.basah, s.basah)
		top *= _licin
	if m.dekat: top = _selip(m, delta, top)
	var a := m.batas[m.seg - 1]
	var b := m.batas[m.seg]
	top = minf(top, maxf(8.0, lerpf(a, b, clampf((m.at - m.jarak[m.seg - 1]) / maxf(1.0, m.jarak[m.seg] - m.jarak[m.seg - 1]), 0.0, 1.0))))
	if not m.dekat:
		m.at += minf(top * JAUH * delta, maxf(m.sisa(), 0.0)) if m.sisa() > 1.0 else 1.0
		m.v = top
		m.salip = 0.0
		m.mau_salip = 0.0
		if m.sisa() <= 2.0:
			_letakkan(m, delta, true)
			_tiba(m)
		return
	if m.ke == -1 and m.sisa() < 170.0:                # masuk halaman sendiri: pelan, banyak orang bekerja di sana
		top = minf(top, 46.0)
	if m.ujung > 0.0:
		top = minf(top, maxf(8.0, sqrt(2.0 * REM * 0.6 * maxf(0.0, m.sisa() - m.ujung))))
	m.antre = false
	for l in m.lampu:                                  # lampu merah dan kuning
		var d: float = l[0] - m.at
		if d > -3.0 and d < 190.0 and m.sirene == "":
			var h := hijau(w._t, l[1])
			if h == 0 or h == 1 and d > m.v * m.v / (2.0 * REM):
				m.antre = true
				top = minf(top, sqrt(2.0 * REM * 0.6 * maxf(0.0, d)))
	m.cek -= delta
	m.klakson -= delta
	m.nekat -= delta
	m.celah -= m.v * delta
	if m.cek <= 0.0:
		m.cek = 0.1
		_lihat(m)
	if m.nekat <= 0.0 or m.penghalang == "pemain":
		top = minf(top, sqrt(2.0 * REM * 0.7 * maxf(0.0, m.celah - 9.0)))
	if m.celah < 60.0 and m.di_depan != null and m.di_depan.antre and m.di_depan.di_depan != m and m.di_depan.depan().dot(m.depan()) > 0.7:
		m.antre = true
	if m.antre:
		m.macet = 0.0
		m.tahan = 0.0
	elif top < 6.0 and m.celah < 30.0:
		m.macet += delta
		m.tahan += delta
		_sabar(m)
	elif m.v > 20.0:
		m.macet = 0.0
		m.tahan = 0.0
	if m.mau_salip != 0.0 and m.at > m.salip_sampai:
		var r0 := m.titik(m.at, m.seg)
		var b0 := m.kotak(r0[0], (r0[1] as Vector2).angle()).grow(9)
		if _senggol_pemain(m, 0.0, 70.0) or tampak.any(func(o): return o != m and b0.intersects((o as Mobil).kotak())) or w.penduduk.tampak.any(func(n): return _tersenggol(m, 0.0, n.pos, Vector2(3, 3), 24.0)):
			m.salip_sampai = m.at + 12.0               # sebelahnya masih terisi: jangan masuk lajur dulu
		else:
			m.mau_salip = 0.0
	m.v = move_toward(m.v, top, delta * (GAS if top > m.v else REM * 1.25))
	m.at += m.v * delta
	m.salip = move_toward(m.salip, m.mau_salip, delta * clampf(m.v * 0.5, 6.0, 60.0))
	if m.sisa() <= 3.0 + m.ujung or m.sela and m.v < 5.0 and not m.antre and m.sisa() < 150.0 and m.celah < 34.0:      # yang disetop cukup berhenti di depan orangnya
		_letakkan(m, delta, false)
		_tiba(m)


## Jalan tanah yang basah: ban kadang kehilangan pegangan, ekornya terayun, lumpurnya terciprat, lalu sopirnya menguasai lagi.
func _selip(m: Mobil, delta: float, top: float) -> float:
	if m.selip > 0.0:
		m.selip -= delta
		if randf() < delta * 26.0: w.fx.add("ui/titik", m.pos - m.depan() * m.badan.x * 0.8 + Vector2(randf_range(-5, 5), 2), Vector2(randf_range(-30, 30), randf_range(-60, -20)), 0.5, Color("6f4a2c"), 170.0)
		return top * 0.55
	if w.sim.s.basah > 0.5 and m.v > 70.0 and not m.def.has("sungai") and randf() < delta * 0.05 and grid.surface(m.pos) in ["t", "l"]:
		m.selip = 1.1
		w.suara_di("cipak", m.pos, 0.5)
		if sopir.punya(m.id) and randf() < 0.6: w.penduduk.balon.ucap(m.node, Db.drivers.licin[randi() % Db.drivers.licin.size()])
	return top


func _letakkan(m: Mobil, delta: float, langsung: bool) -> void:
	var r := m.titik(m.at, m.seg)
	m.seg = r[2]
	var d: Vector2 = r[1]
	m.pos = r[0] + Vector2(-d.y, d.x) * m.salip
	m.ang = d.angle() if langsung else rotate_toward(m.ang, d.angle() + clampf((m.mau_salip - m.salip) * 0.012, -0.35, 0.35) * clampf(m.v / 60.0, 0.0, 1.0), delta * clampf(m.v / 22.0, 1.2, 6.0))


func _tampil(m: Mobil, delta: float, langsung: bool) -> void:
	if m.st == "jalan":
		_letakkan(m, delta, langsung or not m.dekat)
	for n in m.penumpang:
		n.pos = m.pos
	if not m.dekat and not langsung:
		return
	var k := m.node
	k.pos = m.pos
	k.position = m.pos.round()
	k.arah16 = posmod(int(round((PI * 0.5 - m.ang - (sin(m.selip * 11.0) * 0.45 * m.selip if m.selip > 0.0 else 0.0)) / (PI / 8.0))), 16)
	k.visible = m.st != "luar" and m.st != "pinjam"
	if m.def.has("sungai"):
		k.z_index = -3 if Rect2(WorldGrid.bridge_rect()).grow_individual(0, 10, 0, 40).has_point(m.pos) else 0
	k.roll(delta, m.v * delta, Db.ground(grid.surface(m.pos)).kasar if m.st == "jalan" else 0.0)


## Cari yang menghalangi di depan: pemain, orang, kendaraan lain, kendaraan pemain yang diparkir, dan benda kejadian.
func _lihat(m: Mobil) -> void:
	var f := m.depan()
	var benda := []                                    # [titik, jari-jari, jenis]
	var pl := w.player
	if pl.visible and pl.pos.distance_squared_to(m.pos) < 44100.0:
		if pl.vehicle == "":
			benda.append([pl.pos, 9.0, "pemain", null])
		else:
			for t in [-0.7, 0.0, 0.7]: benda.append([pl.pos + pl.facing() * pl.half.x * 1.4 * t, pl.half.y + 3.0, "pemain", null])
	for n in w.penduduk.tampak:
		if n._work != "atur" and n.pos.distance_squared_to(m.pos) < 30000.0:
			benda.append([n.pos, 7.0, "orang", n])
			if n._nyebrang > 0.0 and (n.pos - m.pos).dot(f) > m.badan.x + 14.0 + m.v * 0.35: benda.append([n.sebrang(), 7.0, "orang", n])      # masih cukup jauh untuk mengerem: beri jalan
	for o in tampak:
		if o != m and not o.def.has("sungai") and o.pos.distance_squared_to(m.pos) < 44100.0 and (o.nekat <= 0.0 or o.st != "jalan"):      # perahu lewat di bawah jembatan
			for t in [-0.8, 0.0, 0.8]: benda.append([o.pos + o.depan() * o.badan.x * t, o.badan.y * 0.8, "mobil", o])
			if o.st == "jalan" and absf(o.depan().dot(f)) < 0.75 and (o.v > m.v + 6.0 or absf(o.v - m.v) <= 6.0 and o.id < m.id):
				for t in [0.35, 0.7]: benda.append([o.pos + o.depan() * (o.badan.x * 0.5 + o.v * t), o.badan.y * 0.8, "mobil", o])      # yang memotong jalan dan lebih laju didahulukan
	for id in w.parked:
		var q: Vector2 = w.parked[id].pos
		if q.distance_squared_to(m.pos) < 44100.0:
			benda.append([q, 15.0, "benda", null])
	for h in halang:
		if (h[0] as Vector2).distance_squared_to(m.pos) < 44100.0:
			benda.append([h[0], h[1], "benda", null])
	benda = benda.filter(func(b): return (b[0] - m.pos).dot(f) > 0.0)
	_antre_singgah(m)
	var tindih: Warga = null
	var sapu: Warga = null
	var sapu_pemain := false
	if m.seg < m.line.size() and (m.v > 24.0 or pl.visible and pl.pos.distance_squared_to(m.pos) < 8100.0):       # badan yang berbelok menyapu lebih lebar daripada pandangan lurus ke depan
		for x in [maxf(m.v * 0.3, 8.0), maxf(m.v * 0.6, 18.0)]:
			var r := m.titik(m.at + x, m.seg)
			var ya: Vector2 = r[1]
			if absf(ya.angle_to(f)) < 0.12: continue
			var b2 := m.kotak(r[0] + Vector2(-ya.y, ya.x) * m.salip, ya.angle()).grow(4)
			var tp: Vector2 = pl.pos - r[0] - Vector2(-ya.y, ya.x) * m.salip
			if pl.visible and absf(tp.dot(ya)) < m.badan.x + 3.0 and absf(tp.cross(ya)) < m.badan.y + 4.0 and (pl.pos - m.pos).dot(f) > 0.0: sapu_pemain = true      # menurut badan yang miring, bukan kotak tegaknya
			for n in w.penduduk.tampak:
				if n._work != "atur" and n.pos.distance_squared_to(m.pos) < 22500.0 and b2.has_point(n.pos):
					if m.v > 3.0: n.minggir(m, r[0], ya)
					else: n.diklakson(m, r[0], ya)     # masih berdiri, misalnya menunggu pemain: yang di depannya jangan disuruh menepi terus
					sapu = n
	if m.v > 3.0:                                      # orang di dekat badan kendaraan yang bergerak melangkah mundur
		var b0 := m.kotak().grow(5)
		var b1 := m.kotak().grow(1)
		for n in w.penduduk.tampak:
			if b0.has_point(n.pos):
				n.minggir(m)
				if b1.has_point(n.pos): tindih = n
	if m.sirene != "" and m.mau_salip == 0.0 and _periksa(m, benda, 0.0) < 120.0 and not (m.di_depan != null and m.di_depan.sirene.begins_with("iring") and m.sirene == "iring") and _lapang(m, benda, 34.0):      # rombongan tetap beriringan
		m.mau_salip = 34.0
		m.salip_sampai = m.at + 230.0
	m.celah = _periksa(m, benda, m.salip)
	if sapu_pemain and m.celah > 9.0:
		m.celah = 9.0
		m.penghalang = "pemain"
	elif sapu != null and m.nekat <= 0.0 and m.celah > 16.0:
		m.celah = 16.0
		m.penghalang = "orang"
		m.orang = sapu
	if tindih != null and m.nekat <= 0.0:              # berbelok sampai menyentuh orang: berhenti dulu
		m.celah = 0.0
		m.penghalang = "orang"
		m.orang = tindih
	for o in tampak:                                   # sudah terlanjur berimpit: yang di belakang menunggu
		if o != m and not o.def.has("sungai") and o.st == "jalan" and o.nekat <= 0.0 and o.depan().dot(f) > 0.4 and (o.pos - m.pos).dot(f) > 0.0 and m.kotak().intersects(o.kotak()):
			m.celah = 0.0
			m.penghalang = "mobil"
			m.di_depan = o
	if m.sirene == "":                                 # beri jalan pada kendaraan darurat dari belakang
		for o in tampak:
			if o.sirene != "" and not o.sirene.ends_with("-") and o.st == "jalan" and (m.pos - o.pos).dot(o.depan()) > 0.0 and o.pos.distance_to(m.pos) < 300.0:
				m.mau_salip = -13.0
				m.salip_sampai = m.at + 60.0
				m.celah = minf(m.celah, 42.0)
	if m.di_depan != null and m.di_depan.st == "singgah" and m.mau_salip == 0.0 and m.sisa() > 260.0 and _lapang(m, benda, 36.0):
		m.mau_salip = 36.0                             # melewati kendaraan yang sedang menurunkan penumpang
		m.salip_sampai = m.at + maxf(0.0, m.celah) + 150.0
		m.celah = maxf(m.celah, 60.0)
	if m.macet > 2.0 and m.mau_salip == 0.0 and m.celah < 40.0 and m.sisa() > (260.0 if m.penghalang == "mobil" else 170.0):
		for geser in SISI:
			if _lapang(m, benda, geser):
				m.mau_salip = geser
				m.salip_sampai = m.at + maxf(0.0, m.celah) + 150.0
				m.celah = _periksa(m, benda, geser)
				break
	elif m.macet > 2.0 and m.mau_salip != 0.0 and m.celah < 40.0:      # tertahan saat sedang mendahului: kembali ke lajurnya, atau cari sisi lain
		for geser in [0.0] + SISI:
			if geser != m.mau_salip and _lapang(m, benda, geser):
				m.mau_salip = geser
				m.salip_sampai = m.at + 150.0
				m.macet = -5.0                         # beri waktu bergeser dulu sebelum mempertimbangkan sisi lain
				break
	if m.nekat > 0.0 and m.penghalang != "pemain":     # nekat hanya terhadap kendaraan dan orang yang bisa melangkah sendiri, tidak pernah terhadap pemain
		var tadi := [m.celah, m.penghalang, m.di_depan, m.orang]
		var c := _periksa(m, benda.filter(func(b): return b[2] == "pemain"), m.salip)
		if c < INF:
			m.celah = c
		else:
			m.celah = tadi[0]
			m.penghalang = tadi[1]
			m.di_depan = tadi[2]
			m.orang = tadi[3]
		if sapu_pemain:
			m.celah = minf(m.celah, 9.0) if m.penghalang == "pemain" else 9.0
			m.penghalang = "pemain"


## Tempat singgahnya sedang dipakai kendaraan lain: berhenti di belakangnya.
func _antre_singgah(m: Mobil) -> void:
	m.ujung = 0.0
	if m.sisa() > 340.0 or m.ke == -1 or m.def.has("tepi") or m.id.begins_with("w:"):
		return
	var e := m.titik(m.jarak[-1], m.line.size() - 1)
	var d: Vector2 = e[1]
	for i in 3:
		var q: Vector2 = e[0] - d * m.ujung
		for o in tampak:
			var perlu := o.badan.x + m.badan.x + 12.0
			if o != m and o.st == "singgah" and absf((o.pos - q).dot(d)) < perlu and absf((o.pos - q).cross(d)) < o.badan.y + m.badan.y + 4.0:
				m.ujung += perlu - (o.pos - q).dot(d)
				break
	m.ujung = clampf(m.ujung, 0.0, maxf(0.0, m.sisa() - 4.0))


## Jarak bebas di sepanjang lintasan yang digeser `geser` px ke kanan.
func _periksa(m: Mobil, benda: Array, geser: float) -> float:
	var i := m.seg
	for x in PANDANG:
		var r := m.titik(m.at + m.badan.x + x, i)
		i = r[2]
		var d: Vector2 = r[1]
		var q: Vector2 = r[0] + Vector2(-d.y, d.x) * geser
		for b in benda:
			var j: float = m.badan.y + b[1]
			if q.distance_squared_to(b[0]) < j * j:
				m.penghalang = b[2]
				m.di_depan = b[3] if b[2] == "mobil" else null
				m.orang = b[3] if b[2] == "orang" else null
				return x - 8.0
		if m.at + m.badan.x + x > m.jarak[-1]:
			break
	m.penghalang = ""
	m.di_depan = null
	m.orang = null
	return INF


## Titik itu berada di samping badan dan di arah gesernya: bergeser berarti menyenggolnya. Menjauh darinya selalu boleh. `depan` ikut menghitung yang masih sejauh itu di depan bemper.
func _tersenggol(m: Mobil, geser: float, q: Vector2, r: Vector2, depan := 0.0) -> bool:
	var t := m.titik(m.at, m.seg)
	var d: Vector2 = t[1]
	var to: Vector2 = q - t[0]
	var maju := to.dot(d)
	if maju > m.badan.x + r.x - 2.0 + depan or maju < 2.0 - m.badan.x - r.x:
		return false
	var x := to.dot(Vector2(-d.y, d.x)) - m.salip
	return x * (geser - m.salip) > 0.0 and absf(x) < absf(geser - m.salip) + m.badan.y + r.y


func _senggol_pemain(m: Mobil, geser: float, depan := 0.0) -> bool:
	return w.player.visible and _tersenggol(m, geser, w.player.pos, w.player.half, depan)


## Boleh lewat di sisi itu: tidak ada rintangan, tidak keluar jalan, dan tidak ada yang datang dari depan.
func _lapang(m: Mobil, benda: Array, geser: float) -> bool:
	var lama := m.penghalang
	var dia := m.di_depan
	var siapa := m.orang
	var lama_tahan := m.tahan > BOSAN
	var bebas := _periksa(m, benda, geser) > (90.0 if lama_tahan else 140.0)
	m.penghalang = lama
	m.di_depan = dia
	m.orang = siapa
	if not bebas or _senggol_pemain(m, geser):
		return false
	for o in tampak:
		if o != m and o.st == "jalan" and o.depan().dot(m.depan()) < -0.4 and (o.pos - m.pos).dot(m.depan()) > 0.0 and o.pos.distance_to(m.pos) < (190.0 if lama_tahan else 330.0) and geser > 0.0 and not (lama_tahan and o.v < 4.0):
			return false                               # yang dari depan juga berdiri menunggu: salah satu harus lewat dulu
	for x in [40.0, 80.0, 120.0]:
		var r := m.titik(m.at + x, m.seg)
		var d: Vector2 = r[1]
		if grid.blocked(r[0] + Vector2(-d.y, d.x) * geser, Vector2(9, 7)):
			return false
	return true


## Tertahan: klakson dulu, lalu cari celah. Kebuntuan antarkendaraan diselesaikan yang lebih lama menunggu.
func _sabar(m: Mobil) -> void:
	if m.penghalang == "pemain" and m.macet > 1.1 and m.klakson <= 0.0 and m.suara != "":
		m.klakson = randf_range(4.0, 7.0)
		w.suara_di("klakson", m.pos, 0.5)
	if m.penghalang == "orang" and m.orang != null and m.macet > 0.5 and m.orang._nyebrang <= 0.0:
		m.orang.diklakson(m)
	if m.penghalang != "pemain" and (m.macet > (9.0 if m.penghalang == "orang" else 5.0) or m.tahan > BOSAN * 2.0):
		m.nekat = 2.6
		m.macet = 0.0
		m.tahan = 0.0


## Klakson pemain: kendaraan yang menghalangi di dekatnya segera mencari jalan.
func klakson(at: Vector2) -> void:
	for m in tampak:
		if m.st in ["jalan", "singgah"] and m.pos.distance_to(at) < 180.0:
			m.macet = maxf(m.macet, 2.1)
			if m.st == "singgah" and m.perintah.is_empty() and m.ke != -2:
				m.wait = minf(m.wait, 0.4)


## Orang di `at` yang melangkah ke arah `dir` akan masuk ke depan kendaraan yang sedang datang: lebih baik menunggu.
func awas(at: Vector2, dir: Vector2) -> bool:
	for m in tampak:
		if m.st == "parkir" or m.pos.distance_squared_to(at) > 48400.0:
			continue
		var f := m.depan()
		var to := at - m.pos
		var maju := to.dot(f)
		var diam := m.v < 4.0                          # mobil yang berdiri: cukup tidak menabrak badannya, seperti orang lewat di sela antrean
		if maju < -m.badan.x - (1.0 if diam else 6.0) or maju > m.badan.x + (maxf(40.0, m.v * 1.1) if m.v > 24.0 else (1.0 if diam else 4.0)):
			continue
		var kanan := Vector2(-f.y, f.x)
		var kini := to.dot(kanan)
		var nanti := (to + dir * (26.0 if m.v > 24.0 else 9.0)).dot(kanan)
		var aman := m.badan.y + 9.0
		if absf(kini) >= aman and (absf(nanti) < aman or signf(nanti) != signf(kini)):
			return true
	return false


## Gerak pemain yang menabrak kendaraan ditahan. Kembali tempat yang boleh.
func halangi(dari: Vector2, ke: Vector2, half: Vector2) -> Vector2:
	var lama := Rect2(dari - half, half * 2.0)
	var di_air := w.player.afloat()
	for m in tampak:
		if m.st == "parkir" or m.def.has("sungai") != di_air or m.pos.distance_squared_to(ke) > 12000.0:
			continue                                   # yang terparkir sudah menjadi benda padat, dan perahu lewat di bawah jembatan
		var b := m.kotak()
		if b.intersects(lama) or not b.intersects(Rect2(ke - half, half * 2.0)):
			continue
		if not b.intersects(Rect2(Vector2(ke.x, dari.y) - half, half * 2.0)):
			ke = Vector2(ke.x, dari.y)
		elif not b.intersects(Rect2(Vector2(dari.x, ke.y) - half, half * 2.0)):
			ke = Vector2(dari.x, ke.y)
		else:
			return dari
	return ke


# ---------------------------------------------------------------- penumpang
func _samping(m: Mobil) -> Vector2:
	var f := m.depan()
	var kiri := Vector2(f.y, -f.x)
	return grid.unstuck(m.pos + kiri * (m.badan.y + 16.0), Warga.BADAN)


## Pengemudi dan petugasnya tetap di kendaraan sampai kembali ke pangkalan.
static func awak(n: Warga) -> bool:
	return n.gaya in ["sopir", "mbg", "polisi"]


## Warga yang menunggu di dekat sini naik.
func _naikkan(m: Mobil) -> void:
	for n: Warga in w.penduduk.kendara.get(m.id, []):
		if not n.naik and (n.pos.distance_to(m.pos) < 190.0 or not n.visible and n.path.is_empty() and n.pos.distance_to(m.pos) < 420.0):
			n.naik = true
			n.inside = false
			n.path = PackedVector2Array()
			n.antre = false
			m.penumpang.append(n)


## Turunkan yang jadwalnya sudah berganti, atau yang tujuannya sudah dekat. `semua` saat kendaraan kembali ke pangkalan.
func _turunkan(m: Mobil, semua: bool) -> void:
	for n: Warga in m.penumpang.duplicate():
		if awak(n) and not semua:
			continue
		var want := n.mau_ke(w.sim.s)
		if semua or want != n.place or _dekat_tujuan(n, m.pos):
			turun(n, m, want == n.place and not semua)


## Tempat berikutnya di jadwalnya sudah dekat: turun di sini dan berjalan kaki.
func _dekat_tujuan(n: Warga, at: Vector2) -> bool:
	var j := NpcLogic.jadwal(w.sim.s, n.def, n.tokoh)
	for i in j.size() - 1:
		if j[i][1] == n.place and w.sim.s.hour >= float(j[i][0]) - 0.3 and w.sim.s.hour < float(j[i + 1][0]):
			var ke: String = j[i + 1][1]
			return Penduduk.titik("pulang:" + n.rumah if ke == "rumah" else ke).distance_to(at) < 560.0
	return false


## Turun dari kendaraan. `lebih_awal`: jadwalnya belum berganti, jadi langsung menuju tempat berikutnya.
func turun(n: Warga, m: Mobil, lebih_awal := false) -> void:
	m.penumpang.erase(n)
	n.naik = false
	n.pos = _samping(m) if m.dekat else grid.unstuck(m.pos, Warga.BADAN)
	n.position = n.pos.round()
	n._cek = 0.0
	if lebih_awal:
		n.mendahului(w.sim.s)


# ---------------------------------------------------------------- kendaraan pribadi
## Warga ini bepergian jauh dengan kendaraannya sendiri. Kembali false kalau ia harus berjalan kaki.
func antar(n: Warga) -> bool:
	var m: Mobil = per_id.get("w:" + n.id)
	if m == null or m.st == "pinjam" or m.st == "jalan" or n.pos.distance_to(n.home) < KAKI * (0.6 if m.varian.begins_with("sepeda") else 1.0):
		return false
	if w.sim.s.weather in ["deras", "petir"] and m.varian.begins_with("sepeda"):
		return false
	if m.st == "luar" or m.pos.distance_to(n.pos) > 520.0:
		if m.dekat or n.visible:
			return false
		_taruh_pribadi(m)
		if m.st != "parkir":
			return false
	var t := cari_tepi(n.home, m)
	if t.is_empty() or m.pos.distance_to(t.pos) < 500.0 or jalan.potongan(m.pos, t.pos, true).is_empty():
		return false
	m.pulang = t.pos
	m.pulang_ang = t.ang
	n.ke_mobil = true
	n.path = PackedVector2Array()
	if n.visible or m.dekat:
		var l := grid.path(n.pos, _samping(m))
		if not l.is_empty() and l[-1].distance_to(m.pos) < 120.0:
			n.path = l
	if n.path.is_empty():
		masuk_mobil(n)
	return true


## Sampai di samping kendaraannya: naik dan berangkat.
func masuk_mobil(n: Warga) -> void:
	n.ke_mobil = false
	var m: Mobil = per_id["w:" + n.id]
	if m.st != "parkir" or not _berangkat(m, m.pulang, false, m.pulang_ang):
		n.path = w.penduduk.rute(n.pos, n.home)
		return
	n.naik = true
	n.path = PackedVector2Array()
	m.penumpang = [n]


func _tiba_pribadi(m: Mobil) -> void:
	m.pos = m.pulang
	m.ang = m.pulang_ang if absf(angle_difference(m.ang, m.pulang_ang)) < 1.2 or not m.dekat else m.ang
	_parkirkan(m)
	for n: Warga in m.penumpang.duplicate():
		turun(n, m)
		n.sampai_parkir(w.sim.s)


## Kendaraan yang sedang ditumpangi warga ini, atau null.
func tumpangan(n: Warga) -> Mobil:
	for k in [n.place.get_slice(":", 1), "w:" + n.id]:
		var m: Mobil = per_id.get(k)
		if m != null and n in m.penumpang:
			return m
	return null


# ---------------------------------------------------------------- darurat dan pinjaman
## Kirim kendaraan dinas ke satu titik. `sampai` dipanggil dengan Mobil-nya begitu tiba. Kembali false kalau sedang tidak bisa.
func kirim(id: String, ke: Vector2, sirene := "", sampai := Callable(), pinggir := -1.0) -> bool:
	var m: Mobil = per_id.get(id)
	if m == null or m.st == "pinjam" or not m.perintah.is_empty():
		return false
	m.pinggir = pinggir
	if jalan.potongan(m.pos, ke, true).is_empty():
		return false
	if m.st == "luar":
		_ke_parkir(m)
	m.perintah = {"ke": ke, "sampai": sampai}
	m.sirene = sirene
	if m.st == "jalan" or m.st == "singgah":
		if not _berangkat(m, ke, true):
			m.perintah = {}
			return false
		m.ke = -2
	else:
		m.cek = 0.0
	return true


## Letakkan kendaraan di lokasi tugasnya tanpa menempuh perjalanan: sesudah memuat atau bangun tidur.
func taruh(id: String, ke: Vector2, sirene := "", pinggir := -1.0) -> void:
	var m: Mobil = per_id.get(id)
	if m == null or m.st == "pinjam":
		return
	m.pinggir = pinggir
	var asal: Vector2 = TEPI_PETA.timur if m.def.get("tamu", false) else m.pulang
	var l := jalan.lajur(asal, ke, grid) if asal != Vector2.INF else PackedVector2Array()
	_angkat(m)
	if l.size() > 1:
		_menepi(l, pinggir if pinggir >= 0.0 else float(m.def.get("tepi_px", 15.0)))
		m.pos = l[-1]
		m.ang = (l[-1] - l[-2]).angle()
	else:
		m.pos = ke
	m.st = "singgah"
	m.ke = -2
	m.wait = 1.0
	m.v = 0.0
	m.perintah = {}
	m.sirene = sirene
	_gambar(m)


## Menepi sebentar di depan sana, lalu meneruskan perjalanan yang sama.
func setop(m: Mobil) -> bool:
	if m.st != "jalan" or m.sela:
		return false
	var perlu := m.v * m.v / (2.0 * REM * 0.5) + 60.0
	while m.sisa() > perlu + 90.0:
		var p: Vector2 = m.titik(m.at + perlu)[0]
		if not jalan.di_simpang(p) and _berangkat(m, p, true):
			if m.perintah.is_empty():
				m.sela = true
			else:
				m.perintah.ke = p
				m.ke = -2
			return true
		perlu += 45.0                                  # jangan berhenti di persimpangan: coba sesudahnya
	return true                                        # memang sebentar lagi berhenti


## Rombongan tamu masuk dari tepi timur peta. Kembali false kalau kendaraannya sedang dipakai atau tidak ada jalan ke sana.
func masukkan(id: String, ke: Vector2, sirene := "", sampai := Callable(), pinggir := -1.0) -> bool:
	var m: Mobil = per_id.get(id)
	if m == null or m.st != "luar":
		return false
	m.pos = TEPI_PETA.timur
	m.ang = PI * 0.5
	return kirim(id, ke, sirene, sampai, pinggir)


## Rombongan tamu pulang lewat tepi yang sama, lalu menghilang di luar peta.
func keluarkan(id: String) -> void:
	var m: Mobil = per_id.get(id)
	if m == null or m.st == "luar" or m.st == "pinjam":
		return
	m.perintah = {}
	m.sirene = ""
	m.ke = 0
	m.henti = ["timur"]
	if not _berangkat(m, TEPI_PETA.timur, false):
		m.st = "luar"
		m.node.visible = false


## Tugas daruratnya selesai: kembali ke pangkalan.
func bubarkan(id: String) -> void:
	var m: Mobil = per_id.get(id)
	if m == null or m.st == "pinjam":
		return
	m.perintah = {}
	m.sirene = ""
	if m.st != "parkir":
		_pulang(m)


## Kendaraan dinas dipakai pemain: yang di jalan menghilang sampai dikembalikan.
func pinjam(id: String) -> Mobil:
	var m: Mobil = per_id.get(id)
	if m != null:
		_turunkan(m, true)
		_angkat(m)
		m.st = "pinjam"
		m.node.visible = false
	return m


func kembalikan(id: String) -> void:
	var m: Mobil = per_id.get(id)
	if m != null and m.st == "pinjam":
		m.selesai = w.sim.s.day * 10 + maxi(0, _jendela(m))
		m.st = "luar"
		_ke_parkir(m)


# ---------------------------------------------------------------- suara dan lampu
## Kendaraan bermesin terdekat, untuk suara.
func loudest(ear: Vector2) -> Dictionary:
	var best := {}
	var top := 320.0
	for m in tampak:
		if m.suara == "" or not m.bergerak():
			continue
		var d := m.pos.distance_to(ear)
		if d < top:
			top = d
			best = {"suara": m.suara, "kuat": 1.0 - d / 320.0, "laju": m.v / 150.0}
	return best


## Sirene terdekat dari jenis ini: 0 sampai 1.
func bunyi(jenis: String, ear: Vector2) -> float:
	var out := 0.0
	for m in cars:
		if m.sirene == jenis and m.st == "jalan":
			out = maxf(out, 1.0 - m.pos.distance_to(ear) / 1100.0)
	return out


## Gambar lampu lalu lintas saat ini: 1 hijau, 0 merah. `tegak` menghadap jalan utara-selatan.
static func lampu(t: float, tegak: bool) -> int:
	return int(hijau(t, tegak) == 2)


## 2 hijau, 1 kuning, 0 merah. Satu putaran 24 detik, kedua arah tidak pernah hijau bersamaan.
static func hijau(t: float, tegak: bool) -> int:
	var f := fmod(t + (12.0 if tegak else 0.0), 24.0)
	return 2 if f < 9.0 else (1 if f < 10.8 else 0)
