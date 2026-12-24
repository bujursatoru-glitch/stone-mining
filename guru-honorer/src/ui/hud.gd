class_name Hud
extends Control
## HUD: jam, tujuan + penanda, saldo, energi, peta kecil, petunjuk aksi, notifikasi, dan kendali sentuh.

signal aksi
signal hp
signal jeda
var u: Node           # Utama
var _jam := Label.new()
var _hari: Label
var _uang: Label
var _en: Ui.Bar
var _st: Ui.Bar
var _tj: Label
var _tjk: Label
var _ptp: PanelContainer
var _notif := VBoxContainer.new()
var _antri: Array = []
var _antri_t := 0.0
var _aksi: PanelContainer
var _aksi_l: Label
var _aksi_k: Label
var stik := Joystick.new()
var _tb := {}
var _sentuh := Control.new()
var peta: Peta
var tanda: Tanda
var _geser := {}
var _area := Label.new()
var _at := ""
var _bensin: Control
var _bb: Ui.Bar
var _ic: Ui.Ikon

class Tanda extends Control:
	var u: Node
	func _process(_d): queue_redraw()
	func _draw() -> void:
		if u == null or not u.pemain.aktif or not Setelan.v.bantu: return
		var p: Variant = u.posisi_tujuan()
		if p == null: return
		var c: Camera3D = get_viewport().get_camera_3d(); var w: Vector3 = p + Vector3(0, 1.9, 0); var d: float = u.pemain.global_position.distance_to(p)
		if d < 2.2: return
		var di_blk := c.is_position_behind(w); var s := c.unproject_position(w) - global_position; var r := Rect2(Vector2(46, 120), size - Vector2(92, 300)); var luar := di_blk or not r.has_point(s)
		if luar:
			var cl := c.global_transform.affine_inverse() * w; var a := Vector2(cl.x, -cl.y); if a.length() < .01: a = Vector2(0, 1)
			if di_blk and a.y < 0: a.y = -a.y
			a = a.normalized(); var o := r.get_center(); var k := minf(absf(r.size.x / 2 / a.x) if absf(a.x) > .001 else 1e9, absf(r.size.y / 2 / a.y) if absf(a.y) > .001 else 1e9); s = o + a * k
		draw_circle(s, 17, Color(.05, .08, .07, .7), true, -1, true); var dm := PackedVector2Array([s + Vector2(0, -9), s + Vector2(8, 0), s + Vector2(0, 9), s + Vector2(-8, 0)]); draw_colored_polygon(dm, Ui.KUNYIT)
		var t := "%d m" % int(d); var f := Ui.huruf("Jakarta-Bold"); var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x; draw_string_outline(f, s + Vector2(-tw / 2, 34), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0, 0, 0, .6)); draw_string(f, s + Vector2(-tw / 2, 34), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Ui.KERTAS)

class Peta extends Control:
	var u: Node
	var rects: Array = []
	var skala := 1.5
	func siap() -> void:
		for b in u.dunia.data.b:
			var m := EnvMat.info(b.n); var q := PackedVector2Array(); var bs := Basis(Vector3.UP, deg_to_rad(b.yaw))
			for c in [[0, 0], [1, 0], [1, 1], [0, 1]]: var v := bs * Vector3(m.max[0] if c[0] else m.min[0], 0, m.max[2] if c[1] else m.min[2]); q.append(Vector2(v.x + b.p[0], v.z + b.p[2]))
			rects.append([q, b.n])
	func _process(_d): queue_redraw()
	func _draw() -> void:
		var o := size / 2; var pp: Vector3 = u.pemain.global_position; var p := Vector2(pp.x, pp.z); var T := func(v: Vector2) -> Vector2: return o + (v - p) * skala
		draw_rect(Rect2(Vector2.ZERO, size), Color(.16, .22, .16, .86)); draw_line(T.call(Vector2(-200, 20)), T.call(Vector2(130, 20)), Color(.52, .5, .5), 5.5 * skala); draw_polyline(PackedVector2Array([T.call(Vector2(55, 20)), T.call(Vector2(55, -20)), T.call(Vector2(56, -36)), T.call(Vector2(76, -44))]), Color(.52, .34, .24), 3.4 * skala); draw_line(T.call(Vector2(88, -110)), T.call(Vector2(88, 140)), Color(.36, .42, .38), 14 * skala)
		for r in rects: var q := PackedVector2Array(Array(r[0]).map(T)); draw_colored_polygon(q, Color(.86, .80, .66) if r[1] in ["kelas", "kantor", "perpus"] else Color(.62, .55, .46))
		var tj: Variant = u.posisi_tujuan()
		if tj != null: var s: Vector2 = T.call(Vector2(tj.x, tj.z)); s = s.clamp(Vector2(8, 8), size - Vector2(8, 8)); draw_circle(s, 5.5, Ui.TINTA, true, -1, true); draw_circle(s, 4.2, Ui.KUNYIT, true, -1, true)
		var a: float = -u.pemain.tokoh.rotation.y; var f := Vector2(0, 1).rotated(a); var n := f.orthogonal(); draw_colored_polygon(PackedVector2Array([o + f * 9, o - f * 6 + n * 6, o - f * 2.5, o - f * 6 - n * 6]), Color.WHITE); draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, .22), false, 1.5)

func siapkan(utama: Node) -> void:
	u = utama; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; theme = Ui.tema()
	tanda = Tanda.new(); tanda.u = u; tanda.set_anchors_and_offsets_preset(PRESET_FULL_RECT); tanda.mouse_filter = MOUSE_FILTER_IGNORE; add_child(tanda); add_child(stik)
	# kiri atas: jam + tujuan
	var ka := Ui.vbox(8); ka.position = Vector2(24, 20); ka.mouse_filter = MOUSE_FILTER_IGNORE; add_child(ka)
	var p := Ui.panel(12, Color(.05, .08, .07, .62), 14); p.mouse_filter = MOUSE_FILTER_IGNORE; ka.add_child(p); var h := Ui.hbox(12); p.add_child(h); _jam = Ui.label("06.00", 25, Ui.KERTAS, "Jakarta-Bold"); h.add_child(_jam); _ic = Ui.Ikon.new("titik", 20, Ui.KUNYIT); _ic.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(_ic); _hari = Ui.label("", 15, Ui.REDUP); _hari.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(_hari)
	_ptp = Ui.panel(12, Color(.05, .08, .07, .55), 14); _ptp.mouse_filter = MOUSE_FILTER_IGNORE; ka.add_child(_ptp); var tv := Ui.vbox(1); _ptp.add_child(tv); _tjk = Ui.label("", 14, Ui.KUNYIT, "Jakarta-SemiBold"); _tj = Ui.label("", 18, Ui.KERTAS, "Jakarta-SemiBold", true); _tj.custom_minimum_size.x = 330; tv.add_child(_tjk); tv.add_child(_tj); _ptp.size_flags_horizontal = SIZE_SHRINK_BEGIN; p.size_flags_horizontal = SIZE_SHRINK_BEGIN
	# kanan atas: saldo, energi, peta
	var kn := Ui.vbox(8); kn.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); kn.grow_horizontal = GROW_DIRECTION_BEGIN; kn.offset_right = -24; kn.offset_left = -24; kn.offset_top = 20; kn.mouse_filter = MOUSE_FILTER_IGNORE; add_child(kn)
	var ps := Ui.panel(12, Color(.05, .08, .07, .62), 14); ps.mouse_filter = MOUSE_FILTER_IGNORE; ps.size_flags_horizontal = SIZE_SHRINK_END; kn.add_child(ps); var hs := Ui.hbox(14); ps.add_child(hs); _uang = Ui.label("", 20, Ui.KERTAS, "Jakarta-Bold"); hs.add_child(_uang); _en = Ui.bar(80, Ui.hijau(), 74); _st = Ui.bar(20, Ui.merah(), 74)
	for x: Array in [["petir", _en], ["awan", _st]]: var hh := Ui.hbox(6); hh.add_child(Ui.Ikon.new(x[0], 18, Ui.REDUP)); x[1].size_flags_vertical = SIZE_SHRINK_CENTER; hh.add_child(x[1]); hs.add_child(hh)
	_bensin = Ui.hbox(6); _bensin.add_child(Ui.Ikon.new("motor", 18, Ui.REDUP)); _bb = Ui.bar(50, Ui.KUNYIT, 74); _bb.size_flags_vertical = SIZE_SHRINK_CENTER; _bensin.add_child(_bb); hs.add_child(_bensin)
	var hb := Ui.hbox(8); hb.size_flags_horizontal = SIZE_SHRINK_END; hb.mouse_filter = MOUSE_FILTER_IGNORE; kn.add_child(hb)
	for x: Array in [["hp", "hp", hp], ["jeda", "jeda", jeda]]:
		var b := Button.new(); b.custom_minimum_size = Vector2(52, 52); b.focus_mode = FOCUS_NONE; var ik := Ui.Ikon.new(x[1], 24, Ui.KERTAS); b.add_child(ik); ik.position = Vector2(14, 14); b.pressed.connect(func(): x[2].emit()); b.name = x[0]; hb.add_child(b)
	peta = Peta.new(); peta.u = u; peta.custom_minimum_size = Vector2(164, 128); peta.clip_contents = true; peta.size_flags_horizontal = SIZE_SHRINK_END; peta.mouse_filter = MOUSE_FILTER_IGNORE; kn.add_child(peta); peta.siap()
	# notifikasi
	_notif.set_anchors_and_offsets_preset(PRESET_CENTER_TOP); _notif.offset_top = 22; _notif.offset_left = -210; _notif.offset_right = 210; _notif.add_theme_constant_override("separation", 6); _notif.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_notif)
	_area = Ui.label("", 34, Ui.KERTAS, "Lora-SemiBold"); _area.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT); _area.offset_left = 30; _area.offset_top = 60; _area.modulate.a = 0; _area.add_theme_color_override("font_outline_color", Color(0, 0, 0, .5)); _area.add_theme_constant_override("outline_size", 8); add_child(_area)
	# petunjuk aksi
	_aksi = Ui.panel(10, Color(.05, .08, .07, .80), 14); _aksi.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM); _aksi.grow_horizontal = GROW_DIRECTION_BOTH; _aksi.offset_top = -150; _aksi.offset_bottom = -104; add_child(_aksi); var ha := Ui.hbox(12); _aksi.add_child(ha); var kp := Ui.panel(4, Ui.KUNYIT, 8); _aksi_k = Ui.label("E", 18, Ui.TINTA, "Jakarta-Bold"); _aksi_k.custom_minimum_size.x = 26; _aksi_k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kp.add_child(_aksi_k); ha.add_child(kp); _aksi_l = Ui.label("", 19, Ui.KERTAS, "Jakarta-SemiBold"); ha.add_child(_aksi_l); _aksi.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and not Setelan.sentuh(): aksi.emit()); _aksi.mouse_filter = MOUSE_FILTER_STOP
	# sentuh
	_sentuh.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _sentuh.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_sentuh); _bangun_sentuh(); Setelan.berubah.connect(_bangun_sentuh)
	Game.notif.connect(notif); Game.berubah.connect(func(_k): segarkan()); Game.misi_berubah.connect(segarkan); segarkan()

func _bangun_sentuh() -> void:
	Ui.bersih(_sentuh); _tb.clear(); var on := Setelan.sentuh(); stik.visible = on; _sentuh.visible = on; peta.visible = Setelan.v.peta; _aksi_k.get_parent().visible = not on; _aksi_k.text = Setelan.nama_kunci("aksi"); _en.warna = Ui.hijau(); _st.warna = Ui.merah(); stik.kidal = Setelan.v.kidal
	if not on: return
	var s: float = Setelan.v.tombol; var kd: bool = Setelan.v.kidal
	for x: Array in [["aksi", "tangan", 104, 150, 150, true], ["lari", "lari", 78, 268, 96, false], ["lompat", "lompat", 72, 92, 278, false]]:
		var b := TombolBulat.new(x[1], "", x[2] * s); b.tonjol = x[5]; b.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT if kd else PRESET_BOTTOM_RIGHT); _sentuh.add_child(b); var r: float = x[2] * s / 2; b.offset_left = (x[3] * s - r) * (1 if kd else -1) - (0 if kd else 2 * r) + (0 if kd else 2 * r) - (0 if kd else r * 0); var cx: float = x[3] * s; var cy: float = x[4] * s
		b.offset_left = (cx - r) if kd else (-cx - r); b.offset_right = b.offset_left + 2 * r; b.offset_top = -cy - r; b.offset_bottom = b.offset_top + 2 * r; _tb[x[0]] = b
	_tb.aksi.ditekan.connect(func(): aksi.emit()); _tb.lari.ditekan.connect(func(): u.pemain.lari_layar = not u.pemain.lari_layar; _tb.lari.tonjol = false; _tb.lari.modulate = Ui.KUNYIT if u.pemain.lari_layar else Color.WHITE); _tb.lompat.ditekan.connect(func(): Input.action_press("lompat"); await get_tree().physics_frame; await get_tree().physics_frame; Input.action_release("lompat"))

func segarkan() -> void:
	var S: Dictionary = Game.S; _jam.text = Game.jam_teks(); _hari.text = "%s · Hari %d" % [Game.nama_hari(), S.hari]; _uang.text = Game.rp(S.uang); _en.nilai = S.energi; _st.nilai = S.stres; _bb.nilai = S.bensin
	var t := Game.tujuan(); _ptp.visible = not t.is_empty(); if t: _tjk.text = t.judul; _tj.text = t.teks

func notif(t: String, j := "info") -> void:
	# kabar yang tidak mendesak menunggu sampai panel, pelajaran, atau adegan selesai
	if u != null and u.sibuk > 0 and not u.bot and j in ["misi", "pesan", "baik"]:
		if _antri.size() < 5 and not _antri.has([t, j]):
			_antri.append([t, j])
		return
	var ik: Array = {"baik": ["ok", Ui.hijau()], "buruk": ["seru", Ui.merah()], "uang": ["uang", Ui.KUNYIT], "misi": ["tugas", Ui.KUNYIT], "pesan": ["pesan", Ui.KERTAS]}.get(j, ["titik", Ui.REDUP])
	for c in _notif.get_children(): if c.has_meta("t") and c.get_meta("t") == t: return
	var p := Ui.panel(11, Color(.05, .08, .07, .86), 12); p.set_meta("t", t); p.mouse_filter = MOUSE_FILTER_IGNORE; var h := Ui.hbox(10); p.add_child(h); var i := Ui.Ikon.new(ik[0], 20, ik[1]); i.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(i); h.add_child(Ui.isi(Ui.label(t, 17, Ui.KERTAS, "Jakarta-SemiBold", true))); _notif.add_child(p); Sfx.main("pesan" if j == "pesan" else "notif", -12); p.modulate.a = 0
	while _notif.get_child_count() > 4: var o := _notif.get_child(0); _notif.remove_child(o); o.queue_free()
	var tw := p.create_tween(); tw.tween_property(p, "modulate:a", 1.0, .2); tw.tween_interval(3.6); tw.tween_property(p, "modulate:a", 0.0, .5); tw.tween_callback(p.queue_free)

func area(n: String) -> void:
	if n == _at or n == "": return
	_at = n; _area.text = n; var tw := create_tween(); tw.tween_property(_area, "modulate:a", 1.0, .5); tw.tween_interval(1.8); tw.tween_property(_area, "modulate:a", 0.0, .8)

func _process(d: float) -> void:
	if u == null: return
	# saat panel terbuka, kabar pindah ke pojok kiri atas supaya tidak menutupi teks
	var tepi: bool = u.sibuk > 0
	_notif.position = Vector2(16, 60 if u.sesi.visible else 14) if tepi else Vector2((get_viewport_rect().size.x - _notif.size.x) * .5, 22)
	if u.sibuk == 0 and u.mode == "main" and not _antri.is_empty():
		_antri_t -= d
		if _antri_t <= 0:
			_antri_t = .7
			var a: Array = _antri.pop_front()
			notif(a[0], a[1])
	var main_: bool = u.pemain.aktif; var f: Variant = u.pemain.fokus; _aksi.visible = main_ and f != null
	if f != null: _aksi_l.text = f.label
	if _tb.has("aksi"): _tb.aksi.modulate.a = 1.0 if f != null or u.pemain.naik_motor else .35; _tb.lompat.visible = not u.pemain.naik_motor; _tb.lari.visible = not u.pemain.naik_motor
	_bensin.visible = u.pemain.naik_motor; if not u.bot: u.pemain.stik = stik.nilai if main_ else Vector2.ZERO
	_ic.ganti("hujan" if u.dunia.langit.rain_amt > .1 else ("awan" if u.dunia.langit.overcast > .55 else "titik"), Ui.KUNYIT if u.dunia.langit.rain_amt < .1 else Ui.REDUP)

func _unhandled_input(e: InputEvent) -> void:
	if not visible or not u.pemain.aktif: _geser.clear(); return
	if e is InputEventScreenTouch:
		if e.pressed and not stik.punya(e.index): _geser[e.index] = true
		else: _geser.erase(e.index)
	elif e is InputEventScreenDrag and _geser.has(e.index): u.pemain.input_kamera(e.relative * 1.25)
