class_name Percakapan
extends Control
## Menjalankan naskah Dialog: subtitle, pilihan, kamera percakapan, ekspresi, gerak bibir.

signal lanjut
signal pilih(i: int)
var u: Node
var jalan := false
var _nama := Label.new()
var _teks: Label
var _kotak: PanelContainer
var _ops := VBoxContainer.new()
var _ketik := 0.0
var _penuh := false
var _hint: Label
var _cam_t := Transform3D()
var _cam_f := 40.0
var riwayat: Array = []
var bot := false

func siapkan(utama: Node) -> void:
	u = utama; set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Ui.tema(); mouse_filter = MOUSE_FILTER_STOP; visible = false
	for a: Array in [[0.0, 0], [1.0, -1]]: var c := ColorRect.new(); c.color = Color(.02, .03, .03, 1); c.mouse_filter = MOUSE_FILTER_IGNORE; add_child(c); c.set_anchors_and_offsets_preset(PRESET_TOP_WIDE if a[1] == 0 else PRESET_BOTTOM_WIDE); c.offset_top = 0 if a[1] == 0 else -44; c.offset_bottom = 44 if a[1] == 0 else 0
	_kotak = Ui.panel(20, Color(.045, .072, .063, .90), 18); _kotak.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); _kotak.anchor_left = .16; _kotak.anchor_right = .84; _kotak.offset_left = 0; _kotak.offset_right = 0; _kotak.offset_top = -190; _kotak.offset_bottom = -58; _kotak.grow_vertical = GROW_DIRECTION_BEGIN; _kotak.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_kotak)
	var v := Ui.vbox(6); _kotak.add_child(v); _nama = Ui.label("", 17, Ui.KUNYIT, "Jakarta-Bold"); v.add_child(_nama); _teks = Ui.label("", 23, Ui.KERTAS, "Jakarta-Regular", true); _teks.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(_teks); _hint = Ui.label("", 14, Ui.REDUP); _hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; v.add_child(_hint)
	_ops.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); _ops.anchor_left = .44; _ops.anchor_right = .92; _ops.offset_left = 0; _ops.offset_right = 0; _ops.offset_bottom = -214; _ops.offset_top = -214; _ops.grow_vertical = GROW_DIRECTION_BEGIN; _ops.add_theme_constant_override("separation", 8); add_child(_ops)

func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _maju()
func _unhandled_input(e: InputEvent) -> void:
	if not jalan: return
	if e.is_action_pressed("aksi") or e.is_action_pressed("lompat") or e.is_action_pressed("ui_accept"): _maju(); get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and e.keycode >= KEY_1 and e.keycode <= KEY_4 and _ops.get_child_count() > e.keycode - KEY_1: pilih.emit(e.keycode - KEY_1)
func _maju() -> void:
	if not _penuh: _ketik = 9999
	elif _ops.get_child_count() == 0: lanjut.emit()

func _tokoh(w: String) -> Tokoh: return u.pemain.tokoh if w == "aku" else u.npc.get(w)

func mulai(id: String, lawan := "") -> void:
	if not Dialog.naskah.has(id): push_error("Naskah tidak ada: " + id); return
	jalan = true; visible = true; _teks.add_theme_font_size_override("font_size", int(23 * Setelan.v.subtitle)); var cb: bool = u.pemain.cam_bebas; var lw: Tokoh = u.npc.get(lawan) if lawan else null; var pt: Tokoh = u.pemain.tokoh
	if lw:
		lw.tahan += 1; u.pemain.cam_bebas = true; pt.visible = true
		if pt.anim != "sit_write": pt.main("idle")
		if not lw.anim.begins_with("sit"): lw.hadap(pt.global_position)
		lw.lihat = pt; pt.lihat = lw; pt.hadap(lw.global_position); _bingkai(lw, pt, true)
	var akar := id.get_slice(".", 0) + "." + id.get_slice(".", 1); var cur: Array = Dialog.naskah[id]; var i := 0; var pagar := 0
	while i < cur.size() and pagar < 400:
		pagar += 1; var n: Dictionary = cur[i]; i += 1
		match n.k:
			"s":
				var ops: Array = []; var j := i
				while j < cur.size() and cur[j].k == "o":
					if cur[j].c == "" or Game.cek(cur[j].c): ops.append(cur[j])
					j += 1
				var to: String = await _kalimat(n, ops, lw)
				i = j
				if to == "selesai": break
				if to != "":
					var t := _alamat(to, akar)
					if not Dialog.naskah.has(t): push_error("Tujuan hilang: " + t); break
					cur = Dialog.naskah[t]; i = 0
			"e": Game.jalankan(n.e)
			"if", "go":
				if n.k == "go" or Game.cek(n.c):
					if n.to == "selesai": break
					var t2 := _alamat(n.to, akar); if not Dialog.naskah.has(t2): push_error("Tujuan hilang: " + t2); break
					akar = t2.get_slice(".", 0) + "." + t2.get_slice(".", 1); cur = Dialog.naskah[t2]; i = 0
	if lw:
		lw.tahan -= 1; lw.lihat = null; pt.lihat = null; lw.ekspresi(""); pt.ekspresi(""); u.pemain.cam_bebas = cb
		if lw.tahan == 0:
			lw.idx = -1; lw.segarkan(Game.S.jam)
			if lw.tiba: lw._sampai()
	visible = false; jalan = false

func _alamat(to: String, akar: String) -> String: return akar + to if to.begins_with(".") else to

func _kalimat(n: Dictionary, ops: Array, lw: Tokoh) -> String:
	var w: String = n.w; var tk := _tokoh(w); var t := Game.isi(n.t); _nama.text = "" if w == "narasi" else (str(Game.S.nama) if w == "aku" else Game.NPC.get(w, w)); _nama.visible = _nama.text != ""; _teks.text = t; _teks.visible_characters = 0; _penuh = false; _ketik = 0; _hint.text = ""; riwayat.append([_nama.text, t]); if riwayat.size() > 60: riwayat.pop_front()
	if tk:
		tk.ekspresi(n.m); tk.ucap(t); if n.a != "" and not tk.anim.begins_with("sit"): tk.main(n.a, "talk1" if n.a in Tokoh.LOOPLESS else "")
		elif not tk.anim.begins_with("sit"): tk.main(["talk1", "talk2"][t.length() % 2] if t.length() > 24 else "idle")
		if lw: _bingkai(tk, u.pemain.tokoh if tk == lw else lw, false)
	Sfx.main("ketik", -20)
	while _teks.visible_characters < t.length():
		_ketik += get_process_delta_time() * 46 * (30.0 if bot else 1.0); _teks.visible_characters = int(_ketik); await get_tree().process_frame
	_teks.visible_characters = -1; _penuh = true
	if tk and not tk.anim.begins_with("sit"): tk.main("idle")
	if ops.is_empty():
		_hint.text = "Ketuk untuk lanjut" if Setelan.sentuh() else "%s / klik untuk lanjut" % Setelan.nama_kunci("aksi")
		if bot: await get_tree().process_frame
		else: await lanjut
		return ""
	var o: Dictionary = await _pilihan(ops); return o.to if o.to != "" else ""

func _pilihan(ops: Array) -> Dictionary:
	Ui.bersih(_ops); _penuh = true
	for i in ops.size():
		var b := Ui.opsi(Game.isi(ops[i].t), func(): pilih.emit(i)); _ops.add_child(b)
		if i == 0 and not Setelan.sentuh(): b.grab_focus.call_deferred()
	var k: int = await _bot_pilih(ops) if bot else await pilih
	k = clampi(k, 0, ops.size() - 1); Ui.bersih(_ops); var o: Dictionary = ops[k]
	if o.e != "": Game.jalankan(o.e)
	return o

func _bot_pilih(ops: Array) -> int: await get_tree().process_frame; return u.bot_pilih(ops) if u.has_method("bot_pilih") else 0

func _bingkai(a: Tokoh, b: Tokoh, potong: bool) -> void:
	## kamera di atas bahu lawan bicara, dengan penghindaran dinding
	var ha := a.kepala(); var hb := b.kepala(); var d := hb - ha; d.y = 0; var L := maxf(d.length(), .01); d /= L; var s := d.cross(Vector3.UP) * (1 if a != u.pemain.tokoh else -1); var tj := clampf(L * .82, .95, 1.55); var ke := ha + d * tj + s * .52 + Vector3(0, .04, 0)
	var q := PhysicsRayQueryParameters3D.create(ha, ke, 1, [u.pemain.get_rid()]); var h: Dictionary = u.pemain.get_world_3d().direct_space_state.intersect_ray(q)
	if h: ke = ha.lerp(h.position, .82)
	_cam_t = Transform3D(Basis.looking_at((ha - s * .06 + Vector3(0, -.06, 0)) - ke), ke); _cam_f = 40.0; u.pemain.cam.global_transform = _cam_t; u.pemain.cam.fov = _cam_f

func _process(d: float) -> void:
	if jalan and u.pemain.cam_bebas and Setelan.v.gerak_kamera and not u.sesi_aktif: u.pemain.cam.global_position += -u.pemain.cam.global_basis.z * d * .012
