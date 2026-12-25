class_name Sinema
extends Control
## Pemutar cinematic berbasis data (data/sinema.json): kamera, aktor, cuaca, waktu, subtitle, musik.

signal usai
signal _lompat
var u: Node
var jalan := false
var _sub: Label
var _who: Label
var _hitam := ColorRect.new()
var _judul: Label
var _lewati: Button
var _data := {}
var _aktor := {}
var _batal := false
var bot := false

func siapkan(utama: Node) -> void:
	u = utama; set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Ui.tema(); mouse_filter = MOUSE_FILTER_STOP; visible = false; _data = Game.baca_json("res://data/sinema.json")
	_hitam.color = Color.BLACK; _hitam.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _hitam.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_hitam)
	for a: int in 2: var c := ColorRect.new(); c.color = Color.BLACK; c.mouse_filter = MOUSE_FILTER_IGNORE; add_child(c); c.set_anchors_and_offsets_preset(PRESET_TOP_WIDE if a == 0 else PRESET_BOTTOM_WIDE); c.offset_top = 0 if a == 0 else -70; c.offset_bottom = 70 if a == 0 else 0
	var v := Ui.vbox(2); v.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); v.anchor_left = .15; v.anchor_right = .85; v.offset_left = 0; v.offset_right = 0; v.offset_bottom = -84; v.grow_vertical = GROW_DIRECTION_BEGIN; v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v)
	_who = Ui.label("", 17, Ui.KUNYIT, "Jakarta-Bold"); _who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _who.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85)); _who.add_theme_constant_override("outline_size", 8); v.add_child(_who); _sub = Ui.label("", 25, Color.WHITE, "Jakarta-SemiBold", true); _sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8)); _sub.add_theme_constant_override("outline_size", 9); v.add_child(_sub)
	_judul = Ui.label("", 46, Ui.KERTAS, "Lora-SemiBold", true); _judul.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _judul.anchor_left = .12; _judul.anchor_right = .88; _judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _judul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _judul.modulate.a = 0; add_child(_judul)
	_lewati = Ui.tombol("Lewati", func(): _batal = true; _lompat.emit()); _lewati.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); _lewati.offset_left = -150; _lewati.offset_right = -24; _lewati.offset_top = 84; _lewati.offset_bottom = 132; _lewati.focus_mode = FOCUS_NONE; _lewati.add_theme_stylebox_override("normal", Ui.kotak(Color(.022, .034, .030, .74), 10, 11)); add_child(_lewati)

func _unhandled_input(e: InputEvent) -> void:
	if jalan and (e.is_action_pressed("jeda") or e.is_action_pressed("lompat")): _batal = true; get_viewport().set_input_as_handled()

func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _tempat(x: Variant) -> Vector3: return u.dunia.mark(x) if x is String else _v(x)

func putar(id: String) -> void:
	if not _data.has(id): push_error("Cinematic tidak ada: " + id); return
	var d: Dictionary = _data[id]; jalan = true; visible = true; _batal = false; Game.galeri_buka(id); var cam: Camera3D = u.pemain.cam; var bebas: bool = u.pemain.cam_bebas; u.pemain.cam_bebas = true; var akt: bool = u.pemain.aktif; u.pemain.aktif = false; var la: Langit = u.dunia.langit; var simpan := [la.hour, la.target_overcast, la.target_rain]; var pt: Tokoh = u.pemain.tokoh; var pxf := pt.global_transform; var pv := pt.visible; var hv: bool = u.hud.visible; u.hud.visible = false; _hitam.color.a = 1; _sub.text = ""; _who.text = ""; Sfx.musik(d.get("musik", "")); u.jam_beku = true
	for n: Npc in u.npc.values(): n.tahan += 1; n.visible = false
	for sh: Dictionary in d.adegan:
		if _batal: break
		if sh.has("syarat") and not Game.cek(sh.syarat): continue
		await _adegan(sh, cam, la)
	_sub.text = ""; _who.text = ""; _hitam.color.a = 1; _judul.modulate.a = 0; await get_tree().process_frame
	for n: Npc in u.npc.values(): n.tahan = 0; n.lihat = null; n.ekspresi(""); n.scale = Vector3.ONE; n.kecepatan = 1.0; n.idx = -1; n.tiba = true; n.process_mode = Node.PROCESS_MODE_INHERIT; n.segarkan(Game.S.jam, true)
	pt.global_transform = pxf; pt.model.position = Vector3.ZERO; pt.mendadak(); pt.visible = pv; pt.lihat = null; pt.ekspresi(""); pt.main("idle"); la.hour = Game.S.jam; la.set_weather(simpan[1], simpan[2], true); u.pemain.cam_bebas = bebas; u.pemain.aktif = akt; u.hud.visible = hv; visible = false; jalan = false; u.jam_beku = false; usai.emit()

func _adegan(sh: Dictionary, cam: Camera3D, la: Langit) -> void:
	if sh.has("judul"):
		_hitam.color.a = 1; _sub.text = ""; _who.text = ""; _judul.text = Game.isi(sh.judul); _judul.add_theme_font_size_override("font_size", int(sh.get("besar", 42))); var tw := create_tween(); tw.tween_property(_judul, "modulate:a", 1.0, .9); await _tunggu(sh.get("dur", 4.0)); var tw2 := create_tween(); tw2.tween_property(_judul, "modulate:a", 0.0, .7); await _tunggu(.8); return
	if sh.has("jam"): la.hour = sh.jam; u.dunia.update_lamps(sh.jam, sh.get("cuaca", [0, 0])[0])
	if sh.has("cuaca"): la.set_weather(sh.cuaca[0], sh.cuaca[1], true)
	if sh.has("aktor"):
		for n: Npc in u.npc.values(): n.visible = false; n.tiba = true
		u.pemain.tokoh.visible = false
		for a: Dictionary in sh.aktor:
			var t: Tokoh = u.pemain.tokoh if a.id == "aku" else u.npc[a.id]; t.set_meta("jl", -1); t.process_mode = Node.PROCESS_MODE_INHERIT; t.visible = true; t.global_position = _tempat(a.di); t.global_rotation = Vector3(0, deg_to_rad(a.get("yaw", 0)), 0); t.model.position = Vector3.ZERO; t.mendadak(); t.anim = ""; t.lihat = null; t.ekspresi(a.get("mood", ""))
			if a.has("kursi"): t.duduk(a.anim, a.kursi, true)
			else: t.main(a.get("anim", "idle"))
			if a.has("ke"): _jalan(t, _tempat(a.ke), float(a.get("laju", 1.0)))
			if a.has("lihat"): t.lihat = u.pemain.tokoh if a.lihat is String and a.lihat == "aku" else (u.npc[a.lihat] if a.lihat is String and u.npc.has(a.lihat) else _tempat(a.lihat))
	if sh.has("bunyi"): Sfx.main(sh.bunyi, -4)
	if sh.has("suasana"): Sfx.suasana(sh.suasana)
	var c0 := _v(sh.cam[0]); var c1 := _v(sh.cam[1]) if sh.cam.size() > 1 else c0; var l0 := _v(sh.lihat[0]); var l1 := _v(sh.lihat[1]) if sh.lihat.size() > 1 else l0; var f0: float = sh.get("fov", 45); var f1: float = sh.get("fov2", f0); var dur: float = sh.get("dur", 5.0); var ind := 1.0 if u.dunia.zone_at(c0).get("amb", 1.0) < .7 else 0.0; la.indoor = ind; la.expo = lerpf(1, 1.75, ind); la.apply_now()
	var teks: Array = sh.get("teks", []); var k := -1; var t := 0.0; var fi: float = sh.get("masuk", .5); var fo: float = sh.get("keluar", .4)
	if teks.size() > 0: dur = maxf(dur, teks.size() * 2.0)
	while t < dur and not _batal:
		var x := t / dur; var e := x * x * (3 - 2 * x) if Setelan.v.gerak_kamera else 0.35; cam.global_position = c0.lerp(c1, e); cam.look_at(l0.lerp(l1, e)); cam.fov = lerpf(f0, f1, e); _hitam.color.a = maxf(1 - t / fi if fi > 0 else 0.0, 1 - (dur - t) / fo if fo > 0 else 0.0)
		if teks.size() > 0:
			var j := mini(int(x * teks.size()), teks.size() - 1)
			if j != k: k = j; _baris(teks[j])
		t += get_process_delta_time() * (25.0 if bot else 1.0); await get_tree().process_frame

func _baris(s: String) -> void:
	var i := s.find("|"); var w := s.substr(0, i) if i > 0 else ""; var t := Game.isi(s.substr(i + 1)); _sub.add_theme_font_size_override("font_size", int(25 * Setelan.v.subtitle)); _who.text = "" if w == "" else (str(Game.S.nama) if w == "aku" else Game.NPC.get(w, w)); _sub.text = t; var tk: Tokoh = u.pemain.tokoh if w == "aku" else u.npc.get(w)
	if tk and tk.visible: tk.ucap(t)

func _jalan(t: Tokoh, ke: Vector3, laju: float) -> void:
	var v := t.hips * 1.2 * laju; var asal := t.global_position; t.hadap(ke, .999); var L := asal.distance_to(ke); var s := 0.0; var tanda := Engine.get_process_frames(); var x := v * .6
	t.set_meta("jl", tanda); t.jalan(x)
	while jalan and s < L and t.get_meta("jl") == tanda:
		var d := get_process_delta_time() * (25.0 if bot else 1.0); x = move_toward(x, minf(v, maxf(.4, (L - s) * 2.2)), d * 2.5); s += x * d; t.jalan(x); t.global_position = asal.lerp(ke, minf(s / L, 1)); await get_tree().process_frame
	if jalan and t.get_meta("jl") == tanda: t.diam()

func _tunggu(d: float) -> void:
	var t := 0.0
	while t < d and not _batal: t += get_process_delta_time() * (25.0 if bot else 1.0); await get_tree().process_frame
