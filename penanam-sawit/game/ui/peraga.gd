class_name Peraga
extends Control
## Pemain di atas panggung kecil: berputar, bergerak, dan memakai setelan, warna, serta aksesori yang sedang dipilih.

const LANTAI := 0.86

var who := "petani"
var gerak := "diam"
var arah := 0                     ## 0..7 seperti Orang.hadap
var aks := {}                     ## letak -> id
var skala := 3.0
var _t := 0.0
var _putar := 0.0


func _init(siapa: String, warna := 0, aks_ := {}, tinggi := 176.0) -> void:
	custom_minimum_size = Vector2(132, tinggi)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE
	aks = aks_
	skala = 3.0 if tinggi >= 170.0 else 2.0
	Art.muat("aksesori", "aks/")
	pasang(siapa, warna)


func pasang(siapa: String, warna := 0) -> void:
	who = siapa if siapa == "petani" or Art.muat(siapa) else "petani"
	material = Pemain.kain(warna) if Setelan.def(who).get("kain", false) else null
	queue_redraw()


## Peragakan satu gerak sebentar, lalu kembali berdiri.
func peragakan(a: String, detik := 3.0) -> void:
	if not Art.has("%s/%s/d/0" % [who, a]) and not Art.has("%s/%s/s/0" % [who, a]):
		return
	gerak = a
	_t = 0.0
	_putar = detik


func putar(n: int) -> void:
	arah = posmod(arah + n, 8)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _putar > 0.0:
		_putar -= delta
		if _putar <= 0.0:
			gerak = "diam"
			_t = 0.0
	queue_redraw()


func _gambar() -> Array:
	for a in [gerak, "diam"]:
		for d in Orang.DEKAT[Orang.NAMA[arah]]:
			var n := Art.frames("%s/%s/%s" % [who, a, d])
			if n > 0:
				return ["%s/%s/%s/%d" % [who, a, d, int(_t * Orang.LAJU.get(a, 6.0)) % n], d]
	return ["petani/diam/d/0", "d"]


func _draw() -> void:
	var kaki := Vector2(size.x * 0.5, size.y * LANTAI).round()
	for i in 3:
		draw_set_transform(kaki, 0.0, Vector2(1.0, 0.34))
		draw_circle(Vector2.ZERO, 46.0 - i * 9.0, [Color(0.36, 0.25, 0.14, 0.16), Color(0.36, 0.25, 0.14, 0.18), Color(0.16, 0.1, 0.06, 0.28)][i])
	var g := _gambar()
	var balik := -1.0 if arah > 4 and not g[1] in ["d", "u"] else 1.0
	draw_set_transform(kaki, 0.0, Vector2(balik, 1.0) * skala)
	_tempel(g[0], Vector2.ZERO)
	var k := Art.kepala(g[0])
	if not k.is_empty() and int(k[2]) == 0:
		for l in aks:
			var n := "aks/%s/%s" % [aks[l], g[1]]
			if Art.has(n): _tempel(n, Vector2(k[0], k[1]))
	draw_set_transform(Vector2.ZERO)


func _tempel(n: String, at: Vector2) -> void:
	var r := Art.rect(n)
	draw_texture_rect_region(Art.sheet(n), Rect2(at + Art.offset(n), r.size), r)
