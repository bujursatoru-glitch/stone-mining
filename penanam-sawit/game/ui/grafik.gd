class_name Grafik
extends Control
## Garis harga 30 hari dengan satu angka terakhir.

var data: Array = []


func _init(d: Array, sz := Vector2(200, 62)) -> void:
	data = d
	custom_minimum_size = sz
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_style_box(Kit.box("kartu", [5], [0]), Rect2(Vector2.ZERO, size))
	if data.size() < 2:
		return
	var lo := minf(0.8, data.min())
	var hi := maxf(1.2, data.max())
	var y := func(v: float) -> float: return size.y - 6.0 - (v - lo) / (hi - lo) * (size.y - 12.0)
	var base: float = y.call(1.0)
	draw_dashed_line(Vector2(4, base), Vector2(size.x - 4, base), Color(Kit.SOFT, 0.6), 1.0, 4.0)
	var pts := PackedVector2Array()
	for i in data.size():
		pts.append(Vector2(6 + (size.x - 14) * i / (data.size() - 1), y.call(data[i])))
	draw_string(Kit.body, _lowong(pts, base, Kit.body.get_string_size(Db.t("harga dasar"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x), Db.t("harga dasar"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Kit.SOFT)
	draw_polyline(pts, Bagan.NAIK, 2.0)
	draw_rect(Rect2(pts[-1] - Vector2(3, 3), Vector2(6, 6)), Bagan.NAIK)


## Tempat tulisan di atas atau di bawah garis dasar yang paling jauh dari garis harga.
func _lowong(pts: PackedVector2Array, base: float, lebar: float) -> Vector2:
	var pilih := Vector2(6, base - 3)
	var terbaik := -1.0
	for turun: float in [-3.0, 10.0]:
		if base + turun > size.y - 3.0 or base + turun - 9.0 < 3.0:
			continue
		var x := 6.0
		while x + lebar < size.x - 8.0:
			var kotak := Rect2(x, base + turun - 8.0, lebar, 9.0)
			var jarak := 999.0
			for i in pts.size() - 1:
				for k in 5:                          # garis harga dicicipi di beberapa titik antara dua hari
					var q := pts[i].lerp(pts[i + 1], k / 4.0)
					jarak = minf(jarak, q.distance_to(q.clamp(kotak.position, kotak.end)))
			if jarak > terbaik + 0.5:
				terbaik = jarak
				pilih = Vector2(x, base + turun)
			x += 12.0
	return pilih
