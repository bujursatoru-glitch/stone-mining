class_name Gelembung
extends CanvasLayer
## Balon ucapan warga dan teks melayang. Lapisannya di atas cahaya malam supaya selalu terbaca, tetapi ikut bergerak bersama kamera.

const LEBAR := 150.0
const UKURAN := 11
const MAKS := 4

var view := Rect2(0, 0, 640, 360)
var bunyi := Callable()             ## bunyi(orang, teks): dipanggil untuk setiap ucapan, dipakai yang punya suara sendiri
var _balon: Array = []            ## {n, baris, ukur, sisa, lama, warna}
var _emot: Array = []              ## {n, i: ikon, s: sisa, l: lama}: tanda perasaan di atas kepala
var _teks: Array = []             ## {t, p, l, m, c}
var _node := Node2D.new()
var _font: Font = preload("res://fonts/teks.woff2")
var _tebal: Font = preload("res://fonts/tebal.woff2")


func _init() -> void:
	layer = 3
	follow_viewport_enabled = true
	add_child(_node)
	_node.draw.connect(_gambar)


## Ucapan di atas kepala `n`. Kembali lama tampilnya dalam detik.
func ucap(n: Node2D, teks: String, lama := 0.0, warna := Color("f8f0da")) -> float:
	if bunyi.is_valid(): bunyi.call(n, teks)
	for i in range(_balon.size() - 1, -1, -1):
		if _balon[i].n == n:
			_balon.remove_at(i)
	var baris := _bungkus(teks)
	var w := 0.0
	for b in baris:
		w = maxf(w, _font.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, UKURAN).x)
	if lama <= 0.0:
		lama = 1.3 + teks.length() * 0.052
	_balon.append({"n": n, "baris": baris, "ukur": Vector2(ceilf(w) + 12.0, baris.size() * 12.0 + 7.0), "sisa": lama, "lama": lama, "warna": warna})
	if _balon.size() > MAKS:
		_balon.pop_front()
	return lama


## Tanda perasaan yang muncul sebentar di atas kepala. Kalah oleh balon ucapan orang yang sama.
func emot(n: Node2D, ikon: String, lama := 1.7) -> void:
	_emot = _emot.filter(func(e): return e.n != n)
	_emot.append({"n": n, "i": ikon, "s": lama, "l": lama})
	if _emot.size() > 8:
		_emot.pop_front()


func banyak() -> int:
	return _balon.size()


## Sudah ada yang berbicara di dekat sini. Satu ucapan lagi hanya akan menumpuk dan menutupi orangnya.
func sesak(at: Vector2) -> bool:
	return _balon.any(func(e: Dictionary) -> bool: return is_instance_valid(e.n) and absf(e.n.position.x - at.x) < 130.0 and absf(e.n.position.y - at.y) < 80.0)


func diam(n: Node2D) -> void:
	for i in range(_balon.size() - 1, -1, -1):
		if _balon[i].n == n:
			_balon.remove_at(i)
	_node.queue_redraw()


## Teks melayang yang naik lalu memudar, misalnya "+12 kg".
func melayang(t: String, at: Vector2, warna: Color, lama: float) -> void:
	for e in _teks:
		if e.p.distance_to(at) < 14.0:
			e.p.y -= 13.0
	_teks.append({"t": t, "p": at, "l": lama, "m": lama, "c": warna})
	if _teks.size() > 12:
		_teks.pop_front()


func _bungkus(t: String) -> PackedStringArray:
	var out := PackedStringArray()
	var b := ""
	for k in t.split(" "):
		var c := k if b == "" else b + " " + k
		if b != "" and _font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, UKURAN).x > LEBAR:
			out.append(b)
			b = k
		else:
			b = c
	out.append(b)
	return out


func _process(delta: float) -> void:
	if _balon.is_empty() and _teks.is_empty() and _emot.is_empty():
		return
	for e in _emot: e.s -= delta
	_emot = _emot.filter(func(e): return e.s > 0.0 and is_instance_valid(e.n) and e.n.visible)
	for i in range(_balon.size() - 1, -1, -1):
		_balon[i].sisa -= delta
		if _balon[i].sisa <= 0.0 or not is_instance_valid(_balon[i].n) or not _balon[i].n.visible:
			_balon.remove_at(i)
	for i in range(_teks.size() - 1, -1, -1):
		var e: Dictionary = _teks[i]
		e.l -= delta
		e.p.y -= delta * (30.0 if e.l > e.m - 0.4 else (9.0 if e.m < 2.0 else 1.0))
		if e.l <= 0.0:
			_teks.remove_at(i)
	_node.queue_redraw()


func _gambar() -> void:
	var isi: Array = []
	var urut := _balon.filter(func(b): return is_instance_valid(b.n))      # tamu yang baru saja pulang sudah tidak ada saat gambar ini dibuat
	urut.sort_custom(func(a, b): return a.n.position.y > b.n.position.y)
	for e in urut:
		var kaki: Vector2 = e.n.position - Vector2(0, (e.n.tinggi() if e.n.has_method("tinggi") else 52.0) + 8.0)
		var r := Rect2((kaki - Vector2(e.ukur.x * 0.5, e.ukur.y)).round(), e.ukur)
		r.position.x = clampf(r.position.x, view.position.x + 4.0, maxf(view.position.x + 4.0, view.end.x - r.size.x - 4.0))
		for lain: Rect2 in isi:                      # balon yang bertumpuk digeser ke atas
			if r.intersects(lain.grow(2)):
				r.position.y = lain.position.y - r.size.y - 5.0
		isi.append(r)
		var a := clampf(minf(e.sisa * 5.0, (e.lama - e.sisa) * 8.0), 0.0, 1.0)
		_kotak(r, kaki, e.warna, a)
		for i in e.baris.size():
			_node.draw_string(_font, r.position + Vector2(6, 13 + i * 12), e.baris[i], HORIZONTAL_ALIGNMENT_LEFT, -1, UKURAN, Color(0.15, 0.13, 0.16, a))
	for e in _emot:
		if _balon.any(func(b): return b.n == e.n) or not is_instance_valid(e.n):
			continue
		var tex := Art.tex("ikon/" + e.i)
		var besar := 0.8 * minf(1.0, (e.l - e.s) * 7.0 + 0.3)
		var uk := tex.get_size() * besar
		var at: Vector2 = e.n.position - Vector2(uk.x * 0.5, (e.n.tinggi() if e.n.has_method("tinggi") else 52.0) + 7.0 + uk.y + absf(sin(e.s * 5.0)) * 2.0)
		_node.draw_texture_rect(tex, Rect2(at.round(), uk), false, Color(1, 1, 1, clampf(e.s * 4.0, 0.0, 1.0)))
	for e in _teks:
		var a := clampf(e.l * 2.5, 0.0, 1.0)
		var w := _tebal.get_string_size(e.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var at: Vector2 = e.p - Vector2(w * 0.5, 0)
		_node.draw_string_outline(_tebal, at, e.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0.07, 0.13, 0.13, a))
		var c: Color = e.c
		c.a = a
		_node.draw_string(_tebal, at, e.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c)


## Kotak pixel bersudut tumpul dengan ekor menuju kepala pembicara.
func _kotak(r: Rect2, kaki: Vector2, isi: Color, a: float) -> void:
	var tepi := Color(0.16, 0.15, 0.20, a)
	isi.a = a
	_node.draw_rect(r.grow_individual(-2, 1, -2, 1), tepi)
	_node.draw_rect(r.grow_individual(1, -2, 1, -2), tepi)
	_node.draw_rect(r.grow(-1).grow_individual(1, 0, 1, 0).grow_individual(0, -1, 0, -1), isi)
	_node.draw_rect(r.grow_individual(-2, 0, -2, 0), isi)
	var x := clampf(roundf(kaki.x), r.position.x + 6.0, r.end.x - 8.0)
	for i in 4:
		var w := 6.0 - i * 2.0
		if w > 0.0:
			_node.draw_rect(Rect2(x - w * 0.5 - 1.0, r.end.y + i, w + 2.0, 1), tepi)
			_node.draw_rect(Rect2(x - w * 0.5, r.end.y + i, w, 1), isi)
		else:
			_node.draw_rect(Rect2(x - 1.0, r.end.y + i, 2, 1), tepi)
