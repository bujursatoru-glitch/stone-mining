class_name Penduduk
extends Node
## Semua warga dunia. Yang terlihat dimajukan tiap bingkai lengkap dengan gerak dan obrolannya; yang jauh bergiliran beberapa
## kali sedetik tanpa gambar. Di sini juga dibagi tempat berdiri, bangku, barisan, bola, dan jalur jalannya.

const JEDA_JAUH := 0.3              ## warga jauh dimajukan setiap sekian detik
const JALUR_PER_BINGKAI := 2
const DEKAT_JALAN := 620.0          ## lebih dekat dari ini langsung lewat petak, tidak perlu lewat jaringan jalan
## Tempat berdiri di sekitar pintu atau titik ramai, dari yang paling dekat. Pintunya sendiri dibiarkan kosong.
const CINCIN := [Vector2(-30, 14), Vector2(30, 14), Vector2(-54, 30), Vector2(54, 30), Vector2(-18, 42), Vector2(20, 42), Vector2(-80, 14), Vector2(80, 14), Vector2(-44, 58), Vector2(46, 58), Vector2(0, 66), Vector2(-76, 48), Vector2(78, 48), Vector2(-104, 32), Vector2(104, 32), Vector2(-24, 82), Vector2(24, 84)]
## Tempat yang satu kata pokoknya memakai kotak daerah lain di peta.
const LUAS := {"tambang": [4256, 3744, 560, 150], "tambang_timbun": [4990, 3730, 300, 110], "sawah_barat": [-2560, 2250, 300, 110], "sawah_barat2": [-1540, 2200, 280, 100], "ladang": [-1230, 2700, 300, 120], "kebun_riski": [-2010, 3660, 300, 150], "kebun_riski2": [-780, 4360, 290, 130], "kebun_bian2": [6470, 3740, 290, 130], "kampung_nelayan": [3560, 4400, 240, 130], "pasar_baru": [-600, 1828, 520, 66]}

## Tempat duduk melingkar yang tidak menghalangi lapangan bermain.
const LINGKAR := {"lapangan_desa": Vector2(-1215, 1836), "sd_main": Vector2(-1236, 1300), "taman": Vector2(6960, 1800), "smp_lapangan": Vector2(3560, 1850), "sma_lapangan": Vector2(6260, 640)}

var w: World
var grid: WorldGrid
var jalan: Jaringan
var semua: Array[Warga] = []
var per_id := {}
var tampak: Array[Warga] = []        ## yang sedang terlihat di layar
var balon := Gelembung.new()
var obrolan := Obrolan.new()
var reaksi := Reaksi.new()
var waktu := 0.0
var bola := {}                       ## tempat -> Bola
var kendara := {}                    ## tugas kendaraan -> daftar penumpangnya
var _isi := {}                       ## tempat -> {urutan: Warga}
var _antre: Array[Warga] = []
var _giliran := 0
var _bangku: Array = []              ## [titik, [Warga kiri, Warga kanan]]
var _acuan := {}
var _pelengkap := {}                 ## id -> kerapatan terkecil yang masih menampilkannya (1 atau 2)


func siapkan(world: World) -> void:
	w = world
	grid = w.grid
	jalan = Jaringan.new(w.sim.s.flags.get("jembatan", false))
	add_child(balon)
	obrolan.p = self
	reaksi.p = self
	for b in Db.map.benda:
		if b[0] in ["bangku", "kursi_kafe"]:             # kursi kafe hanya muat satu orang
			_bangku.append([Vector2(b[1], b[2]), [null, null], b[0] == "bangku"])
		elif b[0] == "duo_sofa": _bangku.append([Vector2(b[1], b[2] + 1), [null, null], true])
	for d in Db.npcs:
		w.npcs.append(_buat(d, true))
	var ke := {}
	for d in Db.folk.orang + Db.folk.tamu:
		w.folk.append(_buat(d, false))
		var peran: String = d.get("peran", "") if d.get("peran") != null else ""
		if peran == "": continue
		ke[peran] = int(ke.get(peran, 0)) + 1
		if ke[peran] >= 2: _pelengkap[d.id] = 1 if ke[peran] == 2 else 2       # orang kedua dan seterusnya dalam pekerjaan yang sama


func _buat(d: Dictionary, tokoh: bool) -> Warga:
	var n := Warga.new(d, grid, tokoh)
	n.p = self
	w.sorted.add_child(n)
	semua.append(n)
	per_id[n.id] = n
	return n


## Semua orang langsung berada di tempat yang semestinya: sesudah memuat, tidur, atau jembatan dibuka.
func atur_ulang() -> void:
	jalan.bebaskan(Acara.tutup(w.sim.s))
	w.traffic.atur_ulang()
	_antre.clear()
	_isi.clear()
	kendara.clear()
	obrolan.bubar()
	for b in _bangku: b[1] = [null, null]
	for n in semua:
		n.naik = false
		n.lewat = waktu
		n.antre = false
		n.kursi = -1
		n.place = ""
		n.reset(w.sim.s)
		n.visible = false
	for n in semua:                        # yang terpisah sungai dari rumahnya tidak mungkin sudah sampai di sana
		if not n.inside and not n.naik and not tersambung(titik("pulang:" + n.rumah), n.pos):
			n._buntu = n.place
			n._mulai(["pulang:" + n.rumah, ""])
			n.pos = n.home
			n._masuk(true)
		elif n.inside and n.place.begins_with("dalam:") and not tersambung(titik("pulang:" + n.rumah), n.pos):
			n._buntu = n.place
			n._mulai(["pulang:" + n.rumah, ""])
			n.pos = n.home
			n._masuk(true)
	w.traffic.atur_pribadi()
	for k in kendara:                      # sopir dan petugas sudah berada di kendaraannya
		var m: Mobil = w.traffic.per_id.get(k)
		if m != null and m.st == "singgah":
			for n: Warga in kendara[k]:
				if Lalin.awak(n):
					n.naik = true
					n.pos = m.pos
					m.penumpang.append(n)
	if w.gawat.w != null:
		w.gawat.sesuaikan()


func buka_jembatan() -> void:
	if jalan == null:                    # dunia baru disusun: jaringannya nanti langsung dibuat dengan jembatan terbuka
		return
	jalan.buka_jembatan()
	for n in semua:
		n._buntu = ""


## Masih satu daratan: ada jalan kaki dari titik ini ke titik itu.
func tersambung(a: Vector2, b: Vector2) -> bool:
	var x := jalan.dekat(a)
	var y := jalan.dekat(b)
	return not x.is_empty() and not y.is_empty() and jalan.bagian(x.r) == jalan.bagian(y.r)


# ---------------------------------------------------------------- tempat berdiri
static func titik(at: String) -> Vector2:
	if at.begins_with("acara:") or at.begins_with("tonton:") or at.begins_with("kejadian:") or at.begins_with("janji:"):
		return NpcLogic.letak(at)[0]
	if at.begins_with("@"):
		return Tempat.titik(at)
	return Tempat.titik(NpcLogic.pokok(at.trim_prefix("pulang:").trim_prefix("dalam:")))


## Kotak daerah sebuah tempat, atau sekitar titiknya kalau tidak ada di peta.
func luas(pokok: String) -> Rect2:
	var a: Array = Db.map.area.get(pokok, []) if not LUAS.has(pokok) else LUAS[pokok]
	if a.is_empty():
		var c := titik(pokok)
		return Rect2(c - Vector2(120, 40), Vector2(240, 120))
	return Rect2(a[0], a[1], a[2], a[3])


## Titik depan barisan: tiang bendera kalau ada, kalau tidak bagian atas lapangan.
func acuan(pokok: String) -> Vector2:
	if not _acuan.has(pokok):
		var r := luas(pokok)
		var at := Vector2(r.get_center().x, r.position.y + 26.0) if Db.map.area.has(pokok) else titik(pokok) + Vector2(0, 12)
		for b in Db.map.benda:
			if b[0] == "bendera/0" and r.grow(24).has_point(Vector2(b[1], b[2])):
				at = Vector2(b[1], b[2] + 8.0)
		_acuan[pokok] = at
	return _acuan[pokok]


func lepas(n: Warga) -> void:
	if _isi.has(n.place) and _isi[n.place].get(n.slot) == n:
		_isi[n.place].erase(n.slot)
	if n.kursi >= 0:
		var isi: Array = _bangku[n.kursi][1]
		for i in 2:
			if isi[i] == n: isi[i] = null
		n.kursi = -1
	for k in kendara:
		kendara[k].erase(n)


## Beri nomor urut di tempat barunya dan hitung titik berdirinya.
func isi_tempat(n: Warga) -> void:
	var at := n.place
	if not _isi.has(at):
		_isi[at] = {}
	var k := 0
	while _isi[at].has(k):
		k += 1
	n.slot = k
	_isi[at][k] = n
	n.home = letak(n)


func letak(n: Warga) -> Vector2:
	var q := _letak(n)
	if n._work == "atur" and n.place.begins_with("@"):
		return titik(n.place)                         # mengatur lalu lintas tepat di tengah persimpangan
	if n.kursi >= 0 or n.mode in ["main", "baris", "pimpin", "lingkar"] or n.place.begins_with("dalam:") or n.place.begins_with("pulang:") or n.place.begins_with("kejadian:"):
		return q
	return grid.unstuck(jalan.luar_lajur(q), Warga.BADAN)


func _letak(n: Warga) -> Vector2:
	var at := n.place
	if n.mode in ["patroli", "keliling"]:
		var rute := rute_keliling(n)
		var top := INF
		for i in rute.size():
			var d := titik(rute[i]).distance_squared_to(n.pos)
			if d < top:
				top = d
				n._titik = i
		return singgah(n, rute[n._titik])
	if at.begins_with("kendara:"):
		return grid.unstuck(w.traffic.tunggu(at.get_slice(":", 1), n.pos) + CINCIN[n.slot % CINCIN.size()], Warga.BADAN)
	var c := titik(at)
	if at.begins_with("pulang:") or at.begins_with("dalam:"):
		return grid.unstuck(c + Vector2(0, 6), Warga.BADAN)
	if n.mode == "hadir":
		var l := NpcLogic.letak(at)
		n.pusat = l[1]
		n.peran = l[2]
		return grid.unstuck(c, Warga.BADAN)
	if at.begins_with("@"):
		return grid.unstuck(c + CINCIN[n.slot % CINCIN.size()] * 0.4, Warga.BADAN)
	var pokok := NpcLogic.pokok(at)
	match n.mode:
		"baris":
			return grid.unstuck(acuan(pokok) + Vector2((n.slot % 4 - 1.5) * 30.0, 50.0 + floori(n.slot / 4.0) * 26.0), Warga.BADAN)
		"pimpin":
			return grid.unstuck(acuan(pokok) + Vector2([-34.0, 34.0, 68.0, -68.0, 102.0][n.slot % 5], 8.0), Warga.BADAN)
		"lingkar":
			var g := floori(n.slot / 6.0)
			var r := luas(pokok) if Db.map.area.has(pokok) else Rect2(c - Vector2(150, -10), Vector2(300, 90))
			n.pusat = LINGKAR.get(pokok, r.get_center() if r.size.y > 60 else c + Vector2(0, 40)) + Vector2([0.0, -92.0, 92.0, -46.0, 46.0][g % 5], 0.0 if g < 3 else 64.0)
			var a: float = [0.5, 3.6, 1.6, 4.7, 2.6, 5.8][n.slot % 6]
			return grid.unstuck(n.pusat + Vector2(cos(a) * 30.0, sin(a) * 20.0), Warga.BADAN)
		"main", "kerja":
			return titik_acak(n, 9999.0)
	if n._work in ["duduk", "baca", "makan", "ngopi"]:
		var b := _cari_bangku(n, c)
		if b != Vector2.INF:
			return b
	return grid.unstuck(c + CINCIN[n.slot % CINCIN.size()] * (1.0 if n.slot < CINCIN.size() else 1.5), Warga.BADAN)


func _cari_bangku(n: Warga, c: Vector2) -> Vector2:
	var top := 190.0
	var best := -1
	for i in _bangku.size():
		var d: float = _bangku[i][0].distance_to(c)
		if d < top and (_bangku[i][1][0] == null or _bangku[i][2] and _bangku[i][1][1] == null) and not w.raga.memakai(_bangku[i][0]):
			top = d
			best = i
	if best < 0:
		return Vector2.INF
	var j := 0 if _bangku[best][1][0] == null else 1
	_bangku[best][1][j] = n
	n.kursi = best
	return _bangku[best][0] + Vector2((-10.0 if j == 0 else 10.0) if _bangku[best][2] else 0.0, 1.0)


## Arah duduk: bangku menghadap ke depan, kursi kafe menghadap mejanya.
func arah_kursi(n: Warga) -> int:
	if n.kursi < 0 or _bangku[n.kursi][2]:
		return 0
	var x: float = _bangku[n.kursi][0].x
	return 2 if _bangku.any(func(b): return not b[2] and absf(b[0].y - _bangku[n.kursi][0].y) < 4.0 and b[0].x > x and b[0].x - x < 60.0) else 6


## Duduk di ujung kiri bangkunya.
func di_ujung_kiri(n: Warga) -> bool:
	return n.pos.x < _bangku[n.kursi][0].x


## Titik ini sudah ditempati orang lain yang sedang berdiri atau duduk, atau sedang dituju petugas lain.
func ada_orang(q: Vector2, n: Warga) -> bool:
	return semua.any(func(m: Warga) -> bool: return m != n and m.visible and (m.pos if m.path.is_empty() else m.path[-1]).distance_squared_to(q) < 320.0)


## Seseorang yang menunggu di tempat yang dilayani `n`, dan belum didatangi petugas lain. Yang baru dilayani belakangan.
func yang_menunggu(n: Warga) -> Warga:
	var at := NpcLogic.pokok(n.place)
	var l := semua.filter(func(m: Warga) -> bool: return m.visible and m != n and m.mode != "layan" and m.path.is_empty() and not m.antre and not m.cakap and NpcLogic.pokok(m.place) == at)
	l = l.filter(func(m: Warga) -> bool: return not semua.any(func(x: Warga) -> bool: return x != n and x.tamu == m))
	if l.size() > 1:
		l.erase(n._usai)
	return null if l.is_empty() else l[randi() % l.size()]


## Titik bebas di daerah kegiatannya, tidak lebih jauh dari `jauh` dari tempatnya sekarang.
func titik_acak(n: Warga, jauh: float) -> Vector2:
	var r := luas(NpcLogic.pokok(n.place)).grow(-10)
	for i in 8:
		var q := r.position + Vector2(randf(), randf()) * r.size
		if q.distance_to(n.pos) > jauh:
			q = n.pos + (q - n.pos).normalized() * jauh * randf_range(0.5, 1.0)
		if r.has_point(q) and not grid.blocked(q, Warga.BADAN) and (i > 5 or not grid.on_road(q) and not tampak.any(func(m): return m != n and m.pos.distance_to(q) < 26.0)):
			return q
	return grid.unstuck(r.get_center(), Warga.BADAN)


## Titik di dekat rekan kerjanya, supaya orang bekerja berdampingan dan sempat mengobrol.
func dekat_rekan(n: Warga) -> Vector2:
	var l: Array = _isi.get(n.place, {}).values().filter(func(m): return m != n and not m.inside and m.path.is_empty())
	if l.is_empty():
		return titik_acak(n, 220.0)
	var m: Warga = l[randi() % l.size()]
	var q := m.pos + Vector2(randf_range(34.0, 62.0) * (1.0 if n.pos.x > m.pos.x else -1.0), randf_range(-22.0, 22.0))
	return q if luas(NpcLogic.pokok(n.place)).has_point(q) and not grid.blocked(q, Warga.BADAN) else titik_acak(n, 220.0)


func rute_keliling(n: Warga) -> Array:
	return Db.folk.patroli[n.place.get_slice(":", 1)]


## Titik berhenti di dekat sebuah tempat di rute: sedikit ke arah jalan supaya tidak menutup pintu.
func singgah(n: Warga, at: String) -> Vector2:
	var k := absi(n.id.hash())
	return grid.unstuck(titik(at) + Vector2([-34.0, 34.0, -62.0, 62.0][k % 4], 20.0 + (k / 4) % 4 * 8.0), Warga.BADAN)


# ---------------------------------------------------------------- jalan
func minta_jalan(n: Warga) -> void:
	n.path = PackedVector2Array()
	if n.pos.distance_to(n.home) < 6.0:
		n._tiba()
		return
	if w.traffic.antar(n):
		return
	if not n.antre:
		n.antre = true
		_antre.append(n)


## Jalur berjalan kaki. Kosong kalau tidak ada jalan ke sana.
func rute(a: Vector2, b: Vector2, geser := 9.0) -> PackedVector2Array:
	var x := jalan.dekat(a)
	var y := jalan.dekat(b)
	if x.is_empty() or y.is_empty() or jalan.bagian(x.r) != jalan.bagian(y.r):
		return PackedVector2Array()
	if a.distance_to(b) < DEKAT_JALAN:
		var l := grid.path(a, b)
		if not l.is_empty() and l[-1].distance_to(b) < 48.0:
			l.append(b)
			return l
	var tengah := jalan.trotoar(a, b, grid, geser)
	if tengah.is_empty():
		return tengah
	var out := grid.path(a, tengah[0])
	if out.is_empty() or out[-1].distance_to(tengah[0]) > 60.0:
		out = PackedVector2Array([tengah[0]])
	out.append_array(tengah)
	var akhir := grid.path(tengah[-1], b)
	if akhir.is_empty() or akhir[-1].distance_to(b) > 60.0:
		out.append(b)
	else:
		out.append_array(akhir)
		out.append(b)
	return out


## Paling banyak dua jalur per bingkai, dan yang kedua ditunda kalau yang pertama sudah lama dihitungnya.
func _hitung_jalur() -> void:
	var t0 := Time.get_ticks_usec()
	for i in JALUR_PER_BINGKAI:
		if _antre.is_empty() or i > 0 and Time.get_ticks_usec() - t0 > 500:
			return
		var n: Warga = _antre.pop_front()
		if not n.antre:
			continue
		n.antre = false
		if n.inside or n.naik:
			continue
		n.path = rute(n.pos, n.home, 8.0 + (absi(n.id.hash()) % 4) * 6.0)
		if n.path.is_empty():
			n.buntu()


# ---------------------------------------------------------------- tiap bingkai
func tick(delta: float, view: Rect2, live: bool) -> void:
	if live:
		waktu += delta
		_hitung_jalur()
	var near := view.grow_individual(40, 20, 40, 70)
	var s := w.sim.s
	tampak.clear()
	var sepi := Settings.rinci("warga")
	for n in semua:
		var v := not n.inside and not n.naik and near.has_point(n.pos)
		if v and sepi < 2 and int(_pelengkap.get(n.id, 0)) > sepi and not _penting(n): v = false
		if v != n.visible:
			n.visible = v
			if v: n._cek = 0.0
		if v:
			tampak.append(n)
			if live or n.talking > 0.0:
				n.tick(delta, s, true)
				n.lewat = waktu
	if not live:
		return
	var banyak := mini(semua.size(), ceili(semua.size() * delta / (JEDA_JAUH if Settings.tier() > 0 else JEDA_JAUH * 1.7)))
	for i in banyak:
		_giliran = (_giliran + 1) % semua.size()
		var n := semua[_giliran]
		if not n.visible:
			n.tick(minf(waktu - n.lewat, 2.0), s, false)
			n.lewat = waktu
	for k in bola.keys():
		if not bola[k].tick(delta, near, w.player):
			bola[k].queue_free()
			bola.erase(k)
	balon.view = view
	obrolan.tick(delta, s, w.player if w.player.visible else null)
	reaksi.tick(delta, s, w.player if w.player.visible else null)


## Orang yang sedang berurusan dengan pemain atau peristiwa selalu tampil, sesepi apa pun pengaturannya.
func _penting(n: Warga) -> bool:
	return not n.tugas.is_empty() or n.cakap or n.talking > 0.0 or w.drama.kini.get("orang", []).has(n) or w.sim.s.penanda == "orang:" + n.id or Hubungan.teman(w.sim.s, n.id) >= 15.0


# ---------------------------------------------------------------- bola
## Bermain bola: dua yang terdekat mengejar, lainnya membuka ruang. Kembali false kalau tidak bisa bermain sekarang.
func main_bola(n: Warga, delta: float) -> bool:
	if n._on > 0.0:
		n.advance(delta)
		return true
	var pokok := NpcLogic.pokok(n.place)
	if not bola.has(pokok):
		var r := luas(pokok)
		var b := Bola.new(r.grow(-8), grid)
		b.pos = grid.unstuck(r.get_center() + Vector2(randf_range(-40, 40), 20), Vector2(4, 4))
		b.fx = w.fx
		b.gol.connect(_gol.bind(pokok))
		w.sorted.add_child(b)
		bola[pokok] = b
	var b: Bola = bola[pokok]
	b.ramai = 1.5
	var d := n.pos.distance_to(b.pos)
	var lebih_dekat := 0
	for m in tampak:
		if m != n and m.place == n.place and m._work == "tendang" and m.pos.distance_to(b.pos) < d:
			lebih_dekat += 1
	if lebih_dekat < 2:
		if d < 15.0 and b.z < 14.0:
			var ke := b.sasaran(n)
			n.tendang(ke)
			b.sepak((ke - b.pos).normalized() * randf_range(120.0, 210.0), randf_range(20.0, 90.0))
		else:
			n.kejar(b.pos + (b.pos - b.sasaran(n)).normalized() * 7.0, delta, 104.0 if d > 26.0 else 60.0)
	else:
		var a := TAU * (n.slot * 0.37) + waktu * 0.05
		var q := b.pos + Vector2(cos(a) * 110.0, sin(a) * 64.0)
		var r2 := luas(pokok).grow(-12)
		q = q.clamp(r2.position, r2.end)
		if n.pos.distance_to(q) > 26.0:
			n.kejar(q, delta, 74.0)
		else:
			n.face(b.pos - n.pos)
			n.set_anim("diam")
			n.advance(delta)
	return true


func _gol(at: Vector2, pokok: String) -> void:
	var pencetak: Warga = null
	for m in tampak:
		if m.place.begins_with(pokok + ":main") and (pencetak == null or m.pos.distance_to(at) < pencetak.pos.distance_to(at)):
			pencetak = m
	if pencetak != null:
		balon.ucap(pencetak, Db.t(["Gol!", "Gol! Satu kosong!", "Masuk! Itu masuk!"][randi() % 3]))
		Sfx.play("misi", 0.25)


# ---------------------------------------------------------------- menumpang kendaraan
## Catat orang yang akan menumpang atau mengemudikan kendaraan tugas. Lalin yang menaikkannya saat kendaraannya singgah.
func menunggu(n: Warga) -> void:
	var k := n.place.get_slice(":", 1)
	if not kendara.has(k):
		kendara[k] = []
	if not n in kendara[k]:
		kendara[k].append(n)
