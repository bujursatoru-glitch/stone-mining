class_name Jaringan
extends RefCounted
## Graf jalan dari map.json: simpul persimpangan dan ruas berlekuk. Dipakai warga untuk berjalan jauh dan oleh semua kendaraan,
## jadi pencarian jalan jauh tidak pernah menelusuri petak satu per satu.

const RODA := ["kota", "aspal", "desa", "kebun", "lumpur"]        ## jenis ruas yang boleh dilewati mobil
## Jarak tengah lajur kiri dari garis tengah jalan, tempat pejalan kaki, dan tempat memarkir di tepi jalan, dalam pixel.
const LAJUR := {"kota": 21.0, "aspal": 24.0, "desa": 18.0, "kebun": 15.0, "lumpur": 16.0}
const BAHU := {"kota": 63.0, "aspal": 68.0, "desa": 40.0, "kebun": 35.0, "lumpur": 38.0}
const TEPI := {"kota": 43.0, "aspal": 54.0, "desa": 60.0, "kebun": 52.0, "lumpur": 54.0}
const BADAN_RODA := Vector2(12, 8)
const KOTAK := 256.0
const A := 4000                     ## simpul sementara untuk titik berangkat dan tujuan
const B := 4001


class Graf extends AStar2D:
	var biaya := {}

	func _compute_cost(a: int, b: int) -> float:
		return biaya.get(a * 8192 + b, 1e9)

	func _estimate_cost(a: int, b: int) -> float:
		return get_point_position(a).distance_to(get_point_position(b))

	func sambung(a: int, b: int, n: float) -> void:
		connect_points(a, b)
		biaya[a * 8192 + b] = n
		biaya[b * 8192 + a] = n


class Ruas:
	var i := 0
	var a := 0
	var b := 0
	var tipe := ""
	var lebar := 0.0                 ## setengah lebar jalan
	var titik := PackedVector2Array()
	var jarak := PackedFloat32Array()   ## jarak dari awal ruas sampai setiap titik
	var panjang := 0.0
	var jembatan := false
	var tutup := false
	var larang := false              ## bebas kendaraan untuk sementara; pejalan kaki tetap boleh lewat


var simpul := PackedVector2Array()
var ruas: Array[Ruas] = []
var kaki := Graf.new()
var mobil := Graf.new()
var _dekat := {}                     ## Vector2i -> Array [ruas, urutan titik]
var _bagian := {}                    ## simpul -> nomor kelompok yang saling tersambung untuk pejalan kaki
var _simpang := PackedVector2Array()
var _pasangan := {}                  ## a * 8192 + b -> ruas terpendek di antara keduanya
var _tanpa_roda := []                ## titik ruas yang sedang bebas kendaraan


func _init(jembatan_terbuka := false) -> void:
	var m: Dictionary = Db.map.jaringan
	for p in m.simpul:
		simpul.append(Vector2(p[0], p[1]))
	for e in m.ruas:
		var pts := PackedVector2Array()
		for q in e[4]:
			pts.append(Vector2(q[0], q[1]))
		_tambah(int(e[0]), int(e[1]), e[2], e[3], pts, int(e[5]) == 1)
	_satukan()
	for i in simpul.size():
		kaki.add_point(i, simpul[i])
		mobil.add_point(i, simpul[i])
	for r in ruas:
		r.tutup = r.jembatan and not jembatan_terbuka
		_pasang(r)


func _tambah(a: int, b: int, tipe: String, lebar: float, pts: PackedVector2Array, jembatan: bool) -> void:
	var r := Ruas.new()
	r.i = ruas.size()
	r.a = a
	r.b = b
	r.tipe = tipe
	r.lebar = lebar
	# ujung ruas selalu tepat di simpulnya
	if pts[0].distance_squared_to(simpul[a]) > pts[-1].distance_squared_to(simpul[a]):
		pts.reverse()
	pts[0] = simpul[a]
	pts[-1] = simpul[b]
	r.titik = pts
	r.jembatan = jembatan
	var n := 0.0
	r.jarak.append(0.0)
	for i in range(1, pts.size()):
		n += pts[i].distance_to(pts[i - 1])
		r.jarak.append(n)
		for k in _kotak(pts[i - 1], pts[i]):
			if not _dekat.has(k):
				_dekat[k] = []
			_dekat[k].append([r, i])
	r.panjang = n
	ruas.append(r)


static func _kotak(p: Vector2, q: Vector2) -> Array:
	var a := Vector2i((p.min(q) / KOTAK).floor())
	var b := Vector2i((p.max(q) / KOTAK).floor())
	var out := []
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			out.append(Vector2i(x, y))
	return out


## Jalur setapak yang berdiri sendiri disambung ke simpul terdekat di luar kelompoknya.
func _satukan() -> void:
	while true:
		var kelompok := {}
		for r in ruas:
			for e in [[r.a, r.b], [r.b, r.a]]:
				if not kelompok.has(e[0]): kelompok[e[0]] = []
				kelompok[e[0]].append(e[1])
		var lihat := {0: true}
		var antre := [0]
		while not antre.is_empty():
			for n in kelompok.get(antre.pop_back(), []):
				if not lihat.has(n):
					lihat[n] = true
					antre.append(n)
		if lihat.size() >= simpul.size():
			return
		var top := INF
		var x := -1
		var y := -1
		for i in simpul.size():
			if lihat.has(i): continue
			for j in lihat:
				var d := simpul[i].distance_squared_to(simpul[j])
				if d < top:
					top = d
					x = i
					y = j
		_tambah(x, y, "kaki", 12.0, PackedVector2Array([simpul[x], simpul[y]]), false)


## Nomor kelompok tempat ruas ini berada. Dua ruas berbeda kelompok berarti tidak ada jalan di antaranya, misalnya jembatan masih putus.
func bagian(r: Ruas) -> int:
	if _bagian.is_empty():
		for awal in simpul.size():
			if _bagian.has(awal): continue
			_bagian[awal] = awal
			var antre := [awal]
			while not antre.is_empty():
				for n in kaki.get_point_connections(antre.pop_back()):
					if not _bagian.has(n):
						_bagian[n] = awal
						antre.append(n)
	return _bagian[r.a]


func _pasang(r: Ruas) -> void:
	for k in [r.a * 8192 + r.b, r.b * 8192 + r.a]:
		var lama: Ruas = _pasangan.get(k)
		if lama == null or lama.panjang > r.panjang or lama.tutup:
			_pasangan[k] = r
	if r.tutup:
		return
	# jalan setapak dan pematang sedikit dihindari pejalan kaki, jalan besar disukai kendaraan
	kaki.sambung(r.a, r.b, r.panjang * (1.0 if r.tipe != "lumpur" else 1.25))
	if r.tipe in RODA and not r.larang:
		mobil.sambung(r.a, r.b, r.panjang * {"kota": 0.8, "aspal": 0.7, "desa": 1.0, "kebun": 1.3, "lumpur": 1.7}[r.tipe])


## Buka atau tutup satu ruas, misalnya jembatan yang selesai diperbaiki atau jalan yang longsor.
func atur(r: Ruas, buka: bool) -> void:
	r.tutup = not buka
	_bagian = {}
	if buka:
		_pasang(r)
	else:
		for g: Graf in [kaki, mobil]:
			if g.are_points_connected(r.a, r.b):
				g.disconnect_points(r.a, r.b)


## Kosongkan ruas di titik-titik ini dari kendaraan dan bukakan yang lain. Yang telanjur di dalamnya tetap bisa keluar.
## Kembali true kalau ada yang berubah.
func bebaskan(titik: Array) -> bool:
	if titik == _tanpa_roda:
		return false
	_tanpa_roda = titik
	var baru := {}
	for q in titik:
		var x := dekat(q, true, 300.0, true)
		if not x.is_empty():
			baru[x.r] = true
	for r in ruas:
		if r.larang == baru.has(r):
			continue
		r.larang = baru.has(r)
		if not r.larang:
			_pasang(r)
		elif mobil.are_points_connected(r.a, r.b):
			mobil.disconnect_points(r.a, r.b)
	return true


func buka_jembatan() -> void:
	for r in ruas:
		if r.jembatan and r.tutup:
			atur(r, true)


## Titik jalan terdekat: {r: Ruas, at: jarak dari awal ruas, titik, jauh}. {} kalau tidak ada dalam jangkauan.
## Untuk kendaraan, ruas yang sedang dilarang dilewati kecuali `terlarang` (kendaraan yang berangkat dari dalamnya).
func dekat(p: Vector2, roda := false, jangkau := 1800.0, terlarang := false) -> Dictionary:
	var best := {}
	var top := jangkau * jangkau
	var c := Vector2i((p / KOTAK).floor())
	for ring in range(0, int(ceil(jangkau / KOTAK)) + 1):
		if not best.is_empty() and (ring - 1) * KOTAK > sqrt(top):
			break
		for y in range(c.y - ring, c.y + ring + 1):
			for x in range(c.x - ring, c.x + ring + 1):
				if maxi(absi(x - c.x), absi(y - c.y)) != ring:
					continue
				for e in _dekat.get(Vector2i(x, y), []):
					var r: Ruas = e[0]
					if r.tutup or roda and (not r.tipe in RODA or r.larang and not terlarang):
						continue
					var a := r.titik[e[1] - 1]
					var q := Geometry2D.get_closest_point_to_segment(p, a, r.titik[e[1]])
					var d := q.distance_squared_to(p)
					if d < top:
						top = d
						best = {"r": r, "at": r.jarak[e[1] - 1] + a.distance_to(q), "titik": q}
	if not best.is_empty():
		best["jauh"] = sqrt(top)
	return best


## Titik yang berada di lajur kendaraan digeser ke bahu jalan di sisi yang sama.
## Dekat tempat tiga ruas kendaraan atau lebih bertemu.
func di_simpang(p: Vector2, jauh := 80.0) -> bool:
	if _simpang.is_empty():
		for i in simpul.size():
			if mobil.has_point(i) and mobil.get_point_connections(i).size() >= 3:
				_simpang.append(simpul[i])
	for q in _simpang:
		if q.distance_squared_to(p) < jauh * jauh:
			return true
	return false


func luar_lajur(q: Vector2) -> Vector2:
	var x := dekat(q, true, 90.0)
	if x.is_empty():
		return q
	var perlu: float = LAJUR[x.r.tipe] + 21.0
	if x.jauh >= perlu:
		return q
	var u: Vector2 = (q - x.titik).normalized() if x.jauh > 1.0 else Vector2.DOWN
	return x.titik + u * maxf(perlu, BAHU[x.r.tipe] - 8.0)


## Potongan ruas dari jarak s ke t, boleh terbalik.
static func potong(r: Ruas, s: float, t: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var lo := minf(s, t)
	var hi := maxf(s, t)
	out.append(titik_di(r, lo))
	for i in r.titik.size():
		if r.jarak[i] > lo + 0.5 and r.jarak[i] < hi - 0.5:
			out.append(r.titik[i])
	out.append(titik_di(r, hi))
	if s > t:
		out.reverse()
	return out


static func titik_di(r: Ruas, s: float) -> Vector2:
	for i in range(1, r.titik.size()):
		if s <= r.jarak[i] or i == r.titik.size() - 1:
			var n := r.jarak[i] - r.jarak[i - 1]
			return r.titik[i - 1].lerp(r.titik[i], clampf((s - r.jarak[i - 1]) / maxf(0.001, n), 0.0, 1.0))
	return r.titik[0]


## Potongan ruas berurutan dari dekat p ke dekat q: [ruas, jarak awal, jarak akhir]. Kosong kalau tidak tersambung.
func potongan(p: Vector2, q: Vector2, roda := false) -> Array:
	var x := dekat(p, roda, 1800.0, true)
	var y := dekat(q, roda)
	if x.is_empty() or y.is_empty():
		return []
	if x.r == y.r:
		return [[x.r, x.at, y.at]]
	var g := mobil if roda else kaki
	g.add_point(A, x.titik)
	g.add_point(B, y.titik)
	g.sambung(A, x.r.a, x.at)
	g.sambung(A, x.r.b, x.r.panjang - x.at)
	g.sambung(B, y.r.a, y.at)
	g.sambung(B, y.r.b, y.r.panjang - y.at)
	var ids := g.get_id_path(A, B)
	g.remove_point(A)
	g.remove_point(B)
	if ids.size() < 3:
		return []
	var out := [[x.r, x.at, x.r.panjang if ids[1] == x.r.b else 0.0]]
	for i in range(1, ids.size() - 2):
		var r: Ruas = _pasangan[ids[i] * 8192 + ids[i + 1]]
		out.append([r, 0.0, r.panjang] if r.a == ids[i] else [r, r.panjang, 0.0])
	out.append([y.r, 0.0 if ids[-2] == y.r.a else y.r.panjang, y.at])
	return out.filter(func(e): return absf(e[1] - e[2]) > 0.5)


## Garis tengah jalan dari dekat p ke dekat q. Kosong kalau tidak tersambung.
func rute(p: Vector2, q: Vector2, roda := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e in potongan(p, q, roda):
		out.append_array(potong(e[0], e[1], e[2]))
	return rapikan(out)


## Lintasan kendaraan di lajur kiri dari dekat p ke dekat q, tikungannya dibulatkan. Kosong kalau tidak tersambung.
## Titik yang terhalang benda di tepi jalan ditarik ke tengah.
func lajur(p: Vector2, q: Vector2, grid: WorldGrid) -> PackedVector2Array:
	var bagian_ := []
	for e in potongan(p, q, true):
		bagian_.append(geser(rapikan(potong(e[0], e[1], e[2])), LAJUR[(e[0] as Ruas).tipe]))
	var l := _sambungkan(bagian_, 44.0)
	var tengah := PackedVector2Array()
	for i in l.size():
		if grid.blocked(l[i], BADAN_RODA):
			if tengah.is_empty(): tengah = rute(p, q, true)
			l[i] = _bebas(l[i], tengah, grid, BADAN_RODA)
	return l


## Rute pejalan kaki di sisi kiri jalan: di trotoar kota, di bahu jalan desa. `sisi` membuat orang tidak berjalan di garis yang sama persis.
func trotoar(p: Vector2, q: Vector2, grid: WorldGrid, sisi := 9.0) -> PackedVector2Array:
	var bagian_ := []
	for e in potongan(p, q):
		var r: Ruas = e[0]
		bagian_.append(geser(rapikan(potong(r, e[1], e[2])), (BAHU[r.tipe] if BAHU.has(r.tipe) else maxf(0.0, r.lebar - 14.0)) + sisi * 0.6 - 9.0))
	var l := _sambungkan(bagian_, 0.0)
	if l.size() < 2:
		return l
	var tengah := rute(p, q)
	var out := PackedVector2Array()
	for i in range(1, l.size()):
		var n := maxi(1, int(ceil(l[i].distance_to(l[i - 1]) / 72.0)))
		for j in range(0 if i == 1 else 1, n + 1):
			var t := _bebas(l[i - 1].lerp(l[i], float(j) / n), tengah, grid, Vector2(8, 6))
			if out.is_empty() or out[-1].distance_squared_to(t) > 16.0:
				out.append(t)
	return out


## Titik yang terhalang ditarik ke tengah jalan sedikit demi sedikit sampai bebas.
static func _bebas(t: Vector2, tengah: PackedVector2Array, grid: WorldGrid, half: Vector2) -> Vector2:
	if not grid.blocked(t, half):
		return t
	var c := t
	var top := INF
	for i in range(1, tengah.size()):
		var q := Geometry2D.get_closest_point_to_segment(t, tengah[i - 1], tengah[i])
		if q.distance_squared_to(t) < top:
			top = q.distance_squared_to(t)
			c = q
	for k in range(1, 9):
		var q := t.lerp(c, k / 8.0)
		if not grid.blocked(q, half):
			return q
	return c


## Sambung potongan yang sudah digeser: ujungnya dipertemukan di titik potong kedua garis, lalu dibulatkan sejauh `bulat` px.
static func _sambungkan(l: Array, bulat: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for b: PackedVector2Array in l:
		if b.size() < 2:
			continue
		if out.size() < 2:
			out.append_array(b)
			continue
		var da := (out[-1] - out[-2]).normalized()
		var db := (b[1] - b[0]).normalized()
		if absf(da.angle_to(db)) < 0.16:
			if out[-1].distance_to(b[0]) > 4.0 and (b[0] - out[-1]).dot(da) < 0.0:
				out.remove_at(out.size() - 1)
			out.append_array(b)
			continue
		var x: Variant = Geometry2D.line_intersects_line(out[-1], da, b[0], db)
		if x == null or (x as Vector2).distance_to(out[-1]) > 150.0 or (x as Vector2).distance_to(b[0]) > 150.0:
			out.append_array(b)
			continue
		var s: Vector2 = x
		while out.size() > 1 and (out[-1] - s).dot(da) > -bulat:
			out.remove_at(out.size() - 1)
		var k := 0
		while k < b.size() - 1 and (b[k] - s).dot(db) < bulat:
			k += 1
		if bulat <= 0.0:
			out.append(s)
		else:
			var p := s - da * minf(bulat, maxf(4.0, (s - out[-1]).dot(da) - 2.0))
			var q := s + db * minf(bulat, maxf(4.0, (b[k] - s).dot(db) - 2.0))
			for i in 6:
				var t := i / 5.0
				out.append(p.lerp(s, t).lerp(s.lerp(q, t), t))
		out.append_array(b.slice(k))
	return rapikan(out)


## Buang titik yang berimpit supaya arah setiap potongan selalu jelas.
static func rapikan(l: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in l:
		if out.is_empty() or out[-1].distance_squared_to(p) > 9.0:
			out.append(p)
	return out


## Geser seluruh garis ke samping kiri sejauh `off` px terhadap arah jalannya (negatif = kanan).
static func geser(l: PackedVector2Array, off: float) -> PackedVector2Array:
	if l.size() < 2 or off == 0.0:
		return l
	var out := PackedVector2Array()
	for i in l.size():
		var u := (l[i] - l[i - 1]).normalized() if i > 0 else Vector2.ZERO
		var v := (l[i + 1] - l[i]).normalized() if i < l.size() - 1 else Vector2.ZERO
		var d := (u + v).normalized()
		if d == Vector2.ZERO:
			d = u if u != Vector2.ZERO else v
		var miring := 1.0 if u == Vector2.ZERO or v == Vector2.ZERO else clampf(1.0 / maxf(0.5, d.dot(v)), 1.0, 1.6)
		out.append(l[i] + Vector2(d.y, -d.x) * off * miring)
	return out


static func panjang(l: PackedVector2Array) -> float:
	var n := 0.0
	for i in range(1, l.size()):
		n += l[i].distance_to(l[i - 1])
	return n
