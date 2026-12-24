class_name Ui
extends RefCounted
## Sistem desain: warna, huruf, dan pembuat komponen. Tema: arang hijau, kertas, kunyit.

const TINTA := Color("14201d")
const PANEL := Color(.063, .102, .090, .93)
const PANEL2 := Color(.105, .160, .142, .96)
const KERTAS := Color("f6f0e1")
const REDUP := Color("b9bfae")
const KUNYIT := Color("e9ab3c")
static var _t: Theme
static var _f := {}

static func hijau() -> Color: return [Color("6fb98a"), Color("4fa3d9"), Color("4fa3d9"), Color("5ec7b8")][Setelan.v.warna]
static func merah() -> Color: return [Color("d9694f"), Color("e08a2e"), Color("e08a2e"), Color("e0607e")][Setelan.v.warna]
static func huruf(n: String) -> Font:
	if not _f.has(n): _f[n] = load("res://assets/fonts/%s.ttf" % n)
	return _f[n]

static func kotak(c: Color, r := 14, m := 0, garis := Color.TRANSPARENT, tebal := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_content_margin_all(m); s.anti_aliasing_size = .8
	if garis.a > 0: s.border_color = garis; s.set_border_width_all(tebal)
	return s

static func tema() -> Theme:
	if _t: return _t
	_t = Theme.new(); _t.default_font = huruf("Jakarta-Regular"); _t.default_font_size = 20
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		var c := {"normal": PANEL2, "hover": Color(.16, .235, .205, .98), "pressed": Color(.055, .085, .075, 1), "disabled": Color(.09, .12, .11, .6), "focus": Color.TRANSPARENT}
		var s := kotak(c[k], 12, 12, KUNYIT if k == "focus" else Color(1, 1, 1, .07), 2 if k == "focus" else 1); s.content_margin_left = 20; s.content_margin_right = 20
		if k == "focus": s.draw_center = false
		_t.set_stylebox(k, "Button", s)
	_t.set_color("font_color", "Button", KERTAS); _t.set_color("font_hover_color", "Button", Color.WHITE); _t.set_color("font_pressed_color", "Button", KUNYIT); _t.set_color("font_disabled_color", "Button", Color(REDUP, .5)); _t.set_color("font_focus_color", "Button", KERTAS)
	_t.set_font("font", "Button", huruf("Jakarta-SemiBold")); _t.set_font_size("font_size", "Button", 19)
	_t.set_color("font_color", "Label", KERTAS); _t.set_stylebox("panel", "PanelContainer", kotak(PANEL, 18, 22, Color(1, 1, 1, .06)))
	var g := kotak(Color(1, 1, 1, .12), 4); g.content_margin_top = 4; g.content_margin_bottom = 4; _t.set_stylebox("slider", "HSlider", g); var ga := kotak(KUNYIT, 4); ga.content_margin_top = 4; ga.content_margin_bottom = 4; _t.set_stylebox("grabber_area", "HSlider", ga); _t.set_stylebox("grabber_area_highlight", "HSlider", ga)
	var im := Image.create(26, 26, false, Image.FORMAT_RGBA8)
	for y in 26:
		for x in 26: im.set_pixel(x, y, Color(KERTAS, clampf(12.5 - Vector2(x - 12.5, y - 12.5).length(), 0, 1)))
	var it := ImageTexture.create_from_image(im); for k in ["grabber", "grabber_highlight", "grabber_disabled"]: _t.set_icon(k, "HSlider", it)
	_t.set_stylebox("normal", "LineEdit", kotak(Color(0, 0, 0, .35), 10, 12, Color(1, 1, 1, .16))); _t.set_stylebox("focus", "LineEdit", kotak(Color(0, 0, 0, .1), 10, 12, KUNYIT, 2)); _t.set_color("font_color", "LineEdit", KERTAS); _t.set_font_size("font_size", "LineEdit", 22)
	var sb := kotak(Color(1, 1, 1, .05), 4); sb.content_margin_left = 6; var sg := kotak(Color(1, 1, 1, .28), 4); sg.content_margin_left = 6; _t.set_stylebox("scroll", "VScrollBar", sb); for k in ["grabber", "grabber_highlight", "grabber_pressed"]: _t.set_stylebox(k, "VScrollBar", sg)
	return _t

static func label(t: String, ukuran := 20, warna := KERTAS, font := "Jakarta-Regular", bungkus := false) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", int(ukuran * Setelan.v.teks)); l.add_theme_color_override("font_color", warna); l.add_theme_font_override("font", huruf(font))
	if bungkus: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l

static func judul(t: String, ukuran := 30) -> Label: return label(t, ukuran, KERTAS, "Lora-SemiBold")
static func mini(t: String, warna := REDUP) -> Label: return label(t, 15, warna)

static func tombol(t: String, cb: Callable, utama := false, ikon := "") -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size.y = 52; b.add_theme_font_size_override("font_size", int(19 * Setelan.v.teks))
	if utama:
		for k in ["normal", "hover", "pressed"]: var s := kotak({"normal": KUNYIT, "hover": Color("f6c15f"), "pressed": Color("c98d25")}[k], 12, 12); s.content_margin_left = 24; s.content_margin_right = 24; b.add_theme_stylebox_override(k, s)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, TINTA)
	if ikon: var i := Ikon.new(ikon, 22, TINTA if utama else KERTAS); b.add_child(i); i.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT); i.position = Vector2(16, -11 + 0); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; for k in ["normal", "hover", "pressed", "disabled"]: var s2: StyleBox = (b.get_theme_stylebox(k) if b.has_theme_stylebox_override(k) else tema().get_stylebox(k, "Button")).duplicate(); s2.content_margin_left = 50; b.add_theme_stylebox_override(k, s2)
	b.pressed.connect(func(): Sfx.main("klik", -8)); b.pressed.connect(cb); return b

static func opsi(t: String, cb: Callable) -> Button:
	## tombol pilihan lebar yang teksnya membungkus
	var b := tombol(t, cb); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_override("font", huruf("Jakarta-Regular")); return b

static func vbox(sep := 12) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func hbox(sep := 12) -> HBoxContainer: var v := HBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func grid(c: int, sep := 10) -> GridContainer: var g := GridContainer.new(); g.columns = c; g.add_theme_constant_override("h_separation", sep); g.add_theme_constant_override("v_separation", sep); return g
static func panel(m := 22, c := PANEL, r := 18) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", kotak(c, r, m, Color(1, 1, 1, .06))); return p
static func kertas(m := 26) -> PanelContainer:
	var p := PanelContainer.new(); var s := kotak(Color("f4ecd8"), 6, m); s.shadow_color = Color(0, 0, 0, .35); s.shadow_size = 14; p.add_theme_stylebox_override("panel", s); return p
static func isi(c: Control, h := true, v := false) -> Control:
	if h: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if v: c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c
static func gulir(c: Control) -> ScrollContainer: var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.add_child(c); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return isi(s, true, true)
static func jarak(px: int) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(px, px); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func garis() -> ColorRect: var c := ColorRect.new(); c.color = Color(1, 1, 1, .10); c.custom_minimum_size.y = 1; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c

static func bar(nilai: float, warna: Color, w := 120, h := 8) -> Control:
	var b := Bar.new(); b.nilai = nilai; b.warna = warna; b.custom_minimum_size = Vector2(w, h); return b

static func tengah(anak: Control, gelap := .55) -> Control:
	## latar gelap + isi di tengah layar (modal)
	var r := ColorRect.new(); r.color = Color(.02, .035, .03, gelap); r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_STOP; r.theme = tema(); var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.add_child(c); c.add_child(anak); return r

static func bersih(n: Node) -> void: for c in n.get_children(): n.remove_child(c); c.queue_free()

class Bar extends Control:
	var nilai := 0.0:
		set(v):
			nilai = v
			queue_redraw()
	var warna := Color.WHITE:
		set(v):
			warna = v
			queue_redraw()
	func _draw() -> void: var r := size.y / 2; draw_style_box(Ui.kotak(Color(1, 1, 1, .13), int(r)), Rect2(Vector2.ZERO, size)); if nilai > 1: draw_style_box(Ui.kotak(warna, int(r)), Rect2(0, 0, maxf(size.y, size.x * clampf(nilai, 0, 100) / 100), size.y))

class Ikon extends Control:
	## ikon garis digambar sendiri (24x24), tanpa berkas gambar
	var n := ""
	var c := Color.WHITE
	func _init(nama := "", s := 24, warna := Color.WHITE) -> void: n = nama; c = warna; custom_minimum_size = Vector2(s, s); size = custom_minimum_size; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func ganti(nama: String, warna := c) -> void: n = nama; c = warna; queue_redraw()
	func _draw() -> void:
		var s := minf(size.x, size.y) / 24.0; draw_set_transform((size - Vector2(24, 24) * s) / 2, 0, Vector2(s, s)); var w := 2.0
		var L := func(p: Array):
			var q := PackedVector2Array()
			for i in range(0, p.size(), 2): q.append(Vector2(p[i], p[i + 1]))
			draw_polyline(q, c, w, true)
		var O := func(x: float, y: float, r: float): draw_arc(Vector2(x, y), r, 0, TAU, 28, c, w, true)
		match n:
			"ok": L.call([4, 13, 10, 19, 21, 6])
			"x": L.call([5, 5, 19, 19]); L.call([19, 5, 5, 19])
			"jam": O.call(12, 12, 9); L.call([12, 6.5, 12, 12, 16, 14])
			"uang": L.call([3, 6, 21, 6, 21, 18, 3, 18, 3, 6]); O.call(12, 12, 3)
			"petir": L.call([13, 3, 6, 13, 11.5, 13, 10, 21, 18, 10, 12, 10, 13, 3])
			"awan": L.call([6, 18, 18, 18]); draw_arc(Vector2(7, 14), 4, PI * .5, PI * 1.4, 12, c, w, true); draw_arc(Vector2(12, 10.5), 5, PI, TAU, 14, c, w, true); draw_arc(Vector2(17.5, 14.2), 3.8, -PI * .5, PI * .5, 12, c, w, true)
			"hp": L.call([7, 2.5, 17, 2.5, 17, 21.5, 7, 21.5, 7, 2.5]); L.call([10.5, 18.5, 13.5, 18.5])
			"pesan": L.call([3, 5, 21, 5, 21, 17, 11, 17, 6, 21, 6, 17, 3, 17, 3, 5])
			"kalender": L.call([4, 6, 20, 6, 20, 20, 4, 20, 4, 6]); L.call([4, 10.5, 20, 10.5]); L.call([8, 3, 8, 7]); L.call([16, 3, 16, 7])
			"tugas": L.call([5, 4, 19, 4, 19, 21, 5, 21, 5, 4]); L.call([8.5, 9.5, 15.5, 9.5]); L.call([8.5, 13, 15.5, 13]); L.call([8.5, 16.5, 13, 16.5])
			"sekolah": L.call([3, 20, 3, 11, 12, 5, 21, 11, 21, 20, 3, 20]); L.call([10, 20, 10, 14, 14, 14, 14, 20])
			"murid": O.call(12, 8, 4); draw_arc(Vector2(12, 21), 7.5, PI, TAU, 18, c, w, true)
			"jeda": L.call([8, 5, 8, 19]); L.call([16, 5, 16, 19])
			"panah": L.call([5, 12, 19, 12]); L.call([13, 6, 19, 12, 13, 18])
			"kiri": L.call([15, 5, 8, 12, 15, 19])
			"gembok": L.call([6, 11, 18, 11, 18, 20, 6, 20, 6, 11]); draw_arc(Vector2(12, 11), 4, PI, TAU, 14, c, w, true)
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
			"titik": draw_circle(Vector2(12, 12), 5, c, true, -1, true)
			"hujan": L.call([6, 4, 4, 10]); L.call([12, 4, 10, 10]); L.call([18, 4, 16, 10]); L.call([9, 13, 7, 19]); L.call([15, 13, 13, 19])
			"seru": L.call([12, 4, 12, 14]); draw_circle(Vector2(12, 19), 1.6, c)
			"tanya": draw_arc(Vector2(12, 8.5), 4.5, PI, PI * 2.4, 16, c, w, true); L.call([13, 12.6, 12, 15]); draw_circle(Vector2(12, 19), 1.5, c)
			"tidur": L.call([5, 6, 12, 6, 5, 14, 12, 14]); L.call([14, 12, 19, 12, 14, 18, 19, 18])
			"obrol": L.call([3, 4, 15, 4, 15, 12, 8, 12, 5, 15, 5, 12, 3, 12, 3, 4]); L.call([18, 8, 21, 8, 21, 16, 19, 16, 19, 19, 16, 16, 10, 16])
			"ulang": draw_arc(Vector2(12, 12), 8, -PI * .3, PI * 1.35, 24, c, w, true); L.call([17, 1.5, 17.4, 6, 12.8, 6.4])
			"rumah": L.call([4, 20, 4, 11, 12, 4, 20, 11, 20, 20, 4, 20])
