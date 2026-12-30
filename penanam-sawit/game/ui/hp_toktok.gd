class_name HpToktok
extends Halaman
## Aplikasi TokTok di HP. Geser ke atas untuk video berikutnya, ketuk dua kali untuk menyukai, dan tombol tambah untuk merekam sendiri.

const GELAP := Color("0f1416")
const PANEL := Color("1b2326")
const TERANG := Color("fbf6ea")
const REDUP := Color("a9b4b2")
const MERAH := Color("ff5468")

static var draf := {}               ## video yang sudah direkam dan menunggu diunggah

var hp: Ponsel
var penuh := true
var layar := "beranda"              ## beranda, kabar, profil, akun, buat, sunting
var ikut_saja := false
var daftar: Array = []
var ke_n := 0
var akun := ""
var lembar := ""                    ## "", "komen", "bagi"
var y_ := ""
var _bidang: Control
var _tayang: Tayangan
var _lapis: Control
var _geser := 0.0
var _tekan := Vector2.INF
var _ketuk := 0
var _tulis: LineEdit


func _init() -> void:
	super()
	judul = "TokTok"
	ikon = "toktok"
	add_theme_constant_override("separation", 0)


func _exit_tree() -> void:
	if s != null: Art.sisakan(Setelan.kini(s))


func mundur() -> bool:
	if ui.tutup_ketik(): return true
	if lembar != "":
		lembar = ""
		_lapisan()
		return true
	if layar in ["akun", "kabar", "profil", "buat"]:
		pindah("beranda")
		return true
	if layar == "sunting":
		pindah("buat")
		return true
	return false


func pindah(l: String, a := "") -> void:
	layar = l
	akun = a
	lembar = ""
	if is_inside_tree(): ulang()


func isi() -> void:
	Toktok.siap(s)
	Art.muat("pratinjau")
	_bidang = null
	_tayang = null
	if not draf.is_empty() and layar == "beranda" and draf.get("baru", false):
		draf.erase("baru")
		layar = "sunting"
	match layar:
		"beranda": _beranda()
		"kabar": _kabar()
		"profil": _profil(Toktok.PEMAIN)
		"akun": _profil(akun)
		"buat": _buat()
		"sunting": _sunting()
	_nav()


# ---------------------------------------------------------------- bagian yang dipakai bersama
func _teks(t: String, px := 12, warna := TERANG, lipat := false, tebal := false) -> Label:
	var l := Kit.strong(t, px, warna, lipat) if tebal else Kit.label(t, px, warna, lipat)
	return Kit.outline(l, Color("0f1416", 0.85), 4)


func _tombol(teks: String, cb: Callable, warna := PANEL, ico := "", why := "", px := 11) -> Button:
	var b := Button.new()
	b.text = teks
	b.add_theme_font_override("font", Kit.bold)
	b.add_theme_font_size_override("font_size", Kit.big(px))
	for x in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(x, TERANG if warna.get_luminance() < 0.6 else GELAP)
	b.add_theme_color_override("font_disabled_color", REDUP.darkened(0.35))
	for st in [["normal", warna], ["hover", warna.lightened(0.12)], ["pressed", warna.darkened(0.2)], ["disabled", Color(warna, 0.4)], ["focus", Color.TRANSPARENT]]:
		var g := Ponsel._gaya(st[1], 7, 2 if st[0] == "focus" else 0, Color("ffd75e"))
		g.content_margin_left = 8
		g.content_margin_right = 8
		g.content_margin_top = 3
		g.content_margin_bottom = 3
		b.add_theme_stylebox_override(st[0], g)
	if ico != "":
		b.icon = Art.tex("ikon_k/" + ico)
		b.add_theme_constant_override("h_separation", 4)
	b.custom_minimum_size.y = 28
	b.disabled = why != ""
	b.tooltip_text = why
	Kit.alive(b)
	b.pressed.connect(func():
		Sfx.play("klik", 0.5)
		cb.call())
	return b


func _bulat(ico: String, teks: String, cb: Callable, nyala := Color.TRANSPARENT) -> Control:
	var v := Kit.col(0)
	var b := Button.new()
	b.custom_minimum_size = Vector2(38, 29)
	b.icon = Art.icon(ico)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = teks
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, Ponsel._gaya(Color(0, 0, 0, 0.28) if nyala.a == 0.0 else Color(nyala, 0.55), 18, 2 if st == "focus" else 0, Color("ffd75e")))
	Kit.alive(b)
	b.pressed.connect(cb)
	v.add_child(b)
	if teks != "":
		var l := _teks(teks, 9, TERANG, false, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	return v


func _muka(o: String, px := 34) -> Control:
	var who := Setelan.rupa() if o == Toktok.PEMAIN else str(Db.orang(o).get("sprite", o))
	var f := PanelContainer.new()
	f.add_theme_stylebox_override("panel", Ponsel._gaya(Color("3b5a55"), 6, 2, TERANG, 1))
	f.mouse_filter = MOUSE_FILTER_IGNORE
	f.add_child(Kit.face(who, "senang", px))
	f.size_flags_vertical = SIZE_SHRINK_CENTER
	return f


func _nav() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ponsel._gaya(GELAP, 0, 0, Color.TRANSPARENT, 3))
	add_child(p)
	var r := Kit.row(4)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(r)
	for x in [["beranda", Db.t("Beranda"), "rumah"], ["buat", "+", "ikuti"], ["kabar", Db.t("Kabar"), "pesan"], ["profil", Db.t("Profil"), "kontak"]]:
		var on: bool = layar == x[0]
		var b := _tombol(x[1], pindah.bind(x[0]), (Color("e9e2cf") if x[0] == "buat" else (Color("33413f") if on else GELAP)), "" if x[0] == "buat" else x[2], "", 16 if x[0] == "buat" else 10)
		b.name = "nav_" + x[0]
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		if x[0] == "buat": b.custom_minimum_size.x = 48
		r.add_child(b)
		if x[0] == "kabar" and Toktok.belum(s) > 0 and layar != "kabar":
			var t := Ponsel.Lencana.new(Toktok.belum(s))
			b.add_child(t)
			t.position = Vector2(4, -4)


func _gulung() -> VBoxContainer:
	var g := ScrollContainer.new()
	g.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	g.size_flags_vertical = SIZE_EXPAND_FILL
	g.follow_focus = true
	add_child(g)
	var m := MarginContainer.new()
	m.size_flags_horizontal = SIZE_EXPAND_FILL
	for x in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + x, 8)
	g.add_child(m)
	var v := Kit.col(6)
	m.add_child(v)
	return v


func _papan(isi_: Control, pad := 7) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ponsel._gaya(PANEL, 8, 0, Color.TRANSPARENT, pad))
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.add_child(isi_)
	return p


# ---------------------------------------------------------------- beranda
func _beranda() -> void:
	if daftar.is_empty(): daftar = Toktok.beranda(s, ikut_saja)
	_bidang = Control.new()
	_bidang.size_flags_vertical = SIZE_EXPAND_FILL
	_bidang.clip_contents = true
	_bidang.gui_input.connect(_sentuh)
	add_child(_bidang)
	_tayang = Tayangan.new()
	_bidang.add_child(_tayang)
	_tayang.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_lapis = Control.new()
	_lapis.mouse_filter = MOUSE_FILTER_IGNORE
	_bidang.add_child(_lapis)
	_lapis.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_buka()


func kini() -> Dictionary:
	return {} if daftar.is_empty() else daftar[clampi(ke_n, 0, daftar.size() - 1)]


func _buka() -> void:
	var p := kini()
	if not p.is_empty():
		Toktok.ditonton(s, p)
		_tayang.putar(Toktok.adegan(s, p))
	_lapisan()


## Pindah video dengan geseran. `n` 1 berikutnya, -1 sebelumnya.
func ganti(n: int) -> void:
	if daftar.is_empty() or lembar != "": return
	var baru := ke_n + n
	if baru < 0:
		_kembali_geser()
		return
	if baru >= daftar.size():
		daftar = Toktok.beranda(s, ikut_saja)
		baru = 0
		ui.toast(Db.t("Sudah habis. Diputar dari awal."), "toktok")
	ke_n = baru
	Sfx.play("ketik", 0.35)
	if Settings.values.goyang and is_inside_tree():
		_tayang.position.y = n * _bidang.size.y * 0.35
		_tayang.modulate.a = 0.3
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_tayang, "position:y", 0.0, 0.22)
		tw.tween_property(_tayang, "modulate:a", 1.0, 0.18)
	_buka()


func _kembali_geser() -> void:
	if _tayang != null: create_tween().tween_property(_tayang, "position:y", 0.0, 0.15)


func _sentuh(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: ganti(1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: ganti(-1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_tekan = e.position
			elif _tekan != Vector2.INF:
				var d: Vector2 = e.position - _tekan
				_tekan = Vector2.INF
				if absf(d.y) > 34.0: ganti(1 if d.y < 0.0 else -1)
				else:
					_kembali_geser()
					if lembar != "":
						lembar = ""
						_lapisan()
					elif Time.get_ticks_msec() - _ketuk < 320:
						_ketuk = 0
						_tayang.jeda = false
						if not kini().is_empty() and not kini().i in s.toktok.suka: _suka()
						_letup(e.position)
					else:
						_ketuk = Time.get_ticks_msec()
						_tayang.jeda = not _tayang.jeda
	elif e is InputEventMouseMotion and _tekan != Vector2.INF and lembar == "":
		_tayang.position.y = (e.position.y - _tekan.y) * 0.6


func _unhandled_key_input(e: InputEvent) -> void:
	if layar != "beranda" or not e.is_pressed() or ui.stack.is_empty() or ui.stack[-1] != hp or lembar != "": return
	if e.keycode in [KEY_PAGEDOWN, KEY_J]: ganti(1)
	elif e.keycode in [KEY_PAGEUP, KEY_K]: ganti(-1)
	elif e.keycode == KEY_L: _suka()


## Hati besar yang meletup di tempat yang diketuk dua kali.
func _letup(di: Vector2) -> void:
	var h := Kit.icon("hati", 3.0)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	_bidang.add_child(h)
	h.position = di - Vector2(36, 36)
	h.pivot_offset = Vector2(36, 36)
	h.scale = Vector2(0.3, 0.3)
	var tw := h.create_tween()
	tw.tween_property(h, "scale", Vector2(1.1, 1.1), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(h, "position:y", h.position.y - 40.0, 0.4)
	tw.parallel().tween_property(h, "modulate:a", 0.0, 0.4)
	tw.tween_callback(h.queue_free)


func _suka() -> void:
	var p := kini()
	if p.is_empty(): return
	Sfx.play("hati" if Toktok.suka(sim, p) else "klik", 0.6)
	_lapisan()


func _pilih_tab(b: bool) -> void:
	ikut_saja = b
	daftar = []
	ke_n = 0
	ulang()


func _lapisan() -> void:
	if _lapis == null or not is_instance_valid(_lapis): return
	for c in _lapis.get_children():
		_lapis.remove_child(c)
		c.queue_free()
	var p := kini()
	var atas := Kit.row(2)
	atas.alignment = BoxContainer.ALIGNMENT_CENTER
	_lapis.add_child(atas)
	atas.set_anchors_and_offsets_preset(PRESET_TOP_WIDE, PRESET_MODE_MINSIZE, 4)
	for x in [[false, Db.t("Untukmu")], [true, Db.t("Mengikuti")]]:
		var b := _tombol(x[1], _pilih_tab.bind(x[0]), Color(0, 0, 0, 0.45 if ikut_saja == x[0] else 0.12), "", "", 12)
		atas.add_child(b)
	if p.is_empty():
		var l := _teks(Db.t("Belum ada video dari akun yang kamu ikuti."), 13, TERANG, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lapis.add_child(l)
		l.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
		return
	if lembar == "komen":
		_lembar_komen(p)
		return
	if lembar == "bagi":
		_lembar_bagi(p)
		return
	var kanan := Kit.col(1)
	kanan.alignment = BoxContainer.ALIGNMENT_END
	_lapis.add_child(kanan)
	var o: String = p.o
	var m := Button.new()
	m.custom_minimum_size = Vector2(38, 36)
	m.flat = true
	m.tooltip_text = Toktok.nama(s, o)
	var muka := _muka(o, 28)
	muka.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
	m.add_child(muka)
	m.pressed.connect(func(): pindah("profil") if o == Toktok.PEMAIN else pindah("akun", o))
	kanan.add_child(m)
	kanan.add_child(_bulat("hati", Toktok.angka(Toktok.jumlah_suka(s, p)), _suka, MERAH if p.i in s.toktok.suka else Color.TRANSPARENT))
	kanan.add_child(_bulat("bicara", str(Toktok.komentar(s, p).size()), _lembar.bind("komen")))
	kanan.add_child(_bulat("bagikan", Db.t("Bagi"), _lembar.bind("bagi")))
	kanan.add_child(Piringan.new(_tayang))
	kanan.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 6)
	kanan.grow_vertical = GROW_DIRECTION_BEGIN
	kanan.grow_horizontal = GROW_DIRECTION_BEGIN
	var bawah := Kit.col(1)
	bawah.mouse_filter = MOUSE_FILTER_IGNORE
	_lapis.add_child(bawah)
	if o != Toktok.PEMAIN and not Toktok.diikuti(s, o):
		var b := _tombol(Db.t("Ikuti"), func():
			Toktok.ikuti(s, o)
			Sfx.play("betul", 0.5)
			_lapisan(), Color("d6452f"), "ikuti", "", 10)
		b.size_flags_horizontal = SIZE_SHRINK_BEGIN
		bawah.add_child(b)
	bawah.add_child(_teks("%s  %s" % [Toktok.akun(s, o), Toktok.umur_teks(s, p)], 12, TERANG, false, true))
	bawah.add_child(_teks(Toktok.teks(s, p), 12, TERANG, true))
	bawah.add_child(_teks(Db.t("%s tayangan. Musik: %s") % [Toktok.angka(Toktok.tonton(s, p)), Toktok.musik(s, p)], 10, Color("d9e2df"), true))
	bawah.anchor_top = 1.0
	bawah.anchor_bottom = 1.0
	bawah.anchor_right = 1.0
	bawah.offset_left = 8
	bawah.offset_right = -56
	bawah.offset_bottom = -8
	bawah.offset_top = -8
	bawah.grow_vertical = GROW_DIRECTION_BEGIN
	if not Settings.use_touch():
		var kiri := Kit.col(3)
		_lapis.add_child(kiri)
		kiri.add_child(_bulat("naik", "", ganti.bind(-1)))
		kiri.add_child(_bulat("turun", "", ganti.bind(1)))
		kiri.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT, PRESET_MODE_MINSIZE, 5)


func _lembar(k: String) -> void:
	lembar = k
	Sfx.play("buka", 0.4)
	_lapisan()


func _bingkai_lembar(j: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ponsel._gaya(PANEL, 10, 0, Color.TRANSPARENT, 7))
	p.mouse_filter = MOUSE_FILTER_STOP
	_lapis.add_child(p)
	p.anchor_top = 0.0 if _bidang.size.y < 330.0 else 0.3
	p.anchor_right = 1.0
	p.anchor_bottom = 1.0
	var v := Kit.col(5)
	p.add_child(v)
	var r := Kit.row(4)
	v.add_child(r)
	var l := _teks(j, 13, TERANG, false, true)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	r.add_child(l)
	r.add_child(_tombol(Db.t("Tutup"), _lembar.bind(""), Color("33413f")))
	if Settings.values.goyang and is_inside_tree():
		p.offset_top = 60
		create_tween().tween_property(p, "offset_top", 0.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return v


func _isi_gulung(v: Control) -> VBoxContainer:
	var g := ScrollContainer.new()
	g.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	g.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(g)
	var d := Kit.col(6)
	d.size_flags_horizontal = SIZE_EXPAND_FILL
	g.add_child(d)
	return d


func _lembar_komen(p: Dictionary) -> void:
	var l := Toktok.komentar(s, p)
	var v := _bingkai_lembar(Db.t("%d komentar") % l.size())
	var d := _isi_gulung(v)
	if l.is_empty(): d.add_child(_teks(Db.t("Belum ada komentar. Jadilah yang pertama."), 12, REDUP, true))
	for k in l: d.add_child(_baris(k[0], "%s%s" % [Toktok.nama(s, k[0]), Db.t(" (pembuat)") if k[0] == p.o else ""], k[1]))
	var g := d.get_parent() as ScrollContainer
	(func(): if is_instance_valid(g) and l.size() > 0 and l[-1][0] != "" and p.k.size() > 0: g.scroll_vertical = 1 << 20).call_deferred()
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = 34
	v.add_child(sc)
	var f := Kit.row(4)
	sc.add_child(f)
	for c in Db.toktok.cepat: f.add_child(_tombol(c[1], _kirim.bind(c[1]), Color("33413f"), "", "", 10))
	var r := Kit.row(4)
	v.add_child(r)
	_tulis = LineEdit.new()
	_tulis.placeholder_text = Db.t("Tulis komentar...")
	_tulis.max_length = 90
	_tulis.custom_minimum_size.y = 30
	_tulis.size_flags_horizontal = SIZE_EXPAND_FILL
	_tulis.text_submitted.connect(_kirim)
	r.add_child(_tulis)
	r.add_child(_tombol(Db.t("Kirim"), func(): _kirim(_tulis.text), Color("d6452f")))


func _kirim(t: String) -> void:
	ui.tutup_ketik()
	var why := Toktok.tulis_komentar(sim, kini(), t)
	if why != "": ui.toast(why, "seru")
	else: Sfx.play("pesan", 0.4)
	_lapisan()


func _baris(o: String, nama_: String, teks: String, kanan: Control = null) -> Control:
	var r := Kit.row(6)
	var m := _muka(o, 24)
	m.size_flags_vertical = SIZE_SHRINK_BEGIN
	r.add_child(m)
	var v := Kit.col(0)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	r.add_child(v)
	v.add_child(_teks(nama_, 11, REDUP, false, true))
	v.add_child(_teks(teks, 12, TERANG, true))
	if kanan != null: r.add_child(kanan)
	return r


func _lembar_bagi(p: Dictionary) -> void:
	var v := _bingkai_lembar(Db.t("Kirim ke siapa?"))
	var d := _isi_gulung(v)
	var l: Array = Hp.siap(s).k.filter(func(id): return id != p.o)
	l.sort_custom(func(a, b): return Hubungan.teman(s, a) > Hubungan.teman(s, b))
	for id in l.slice(0, 14):
		d.add_child(_baris(id, Db.orang(id).nama, Toktok.akun(s, id), _tombol(Db.t("Terkirim") if Layanan.sudah(s, "tt_b_" + id) else Db.t("Kirim"), func():
			var why := Toktok.bagikan(sim, p, id)
			Sfx.play("pesan" if why == "" else "tolak", 0.5)
			if why != "": ui.toast(why, "seru")
			_lapisan(), Color("d6452f"), "", Db.t("Besok lagi") if Layanan.sudah(s, "tt_b_" + id) else "")))


# ---------------------------------------------------------------- kabar
func _kabar() -> void:
	var v := _gulung()
	v.add_child(_teks(Db.t("Kabar"), 16, TERANG, false, true))
	var k := Toktok.kolab(s)
	if not k.is_empty():
		var c := Kit.col(4)
		c.add_child(_baris(k.dari, Db.t("%s mengajak kerja sama") % Db.orang(k.dari).nama, k.teks))
		c.add_child(_teks(Db.t("Yang diminta: %s, tempat: %s. Upah %s.") % [Toktok.jenis(k.jenis).nama, _nama_latar(k.latar), Fmt.rp(int(k.bayar))], 11, Color("ffd75e"), true))
		if s.toktok.kolab.get("mau", false): c.add_child(_teks(Db.t("Sudah kamu terima. Rekam videonya di tempat itu."), 11, REDUP, true))
		else:
			var r := Kit.row(5)
			r.add_child(_tombol(Db.t("Terima"), _kolab.bind(true), Color("2f8f5b"), "cek"))
			r.add_child(_tombol(Db.t("Tolak"), _kolab.bind(false), Color("33413f")))
			c.add_child(r)
		v.add_child(_papan(c))
	var l: Array = s.toktok.kabar.duplicate()
	l.reverse()
	if l.is_empty(): v.add_child(_teks(Db.t("Belum ada kabar. Unggah satu video, lalu tunggu."), 12, REDUP, true))
	for x in l:
		var o: String = x.a[0] if not x.a.is_empty() and x.a[0] is String and not Db.orang(x.a[0]).is_empty() else ""
		var r := Kit.row(6)
		if o != "":
			var m := _muka(o, 24)
			m.size_flags_vertical = SIZE_SHRINK_BEGIN
			r.add_child(m)
		else: r.add_child(Kit.icon("bintang"))
		var t := _teks(Toktok.kabar_teks(s, x), 12, TERANG if not x.b else REDUP, true)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		r.add_child(t)
		if not Toktok.unggahan(s, int(x.i)).is_empty(): r.add_child(_tombol(Db.t("Lihat"), _lihat.bind(int(x.i)), Color("33413f")))
		v.add_child(_papan(r, 5))
	Toktok.baca_kabar(s)


static func _nama_latar(l: String) -> String:
	return {"kafe": Db.t("kafe"), "kopdes": Db.t("depan Kopdes"), "laundry": Db.t("depan laundry"), "kebun": Db.t("kebun"), "pantai": Db.t("Pantai Etam")}.get(l, l)


func _kolab(mau: bool) -> void:
	Toktok.jawab_kolab(s, mau)
	Sfx.play("stempel" if mau else "klik", 0.6)
	ulang()


func _lihat(i: int) -> void:
	var p := Toktok.unggahan(s, i)
	daftar = [p] + Toktok.beranda(s).filter(func(x): return x.i != i)
	ke_n = 0
	ikut_saja = false
	pindah("beranda")


# ---------------------------------------------------------------- profil
func _profil(o: String) -> void:
	var v := _gulung()
	var r := Kit.row(8)
	v.add_child(r)
	r.add_child(_muka(o, 48))
	var c := Kit.col(1)
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	r.add_child(c)
	c.add_child(_teks(Toktok.nama(s, o), 15, TERANG, false, true))
	c.add_child(_teks(Toktok.akun(s, o), 11, REDUP))
	c.add_child(_teks(Toktok.tentang(s, o), 11, TERANG, true))
	var l := Toktok.milik(s, o)
	var n: int = l.reduce(func(a, p): return a + Toktok.jumlah_suka(s, p), 0)
	var a := Kit.row(12)
	a.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(a)
	var ikut: int = s.toktok.ikut.size() if o == Toktok.PEMAIN else 12 + absi(o.hash()) % 90
	for x in [[Toktok.angka(ikut), Db.t("mengikuti")], [Toktok.angka(Toktok.pengikut(s, o)), Db.t("pengikut")], [Toktok.angka(n), Db.t("suka")]]:
		var k := Kit.col(0)
		for t in [_teks(x[0], 15, TERANG, false, true), _teks(x[1], 10, REDUP)]:
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			k.add_child(t)
		a.add_child(k)
	if o == Toktok.PEMAIN:
		var i := int(s.toktok.tonggak)
		if i < Db.toktok.tonggak.size(): v.add_child(_teks(Db.t("Berikutnya: %s, kurang %d pengikut lagi.") % [Db.toktok.tonggak[i].judul, maxi(1, int(Db.toktok.tonggak[i].n) - Toktok.pengikut(s, o))], 11, Color("ffd75e"), true))
	else:
		var on := Toktok.diikuti(s, o)
		v.add_child(_tombol(Db.t("Berhenti mengikuti") if on else Db.t("Ikuti"), func():
			Toktok.ikuti(s, o)
			Sfx.play("klik" if on else "betul", 0.5)
			ulang(), Color("33413f") if on else Color("d6452f"), "" if on else "ikuti"))
	if l.is_empty():
		v.add_child(_teks(Db.t("Belum ada video. Tekan tombol tambah di bawah.") if o == Toktok.PEMAIN else Db.t("Belum ada video yang masih tersimpan."), 12, REDUP, true))
		return
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	v.add_child(g)
	for p in l.slice(0, 12):
		var b := Button.new()
		b.custom_minimum_size = Vector2(86, 104)
		b.clip_contents = true
		b.tooltip_text = Toktok.teks(s, p)
		b.add_theme_stylebox_override("normal", Ponsel._gaya(PANEL, 5))
		b.pressed.connect(_lihat.bind(int(p.i)))
		g.add_child(b)
		var t := Tayangan.new()
		t.bunyi = false
		b.add_child(t)
		t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		t._atas.visible = false
		t._saring.visible = false                # satu layar penuh saringan berarti banyak salinan layar; di sini cukup gambarnya
		t.putar(Toktok.adegan(s, p))
		t.t = 3.0
		t._langkah.call_deferred()
		t.jeda = true
		var q := _teks(Toktok.angka(Toktok.tonton(s, p)), 10, TERANG, false, true)
		b.add_child(q)
		q.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT, PRESET_MODE_MINSIZE, 4)


# ---------------------------------------------------------------- merekam
func _buat() -> void:
	var v := _gulung()
	v.add_child(_teks(Db.t("Mau unggah apa?"), 16, TERANG, false, true))
	v.add_child(_teks(Db.t("Kamu merekam di tempatmu berdiri sekarang: %s.") % ui.world.area(), 11, REDUP, true))
	if not draf.is_empty(): v.add_child(_tombol(Db.t("Lanjutkan video yang tadi"), pindah.bind("sunting"), Color("c98a2b"), "video"))
	if y_ == "gaya":
		v.add_child(_teks(Db.t("Pilih gayanya"), 13, TERANG, false, true))
		var f := Kit.flow(4)
		v.add_child(f)
		for g in Setelan.daftar_gaya(s): f.add_child(_tombol(g.nama, _rekam.bind("gaya", g.id), Color("d6452f") if g.id == "khas" else Color("33413f"), g.ikon))
		v.add_child(_tombol(Db.t("Kembali"), func():
			y_ = ""
			ulang(), GELAP))
		return
	if y_ == "foto":
		v.add_child(_teks(Db.t("Pilih fotonya"), 13, TERANG, false, true))
		var g := GridContainer.new()
		g.columns = 2
		v.add_child(g)
		var l: Array = Hp.siap(s).g
		for i in range(l.size() - 1, -1, -1):
			var b := Button.new()
			b.custom_minimum_size = Vector2(130, 80)
			b.icon = HpKamera.gambar(l[i])
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if b.icon == null: b.text = Db.t("Berkas hilang")
			b.disabled = b.icon == null
			b.pressed.connect(func():
				draf = Toktok.draf(s, "foto")
				draf.d = l[i].f
				pindah("sunting"))
			g.add_child(b)
		return
	for y in Db.toktok.jenis:
		var why := Toktok.syarat(s, y.id)
		var b := _tombol(y.nama, _jenis.bind(y.id), PANEL, "", why, 13)
		b.icon = Art.icon(y.ikon)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 34
		v.add_child(b)
		if why != "": v.add_child(_teks(why, 10, REDUP, true))


func _jenis(y: String) -> void:
	if y in ["gaya", "foto"]:
		y_ = y
		ulang()
	else: _rekam(y, "")


func _rekam(y: String, g: String) -> void:
	y_ = ""
	var u := Toktok.draf(s, y)
	if g != "": u.g = g
	var w := ui.world
	var u_ := ui
	var why := w.raga.rekam(u, func():
		draf = u
		draf["baru"] = true
		u_.ponsel("toktok"))
	if why != "":
		ui.toast(why, "seru")
		return
	hp.close()


func _sunting() -> void:
	if draf.is_empty():
		pindah.call_deferred("buat")
		return
	var v := _gulung()
	v.add_child(_teks(Db.t("Rapikan dulu"), 16, TERANG, false, true))
	var k := CenterContainer.new()
	v.add_child(k)
	_tayang = Tayangan.new()
	_tayang.custom_minimum_size = Vector2(150, 190)
	k.add_child(_tayang)
	_tayang.putar(Toktok.adegan(s, draf))
	v.add_child(_teks(Db.t("Saringan"), 11, REDUP, false, true))
	var f := Kit.flow(4)
	v.add_child(f)
	for x in Db.toktok.filter: f.add_child(_tombol(x[1], _atur.bind("f", x[0]), Color("d6452f") if draf.f == x[0] else Color("33413f"), "", "", 10))
	v.add_child(_teks(Db.t("Musik"), 11, REDUP, false, true))
	f = Kit.flow(4)
	v.add_child(f)
	for i in Db.toktok.musik.size(): f.add_child(_tombol(Db.toktok.musik[i][0], _atur.bind("mu", i), Color("d6452f") if int(draf.mu) == i else Color("33413f"), "", "", 10))
	v.add_child(_teks(Db.t("Tulisan"), 11, REDUP, false, true))
	_tulis = LineEdit.new()
	_tulis.text = draf.t
	_tulis.max_length = 120
	_tulis.custom_minimum_size.y = 30
	_tulis.text_changed.connect(func(t): draf.t = t)
	_tulis.text_submitted.connect(func(_t): ui.tutup_ketik())
	v.add_child(_tulis)
	v.add_child(_tombol(Db.t("Tulisan lain"), func():
		var l: Array = Toktok.jenis(draf.y).teks
		_atur("t", l[(l.find(draf.t) + 1) % l.size()]), Color("33413f")))
	var n := Toktok.daya(s, draf)
	for x in n[1]:
		var r := Kit.row(5)
		r.add_child(Kit.icon("cek" if x[0] else "seru", 0.7))
		var t := _teks(x[1], 11, TERANG if x[0] else Color("ffb27a"), true)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		r.add_child(t)
		v.add_child(r)
	var b := Kit.row(5)
	v.add_child(b)
	b.add_child(_tombol(Db.t("Buang"), func():
		draf = {}
		pindah("buat"), Color("33413f")))
	var kirim := _tombol(Db.t("Unggah"), _unggah, Color("d6452f"), "toktok", "", 14)
	kirim.size_flags_horizontal = SIZE_EXPAND_FILL
	b.add_child(kirim)


func _atur(k: String, v: Variant) -> void:
	draf[k] = v
	ulang()


func _unggah() -> void:
	ui.tutup_ketik()
	var r := Toktok.unggah(sim, draf)
	if not r.ok:
		Sfx.play("tolak", 0.6)
		ui.toast(r.pesan, "seru")
		return
	draf = {}
	Sfx.play("misi", 0.5)
	ui.toast(Db.t("Terunggah! Komentar datang pelan-pelan."), "toktok")
	if not r.kolab.is_empty(): ui.toast("%s: %s (+%s)" % [Db.orang(r.kolab.dari).nama, r.kolab.usai, Fmt.rp_short(int(r.kolab.bayar))], "koin")
	_lihat(int(r.p.i))


## Piringan musik yang berputar selama videonya jalan.
class Piringan extends Control:
	var t: Tayangan

	func _init(t_: Tayangan) -> void:
		t = t_
		custom_minimum_size = Vector2(38, 32)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 15, Color("14191b"))
		draw_arc(c, 11, 0, TAU, 24, Color("3a4547"), 1.5)
		draw_circle(c, 6, Color("d6452f"))
		var a := (t.t if is_instance_valid(t) else 0.0) * 2.4
		draw_line(c + Vector2.from_angle(a) * 7.0, c + Vector2.from_angle(a) * 13.0, Color("cfd8d6"), 2.0)
