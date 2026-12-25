class_name Ui
extends RefCounted
## Sistem desain: warna, huruf, gerak, dan komponen. Arah: tinta hijau tua, kertas, dan satu aksen kunyit.
## Layar diusahakan bersih: teks dan garis tipis lebih dulu, bidang berwarna hanya bila perlu.

const TINTA := Color("121a17")
const PANEL := Color(.043, .066, .058, .92)
const PANEL2 := Color(1, 1, 1, .07)
const KERTAS := Color("f5f0e4")
const REDUP := Color("aab2a5")
const KUNYIT := Color("ecb044")
const BIDANG := Color(.030, .046, .041, .62)      # latar kecil di atas dunia 3D
static var _t: Theme
static var _f := {}

static func hijau() -> Color: return [Color("7cc496"), Color("4fa3d9"), Color("4fa3d9"), Color("5ec7b8")][Setelan.v.warna]
static func merah() -> Color: return [Color("e0745a"), Color("e08a2e"), Color("e08a2e"), Color("e0607e")][Setelan.v.warna]

static func huruf(n: String) -> Font:
	if not _f.has(n): _f[n] = load("res://assets/fonts/%s.ttf" % n)
	return _f[n]

static func kotak(c: Color, r := 14, m := 0, garis := Color.TRANSPARENT, tebal := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(m)
	s.anti_aliasing_size = .8
	if garis.a > 0:
		s.border_color = garis
		s.set_border_width_all(tebal)
	return s

# ---------- tema ----------
static func tema() -> Theme:
	if _t: return _t
	_t = Theme.new()
	_t.default_font = huruf("Jakarta-Regular")
	_t.default_font_size = 19
	var latar := {"normal": PANEL2, "hover": Color(1, 1, 1, .13), "pressed": Color(1, 1, 1, .20), "disabled": Color(1, 1, 1, .03), "focus": Color.TRANSPARENT}
	for k: String in latar:
		var s := kotak(latar[k], 10, 11, KUNYIT if k == "focus" else Color.TRANSPARENT, 2)
		s.content_margin_left = 18
		s.content_margin_right = 18
		s.draw_center = k != "focus"
		_t.set_stylebox(k, "Button", s)
	for w: Array in [["font_color", KERTAS], ["font_hover_color", Color.WHITE], ["font_pressed_color", Color.WHITE], ["font_focus_color", Color.WHITE], ["font_disabled_color", Color(REDUP, .45)]]:
		_t.set_color(w[0], "Button", w[1])
	_t.set_font("font", "Button", huruf("Jakarta-SemiBold"))
	_t.set_font_size("font_size", "Button", 18)
	_t.set_color("font_color", "Label", KERTAS)
	_t.set_stylebox("panel", "PanelContainer", kotak(PANEL, 18, 22))
	_tema_geser()
	_t.set_stylebox("normal", "LineEdit", kotak(Color(1, 1, 1, .07), 10, 12))
	_t.set_stylebox("focus", "LineEdit", kotak(Color(1, 1, 1, .10), 10, 12, KUNYIT, 2))
	_t.set_color("font_color", "LineEdit", KERTAS)
	_t.set_color("font_placeholder_color", "LineEdit", Color(REDUP, .6))
	_t.set_font_size("font_size", "LineEdit", 20)
	return _t

static func _tema_geser() -> void:
	var rel := kotak(Color(1, 1, 1, .16), 2)
	rel.content_margin_top = 2
	rel.content_margin_bottom = 2
	_t.set_stylebox("slider", "HSlider", rel)
	for k: String in ["grabber_area", "grabber_area_highlight"]:
		var isi_ := kotak(KUNYIT, 2)
		isi_.content_margin_top = 2
		isi_.content_margin_bottom = 2
		_t.set_stylebox(k, "HSlider", isi_)
	var bulat := _titik(22, KERTAS)
	for k: String in ["grabber", "grabber_highlight", "grabber_disabled"]: _t.set_icon(k, "HSlider", bulat)
	var jalur := kotak(Color.TRANSPARENT, 3)
	jalur.content_margin_left = 5
	_t.set_stylebox("scroll", "VScrollBar", jalur)
	for k: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var g := kotak(Color(1, 1, 1, .22 if k == "grabber" else .4), 3)
		g.content_margin_left = 5
		_t.set_stylebox(k, "VScrollBar", g)

static func _titik(d: int, c: Color) -> ImageTexture:
	var im := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var r := d / 2.0 - .5
	for y in d:
		for x in d: im.set_pixel(x, y, Color(c, clampf(r - Vector2(x - r, y - r).length(), 0, 1)))
	return ImageTexture.create_from_image(im)

# ---------- teks ----------
static func label(t: String, ukuran := 20, warna := KERTAS, font := "Jakarta-Regular", bungkus := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", int(ukuran * Setelan.v.teks))
	l.add_theme_color_override("font_color", warna)
	l.add_theme_font_override("font", huruf(font))
	if bungkus: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func judul(t: String, ukuran := 32) -> Label: return label(t, ukuran, KERTAS, "Lora-SemiBold")
static func mini(t: String, warna := REDUP) -> Label: return label(t, 15, warna, "Jakarta-Regular", t.length() > 40)
static func bagian(t: String) -> Label: return label(t, 15, KUNYIT, "Jakarta-SemiBold")

static func bayangan(l: Label) -> Label:
	## teks di atas dunia 3D: bayangan lembut supaya terbaca tanpa kotak
	var besar := l.get_theme_font_size("font_size") > 24
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .42))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 7 if besar else 4)
	return l

# ---------- tombol ----------
static func tombol(t: String, cb: Callable, utama := false, ikon := "") -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size.y = 50
	b.add_theme_font_size_override("font_size", int(18 * Setelan.v.teks))
	if utama:
		var c := {"normal": KUNYIT, "hover": Color("f7c769"), "pressed": Color("cf942c")}
		for k: String in c:
			var s := kotak(c[k], 10, 11)
			s.content_margin_left = 22
			s.content_margin_right = 22
			b.add_theme_stylebox_override(k, s)
		b.add_theme_stylebox_override("focus", kotak(Color.TRANSPARENT, 10, 0, KERTAS, 2))
		for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, TINTA)
	if ikon:
		var i := Ikon.new(ikon, 22, TINTA if utama else KERTAS)
		b.add_child(i)
		i.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		i.offset_left = 16
		i.offset_right = 38
		i.offset_top = -11
		i.offset_bottom = 11
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for k: String in ["normal", "hover", "pressed", "disabled"]:
			var s := (b.get_theme_stylebox(k) if b.has_theme_stylebox_override(k) else tema().get_stylebox(k, "Button")).duplicate() as StyleBoxFlat
			s.content_margin_left = 50
			b.add_theme_stylebox_override(k, s)
	b.pressed.connect(func(): Sfx.main("klik", -8))
	b.pressed.connect(cb)
	return b

static func opsi(t: String, cb: Callable) -> Button:
	## tombol pilihan lebar yang teksnya membungkus
	var b := tombol(t, cb)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", huruf("Jakarta-Regular"))
	return b

static func tombol_ikon(n: String, cb: Callable, d := 52) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(d, d)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	for k: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, kotak({"normal": BIDANG, "hover": Color(1, 1, 1, .20), "pressed": Color(KUNYIT, .5)}[k], d / 2))
	var i := Ikon.new(n, int(d * .44), KERTAS)
	b.add_child(i)
	i.position = Vector2.ONE * (d - i.size.x) * .5
	b.pressed.connect(func(): Sfx.main("klik", -8))
	b.pressed.connect(cb)
	return b

# ---------- tata letak ----------
static func vbox(sep := 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep := 12) -> HBoxContainer:
	var v := HBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func grid(c: int, sep := 10) -> GridContainer:
	var g := GridContainer.new()
	g.columns = c
	g.add_theme_constant_override("h_separation", sep)
	g.add_theme_constant_override("v_separation", sep)
	return g

static func panel(m := 22, c := PANEL, r := 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", kotak(c, r, m))
	return p

static func kertas(m := 26) -> PanelContainer:
	var p := PanelContainer.new()
	var s := kotak(Color("f4ecd8"), 4, m)
	s.shadow_color = Color(0, 0, 0, .35)
	s.shadow_size = 14
	p.add_theme_stylebox_override("panel", s)
	return p

static func isi(c: Control, h := true, v := false) -> Control:
	if h: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if v: c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c

static func gulir(c: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	s.add_child(c)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return isi(s, true, true)

static func jarak(px: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func garis(a := .10) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(1, 1, 1, a)
	c.custom_minimum_size.y = 1
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func bar(nilai: float, warna: Color, w := 120, h := 6) -> Control:
	var b := Bar.new()
	b.nilai = nilai
	b.warna = warna
	b.custom_minimum_size = Vector2(w, h)
	return b

static func kabut(dari: Vector2, ke: Vector2, kuat: float, warna := Color(.022, .034, .030)) -> TextureRect:
	## gradasi gelap satu arah, pengganti panel di atas gambar 3D (0,0 kiri atas .. 1,1 kanan bawah)
	var gr := Gradient.new()
	gr.set_color(0, Color(warna, kuat))
	gr.set_color(1, Color(warna, 0))
	gr.add_point(.45, Color(warna, kuat * .62))
	var g := GradientTexture2D.new()
	g.gradient = gr
	g.fill_from = dari
	g.fill_to = ke
	g.width = 128
	g.height = 128
	var t := TextureRect.new()
	t.texture = g
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return t

static func kotak_sub() -> Control:
	## sepertiga bawah layar: gradasi gelap dengan wadah teks "isi" di tengah
	var r := Control.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(kabut(Vector2(0, 1), Vector2(0, .66), .92))
	var v := vbox(2)
	v.name = "isi"
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	v.anchor_left = .5
	v.anchor_right = .5
	v.offset_left = -430
	v.offset_right = 430
	v.offset_top = -120
	v.offset_bottom = -36
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.alignment = BoxContainer.ALIGNMENT_END
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(v)
	return r

static func tengah(anak: Control, gelap := .55) -> Control:
	## latar gelap + isi di tengah layar (modal)
	var r := ColorRect.new()
	r.color = Color(.02, .032, .028, gelap)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	r.theme = tema()
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.add_child(c)
	c.add_child(anak)
	muncul(r, Vector2.ZERO, .16)
	return r

static func fokus(c: Control) -> void:
	## fokus papan tik pada bingkai berikutnya, bila kendalinya masih ada di layar
	(func(): if is_instance_valid(c) and c.is_visible_in_tree(): c.grab_focus()).call_deferred()

static func bersih(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

static func muncul(c: Control, geser := Vector2(0, 14), lama := .22, tunda := 0.0) -> void:
	## masuk dengan memudar sambil bergeser sedikit
	c.modulate.a = 0.0
	if c.is_inside_tree(): _masuk(c, geser, lama, tunda)
	else: c.tree_entered.connect(_masuk.bind(c, geser, lama, tunda), CONNECT_ONE_SHOT)

static func _masuk(c: Control, geser: Vector2, lama: float, tunda: float) -> void:
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "modulate:a", 1.0, lama).set_delay(tunda)
	if geser == Vector2.ZERO: return
	# hanya gambarnya yang digeser; tata letak dan daerah sentuh tidak ikut berubah
	var g := func(k: float) -> void: RenderingServer.canvas_item_set_transform(c.get_canvas_item(), Transform2D(0, c.position + geser * k))
	tw.tween_method(g, 1.0, 0.0, lama).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(tunda)

# ---------- komponen ----------
class Butir extends Button:
	## butir menu besar tanpa kotak: teks bergeser dan garis kunyit muncul saat dipilih
	var _k := 0.0
	var ket := ""
	func _init(t: String, cb: Callable, keterangan := "", ukuran := 25) -> void:
		text = t
		ket = keterangan
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		focus_mode = FOCUS_ALL
		custom_minimum_size = Vector2(300, 50 if ket == "" else 66)
		for k: String in ["normal", "hover", "pressed", "disabled", "focus"]: add_theme_stylebox_override(k, StyleBoxEmpty.new())
		add_theme_font_size_override("font_size", int(ukuran * Setelan.v.teks))
		for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]: add_theme_color_override(k, Color.TRANSPARENT)
		pressed.connect(func(): Sfx.main("klik", -8))
		pressed.connect(cb)
		mouse_entered.connect(func(): if not disabled: grab_focus())
	func _process(d: float) -> void:
		var tuju := 1.0 if (has_focus() or is_hovered()) and not disabled else 0.0
		if absf(tuju - _k) > .001:
			_k = lerpf(_k, tuju, 1 - exp(-d * 16))
			queue_redraw()
	func _draw() -> void:
		var f := get_theme_font("font")
		var s := get_theme_font_size("font_size")
		var x := 16.0 * _k
		var y := size.y * .5 + s * .36 - (11.0 if ket else 0.0)
		if _k > .01: draw_rect(Rect2(0, y - s * .82, 3, (s + (22 if ket else 0)) * _k), Color(Ui.KUNYIT, _k))
		var c := Color(Ui.REDUP, .4) if disabled else Ui.KERTAS.lerp(Color.WHITE, _k)
		draw_string_outline(f, Vector2(x, y + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 6, Color(0, 0, 0, .22))
		draw_string(f, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)
		if ket: draw_string(Ui.huruf("Jakarta-Regular"), Vector2(x, y + 23), ket, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * Setelan.v.teks), Ui.REDUP)

class Saklar extends Button:
	## sakelar geser hidup/mati
	var _k := 0.0
	func _init(nilai: bool, cb: Callable) -> void:
		toggle_mode = true
		button_pressed = nilai
		_k = float(nilai)
		custom_minimum_size = Vector2(64, 48)
		for k: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]: add_theme_stylebox_override(k, StyleBoxEmpty.new())
		toggled.connect(func(on: bool): Sfx.main("klik", -8); cb.call(on))
	func _process(d: float) -> void:
		var t := float(button_pressed)
		if absf(t - _k) > .001:
			_k = lerpf(_k, t, 1 - exp(-d * 18))
			queue_redraw()
	func _draw() -> void:
		var r := Rect2(size.x - 56, size.y * .5 - 15, 54, 30)
		draw_style_box(Ui.kotak(Color(1, 1, 1, .16).lerp(Ui.KUNYIT, _k), 15, 0, Ui.KERTAS if has_focus() else Color.TRANSPARENT, 2), r)
		draw_circle(Vector2(r.position.x + 15 + 24 * _k, size.y * .5), 11, Ui.KERTAS.lerp(Ui.TINTA, _k), true, -1, true)

class Langkah extends Control:
	## pemilih bertingkat: panah kiri dan kanan, nilai di tengah, titik penanda tingkat di bawahnya
	signal diubah(i: int)
	var nama: Array = []
	var i := 0:
		set(v):
			i = v
			queue_redraw()
	var redup := false       # nilai terlihat tetapi tidak berpengaruh pada perangkat ini
	func _init(pilihan: Array, awal: int) -> void:
		nama = pilihan
		i = awal
		custom_minimum_size = Vector2(300, 48)
		focus_mode = FOCUS_ALL
		mouse_filter = MOUSE_FILTER_STOP
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
	func geser(n: int) -> void:
		var k := clampi(i + n, 0, nama.size() - 1)
		if k == i: return
		i = k
		Sfx.main("klik", -10)
		diubah.emit(i)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			geser(-1 if e.position.x < size.x * .5 else 1)
			accept_event()
		elif e.is_action_pressed("ui_left"): geser(-1); accept_event()
		elif e.is_action_pressed("ui_right"): geser(1); accept_event()
		elif e.is_action_pressed("ui_accept"):
			if i == nama.size() - 1: geser(1 - nama.size())
			else: geser(1)
			accept_event()
	func _draw() -> void:
		var h := size.y * .5
		if has_focus(): draw_style_box(Ui.kotak(Color(1, 1, 1, .07), 10), Rect2(Vector2.ZERO, size))
		for a: Array in [[20.0, -1.0, i > 0], [size.x - 20.0, 1.0, i < nama.size() - 1]]:
			var c := Ui.KERTAS if a[2] else Color(1, 1, 1, .18)
			draw_polyline(PackedVector2Array([Vector2(a[0] - 4 * a[1], h - 8), Vector2(a[0] + 4 * a[1], h), Vector2(a[0] - 4 * a[1], h + 8)]), c, 2.2, true)
		var f := Ui.huruf("Jakarta-SemiBold")
		var s := int(17 * Setelan.v.teks)
		var t: String = nama[clampi(i, 0, nama.size() - 1)]
		draw_string(f, Vector2((size.x - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x) * .5, h + s * .2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Ui.REDUP if redup else Ui.KERTAS)
		var n := nama.size()
		if n < 2 or n > 8: return
		var w := minf(14.0, (size.x - 100) / n)
		for k in n: draw_rect(Rect2(size.x * .5 + (k - n * .5) * w + 1.5, size.y - 8, w - 3, 2.5), Ui.KUNYIT if k <= i and not redup else Color(1, 1, 1, .18))

class Bar extends Control:
	var nilai := 0.0:
		set(v):
			nilai = v
			queue_redraw()
	var warna := Color.WHITE:
		set(v):
			warna = v
			queue_redraw()
	func _draw() -> void:
		var r := int(size.y / 2)
		draw_style_box(Ui.kotak(Color(1, 1, 1, .16), r), Rect2(Vector2.ZERO, size))
		if nilai > 1: draw_style_box(Ui.kotak(warna, r), Rect2(0, 0, maxf(size.y, size.x * clampf(nilai, 0, 100) / 100.0), size.y))

class Ikon extends Control:
	## ikon garis digambar sendiri (kisi 24x24, ujung bulat), tanpa berkas gambar
	var n := ""
	var c := Color.WHITE
	func _init(nama := "", s := 24, warna := Color.WHITE) -> void:
		n = nama
		c = warna
		custom_minimum_size = Vector2(s, s)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func ganti(nama: String, warna := c) -> void:
		if nama == n and warna == c: return
		n = nama
		c = warna
		queue_redraw()
	func _draw() -> void:
		var s := minf(size.x, size.y) / 24.0
		draw_set_transform((size - Vector2(24, 24) * s) / 2, 0, Vector2(s, s))
		var w := 1.9
		var L := func(p: Array):
			var q := PackedVector2Array()
			for i in range(0, p.size(), 2): q.append(Vector2(p[i], p[i + 1]))
			draw_polyline(q, c, w, true)
			for e in q: draw_circle(e, w * .5, c, true, -1, true)
		var O := func(x: float, y: float, r: float): draw_arc(Vector2(x, y), r, 0, TAU, 28, c, w, true)
		match n:
			"tas": L.call([5, 9, 19, 9, 20, 20, 4, 20, 5, 9]); draw_arc(Vector2(12, 9), 4, PI, TAU, 14, c, w, true); L.call([9, 13, 15, 13])
			"peta": L.call([3, 6, 9, 4, 15, 6, 21, 4, 21, 18, 15, 20, 9, 18, 3, 20, 3, 6]); L.call([9, 4, 9, 18]); L.call([15, 6, 15, 20])
			"atur": L.call([4, 7, 20, 7]); L.call([4, 12, 20, 12]); L.call([4, 17, 20, 17]); draw_circle(Vector2(9, 7), 2.6, c, true, -1, true); draw_circle(Vector2(15, 12), 2.6, c, true, -1, true); draw_circle(Vector2(8, 17), 2.6, c, true, -1, true)
			"suara": L.call([4, 9.5, 8, 9.5, 12.5, 5.5, 12.5, 18.5, 8, 14.5, 4, 14.5, 4, 9.5]); draw_arc(Vector2(13, 12), 4.5, -.9, .9, 10, c, w, true); draw_arc(Vector2(13, 12), 8, -.9, .9, 14, c, w, true)
			"teks": L.call([4, 19, 9.5, 5, 15, 19]); L.call([6, 14.5, 13, 14.5]); L.call([17, 19, 17, 12]); L.call([21, 19, 21, 12]); draw_arc(Vector2(19, 12.5), 2, PI, TAU, 8, c, w, true)
			"kendali": L.call([7, 8, 17, 8, 20.5, 17, 18, 18.5, 15, 15, 9, 15, 6, 18.5, 3.5, 17, 7, 8]); L.call([8.5, 10, 8.5, 13]); L.call([7, 11.5, 10, 11.5]); draw_circle(Vector2(15.5, 11.5), 1.2, c)
			"layar": L.call([3, 5, 21, 5, 21, 16, 3, 16, 3, 5]); L.call([9, 20, 15, 20]); L.call([12, 16, 12, 20])
			"mangkuk": L.call([3.5, 11, 20.5, 11]); draw_arc(Vector2(12, 11), 8.5, 0, PI, 20, c, w, true); L.call([9, 7.5, 9.8, 4.5]); L.call([14, 7.5, 14.8, 4.5])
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
			"bulan": draw_arc(Vector2(12, 12), 8, .35, PI * 1.62, 26, c, w, true); draw_arc(Vector2(16.5, 8.2), 7.4, PI * .42, PI * 1.12, 18, c, w, true)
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
