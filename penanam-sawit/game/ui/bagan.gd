class_name Bagan
extends Control
## Grafik harian. Dua deret memakai batang ke atas dan ke bawah dari garis nol yang sama; satu deret memakai garis.
## Ketuk atau arahkan penunjuk ke satu hari untuk membaca angkanya.

signal dipilih(i: int)

const NAIK := Color("2a78d6")
const TURUN := Color("c4622d")
const TINTA := Color("6b5844")
const KIRI := 44.0                  ## lajur untuk angka sumbu

var atas: Array = []
var bawah: Array = []
var hari: Array = []
var format := Callable()
var garis := false
var at := -1


func _init(up: Array, down: Array, days: Array, fmt: Callable, line := false, h := 92.0) -> void:
	atas = up
	bawah = down
	hari = days
	format = fmt
	garis = line
	custom_minimum_size = Vector2(160, h)
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_PASS


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseMotion or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) and not atas.is_empty():
		var i := clampi(int((e.position.x - KIRI) / ((size.x - KIRI - 4.0) / atas.size())), 0, atas.size() - 1)
		if i != at:
			dipilih.emit(i)


func pilih(i: int) -> void:
	at = i
	queue_redraw()


func _draw() -> void:
	if atas.is_empty():
		return
	var top := 8.0
	var base := size.y - 13.0
	var hi: float = atas.max()
	var lo := 0.0
	if garis:
		lo = atas.min()
		if hi - lo < maxf(1.0, absf(hi) * 0.04):
			hi += maxf(1.0, absf(hi) * 0.02)
			lo -= maxf(1.0, absf(lo) * 0.02)
	elif not bawah.is_empty():
		lo = -float(bawah.max())
	hi = maxf(hi, lo + 1.0)
	var y := func(v: float) -> float: return roundf(base - (v - lo) / (hi - lo) * (base - top))
	var step := (size.x - KIRI - 4.0) / atas.size()
	if at >= 0:
		draw_rect(Rect2(KIRI + at * step, top - 3, step, base - top + 6), Color(0.35, 0.27, 0.2, 0.13))
	if garis:
		for g in 3:
			draw_rect(Rect2(KIRI, y.call(lerpf(lo, hi, g / 2.0)), size.x - KIRI - 4, 1), Color(0.35, 0.27, 0.2, 0.16))
		var pts := PackedVector2Array()
		for i in atas.size():
			pts.append(Vector2(KIRI + (i + 0.5) * step, y.call(atas[i])))
		if pts.size() > 1:
			draw_polyline(pts, NAIK, 2.0)
		var last := pts[at if at >= 0 else pts.size() - 1]
		draw_rect(Rect2(last - Vector2(4, 4), Vector2(8, 8)), Kit.CREAM)
		draw_rect(Rect2(last - Vector2(3, 3), Vector2(6, 6)), NAIK)
	else:
		var w := clampf(step - 2.0, 2.0, 14.0)
		for i in atas.size():
			var x := roundf(KIRI + i * step + (step - w) * 0.5)
			if atas[i] > 0:
				draw_rect(Rect2(x, y.call(atas[i]), w, maxf(1.0, y.call(0.0) - y.call(atas[i]))), NAIK)
			if not bawah.is_empty() and bawah[i] > 0:
				draw_rect(Rect2(x, y.call(0.0) + 1, w, maxf(1.0, y.call(-float(bawah[i])) - y.call(0.0))), TURUN)
		draw_rect(Rect2(KIRI, y.call(0.0), size.x - KIRI - 4, 1), TINTA)
	_mark(y.call(hi), format.call(hi))
	if lo < 0.0 or garis:
		_mark(y.call(lo), format.call(absf(lo) if not garis else lo))
	draw_string(Kit.body, Vector2(KIRI, size.y - 2), Db.t("Hari %d") % int(hari[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, TINTA)
	draw_string(Kit.body, Vector2(size.x - 64, size.y - 2), Db.t("Hari %d") % int(hari[-1]), HORIZONTAL_ALIGNMENT_RIGHT, 60, 9, TINTA)


func _mark(y: float, text: String) -> void:
	draw_string(Kit.body, Vector2(0, y + 4), text, HORIZONTAL_ALIGNMENT_RIGHT, KIRI - 4.0, 9, TINTA)
