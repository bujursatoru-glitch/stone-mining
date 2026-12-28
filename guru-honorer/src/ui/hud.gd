class_name Hud
extends Control
## HUD permainan: jam, tujuan, keadaan guru, peta kecil, petunjuk aksi, kabar, dan kendali sentuh.
## Tanpa kotak: teks berbayang di atas gradasi tipis, supaya pandangan ke dunia tetap luas.

signal aksi
signal hp
signal jeda
signal buka_peta
const TEPI := 28
var u: Node           # Utama
var peta := GambarPeta.Kecil.new()
var stik := Joystick.new()
var _jam: Label
var _hari: Label
var _cuaca := Ui.Ikon.new("matahari", 20, Ui.KUNYIT)
var _tujuan := Ui.hbox(12)
var _tj_judul: Label
var _tj_teks: Label
var _uang: Label
var _ukur := {}               # nama -> [baris, Bar, nilai terakhir, sisa waktu terang]
var _pintasan := Ui.hbox(6)
var _aksi := Ui.hbox(12)
var _aksi_l: Label
var _aksi_k := Kunci.new()
var _aksi_lama := ""
var _notif := VBoxContainer.new()
var _antri: Array = []
var _antri_t := 0.0
var _area: Label
var _at := ""
var _area_tw: Tween
var _sentuh := Control.new()
var _tb := {}
var _geser := {}
var _fps := Ui.bayangan(Ui.label("", 14, Color(Ui.KERTAS, .85), "Jakarta-SemiBold"))
var _fps_t := 0.0
var _fps_n := 0
var _fps_maks := 0.0

class Tanda extends Control:
	## penanda tujuan di dunia; menempel di tepi layar bila tujuan berada di luar pandangan
	var u: Node
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		if u == null or not u.pemain.aktif or not Setelan.v.bantu: return
		var p: Variant = u.posisi_tujuan()
		if p == null: return
		var jauh: float = u.pemain.global_position.distance_to(p)
		if jauh < 2.2: return
		var c := get_viewport().get_camera_3d()
		var w: Vector3 = p + Vector3(0, 1.9, 0)
		var s := c.unproject_position(w) - global_position
		var r := Rect2(Vector2(46, 130), size - Vector2(92, 320))
		if c.is_position_behind(w) or not r.has_point(s):
			var l := c.global_transform.affine_inverse() * w
			var a := Vector2(l.x, -l.y)
			if a.length() < .01: a = Vector2(0, 1)
			if c.is_position_behind(w) and a.y < 0: a.y = -a.y
			a = a.normalized()
			var kx := absf(r.size.x / 2 / a.x) if absf(a.x) > .001 else 1e9
			var ky := absf(r.size.y / 2 / a.y) if absf(a.y) > .001 else 1e9
			s = r.get_center() + a * minf(kx, ky)
			# di layar sentuh, pojok bawah kiri dan kanan ditempati joystick dan tombol
			if Setelan.sentuh() and absf(s.x - size.x * .5) > size.x * .5 - 310: s.y = minf(s.y, size.y - 330 * maxf(1.0, Setelan.v.tombol))
		GambarPeta.tujuan(self, s, 8)
		var t := "%d m" % int(jauh)
		var f := Ui.huruf("Jakarta-Bold")
		var o := s + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x / 2, 32)
		draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 6, Color(0, 0, 0, .55))
		draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ui.KERTAS)

class Kunci extends Control:
	## gambar tuts papan tik untuk petunjuk aksi
	var h := 34.0
	var t := "E":
		set(v):
			t = v
			custom_minimum_size = Vector2(maxf(h, h * .55 + v.length() * h * .30), h)
			queue_redraw()
	func _init(tinggi := 34.0) -> void:
		h = tinggi
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_style_box(Ui.kotak(Color(Ui.KERTAS, 1.0 if h > 30 else .82), int(h * .24)), Rect2(Vector2.ZERO, size))
		var f := Ui.huruf("Jakarta-Bold")
		var s := int(h * .5)
		draw_string(f, Vector2((size.x - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x) / 2, h * .68), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Ui.TINTA)

# ---------- susunan ----------
func siapkan(utama: Node) -> void:
	u = utama
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Ui.tema()
	add_child(Ui.kabut(Vector2(0, 0), Vector2(0, .36), .78, Color(.022, .034, .030), .80))
	var tanda := Tanda.new()
	tanda.u = u
	tanda.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	tanda.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(tanda)
	add_child(stik)
	_kiri_atas()
	_kanan_atas()
	_petunjuk()
	_notif.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_notif.add_theme_constant_override("separation", 6)
	_notif.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_notif)
	_fps.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_fps.offset_left = TEPI
	_fps.offset_top = -30
	add_child(_fps)
	_sentuh.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_sentuh.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_sentuh)
	_bangun_sentuh()
	Setelan.berubah.connect(_bangun_sentuh)
	Game.notif.connect(notif)
	Game.berubah.connect(func(_k): segarkan())
	Game.misi_berubah.connect(segarkan)
	segarkan()

func _kiri_atas() -> void:
	var v := Ui.vbox(10)
	v.position = Vector2(TEPI, 16)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(v)
	var h := Ui.hbox(12)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(h)
	_jam = Ui.bayangan(Ui.label("06.00", 32, Ui.KERTAS, "Jakarta-Bold"))
	h.add_child(_jam)
	_cuaca.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(_cuaca)
	_hari = Ui.bayangan(Ui.label("", 15, Color(Ui.KERTAS, .82), "Jakarta-SemiBold"))
	_hari.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(_hari)
	_tujuan.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(_tujuan)
	var g := ColorRect.new()
	g.color = Ui.KUNYIT
	g.custom_minimum_size.x = 3
	g.mouse_filter = MOUSE_FILTER_IGNORE
	_tujuan.add_child(g)
	var t := Ui.vbox(0)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	_tujuan.add_child(t)
	_tj_judul = Ui.bayangan(Ui.label("", 14, Ui.KUNYIT, "Jakarta-SemiBold"))
	_tj_teks = Ui.bayangan(Ui.label("", 18, Ui.KERTAS, "Jakarta-SemiBold", true))
	_tj_teks.custom_minimum_size.x = 370
	t.add_child(_tj_judul)
	t.add_child(_tj_teks)
	_area = Ui.bayangan(Ui.label("", 40, Ui.KERTAS, "Lora-SemiBold"))
	_area.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	_area.offset_left = TEPI
	_area.offset_top = 40
	_area.modulate.a = 0
	add_child(_area)

func _kanan_atas() -> void:
	var h := Ui.hbox(18)
	h.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	h.grow_horizontal = GROW_DIRECTION_BEGIN
	h.offset_right = -TEPI
	h.offset_left = -TEPI
	h.offset_top = 18
	h.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(h)
	var v := Ui.vbox(7)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(v)
	_uang = Ui.bayangan(Ui.label("", 22, Ui.KERTAS, "Jakarta-Bold"))
	_uang.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_uang)
	for x: Array in [["energi", "petir"], ["stres", "awan"], ["bensin", "bensin"]]:
		var b := Ui.hbox(8)
		b.size_flags_horizontal = SIZE_SHRINK_END
		b.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(Ui.Ikon.new(x[1], 17, Ui.KERTAS))
		var r: Ui.Bar = Ui.bar(50, Ui.KUNYIT, 96, 5)
		r.size_flags_vertical = SIZE_SHRINK_CENTER
		b.add_child(r)
		v.add_child(b)
		_ukur[x[0]] = [b, r, -1.0, 0.0]
	var tb := Ui.hbox(10)
	tb.name = "Tombol"
	tb.size_flags_horizontal = SIZE_SHRINK_END
	tb.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(tb)
	tb.add_child(Ui.tombol_ikon("hp", func(): hp.emit(), 54))
	tb.add_child(Ui.tombol_ikon("jeda", func(): jeda.emit(), 54))
	_pintasan.size_flags_horizontal = SIZE_SHRINK_END
	_pintasan.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(_pintasan)
	peta.u = u
	peta.size_flags_vertical = SIZE_SHRINK_BEGIN
	peta.dibuka.connect(func(): buka_peta.emit())
	h.add_child(peta)

func _petunjuk() -> void:
	_aksi.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	_aksi.grow_horizontal = GROW_DIRECTION_BOTH
	_aksi.offset_top = -132
	_aksi.offset_bottom = -92
	_aksi.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_aksi)
	_aksi.draw.connect(func(): _aksi.draw_style_box(Ui.kotak(Color(.030, .046, .041, .58), 20), Rect2(Vector2(-18, 0), _aksi.size + Vector2(36, 0))))
	_aksi_k.size_flags_vertical = SIZE_SHRINK_CENTER
	_aksi.add_child(_aksi_k)
	_aksi_l = Ui.bayangan(Ui.label("", 20, Ui.KERTAS, "Jakarta-SemiBold"))
	_aksi_l.size_flags_vertical = SIZE_SHRINK_CENTER
	_aksi.add_child(_aksi_l)

func _bangun_sentuh() -> void:
	Ui.bersih(_sentuh)
	_tb.clear()
	var on := Setelan.sentuh()
	stik.visible = on
	_sentuh.visible = on
	peta.visible = Setelan.v.peta
	_aksi_k.visible = not on
	_aksi_k.t = Setelan.nama_kunci("aksi")
	_uang.get_parent().get_node("Tombol").visible = on
	_pintasan.visible = not on
	Ui.bersih(_pintasan)
	for x: Array in [["hp", "Ponsel"], ["tas", "Tas"], ["jeda", "Jeda"]]:
		var kk := Kunci.new(20.0)
		kk.t = Setelan.nama_kunci(x[0])
		kk.size_flags_vertical = SIZE_SHRINK_CENTER
		_pintasan.add_child(kk)
		_pintasan.add_child(Ui.bayangan(Ui.label(x[1], 13, Color(Ui.KERTAS, .85), "Jakarta-SemiBold")))
	_ukur.energi[1].warna = Ui.hijau()
	_ukur.stres[1].warna = Ui.merah()
	if not on: return
	var s: float = Setelan.v.tombol
	var kd: bool = Setelan.v.kidal
	stik.kidal = kd
	for x: Array in [["aksi", "tangan", 104, 118, 122, true], ["lari", "lari", 76, 232, 82, false], ["lompat", "lompat", 70, 92, 236, false]]:
		var b := TombolBulat.new(x[1], "", x[2] * s)
		b.tonjol = x[5]
		b.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT if kd else PRESET_BOTTOM_RIGHT)
		_sentuh.add_child(b)
		var r: float = x[2] * s / 2
		var cx: float = x[3] * s
		var cy: float = x[4] * s
		b.offset_left = (cx - r) if kd else (-cx - r)
		b.offset_right = b.offset_left + 2 * r
		b.offset_top = -cy - r
		b.offset_bottom = b.offset_top + 2 * r
		_tb[x[0]] = b
	_tb.lari.modulate = Ui.KUNYIT if u.pemain != null and u.pemain.lari_layar else Color.WHITE
	_tb.aksi.ditekan.connect(func(): aksi.emit())
	_tb.lari.ditekan.connect(_ganti_lari)
	_tb.lompat.ditekan.connect(func(): Input.action_press("lompat"); get_tree().create_timer(.1).timeout.connect(func(): Input.action_release("lompat")))

func _ganti_lari() -> void:
	u.pemain.lari_layar = not u.pemain.lari_layar
	_tb.lari.modulate = Ui.KUNYIT if u.pemain.lari_layar else Color.WHITE

# ---------- isi ----------
func segarkan() -> void:
	var S: Dictionary = Game.S
	_jam.text = Game.jam_teks()
	_hari.text = "%s, hari ke-%d" % [Game.nama_hari(), S.hari]
	_uang.text = Game.rp(S.uang)
	for k: String in _ukur:
		var x: Array = _ukur[k]
		x[1].nilai = S[k]
		if absf(float(S[k]) - x[2]) >= 1.0:
			x[2] = float(S[k])
			x[3] = 5.0
	var t := Game.tujuan()
	_tujuan.visible = not t.is_empty()
	if t.is_empty(): return
	if _tj_teks.text != t.teks and is_inside_tree():
		_tujuan.modulate.a = 0
		create_tween().tween_property(_tujuan, "modulate:a", 1.0, .5)
	_tj_judul.text = t.judul
	_tj_teks.text = t.teks

func notif(t: String, j := "info") -> void:
	# kabar yang tidak mendesak menunggu sampai panel, pelajaran, atau adegan selesai
	if u != null and u.sibuk > 0 and not u.bot and (j in ["misi", "pesan"] or (j == "baik" and not u.menu.visible)):
		if _antri.size() < 5 and not _antri.has([t, j]): _antri.append([t, j])
		return
	for c in _notif.get_children(): if c.get_meta("t") == t: return
	var ik: Array = {"baik": ["ok", Ui.hijau()], "buruk": ["seru", Ui.merah()], "uang": ["uang", Ui.KUNYIT], "misi": ["tugas", Ui.KUNYIT], "pesan": ["pesan", Ui.KERTAS]}.get(j, ["titik", Ui.REDUP])
	var p := Ui.panel(0, Color(.030, .046, .041, .84), 20)
	var sb := p.get_theme_stylebox("panel") as StyleBoxFlat
	sb.content_margin_left = 14
	sb.content_margin_right = 20
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	p.set_meta("t", t)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = SIZE_SHRINK_CENTER if u == null or u.sibuk == 0 or u.menu.visible else SIZE_SHRINK_BEGIN
	var h := Ui.hbox(10)
	p.add_child(h)
	var i := Ui.Ikon.new(ik[0], 20, ik[1])
	i.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(i)
	var l := Ui.label(t, 16, Ui.KERTAS, "Jakarta-SemiBold", true)
	l.set_meta("w", ceilf(l.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x) + 2)
	l.custom_minimum_size.x = minf(l.get_meta("w"), _lebar_notif())
	h.add_child(l)
	p.set_meta("l", l)
	Ui.muncul(p, Vector2(0, -16), .25)
	_notif.add_child(p)
	if j in ["misi", "pesan"]: Sfx.main("notif" if j == "misi" else "pesan", -10)
	while _notif.get_child_count() > 4:
		var o := _notif.get_child(0)
		_notif.remove_child(o)
		o.queue_free()
	var tw := p.create_tween()
	tw.tween_interval(3.8 + t.length() * .018)
	tw.tween_property(p, "modulate:a", 0.0, .45)
	tw.tween_callback(p.queue_free)

func area(n: String) -> void:
	if n == _at or n == "": return
	_at = n
	_area.text = n
	if _area_tw: _area_tw.kill()
	_area_tw = create_tween()
	var tw := _area_tw
	tw.tween_property(_area, "modulate:a", 1.0, .6)
	tw.tween_interval(1.9)
	tw.tween_property(_area, "modulate:a", 0.0, .9)

func _hitung_fps(d: float) -> void:
	_fps.visible = Setelan.v.tampil_fps
	if not _fps.visible: return
	_fps_t += d
	_fps_n += 1
	_fps_maks = maxf(_fps_maks, d)
	if _fps_t < 1.0: return
	var pr := Setelan.preset_dari(Setelan.g)
	_fps.text = "%d FPS, terlama %d ms, %s" % [roundi(_fps_n / _fps_t), roundi(_fps_maks * 1000), "Kustom" if pr == Setelan.KUSTOM else Setelan.PRESET[pr]]
	_fps_t = 0
	_fps_n = 0
	_fps_maks = 0

func _process(d: float) -> void:
	if u == null: return
	_letak_notif(d)
	_hitung_fps(d)
	for k: String in _ukur:
		var x: Array = _ukur[k]
		x[3] -= d
		var genting: bool = (k == "energi" and x[2] < 25) or (k == "stres" and x[2] > 75) or (k == "bensin" and x[2] < 12)
		x[0].modulate.a = move_toward(x[0].modulate.a, 1.0 if x[3] > 0 or genting else .55, d * 1.5)
	_ukur.bensin[0].visible = u.pemain.naik_motor
	var main_: bool = u.pemain.aktif
	var f: Variant = u.pemain.fokus
	var ket: String = f.label if f != null else ("Turun dari motor" if u.pemain.naik_motor and absf(u.pemain.laju) < 3 else "")
	_aksi.visible = main_ and ket != ""
	if ket != "" and ket != _aksi_lama:
		_aksi_lama = ket
		_aksi_l.text = ket
		_aksi.modulate.a = 0
		create_tween().tween_property(_aksi, "modulate:a", 1.0, .16)
	if _tb.has("aksi"):
		_tb.aksi.visible = f != null or u.pemain.naik_motor
		_tb.lompat.visible = not u.pemain.naik_motor
		_tb.lari.visible = not u.pemain.naik_motor and not u.pemain.membawa
	if not u.bot: u.pemain.stik = stik.nilai if main_ else Vector2.ZERO
	var L: Langit = u.dunia.langit
	var malam := L.hour < 5.4 or L.hour > 18.5
	_cuaca.ganti("hujan" if L.rain_amt > .1 else ("awan" if L.overcast > .55 else ("bulan" if malam else "matahari")), Ui.KERTAS if L.rain_amt > .1 or L.overcast > .55 or malam else Ui.KUNYIT)

func _lebar_notif() -> float:
	## lebar teks kabar. Saat lembar kerja terbuka di tengah layar, kabar hanya memakai ruang kosong di kirinya.
	if u == null or not u.meja.visible or u.menu.visible: return 420.0
	var tepi_kiri := 1e9
	for c in u.meja.find_children("*", "PanelContainer", true, false): tepi_kiri = minf(tepi_kiri, c.global_position.x)
	return clampf(tepi_kiri - 16 - 66 - 10, 120.0, 420.0)

func _letak_notif(d: float) -> void:
	# saat panel terbuka, kabar pindah ke pojok kiri atas supaya tidak menutupi teks
	# selama adegan film, kabar disimpan dulu; waktunya ikut berhenti
	_notif.visible = not u.sinema.jalan
	_notif.process_mode = PROCESS_MODE_DISABLED if u.sinema.jalan else PROCESS_MODE_INHERIT
	var tepi: bool = u.sibuk > 0 and not u.menu.visible
	var lb := _lebar_notif()
	for p in _notif.get_children():
		var l: Label = p.get_meta("l")
		l.custom_minimum_size.x = minf(l.get_meta("w"), lb)
		p.size_flags_horizontal = SIZE_SHRINK_BEGIN if tepi else SIZE_SHRINK_CENTER
	var layar := get_viewport_rect().size
	var tg := Vector2((layar.x - _notif.size.x) * .5, 22)
	if u.menu.visible: tg.y = layar.y - _notif.size.y - 24      # di menu, kabar muncul di bawah supaya judul tetap terbaca
	_notif.position = Vector2(16, 66 if u.sesi.visible else 14) if tepi else tg
	if u.sibuk > 0 or u.mode != "main" or _antri.is_empty(): return
	_antri_t -= d
	if _antri_t > 0: return
	_antri_t = .7
	var a: Array = _antri.pop_front()
	notif(a[0], a[1])

func _unhandled_input(e: InputEvent) -> void:
	if not visible or not u.pemain.aktif:
		_geser.clear()
		return
	if e is InputEventScreenTouch:
		if e.pressed and not stik.punya(e.index): _geser[e.index] = true
		else: _geser.erase(e.index)
	elif e is InputEventScreenDrag and _geser.has(e.index): u.pemain.input_kamera(e.relative * 1.25)
