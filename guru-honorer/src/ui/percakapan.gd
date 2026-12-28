class_name Percakapan
extends Control
## Menjalankan naskah Dialog: subtitle, pilihan, kamera percakapan, ekspresi, gerak bibir.

signal lanjut
signal pilih(i: int)
var u: Node
var jalan := false
var _nama := Label.new()
var _teks: Label
var _kotak: VBoxContainer
var _ops := VBoxContainer.new()
var _ketik := 0.0
var _penuh := false
var _hint: Label
var _cam_t := Transform3D()
var _cam_f := 40.0
var riwayat: Array = []
var bot := false
var _giliran := 0              # berganti gerak tangan supaya penutur tidak mengulang gerak yang sama

func siapkan(utama: Node) -> void:
	u = utama
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Ui.tema()
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	add_child(Ui.kabut(Vector2(0, 1), Vector2(0, .46), .95))
	_kotak = Ui.vbox(4)
	_kotak.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_kotak.anchor_left = .5
	_kotak.anchor_right = .5
	_kotak.offset_left = -430
	_kotak.offset_right = 430
	_kotak.offset_top = -176
	_kotak.offset_bottom = -40
	_kotak.grow_vertical = GROW_DIRECTION_BEGIN
	_kotak.alignment = BoxContainer.ALIGNMENT_CENTER
	_kotak.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_kotak)
	_nama = Ui.bayangan(Ui.label("", 18, Ui.KUNYIT, "Jakarta-Bold"))
	_kotak.add_child(_nama)
	_teks = Ui.bayangan(Ui.label("", 23, Ui.KERTAS, "Jakarta-Regular", true))
	_teks.custom_minimum_size.y = 74
	_kotak.add_child(_teks)
	_hint = Ui.label("", 14, Ui.REDUP)
	_hint.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = GROW_DIRECTION_BEGIN
	_hint.offset_right = -40
	_hint.offset_left = -40
	_hint.offset_top = -44
	_hint.offset_bottom = -20
	add_child(_hint)
	_ops.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_ops.anchor_left = .5
	_ops.anchor_right = .5
	_ops.offset_left = -430
	_ops.offset_right = 430
	_ops.offset_bottom = -196
	_ops.offset_top = -196
	_ops.grow_vertical = GROW_DIRECTION_BEGIN
	_ops.add_theme_constant_override("separation", 6)
	add_child(_ops)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _maju()

func _unhandled_input(e: InputEvent) -> void:
	if not jalan: return
	if e.is_action_pressed("aksi") or e.is_action_pressed("lompat") or e.is_action_pressed("ui_accept"):
		_maju()
		get_viewport().set_input_as_handled()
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
		if lw is Npc: lw.henti = true; lw.diam()
		_beri_jarak(lw)
		if pt.anim != "sit_write": pt.main("idle")
		if not lw.anim.begins_with("sit"): lw.hadap(pt.global_position)
		lw.lihat = pt; pt.lihat = lw; pt.hadap(lw.global_position); _bingkai(lw, pt, true)
	elif pt.anim == "phone" and pt.visible and not cb:
		u.pemain.cam_bebas = true; _bingkai_telepon(pt)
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
	u.pemain.cam_bebas = cb
	_tampilkan_semua()
	if lw:
		lw.tahan -= 1; lw.lihat = null; pt.lihat = null; lw.ekspresi(""); pt.ekspresi("")
		if lw is Npc: lw.henti = false
		if lw.tahan == 0:
			lw.idx = -1; lw.segarkan(Game.S.jam)
			if lw.tiba: lw._sampai()
	if _tw_wajah: _tw_wajah.kill()
	u.pemain.cam.v_offset = 0.0
	visible = false; jalan = false

func _alamat(to: String, akar: String) -> String: return akar + to if to.begins_with(".") else to

func _kalimat(n: Dictionary, ops: Array, lw: Tokoh) -> String:
	var w: String = n.w; var tk := _tokoh(w); var t := Game.isi(n.t); _nama.text = "" if w == "narasi" else (str(Game.S.nama) if w == "aku" else Game.NPC.get(w, w)); _nama.visible = _nama.text != ""; _teks.text = t; _teks.visible_characters = 0; _penuh = false; _ketik = 0; _hint.text = ""; riwayat.append([_nama.text, t]); if riwayat.size() > 60: riwayat.pop_front()
	if tk:
		tk.ekspresi(n.m)
		tk.ucap(t)
		_gerak_penutur(tk, n.a, t)
		if lw: _bingkai(tk, u.pemain.tokoh if tk == lw else lw, false)
	var pendengar: Tokoh = (u.pemain.tokoh if tk == lw else lw) if lw and tk else null
	var angguk := 34 + absi(hash(t)) % 30 if pendengar and t.length() > 44 else 9999
	Sfx.main("ketik", -20)
	while _teks.visible_characters < t.length():
		_ketik += get_process_delta_time() * 46 * (30.0 if bot else 1.0); _teks.visible_characters = int(_ketik)
		if _ketik > angguk and _ketik < 9000:
			angguk = 9999
			pendengar.main("nod")
		await get_tree().process_frame
	_teks.visible_characters = -1; _penuh = true
	if tk and not tk.anim.begins_with("sit") and tk.anim != "phone": tk.main("idle")
	if ops.is_empty():
		_hint.text = "Ketuk untuk lanjut" if Setelan.sentuh() else "%s / klik untuk lanjut" % Setelan.nama_kunci("aksi")
		if bot: await get_tree().process_frame
		else: await lanjut
		return ""
	var o: Dictionary = await _pilihan(ops); return o.to if o.to != "" else ""

func _gerak_penutur(tk: Tokoh, minta: String, t: String) -> void:
	## Gerak tangan dan kepala menurut isi kalimat. Naskah boleh meminta gerak tertentu lewat kolom gerak.
	var duduk := tk.anim.begins_with("sit")
	var awal := t.to_lower().substr(0, 26)
	if tk.anim == "phone": duduk = true          # tangan tetap memegang ponsel
	if minta != "" and not duduk:
		tk.main(minta, "talk1" if minta in Tokoh.LOOPLESS else "")
		return
	if not duduk:
		_giliran += 1
		tk.main(["talk1", "talk3", "talk2"][_giliran % 3] if t.length() > 24 else "idle")
	if awal.begins_with("tidak") or awal.begins_with("belum") or awal.begins_with("jangan") or awal.begins_with("bukan"): tk.main("geleng")
	elif awal.begins_with("entah") or "tidak tahu" in awal: tk.main("bahu")
	elif awal.begins_with("iya") or awal.begins_with("inggih") or awal.begins_with("baik") or awal.begins_with("siap"): tk.main("nod")

func _pilihan(ops: Array) -> Dictionary:
	Ui.bersih(_ops); _penuh = true
	_naik_wajah(ops.size())
	for i in ops.size():
		var b := _tombol_pilihan(i, Game.isi(ops[i].t))
		_ops.add_child(b)
		Ui.muncul(b, Vector2(0, 10), .2, .05 * i)
		if i == 0 and not Setelan.sentuh(): Ui.fokus(b, .24)
	var k: int = await _bot_pilih(ops) if bot else await pilih
	k = clampi(k, 0, ops.size() - 1); Ui.bersih(_ops); _naik_wajah(0); var o: Dictionary = ops[k]
	if o.e != "": Game.jalankan(o.e)
	return o

var _tw_wajah: Tween
func _naik_wajah(n: int) -> void:
	## daftar jawaban menutup setengah bawah layar; bingkai diturunkan supaya wajah lawan bicara tetap terlihat di atasnya
	if not u.pemain.cam_bebas or u.sesi_aktif: return
	var c: Camera3D = u.pemain.cam
	var v: float = -[0.0, .06, .10, .15, .19][mini(n, 4)]
	if _tw_wajah: _tw_wajah.kill()
	if not Setelan.v.gerak_kamera: c.v_offset = v; return
	_tw_wajah = create_tween()
	_tw_wajah.tween_property(c, "v_offset", v, .35).set_trans(Tween.TRANS_SINE)

func _tombol_pilihan(i: int, t: String) -> Button:
	var b := Ui.opsi(t, func(): pilih.emit(i))
	for k: String in ["normal", "hover", "pressed"]:
		var s := Ui.kotak({"normal": Color(.035, .052, .046, .78), "hover": Color(.10, .13, .12, .90), "pressed": Color(.16, .19, .17, .95)}[k], 12, 12)
		s.content_margin_left = 54
		b.add_theme_stylebox_override(k, s)
	var n := Ui.label(str(i + 1), 17, Ui.KUNYIT, "Jakarta-Bold")
	n.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	n.offset_left = 22
	n.offset_right = 44
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(n)
	return b

func _bot_pilih(ops: Array) -> int: await get_tree().process_frame; return u.bot_pilih(ops) if u.has_method("bot_pilih") else 0

func _bingkai(a: Tokoh, b: Tokoh, potong: bool) -> void:
	## kamera di atas bahu lawan bicara, dengan penghindaran dinding
	var ha := a.kepala(); var hb := b.kepala(); var d := hb - ha; d.y = 0; var L := maxf(d.length(), .01); d /= L; var s := d.cross(Vector3.UP) * (1 if a != u.pemain.tokoh else -1); _muka(a, d); d = _d; s = d.cross(Vector3.UP) * (1 if a != u.pemain.tokoh else -1); var tj := clampf(L * .82, .95, 1.55); var ke := ha + d * tj + s * .52 + Vector3(0, .04, 0)
	var q := PhysicsRayQueryParameters3D.create(ha, ke, 1, [u.pemain.get_rid()]); var h: Dictionary = u.pemain.get_world_3d().direct_space_state.intersect_ray(q)
	if h: ke = ha.lerp(h.position, .82)
	_cam_t = Transform3D(Basis.looking_at((ha - s * .06 + Vector3(0, -.06, 0)) - ke), ke); _cam_f = 40.0; u.pemain.cam.global_transform = _cam_t; u.pemain.cam.fov = _cam_f

var _d := Vector3.ZERO
func _muka(a: Tokoh, d: Vector3) -> void:
	## penutur yang duduk tidak ikut berbalik. Bila kamera akan melihat punggungnya, pindahkan ke sisi depan wajahnya.
	_d = d
	if not a.duduk_kah(): return
	var m := a.global_basis.z.normalized(); var searah := m.dot(d)
	if searah > .12: return
	var samping := d - m * searah
	samping = samping.normalized() if samping.length() > .1 else a.global_basis.x.normalized()
	var baru := (m * .80 + samping * .60).normalized(); var h := a.kepala()
	var q := PhysicsRayQueryParameters3D.create(h, h + baru * 1.1, 1, [u.pemain.get_rid()])
	if u.pemain.get_world_3d().direct_space_state.intersect_ray(q).is_empty(): _d = baru

func _beri_jarak(lw: Tokoh) -> void:
	## dua orang tidak berbicara sambil saling menembus: pemain mundur ke jarak bicara yang wajar
	var p: Pemain = u.pemain
	if p.naik_motor or p.tokoh.duduk_kah(): return
	var v := p.global_position - lw.global_position; v.y = 0
	if v.length() > .86: return
	var arah := v.normalized() if v.length() > .05 else lw.global_basis.z.normalized()
	for k: float in [0.0, .6, -.6, 1.2, -1.2, 1.9, -1.9, PI]:
		var g := lw.global_position + arah.rotated(Vector3.UP, k) * 1.0 - p.global_position; g.y = 0
		if p.test_move(p.global_transform, g): continue
		p.global_position += g
		return

func _bingkai_telepon(pt: Tokoh) -> void:
	## saat menelepon, wajah yang terlihat, bukan punggung
	var h := pt.kepala(); var m := pt.global_basis.z.normalized(); var ruang: PhysicsDirectSpaceState3D = u.pemain.get_world_3d().direct_space_state
	for sudut: float in [.55, -.55, 1.0, -1.0, 1.5, -1.5]:
		var ke := h + m.rotated(Vector3.UP, sudut) * 1.45 + Vector3(0, .05, 0)
		var q := PhysicsRayQueryParameters3D.create(h, ke, 1, [u.pemain.get_rid()])
		if not ruang.intersect_ray(q).is_empty(): continue
		_cam_t = Transform3D(Basis.looking_at(h + Vector3(0, -.12, 0) - ke), ke); u.pemain.cam.global_transform = _cam_t; u.pemain.cam.fov = 42.0
		return

var _tersembunyi: Array = []
func _tampilkan_semua() -> void:
	for n in _tersembunyi: if is_instance_valid(n) and n.model: n.model.visible = true
	_tersembunyi.clear()

func _singkirkan_penghalang() -> void:
	## orang lain yang berdiri di antara kamera dan penutur disembunyikan sebentar
	var c: Vector3 = u.pemain.cam.global_position; var m: Vector3 = -u.pemain.cam.global_basis.z
	for n: Tokoh in u.npc.values():
		if n.model == null: continue
		var v := n.kepala() - c; var maju := v.dot(m); var tepi := (v - m * maju).length()
		var halang: bool = n.tahan == 0 and n.visible and v.length() < 1.5 and maju > -.3 and tepi < .55
		if halang and n.model.visible: n.model.visible = false; _tersembunyi.append(n)
		elif not halang and n in _tersembunyi: n.model.visible = true; _tersembunyi.erase(n)

func _process(d: float) -> void:
	if jalan and u.pemain.cam_bebas and not u.sesi_aktif: _singkirkan_penghalang()
	if jalan and u.pemain.cam_bebas and Setelan.v.gerak_kamera and not u.sesi_aktif: u.pemain.cam.global_position += -u.pemain.cam.global_basis.z * d * .012
