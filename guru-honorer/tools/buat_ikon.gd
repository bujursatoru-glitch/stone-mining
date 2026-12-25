extends SceneTree
## Menggambar semua ikon garis ke satu lembar: assets/ui/ikon.png (putih, bentuknya di saluran alfa).
## Jalankan: xvfb-run -a godot --path . -s tools/buat_ikon.gd   lalu   godot --headless --path . --import
## Satu lembar bersama berarti puluhan ikon cukup satu draw call; digambar langsung, tiap garis menjadi satu draw call.

const KALI := 4      # digambar empat kali lebih besar lalu diperkecil; penghalus bawaan mesin ikut membesar dan menebalkan garis

class Gambar extends Control:
	var n := ""
	var c := Color.WHITE
	func _draw() -> void:
		var s := minf(size.x, size.y) / 24.0
		draw_set_transform((size - Vector2(24, 24) * s) / 2, 0, Vector2(s, s))
		var w := 1.9
		var L := func(p: Array):
			var q := PackedVector2Array()
			for i in range(0, p.size(), 2): q.append(Vector2(p[i], p[i + 1]))
			draw_polyline(q, c, w)
			for e in q: draw_circle(e, w * .5, c)
		var O := func(x: float, y: float, r: float): draw_arc(Vector2(x, y), r, 0, TAU, 28, c, w)
		match n:
			"tas": L.call([5, 9, 19, 9, 20, 20, 4, 20, 5, 9]); draw_arc(Vector2(12, 9), 4, PI, TAU, 14, c, w); L.call([9, 13, 15, 13])
			"peta": L.call([3, 6, 9, 4, 15, 6, 21, 4, 21, 18, 15, 20, 9, 18, 3, 20, 3, 6]); L.call([9, 4, 9, 18]); L.call([15, 6, 15, 20])
			"atur": L.call([4, 7, 20, 7]); L.call([4, 12, 20, 12]); L.call([4, 17, 20, 17]); draw_circle(Vector2(9, 7), 2.6, c); draw_circle(Vector2(15, 12), 2.6, c); draw_circle(Vector2(8, 17), 2.6, c)
			"suara": L.call([4, 9.5, 8, 9.5, 12.5, 5.5, 12.5, 18.5, 8, 14.5, 4, 14.5, 4, 9.5]); draw_arc(Vector2(13, 12), 4.5, -.9, .9, 10, c, w); draw_arc(Vector2(13, 12), 8, -.9, .9, 14, c, w)
			"teks": L.call([4, 19, 9.5, 5, 15, 19]); L.call([6, 14.5, 13, 14.5]); L.call([17, 19, 17, 12]); L.call([21, 19, 21, 12]); draw_arc(Vector2(19, 12.5), 2, PI, TAU, 8, c, w)
			"kendali": L.call([7, 8, 17, 8, 20.5, 17, 18, 18.5, 15, 15, 9, 15, 6, 18.5, 3.5, 17, 7, 8]); L.call([8.5, 10, 8.5, 13]); L.call([7, 11.5, 10, 11.5]); draw_circle(Vector2(15.5, 11.5), 1.2, c)
			"layar": L.call([3, 5, 21, 5, 21, 16, 3, 16, 3, 5]); L.call([9, 20, 15, 20]); L.call([12, 16, 12, 20])
			"mangkuk": L.call([3.5, 11, 20.5, 11]); draw_arc(Vector2(12, 11), 8.5, 0, PI, 20, c, w); L.call([9, 7.5, 9.8, 4.5]); L.call([14, 7.5, 14.8, 4.5])
			"beras": L.call([7, 7, 5, 11, 5, 20, 19, 20, 19, 11, 17, 7, 7, 7]); L.call([8, 4, 16, 4]); L.call([8, 4, 7, 7]); L.call([16, 4, 17, 7]); L.call([9.5, 14, 14.5, 14])
			"kertas": L.call([6, 3, 15, 3, 19, 7, 19, 21, 6, 21, 6, 3]); L.call([15, 3, 15, 7, 19, 7]); L.call([9, 12, 16, 12]); L.call([9, 16, 14, 16])
			"bensin": L.call([5, 21, 5, 4, 14, 4, 14, 21]); L.call([3.5, 21, 15.5, 21]); L.call([7.5, 7, 11.5, 7, 11.5, 11, 7.5, 11, 7.5, 7]); L.call([14, 12, 17, 12, 17, 18, 20, 18, 20, 9, 17, 6])
			"kotak": L.call([4, 8, 12, 4, 20, 8, 20, 17, 12, 21, 4, 17, 4, 8]); L.call([4, 8, 12, 12, 20, 8]); L.call([12, 12, 12, 21])
			"tambah": L.call([12, 5, 12, 19]); L.call([5, 12, 19, 12])
			"kurang": L.call([5, 12, 19, 12])
			"arah": L.call([12, 3, 19, 20, 12, 16, 5, 20, 12, 3])
			"putar": L.call([8, 5, 19, 12, 8, 19, 8, 5])
			"matahari":
				O.call(12, 12, 4.2)
				for i in 8: var a := i * PI / 4; L.call([12 + cos(a) * 7.4, 12 + sin(a) * 7.4, 12 + cos(a) * 9.8, 12 + sin(a) * 9.8])
			"bulan": draw_arc(Vector2(12, 12), 8, .35, PI * 1.62, 26, c, w); draw_arc(Vector2(16.5, 8.2), 7.4, PI * .42, PI * 1.12, 18, c, w)
			"ok": L.call([4, 13, 10, 19, 21, 6])
			"x": L.call([5, 5, 19, 19]); L.call([19, 5, 5, 19])
			"jam": O.call(12, 12, 9); L.call([12, 6.5, 12, 12, 16, 14])
			"uang": L.call([3, 6, 21, 6, 21, 18, 3, 18, 3, 6]); O.call(12, 12, 3)
			"petir": L.call([13, 3, 6, 13, 11.5, 13, 10, 21, 18, 10, 12, 10, 13, 3])
			"awan": L.call([6, 18, 18, 18]); draw_arc(Vector2(7, 14), 4, PI * .5, PI * 1.4, 12, c, w); draw_arc(Vector2(12, 10.5), 5, PI, TAU, 14, c, w); draw_arc(Vector2(17.5, 14.2), 3.8, -PI * .5, PI * .5, 12, c, w)
			"hp": L.call([7, 2.5, 17, 2.5, 17, 21.5, 7, 21.5, 7, 2.5]); L.call([10.5, 18.5, 13.5, 18.5])
			"pesan": L.call([3, 5, 21, 5, 21, 17, 11, 17, 6, 21, 6, 17, 3, 17, 3, 5])
			"kalender": L.call([4, 6, 20, 6, 20, 20, 4, 20, 4, 6]); L.call([4, 10.5, 20, 10.5]); L.call([8, 3, 8, 7]); L.call([16, 3, 16, 7])
			"tugas": L.call([5, 4, 19, 4, 19, 21, 5, 21, 5, 4]); L.call([8.5, 9.5, 15.5, 9.5]); L.call([8.5, 13, 15.5, 13]); L.call([8.5, 16.5, 13, 16.5])
			"sekolah": L.call([3, 20, 3, 11, 12, 5, 21, 11, 21, 20, 3, 20]); L.call([10, 20, 10, 14, 14, 14, 14, 20])
			"murid": O.call(12, 8, 4); draw_arc(Vector2(12, 21), 7.5, PI, TAU, 18, c, w)
			"jeda": L.call([8, 5, 8, 19]); L.call([16, 5, 16, 19])
			"panah": L.call([5, 12, 19, 12]); L.call([13, 6, 19, 12, 13, 18])
			"kiri": L.call([15, 5, 8, 12, 15, 19])
			"gembok": L.call([6, 11, 18, 11, 18, 20, 6, 20, 6, 11]); draw_arc(Vector2(12, 11), 4, PI, TAU, 14, c, w)
			"tangan": L.call([8, 20, 5, 13, 7, 12, 9, 15, 9, 5, 11.5, 5, 11.5, 11]); L.call([11.5, 11, 11.5, 3.5, 14, 3.5, 14, 11]); L.call([14, 11, 14, 5, 16.5, 5, 16.5, 12]); L.call([16.5, 8, 19, 8, 19, 15, 17, 20, 8, 20])
			"lari": O.call(14.5, 4.5, 2); L.call([7, 9, 12, 7.5, 14, 12, 18, 13]); L.call([12, 8, 10, 14, 14, 16.5, 13, 21]); L.call([10, 14, 8, 18, 4, 18])
			"lompat": L.call([6, 13, 12, 6, 18, 13]); L.call([6, 19, 12, 12, 18, 19])
			"motor": O.call(6, 16, 3.6); O.call(18, 16, 3.6); L.call([6, 16, 10, 10, 15, 10, 18, 16]); L.call([15, 10, 14, 6, 17, 6]); L.call([10, 10, 7, 8.5])
			"buku": L.call([12, 6, 5, 4, 3, 5, 3, 19, 5, 18, 12, 20, 19, 18, 21, 19, 21, 5, 19, 4, 12, 6, 12, 20])
			"bintang":
				var q := []
				for i in 11:
					var r := 9.5 if i % 2 == 0 else 4.2
					q.append(12 + sin(i * PI / 5) * r); q.append(12.6 - cos(i * PI / 5) * r)
				L.call(q)
			"titik": draw_circle(Vector2(12, 12), 5, c)
			"hujan": L.call([6, 4, 4, 10]); L.call([12, 4, 10, 10]); L.call([18, 4, 16, 10]); L.call([9, 13, 7, 19]); L.call([15, 13, 13, 19])
			"seru": L.call([12, 4, 12, 14]); draw_circle(Vector2(12, 19), 1.6, c)
			"tanya": draw_arc(Vector2(12, 8.5), 4.5, PI, PI * 2.4, 16, c, w); L.call([13, 12.6, 12, 15]); draw_circle(Vector2(12, 19), 1.5, c)
			"tidur": L.call([5, 6, 12, 6, 5, 14, 12, 14]); L.call([14, 12, 19, 12, 14, 18, 19, 18])
			"obrol": L.call([3, 4, 15, 4, 15, 12, 8, 12, 5, 15, 5, 12, 3, 12, 3, 4]); L.call([18, 8, 21, 8, 21, 16, 19, 16, 19, 19, 16, 16, 10, 16])
			"ulang": draw_arc(Vector2(12, 12), 8, -PI * .3, PI * 1.35, 24, c, w); L.call([17, 1.5, 17.4, 6, 12.8, 6.4])
			"rumah": L.call([4, 20, 4, 11, 12, 4, 20, 11, 20, 20, 4, 20])

class Bundar extends Control:
	var cincin := false
	func _draw() -> void:
		var r := size.x / 2
		if cincin: draw_arc(size / 2, r - size.x * .0175, 0, TAU, 180, Color.WHITE, size.x * .024)
		else: draw_circle(size / 2, r - KALI, Color.WHITE)

func _initialize() -> void: _go.call_deferred()

func _go() -> void:
	await process_frame
	var Ui: Variant = load("res://src/ui/ui.gd")   # sesudah autoload siap
	var v := SubViewport.new()
	v.size = Vector2i(Ui.IKON_LEBAR, Ui.IKON_TINGGI) * KALI
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	for i in Ui.IKON.size():
		var g := Gambar.new()
		g.n = Ui.IKON[i]
		var k: Rect2 = Ui.petak(Ui.IKON[i]).grow(-Ui.IKON_TEPI)
		g.position = k.position * KALI
		g.size = k.size * KALI
		v.add_child(g)
	for b: String in ["bundar", "cincin"]:
		var g := Bundar.new()
		g.cincin = b == "cincin"
		var k: Rect2 = Ui.petak(b)
		g.position = k.position * KALI
		g.size = k.size * KALI
		v.add_child(g)
	for i in 6: await process_frame
	var im := v.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(Ui.IKON_LEBAR, Ui.IKON_TINGGI, Image.INTERPOLATE_LANCZOS)
	for y in im.get_height():
		for x in im.get_width(): im.set_pixel(x, y, Color(1, 1, 1, im.get_pixel(x, y).a))
	im.save_png("res://assets/ui/ikon.png")
	print("ikon.png ", im.get_size())
	quit()
