class_name Ponsel
extends Control
## Handphone: layar depan dengan sepuluh aplikasi. Aplikasinya halaman biasa, ditumpuk di dalam bingkai ponsel.
## Halaman dengan `penuh` memakai seluruh layar tanpa kepala dan gulungan.
## Halaman yang punya `hp` diberi rujukan ke ponsel ini; yang punya `mundur()` boleh menangani tombol kembali sendiri.

const APLIKASI := [["kontak", "Kontak", "kontak", "2f8f6b"], ["pesan", "Pesan", "pesan", "3a7ca5"], ["peta", "Peta", "peta", "c98a2b"], ["uang", "Keuangan", "uang", "4c8c3f"],
	["berita", "Berita Desa", "koran", "a8503a"], ["kalender", "Kalender", "kalender", "8a5aa3"], ["cuaca", "Cuaca", "w_cerah", "4a90b8"], ["kamera", "Kamera", "kamera", "5b6470"], ["misi", "Misi", "misi", "9a4d6b"], ["toktok", "TokTok", "toktok", "1d2434"]]

var ui: Antarmuka
var app := ""                      ## aplikasi yang terbuka, "" berarti layar depan
var tumpuk: Array = []             ## halaman yang terbuka, yang terakhir tampil
var can_close := true
var _awal := ""
var _badan := PanelContainer.new()
var _layar := VBoxContainer.new()
var _jam: Label
var _status: Label
var _isi := MarginContainer.new()
var _kembali: Button
var _usai := false


func _init(u: Antarmuka, awal := "") -> void:
	ui = u
	_awal = awal


static func _gaya(warna: Color, sudut: int, tepi := 0, warna_tepi := Color.TRANSPARENT, isi := 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = warna
	b.set_corner_radius_all(sudut)
	b.set_border_width_all(tepi)
	b.border_color = warna_tepi
	b.set_content_margin_all(isi)
	b.anti_aliasing = false
	return b


func _ready() -> void:
	Kit.sempit = true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var gelap := ColorRect.new()
	gelap.color = Color(0.04, 0.06, 0.05, 0.5)
	gelap.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	gelap.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: close())
	add_child(gelap)
	_badan.add_theme_stylebox_override("panel", _gaya(Color("16211e"), 16, 2, Color("b9923f"), 7))
	add_child(_badan)
	_layar.add_theme_constant_override("separation", 3)
	_badan.add_child(_layar)
	var atas := Kit.row(5)
	_layar.add_child(atas)
	_jam = Kit.strong("", 11, Kit.CREAM)
	atas.add_child(_jam)
	_status = Kit.label("", 10, Kit.MIST)
	_status.size_flags_horizontal = SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.clip_text = true
	atas.add_child(_status)
	atas.add_child(Sinyal.new(ui))
	_isi.size_flags_vertical = SIZE_EXPAND_FILL
	_layar.add_child(_isi)
	var bawah := Kit.row(8)
	bawah.alignment = BoxContainer.ALIGNMENT_CENTER
	_layar.add_child(bawah)
	_kembali = _navigasi(Db.t("Kembali"), kembali)
	bawah.add_child(_kembali)
	bawah.add_child(_navigasi(Db.t("Beranda"), beranda))
	bawah.add_child(_navigasi(Db.t("Tutup"), close))
	resized.connect(_pas)
	if _awal != "": buka(_awal)
	else: beranda()
	_pas.call_deferred()
	Kit.pop.call_deferred(_badan)


func _navigasi(teks: String, cb: Callable) -> Button:
	var b := Kit.button(teks, cb, "Tab")
	b.custom_minimum_size = Vector2(64, 26)
	return b


func _pas() -> void:
	Kit.sempit = true
	var h := minf(size.y - 8.0, 470.0)
	_badan.size = Vector2(minf(size.x - 10.0, 326.0), h)
	_badan.position = Vector2((size.x - _badan.size.x) * (0.5 if size.y > size.x else 0.62), (size.y - h) * 0.5).round()


func grab_first() -> void:
	var b := _isi.find_children("*", "Button", true, false).filter(func(x): return not x.disabled and x.focus_mode != FOCUS_NONE)
	if not b.is_empty():
		b[0].grab_focus()


func _segarkan() -> void:
	var s := Game.sim.s
	_jam.text = Fmt.clock(s.hour)
	_status.text = "%s, %s" % [s.weekday_name(), s.date_text()]
	_kembali.disabled = tumpuk.is_empty()


func _kosongkan() -> void:
	for c in _isi.get_children():
		_isi.remove_child(c)
		if not c.has_meta("gulung"):
			c.queue_free()


func beranda() -> void:
	_buang(0)
	app = ""
	_kosongkan()
	_isi.add_child(Beranda.new(self))
	_segarkan()


func buka(k: String) -> void:
	_buang(0)
	app = k
	Latihan.tanda(ui.world.sim.s, "hp:" + k)
	tambah({"kontak": HpKontak, "pesan": HpPesan, "peta": HpPeta, "uang": HpUang, "berita": HpBerita, "kalender": HpKalender, "cuaca": HpCuaca, "kamera": HpKamera, "toktok": HpToktok, "misi": HalMisi}[k].new())


## Tumpuk satu halaman di atas yang sekarang. Halaman biasa seperti Pinjaman bisa dibuka di sini juga.
func tambah(h: Halaman) -> void:
	if "penuh" in h and h.penuh:
		var m := MarginContainer.new()
		m.set_meta("gulung", h)
		m.add_child(h)
		h.size_flags_vertical = SIZE_EXPAND_FILL
		if "hp" in h: h.hp = self
		tumpuk.append(m)
		h.pasang(ui)
		_tampilkan()
		return
	var g := ScrollContainer.new()
	g.set_meta("gulung", h)
	g.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	g.follow_focus = true
	var p := MarginContainer.new()
	p.add_theme_constant_override("margin_right", 5)
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	g.add_child(p)
	p.add_child(h)
	if "hp" in h: h.hp = self
	tumpuk.append(g)
	h.pasang(ui)
	_tampilkan()


func halaman() -> Halaman:
	return null if tumpuk.is_empty() else tumpuk[-1].get_meta("gulung")


func _tampilkan() -> void:
	_kosongkan()
	var h := halaman()
	if "penuh" in h and h.penuh:
		var b := PanelContainer.new()
		b.add_theme_stylebox_override("panel", _gaya(Color("0f1416"), 9, 0, Color.TRANSPARENT, 0))
		_isi.add_child(b)
		var q: Control = tumpuk[-1]
		if q.get_parent() != null: q.get_parent().remove_child(q)
		b.add_child(q)
		_segarkan()
		return
	var bingkai := PanelContainer.new()
	bingkai.add_theme_stylebox_override("panel", _gaya(Color("efe4c8"), 9, 0, Color.TRANSPARENT, 6))
	_isi.add_child(bingkai)
	var v := Kit.col(4)
	bingkai.add_child(v)
	var warna := Color("2a6b49")
	for a in APLIKASI:
		if a[0] == app: warna = Color(a[3])
	var kepala := PanelContainer.new()
	kepala.add_theme_stylebox_override("panel", _gaya(warna.darkened(0.25), 7, 0, Color.TRANSPARENT, 4))
	v.add_child(kepala)
	var r := Kit.row(6)
	kepala.add_child(r)
	r.add_child(Kit.icon(h.ikon if Art.has("ikon/" + h.ikon) else "hp"))
	var t := Kit.title(h.judul, 15, Color("fff3d6"))
	t.clip_text = true
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	r.add_child(t)
	var g: Control = tumpuk[-1]
	if g.get_parent() != null: g.get_parent().remove_child(g)
	g.size_flags_vertical = SIZE_EXPAND_FILL
	g.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_child(g)
	_segarkan()


func _buang(sisa: int) -> void:
	while tumpuk.size() > sisa:
		var g: Node = tumpuk.pop_back()
		if g.get_parent() != null: g.get_parent().remove_child(g)
		g.queue_free()


## Mundur satu langkah: di dalam aplikasi dulu, lalu halaman, lalu layar depan.
func kembali() -> void:
	var h := halaman()
	if h != null and h.has_method("mundur") and h.mundur():
		return
	if tumpuk.size() > 1:
		_buang(tumpuk.size() - 1)
		halaman().ulang()
		_tampilkan()
	elif tumpuk.size() == 1:
		beranda()
	else:
		close()


func ke_bawah() -> void:
	if tumpuk.is_empty() or not tumpuk[-1] is ScrollContainer: return
	var g: ScrollContainer = tumpuk[-1]
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(g): g.scroll_vertical = 1 << 20


func close() -> void:
	if _usai:
		return
	_usai = true
	Sfx.play("klik", 0.5)
	ui.closed(self)
	ui.fit()                                        # kembalikan ukuran susunan seperti sebelum ponsel dibuka


func _exit_tree() -> void:
	for g in tumpuk:
		if is_instance_valid(g) and g.get_parent() == null: g.queue_free()


## Tanda sinyal dan baterai. Sinyal melemah di hutan dan saat badai.
class Sinyal extends Control:
	var ui: Antarmuka

	func _init(u: Antarmuka) -> void:
		ui = u
		custom_minimum_size = Vector2(34, 12)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var n := Hp.sinyal(Game.sim.s)
		for i in 4:
			draw_rect(Rect2(i * 4, 9 - i * 2, 3, 2 + i * 2), Color("f6ecd2") if i < n else Color("f6ecd2", 0.25))
		var isi := clampf(1.0 - (Game.sim.s.hour - 6.0) / 24.0, 0.12, 1.0)
		draw_rect(Rect2(19, 2, 13, 8), Color("f6ecd2"), false, 1.0)
		draw_rect(Rect2(32, 4, 2, 4), Color("f6ecd2"))
		draw_rect(Rect2(21, 4, roundf(9.0 * isi), 4), Color("8fd07a") if isi > 0.25 else Color("ff8f6a"))


class Beranda extends VBoxContainer:
	var hp: Ponsel

	func _init(p: Ponsel) -> void:
		hp = p
		add_theme_constant_override("separation", 4)
		alignment = BoxContainer.ALIGNMENT_CENTER

	func _ready() -> void:
		var s := Game.sim.s
		var jam := Kit.outline(Kit.title(Fmt.clock(s.hour), 34, Color("fff6dd")), Color("12211f", 0.8), 5)
		jam.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(jam)
		var info := Kit.row(5)
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(info)
		info.add_child(Kit.icon(WeatherLogic.ikon(s)))
		info.add_child(Kit.outline(Kit.strong("%s, %d°C" % [Db.weather.jenis[s.weather].nama, Hp.suhu(s)], 12, Color("fff6dd")), Color("12211f", 0.8), 4))
		var g := GridContainer.new()
		g.columns = 4
		g.size_flags_horizontal = SIZE_SHRINK_CENTER
		g.add_theme_constant_override("h_separation", 6)
		g.add_theme_constant_override("v_separation", 7)
		add_child(Kit.spacer())
		add_child(g)
		for a in Ponsel.APLIKASI:
			g.add_child(_ubin(a))
		add_child(Kit.spacer())
		var l := Hp.percakapan(s).filter(func(o): return Hp.belum_dibaca(s, o) > 0)
		if not l.is_empty():
			var m: Dictionary = Hp.isi_dari(s, l[0])[-1]
			var b := Kit.button("", func():
				hp.buka("pesan")
				hp.halaman().lihat(l[0]), "Krem")
			b.custom_minimum_size = Vector2(0, 40)
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			add_child(b)
			var r := Kit.row(6)
			r.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 5)
			r.mouse_filter = MOUSE_FILTER_IGNORE
			b.add_child(r)
			r.add_child(Kit.icon("pesan"))
			var t := Kit.label("%s: %s" % [Hp.nama(l[0]), Hp.teks(s, m)], 11, Kit.INK)
			t.clip_text = true
			t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			t.size_flags_horizontal = SIZE_EXPAND_FILL
			r.add_child(t)

	func _ubin(a: Array) -> Control:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		v.custom_minimum_size.x = 68
		var b := Button.new()
		b.name = "app_" + a[0]
		b.custom_minimum_size = Vector2(46, 46)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		b.icon = Art.icon(a[2])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = Db.t(a[1])
		var c := Color(a[3])
		for st in [["normal", c], ["hover", c.lightened(0.15)], ["pressed", c.darkened(0.2)], ["focus", Color.TRANSPARENT]]:
			b.add_theme_stylebox_override(st[0], Ponsel._gaya(st[1], 11, 2, Color("ffe3a0") if st[0] == "focus" else st[1].lightened(0.28) if st[0] != "pressed" else st[1]))
		Kit.alive(b)
		b.pressed.connect(func():
			Sfx.play("klik", 0.7)
			hp.buka(a[0])
			if not Settings.use_touch(): hp.grab_first.call_deferred())
		v.add_child(b)
		var n := _tanda(a[0])
		if n > 0:
			var t := Lencana.new(n)
			b.add_child(t)
			t.position = Vector2(34, -5)
		var l := Kit.outline(Kit.strong(Db.t(a[1]), 10, Color("fff6dd")), Color("12211f", 0.75), 4)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		v.add_child(l)
		return v

	func _tanda(k: String) -> int:
		var s := Game.sim.s
		match k:
			"pesan": return Hp.belum_dibaca(s)
			"toktok": return Toktok.belum(s)
			"uang": return Kredit.jadwal(s).filter(func(t): return t[2] <= s.day + 1).size()
			"berita": return Hp.berita_baru(s)
			"kalender": return Hp.agenda(s).filter(func(t): return t[0] == s.day).size()
			"cuaca": return Hp.peringatan(s).size()
		return 0

	## Pemandangan kebun yang warnanya mengikuti jam.
	func _draw() -> void:
		var h := Game.sim.s.hour
		var malam := clampf(1.0 - minf(absf(h - 5.0) if h < 12.0 else 0.0, 1.5) / 1.5, 0.0, 1.0) if h < 6.5 else clampf((h - 17.0) / 2.0, 0.0, 1.0)
		if h < 5.0: malam = 1.0
		var atas := Color("4f97b8").lerp(Color("16213d"), malam)
		var bawah := Color("f2d59a").lerp(Color("5a4a6e"), malam)
		var mendung := WeatherLogic.is_wet(Game.sim.s.weather) or Game.sim.s.weather == "kabut"
		if mendung:
			atas = atas.lerp(Color("6d7b80"), 0.65 - malam * 0.4)
			bawah = bawah.lerp(Color("a9b3ae"), 0.65 - malam * 0.4)
		var n := 14
		for i in n:
			draw_rect(Rect2(0, size.y * i / n, size.x, size.y / n + 1.0), atas.lerp(bawah, float(i) / n))
		if not mendung: draw_circle(Vector2(size.x * 0.78, size.y * 0.2), 15, Color("fff2c2", 0.85).lerp(Color("e8ecf5", 0.8), malam))
		var tanah := Color("2f6b4a").lerp(Color("12261f"), malam)
		var bukit := PackedVector2Array([Vector2(0, size.y)])
		for i in 17:
			bukit.append(Vector2(size.x * i / 16.0, size.y * (0.8 + 0.035 * sin(i * 0.9))))
		bukit.append(size)
		draw_colored_polygon(bukit, tanah)
		for i in 5:
			_sawit(Vector2(size.x * (0.1 + 0.2 * i), size.y * (0.83 + 0.02 * (i % 2))), 24.0 + 6.0 * (i % 3), tanah.darkened(0.25))

	func _sawit(p: Vector2, t: float, c: Color) -> void:
		draw_line(p, p - Vector2(0, t), c, 4.0)
		for i in 7:
			var a := PI + PI * i / 6.0
			var ujung := p - Vector2(0, t) + Vector2(cos(a) * t * 0.75, sin(a) * t * 0.42 + absf(cos(a)) * t * 0.28)
			draw_line(p - Vector2(0, t), ujung, c, 3.0)


## Angka kecil di sudut ikon.
class Lencana extends Control:
	var n := 0

	func _init(n_: int) -> void:
		n = n_
		custom_minimum_size = Vector2(17, 15)
		size = custom_minimum_size
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_style_box(Ponsel._gaya(Color("d6452f"), 7, 1, Color("fff3d6")), Rect2(Vector2.ZERO, Vector2(17, 15)))
		draw_string(Kit.bold, Vector2(0, 11), str(n) if n < 10 else "9+", HORIZONTAL_ALIGNMENT_CENTER, 17, 10, Color.WHITE)
