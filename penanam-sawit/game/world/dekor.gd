class_name Dekor
extends Node
## Benda dunia yang datang dan pergi menurut keadaan: perlengkapan acara, bedengan sayur, pojok baca, api, dan genangan.
## Sumbernya daftar {id, gbr, at, padat, atas} dari sim. `segarkan()` hanya membuat yang baru dan membuang yang hilang.

const DATAR := ["karpet", "genangan", "gosong", "jejak", "lubang_jalan", "tph"]
const LAJU := 7.0                  ## gambar per detik untuk benda bergerak
## Benda yang bercahaya di malam hari: [tinggi, jari-jari, warna, menyala juga di siang hari]
const SINAR := {"lampu_hias": [40.0, 96.0, Color(1.0, 0.82, 0.5), false], "tenda0": [26.0, 62.0, Color(1.0, 0.86, 0.58), false], "tenda1": [26.0, 62.0, Color(1.0, 0.86, 0.58), false], "tenda2": [26.0, 62.0, Color(1.0, 0.86, 0.58), false], "tenda3": [26.0, 62.0, Color(1.0, 0.86, 0.58), false],
	"api": [10.0, 70.0, Color(1.0, 0.55, 0.2), true], "api_besar": [22.0, 130.0, Color(1.0, 0.5, 0.18), true], "drum_api": [12.0, 80.0, Color(1.0, 0.55, 0.2), true], "obor": [26.0, 60.0, Color(1.0, 0.7, 0.35), false]}

var w: World
var _papan := 0                    ## banyaknya papan yang bisa dibaca
var isi := {}                      ## id -> {sp, gbr, n: jumlah gambar, padat: Rect2, atas: Sprite2D}


func siapkan(dunia: World) -> void:
	w = dunia
	segarkan()


static func daftar(s: GameState) -> Array:
	return Acara.benda(s) + Bedeng.benda(s) + Sekolah.benda(s) + Mbg.benda(s) + Kejadian.benda(s) + Kasus.benda(s) + Siaga.benda(s) + Cerita.benda(s) + Dunia.benda(s)


## Papan yang datang belakangan dan bisa dibaca seperti papan pengumuman.
static func dibaca(s: GameState) -> Array:
	return Cerita.benda(s).filter(func(b): return b.gbr == "papan_kabar")


func segarkan() -> void:
	var mau := {}
	for b in daftar(w.sim.s):
		mau[b.id] = b
	var berubah := false
	for id in isi.keys():
		if not mau.has(id) or isi[id].gbr != mau[id].gbr or isi[id].sp.position != mau[id].at:
			_buang(id)
			berubah = true
	for id in mau:
		if not isi.has(id):
			_pasang(id, mau[id])
			berubah = true
		_atas(isi[id], mau[id].get("atas", ""), mau[id].get("naik", 0.0))
	if berubah:
		w._mark_n += 1
		var n := dibaca(w.sim.s).size()
		if n != _papan:
			_papan = n
			w._build_targets()
		if w.player.vehicle == "":
			w.player.pos = w.grid.unstuck(w.player.pos, w.player.half)


func _pasang(id: String, b: Dictionary) -> void:
	var g: String = b.gbr if Art.has(b.gbr) else "obj/" + b.gbr       # kendaraan, pohon sawit, dan bangunan memakai nama lengkap
	var n := Art.frames(g) if not Art.has(g) else 0
	var sp := Art.sprite(g + "/0" if n > 0 else g)
	sp.position = b.at
	if b.has("warna"):
		sp.modulate = Color(b.warna)
	(w.flat if DATAR.any(func(d): return b.gbr.begins_with(d)) else w.sorted).add_child(sp)
	var r := Rect2()
	if b.get("padat", Vector2.ZERO) != Vector2.ZERO:
		r = Rect2(b.at - Vector2(b.padat.x * 0.5, b.padat.y - b.get("geser", 0.0)), b.padat)
		w.grid.add_solid(r)
		w.grid.refresh_path(r.grow(10))
	isi[id] = {"sp": sp, "gbr": b.gbr, "n": n, "padat": r, "atas": null, "img": ""}


## Gambar kedua di atas benda yang sama, misalnya tanaman di bedengan.
func _atas(e: Dictionary, img: String, naik := 0.0) -> void:
	if e.img == img:
		return
	e.img = img
	if e.atas != null:
		e.atas.queue_free()
		e.atas = null
	if img != "":
		e.atas = Art.sprite("obj/" + img)
		e.atas.position.y = -naik
		e.sp.add_child(e.atas)
	w._mark_n += 1


func _buang(id: String) -> void:
	var e: Dictionary = isi[id]
	if e.padat.size != Vector2.ZERO:
		w.grid.remove_solid(e.padat)
		w.grid.refresh_path(e.padat.grow(10))
	e.sp.queue_free()
	isi.erase(id)


func tick(t: float) -> void:
	for id in isi:
		var e: Dictionary = isi[id]
		if e.n > 0 and w.view.grow(80).has_point(e.sp.position):
			Art.put(e.sp, "obj/%s/%d" % [e.gbr, (int(t * LAJU) + id.hash() % 7) % int(e.n)])


func bayangan(pen: Bayangan) -> void:
	for id in isi:
		if isi[id].sp.get_parent() == w.sorted:
			pen.cast_sprite(isi[id].sp, isi[id].sp.position)


## Lampu jalan, sama terangnya dengan yang sudah ada di peta.
func _lampu(kaki: Vector2, o: Vector2, n: float) -> void:
	var p := kaki - Vector2(0, 51)
	if w.view.grow(130).has_point(p):
		w.light.lights.append([p - o, 46.0, World._dim(Color(1.0, 0.86, 0.58), n)])
		w.light.halos.append([p - o, 26.0, World._dim(Color(1.0, 0.78, 0.42), n * 0.75)])
		w.light.lights.append([p + Vector2(0, 50) - o, 150.0, World._dim(Color(0.92, 0.66, 0.36), n * 0.9)])


func cahaya(o: Vector2, n: float) -> void:
	for id in isi:
		var l: Array = SINAR.get(isi[id].gbr, [])
		if isi[id].gbr == "lampu" and n > 0.12:
			_lampu(isi[id].sp.position, o, n)
		if l.is_empty() or n < 0.05 and not l[3]:
			continue
		var p: Vector2 = isi[id].sp.position - Vector2(0, l[0])
		if w.view.grow(l[1]).has_point(p):
			w.light.lights.append([p - o, l[1], World._dim(l[2], maxf(n, 0.35 if l[3] else 0.0))])
