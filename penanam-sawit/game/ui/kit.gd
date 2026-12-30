class_name Kit
extends RefCounted
## Potongan antarmuka: tema dan pembuat kontrol yang dipakai semua layar.

const INK := Color("33261b")
const SOFT := Color("6b5844")
const GREEN := Color("2a6b49")
const RED := Color("a9321f")
const GOLD := Color("8f5a08")
const CREAM := Color("f6ecd2")
const MIST := Color("cbbda0")
const BRASS := Color("dcb04a")

static var body: Font = preload("res://fonts/teks.woff2")
static var bold: Font = preload("res://fonts/tebal.woff2")
static var display: Font
static var _theme: Theme


static func box(n: String, m: Array, pad: Array) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = Art.sheet("ui/" + n)
	s.region_rect = Art.rect("ui/" + n)
	for i in 4:
		s.set_texture_margin(i, m[i] if m.size() == 4 else m[0])
		s.set_content_margin(i, pad[i] if pad.size() == 4 else pad[0])
	return s


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var v := FontVariation.new()
	v.base_font = preload("res://fonts/judul.woff2")
	v.fallbacks = [bold]
	display = v
	var t := Theme.new()
	t.default_font = body
	t.default_font_size = 12
	t.set_color("font_color", "Label", INK)
	t.set_constant("line_spacing", "Label", 1)
	var pad := [8, 4, 8, 6]
	var press := [8, 6, 8, 4]            # isi tombol ikut turun saat ditekan
	var skins := {"Button": "tombol", "Hijau": "tombol", "Emas": "tombol_emas", "Merah": "tombol_merah", "Krem": "tombol_krem"}
	for k in ["Button", "Hijau", "Emas", "Merah", "Krem", "Tab", "TabAktif", "Kartu", "KartuPilih", "Grup", "GrupAktif", "Pilihan"]:
		if k != "Button":
			t.set_type_variation(k, "Button")
		var n: Array = [skins[k], skins[k] + "_sorot", skins[k] + "_tekan"] if skins.has(k) else {"Tab": ["tab", "tab_sorot", "tab_sorot"], "TabAktif": ["tab_aktif", "tab_aktif", "tab_aktif"], "Kartu": ["kartu", "kartu_pilih", "kartu_pilih"], "KartuPilih": ["kartu_pilih", "kartu_pilih", "kartu_pilih"], "Grup": ["tab_grup", "tab_grup_sorot", "tab_grup_sorot"], "GrupAktif": ["tab_grup_aktif", "tab_grup_aktif", "tab_grup_aktif"], "Pilihan": ["pilihan", "pilihan_sorot", "pilihan_sorot"]}[k]
		var dark: bool = k in ["Emas", "Krem", "TabAktif", "Kartu", "KartuPilih", "GrupAktif", "Pilihan"]
		for i in 3:
			t.set_stylebox(["normal", "hover", "pressed"][i], k, box(n[i], [5], press if i == 2 and skins.has(k) else pad))
		t.set_stylebox("hover_pressed", k, box(n[1], [5], pad))
		t.set_stylebox("disabled", k, box("kartu_mati" if k.begins_with("Kartu") else "tombol_mati", [5], pad))
		var f := StyleBoxFlat.new()
		f.draw_center = false
		f.set_border_width_all(2)
		f.border_color = Color("ffd84d")
		f.set_corner_radius_all(4)
		f.set_expand_margin_all(1)
		t.set_stylebox("focus", k, f)
		var c := INK if dark else CREAM
		for s in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(s, k, c)
		t.set_color("font_disabled_color", k, Color("3b3d38"))
		t.set_color("icon_disabled_color", k, Color(1, 1, 1, 0.55))
		t.set_font("font", k, bold)
		t.set_font_size("font_size", k, 12)
		t.set_constant("h_separation", k, 4)
	t.set_stylebox("panel", "PanelContainer", box("panel", [12], [13, 12, 13, 13]))
	t.set_stylebox("normal", "LineEdit", box("kartu", [5], [8, 6, 8, 6]))
	t.set_stylebox("focus", "LineEdit", box("kartu_pilih", [5], [8, 6, 8, 6]))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(SOFT, 0.7))
	for b in ["VScrollBar", "HScrollBar"]:
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.2, 0.15, 0.1, 0.13)
		track.set_corner_radius_all(3)
		track.set_content_margin_all(3)
		var grab := StyleBoxFlat.new()
		grab.bg_color = Color("8a641f")
		grab.set_corner_radius_all(3)
		grab.set_content_margin_all(3)
		t.set_stylebox("scroll", b, track)
		for g in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(g, b, grab)
	t.set_stylebox("slider", "HSlider", box("bar_bg", [3], [0, 5, 0, 5]))
	t.set_stylebox("grabber_area", "HSlider", box("bar_hijau", [2], [0, 5, 0, 5]))
	t.set_stylebox("grabber_area_highlight", "HSlider", box("bar_hijau", [2], [0, 5, 0, 5]))
	for g in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(g, "HSlider", Art.tex("ui/tombol_krem"))
	_theme = t
	return t


## Teks pudar dan teks abu-abu dibuat setegas teks utama kalau pemain memilih kontras tinggi.
static func tegas(c: Color) -> Color:
	if not Settings.values.kontras: return c
	return Color("150d07") if c in [INK, SOFT] else (Color.WHITE if c in [CREAM, MIST] else (c.darkened(0.25) if c in [GREEN, RED, GOLD] else c))


static var sempit := false          ## layar tegak ponsel: tombol pindah ke bawah teks


static func label(text: String, size := 12, color := INK, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	if size != 12:
		l.add_theme_font_size_override("font_size", size)
	color = tegas(color)
	if color != INK:
		l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 60
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func strong(text: String, size := 12, color := INK, wrap := false) -> Label:
	var l := label(text, size, color, wrap)
	l.add_theme_font_override("font", bold)
	return l


## Huruf judul Jersey 15 lebih pendek daripada huruf isi, jadi ukurannya dinaikkan supaya tampak setara.
static func big(size: int) -> int:
	return int(roundf(size * 1.24))


static func title(text: String, size := 18, color := INK) -> Label:
	var l := label(text, big(size), color)
	theme()
	l.add_theme_font_override("font", display)
	return l


## Perkecil huruf label satu baris sampai tulisannya muat di `lebar`. Kembali false kalau ukuran terkecil pun belum cukup.
static func muat(l: Label, lebar: float, ukuran: Array) -> bool:
	var pas: int = ukuran[-1]
	var cukup := false
	for u: int in ukuran:
		if l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, u).x <= lebar:
			pas = u
			cukup = true
			break
	if l.get_theme_font_size("font_size") != pas:            # mengganti ukuran memicu `resized` lagi, jadi hanya kalau memang berbeda
		l.add_theme_font_size_override("font_size", pas)
	return cukup


static func outline(l: Label, color := Color("12211f"), px := 5) -> Label:
	l.add_theme_color_override("font_outline_color", color)
	l.add_theme_constant_override("outline_size", px)
	return l


## Ikon 24 pixel, atau versi 16 pixel kalau diminta lebih kecil. Keduanya digambar tanpa skala pecahan.
static func icon(n: String, scale_ := 1.0) -> TextureRect:
	return picture("ikon_k/" + n) if scale_ < 0.95 else picture("ikon/" + n, scale_)


## Potongan wajah dari potret, seukuran `px` pixel gambar.
static func face(who: String, raut := "biasa", px := 48) -> TextureRect:
	var r := picture("potret/%s/%s" % [who, raut])
	r.texture = face_tex(who, raut, px)
	r.custom_minimum_size = Vector2(px, px)
	return r


static func face_tex(who: String, raut: String, px: int) -> AtlasTexture:
	var n := "potret/%s/%s" % [who, raut]
	var t := AtlasTexture.new()
	t.atlas = Art.sheet(n)
	var f := Art.rect(n)
	t.region = Rect2(f.position + Vector2(48 - px / 2, clampf(44 - px / 2, 0, 96 - px)), Vector2(px, px))
	return t


## Wajah di dalam bingkai kuningan.
static func framed(who: String, raut := "biasa", px := 48) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box("bingkai", [4], [3]))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(face(who, raut, px))
	return p


static func picture(n: String, scale_ := 1.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Art.tex(n)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = (r.texture as AtlasTexture).region.size * scale_
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func button(text: String, cb: Callable, kind := "Hijau", ico := "", why := "") -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = kind
	b.custom_minimum_size = Vector2(34, 30)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ico != "":
		b.icon = Art.icon(ico)
		if text == "":
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if why != "":
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
	alive(b)
	b.pressed.connect(func(): Sfx.play("klik", 0.7))
	b.pressed.connect(cb)
	return b


## Tombol membesar dan terang saat disorot tetikus, mengecil saat ditekan, lalu memantul kembali.
static func alive(b: Button) -> void:
	b.button_down.connect(_pulse.bind(b, 0.94, 0.05, Color(1.12, 1.12, 1.08)))
	b.button_up.connect(_pulse.bind(b, 1.0, 0.16, Color.WHITE))
	b.mouse_entered.connect(func():
		if not b.disabled and not Settings.use_touch():
			Sfx.play("ketik", 0.12)
			_pulse(b, 1.035, 0.09, Color(1.07, 1.07, 1.04)))
	b.mouse_exited.connect(func(): if b.scale != Vector2.ONE: _pulse(b, 1.0, 0.12, Color.WHITE))


static func _pulse(b: Button, k: float, sec: float, c: Color) -> void:
	if not b.is_inside_tree() or not Settings.values.goyang:
		return
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween().set_parallel()
	tw.tween_property(b, "scale", Vector2(k, k), sec).set_trans(Tween.TRANS_BACK if k == 1.0 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "self_modulate", c, sec)


## Jendela muncul dengan membesar sebentar.
static func pop(c: Control) -> void:
	if not Settings.values.goyang:
		return
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.95, 0.95)
	c.modulate.a = 0.0
	var y := c.position.y
	c.position.y = y + 14.0
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position:y", y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.1)


static func row(gap := 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func col(gap := 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


static func flow(gap := 6) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap)
	f.add_theme_constant_override("v_separation", gap)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return f


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func card(skin := "kartu", pad := 7) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(skin, [5], [pad]))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


## Batang nilai. warna: hijau, kuning, biru, merah, ungu.
static func bar(value: float, max_: float, color := "hijau", w := 70.0, h := 10.0) -> Batang:
	return Batang.new(value, max_, color, Vector2(w, h))


static func bar_color(v: float) -> String:
	return "hijau" if v >= 55.0 else ("kuning" if v >= 30.0 else "merah")


## Baris daftar baku: ikon, judul, keterangan, lalu kontrol di kanan.
static func item(ico: Control, head: String, sub: String, right: Array = [], skin := "kartu") -> PanelContainer:
	var c := card(skin)
	var h := row(7)
	var btns := right.filter(func(r): return r is Button)
	var under := sempit and (btns.size() > 1 or btns.any(func(b): return b.text.length() > 10))
	if under:
		var stack := col(5)
		c.add_child(stack)
		stack.add_child(h)
		var f := flow(5)
		f.alignment = FlowContainer.ALIGNMENT_END
		stack.add_child(f)
		for r in right:
			f.add_child(r)
	else:
		c.add_child(h)
	if ico != null:
		h.add_child(ico)
	var v := col(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(strong(head, 12, INK, true))
	if sub != "":
		v.add_child(label(sub, 11, SOFT, true))
	if not under:
		for r in right:
			h.add_child(r)
	return c


## Judul bagian dengan garis kuningan di sisa barisnya.
static func head(text: String) -> Label:
	var l := title(text, 15, GREEN)
	l.draw.connect(_rule.bind(l))
	return l


static func _rule(l: Label) -> void:
	var x := roundf(display.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, big(15)).x + 8.0)
	var w := l.size.x - x - 6.0
	if w < 20.0:
		return
	var y := roundf(l.size.y * 0.55)
	l.draw_rect(Rect2(x, y, w, 1), Color(BRASS, 0.75))
	l.draw_rect(Rect2(x, y + 1, w, 1), Color("a48d66", 0.35))
	for d in 3:
		l.draw_rect(Rect2(x + w + d - 1, y - (1 if d == 1 else 0), 1, 3 if d == 1 else 1), Color(BRASS))


## Angka penting: label kecil di atas, nilai besar di bawah.
static func tile(name_: String, value: String, ico := "", color := INK) -> PanelContainer:
	var c := card("kartu", 5)
	c.custom_minimum_size.x = 104 if sempit else 84
	var h := row(5)
	c.add_child(h)
	if ico != "":
		h.add_child(icon(ico))
	var v := col(-2)
	h.add_child(v)
	v.add_child(label(name_, 10, SOFT))
	v.add_child(strong(value, 14, color))
	return c


## Baris nama dan nilai.
static func pair(a: String, b: String, color := INK, bold_ := false) -> HBoxContainer:
	var h := row()
	h.add_child(strong(a, 12, INK, true) if bold_ else label(a, 12, INK, true))
	h.add_child(strong(b, 12, color))
	return h


static func add(parent: Node, kids: Array) -> Node:
	for k in kids:
		parent.add_child(k)
	return parent
