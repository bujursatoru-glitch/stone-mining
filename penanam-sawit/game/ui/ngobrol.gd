class_name Ngobrol
extends Control
## Mengobrol bebas dengan warga: pemain mengetik atau memakai contoh pertanyaan, warga berpikir sebentar lalu menjawab dengan raut dan gerak badan.

const LEBAR := 600.0
const TINGGI := 262.0
const MAKS := 40

var ui: Antarmuka
var id := ""
var n: Warga
var c: Dictionary
var log_: Array = []               ## [siapa, teks]; siapa "" pemain, "+" keterangan
var _panel := PanelContainer.new()
var _wajah: TextureRect
var _badan: Badannya
var _suasana: HBoxContainer
var _ikatan: Control
var _daftar: VBoxContainer
var _gulung: ScrollContainer
var _saran: HBoxContainer
var _tulis: LineEdit
var _antre: Array = []             ## kalimat warga yang belum keluar
var _pikir := 0.0
var _titik: Control
var _ketik: Label
var _huruf := 0.0
var _blip := 0.0
var _akhir := false
var _jawaban := {}


func _init(u: Antarmuka, id_: String) -> void:
	ui = u
	id = id_
	n = ui.world.penduduk.per_id.get(id)
	c = Bicara.konteks(func(x: String) -> String:
		var o: Warga = ui.world.penduduk.per_id.get(x)
		return o.nama_tempat() if o != null else "")


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", Kit.box("panel", [12], [11, 11, 11, 10]))
	add_child(_panel)
	var h := Kit.row(9)
	_panel.add_child(h)
	var d := Db.orang(id)
	var kiri := Kit.col(3)
	kiri.custom_minimum_size.x = 104
	kiri.size_flags_horizontal = SIZE_SHRINK_BEGIN
	h.add_child(kiri)
	if Art.has("potret/%s/biasa" % Db.rupa(id)):
		var f := PanelContainer.new()
		f.add_theme_stylebox_override("panel", Kit.box("bingkai", [4], [3]))
		f.size_flags_horizontal = SIZE_SHRINK_CENTER
		_wajah = Kit.picture("potret/%s/%s" % [Db.rupa(id), Sapaan.raut(Game.sim.s, id)], 1.0)
		f.add_child(_wajah)
		kiri.add_child(f)
	_badan = Badannya.new(Db.rupa(id))
	_badan.size_flags_vertical = SIZE_EXPAND_FILL
	kiri.add_child(_badan)
	_suasana = Kit.row(3)
	_suasana.alignment = BoxContainer.ALIGNMENT_CENTER
	kiri.add_child(_suasana)
	var v := Kit.col(5)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(v)
	var atas := Kit.row(6)
	v.add_child(atas)
	var nm := Kit.title(d.get("nama", ""), 16, Kit.INK)
	atas.add_child(nm)
	var jb := Kit.label(NpcLogic.jabatan(d), 11, Kit.SOFT)
	jb.size_flags_horizontal = SIZE_EXPAND_FILL
	jb.clip_text = true
	jb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	atas.add_child(jb)
	_ikatan = Kit.row(4)
	atas.add_child(_ikatan)
	var tutup := Kit.button(Db.t("Dadah"), pamit, "Krem", "keluar")
	tutup.name = "dadah"
	atas.add_child(tutup)
	var papan := PanelContainer.new()
	papan.add_theme_stylebox_override("panel", Ponsel._gaya(Color("e9dcb8"), 6, 1, Color("c3ac78"), 5))
	papan.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(papan)
	_gulung = ScrollContainer.new()
	_gulung.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	papan.add_child(_gulung)
	_daftar = Kit.col(4)
	_daftar.size_flags_horizontal = SIZE_EXPAND_FILL
	_gulung.add_child(_daftar)
	var gs := ScrollContainer.new()
	gs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	gs.follow_focus = true
	gs.custom_minimum_size.y = 32
	v.add_child(gs)
	_saran = Kit.row(4)
	gs.add_child(_saran)
	var b := Kit.row(5)
	v.add_child(b)
	_tulis = LineEdit.new()
	_tulis.placeholder_text = Db.t("Ketik apa saja...")
	_tulis.max_length = 120
	_tulis.custom_minimum_size.y = 32
	_tulis.size_flags_horizontal = SIZE_EXPAND_FILL
	_tulis.text_submitted.connect(func(t): kirim(t))
	b.add_child(_tulis)
	b.add_child(Kit.button(Db.t("Kirim"), func(): kirim(_tulis.text), "Hijau", "bicara"))
	resized.connect(_fit)
	_fit.call_deferred()
	_segarkan()
	_terima(Bicara.mulai(Game.sim, id, c), 0.25)


func _fit() -> void:
	_panel.custom_minimum_size = Vector2(minf(LEBAR, size.x - 12), minf(TINGGI, size.y - 14))
	_panel.reset_size()
	_panel.position = Vector2((size.x - _panel.size.x) * 0.5, size.y - _panel.size.y - 7).round()


func grab_first() -> void:
	if _tulis != null and not Settings.use_touch(): _tulis.grab_focus()


# ---------------------------------------------------------------- giliran bicara
## `maksud` kalimat Indonesia di balik contoh pertanyaan, supaya tetap dimengerti dalam bahasa lain.
func kirim(t: String, maksud := "") -> void:
	t = t.strip_edges()
	if t == "" or _akhir: return
	if Settings.use_touch(): ui.tutup_ketik()
	_tulis.text = ""
	_habiskan()
	_balon("", t)
	Sfx.play("ketik", 0.8)
	_terima(Bicara.jawab(Game.sim, id, maksud if maksud != "" else t, c))
	grab_first()


func _pilih(teks: String, kunci: String) -> void:
	_habiskan()
	_balon("", teks)
	Sfx.play("klik", 0.6)
	_terima(Bicara.pilih(Game.sim, id, kunci, c))


## Jawaban datang sesudah jeda berpikir. Yang kaget menjawab cepat, yang harus mengingat lebih lama.
func _terima(r: Dictionary, jeda := -1.0) -> void:
	_jawaban = r
	_akhir = r.akhir
	_antre = r.teks.duplicate()
	_pikir = jeda if jeda >= 0.0 else clampf(0.35 + (r.teks[0] as String).length() * 0.006, 0.4, 1.1) * (0.6 if r.raut in ["marah", "kaget"] else 1.0)
	_badan.peragakan("diam")
	_titik = _balon_titik()
	for x in _saran.get_children():
		_saran.remove_child(x)
		x.queue_free()


func _process(delta: float) -> void:
	if _pikir > 0.0:
		_pikir -= delta
		if _pikir <= 0.0: _ucapkan()
	elif _ketik != null:
		_huruf += delta * 58.0
		_blip -= delta
		if _blip <= 0.0:
			_blip = 0.08
			Sfx.play("ketik", 0.25, 0.2)
		_ketik.visible_characters = mini(_ketik.text.length(), int(_huruf))
		if _ketik.visible_characters >= _ketik.text.length():
			_ketik.visible_characters = -1
			_ketik = null
			if _antre.is_empty(): _usai()
			else:
				_pikir = 0.45
				_titik = _balon_titik()


func _ucapkan() -> void:
	if _titik != null:
		_daftar.remove_child(_titik)
		_titik.queue_free()
		_titik = null
	if _antre.is_empty():
		_usai()
		return
	var awal: bool = _antre.size() == _jawaban.teks.size()
	if awal:
		_raut(_jawaban.raut)
		_badan.peragakan(n.bisa(_jawaban.gerak) if n != null else _jawaban.gerak)
		if _jawaban.gerak == "tawa": Sfx.play("tawa", 0.4)
		if _jawaban.emot != "": _badan.emot(_jawaban.emot)
		if _jawaban.has("dapat"):
			_keterangan(_jawaban.dapat)
			Sfx.play("hati", 0.6)
	_ketik = _balon(id, _antre.pop_front())
	_ketik.visible_characters = 0
	_huruf = 0.0


## Pemain tidak menunggu ketikan selesai: sisa kalimat langsung ditampilkan.
func _habiskan() -> void:
	if _titik != null:
		_daftar.remove_child(_titik)
		_titik.queue_free()
		_titik = null
	if _ketik != null: _ketik.visible_characters = -1
	_ketik = null
	for t in _antre: _balon(id, t)
	_antre.clear()
	_pikir = 0.0


func _usai() -> void:
	_segarkan()
	_ke_bawah()
	if _akhir:
		_saran.add_child(Kit.button(Db.t("Selesai"), close, "Hijau", "keluar"))
		_tulis.editable = false
		return
	for o in _jawaban.get("opsi", []): _saran.add_child(_cip(o[0], _pilih.bind(o[0], o[1]), "Emas"))
	for a in _jawaban.get("aksi", []): _saran.add_child(_cip(a[0], _aksi.bind(a), "Hijau"))
	if _jawaban.get("opsi", []).is_empty() and c.tunggu.is_empty():
		for t in Bicara.saran(Game.sim.s, id, c): _saran.add_child(_cip(t[0], kirim.bind(t[0], t[1]), "Krem"))


func _cip(t: String, cb: Callable, gaya: String) -> Button:
	var b := Kit.button(t, cb, gaya)
	b.add_theme_font_size_override("font_size", Kit.big(12))
	b.custom_minimum_size.y = 28
	return b


func _aksi(a: Array) -> void:
	var s := Game.sim.s
	match a[1]:
		"tandai":
			s.penanda = a[2]
			ui.toast(Db.t("Sudah ditandai di peta"), "peta")
			Sfx.play("betul", 0.5)
			for b in _saran.get_children(): if b is Button and b.text == a[0]: b.disabled = true
		"janji":
			var r := Hp.ajak(Game.sim, id, a[2])
			_habiskan()
			var x := Bicara._hasil([r.teks], "senang" if r.ok else "biasa", "lambai" if r.ok else "bicara")
			x.niat = "ajak"
			_terima(x)
		"kerja":
			close()
			Sapaan.tawaran(ui, Kerja.def(a[2]))
		"temani":
			close()
			if n == null or not ui.world.drama.temani(n): ui.toast(Db.t("Ia belum bisa ikut sekarang"), "seru")


func pamit() -> void:
	if not _akhir and log_.size() > 3 and n != null:
		ui.world.penduduk.balon.ucap(n, Bicara._isi(Game.sim.s, id, c, Bicara._dari(Game.sim.s, id, c, "pamit")), 2.4)
	close()


func close() -> void:
	if ui.tutup_ketik() and Settings.use_touch(): return
	if n != null and not n.terpaku():
		n.set_anim("diam")
		if _akhir and _jawaban.get("raut", "") == "marah": n.aksi("marah", 1.6)
	ui.closed(self)


func _unhandled_input(e: InputEvent) -> void:
	if ui.stack.is_empty() or ui.stack[-1] != self: return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ENTER and not _tulis.has_focus():
		get_viewport().set_input_as_handled()
		_tulis.grab_focus()


# ---------------------------------------------------------------- tampilan
func _raut(r: String) -> void:
	if _wajah != null and Art.has("potret/%s/%s" % [Db.rupa(id), r]): _wajah.texture = Art.tex("potret/%s/%s" % [Db.rupa(id), r])


func _segarkan() -> void:
	var s := Game.sim.s
	for x in _suasana.get_children() + _ikatan.get_children():
		x.get_parent().remove_child(x)
		x.queue_free()
	var h := Batin.suasana(s, id)
	_suasana.add_child(Kit.icon(h[1], 0.7))
	_suasana.add_child(Kit.label(h[0], 10, Kit.SOFT))
	_ikatan.add_child(Kit.icon("hati", 0.7))
	_ikatan.add_child(Kit.bar(Hubungan.teman(s, id), 100, "merah", 50, 9))


func _balon(siapa: String, t: String) -> Label:
	var kanan := siapa == ""
	log_.append([siapa, t])
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ponsel._gaya(Color("cfe3bd") if kanan else Color("fffaf0"), 8, 1, Color("a9c190") if kanan else Color("d8c8a2"), 5))
	p.size_flags_horizontal = SIZE_SHRINK_END if kanan else SIZE_SHRINK_BEGIN
	p.mouse_filter = MOUSE_FILTER_PASS
	var l := Kit.label(t, 13, Kit.INK, true)
	l.custom_minimum_size.x = minf(390.0, l.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.big(13)).x + 6.0)
	p.add_child(l)
	_tambah(p)
	return l


func _keterangan(t: String) -> void:
	log_.append(["+", t])
	var l := Kit.strong(t, 12, Kit.GREEN)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tambah(l)


func _balon_titik() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ponsel._gaya(Color("fffaf0"), 8, 1, Color("d8c8a2"), 5))
	p.size_flags_horizontal = SIZE_SHRINK_BEGIN
	p.add_child(Titik.new())
	_tambah(p)
	return p


func _tambah(x: Control) -> void:
	_daftar.add_child(x)
	while _daftar.get_child_count() > MAKS:
		var a := _daftar.get_child(0)
		_daftar.remove_child(a)
		a.queue_free()
	_ke_bawah.call_deferred()


func _ke_bawah() -> void:
	for i in 2: await get_tree().process_frame
	if is_instance_valid(_gulung): _gulung.scroll_vertical = 1 << 20


## Tiga titik yang naik turun selama warga berpikir.
class Titik extends Control:
	var t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(30, 14)

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		for i in 3:
			draw_circle(Vector2(6 + i * 9, 8 - maxf(0.0, sin(t * 7.0 - i * 0.9)) * 4.0), 2.4, Color("8a7a58"))


## Badan warga yang ikut bergerak selama mengobrol.
class Badannya extends Control:
	var who := ""
	var gerak := "diam"
	var t := 0.0
	var sisa := 0.0
	var _emot := ""
	var _emot_t := 9.0

	func _init(w: String) -> void:
		who = w
		custom_minimum_size = Vector2(88, 76)
		clip_contents = true
		mouse_filter = MOUSE_FILTER_IGNORE

	func peragakan(a: String) -> void:
		if a != "diam" and not Art.has("%s/%s/d/0" % [who, a]) and not Art.has("%s/%s/s/0" % [who, a]): a = "bicara" if Art.has(who + "/bicara/d/0") else "diam"
		gerak = a
		t = 0.0
		sisa = 2.4

	func emot(i: String) -> void:
		_emot = i
		_emot_t = 0.0

	func _process(delta: float) -> void:
		t += delta
		_emot_t += delta
		sisa -= delta
		if sisa <= 0.0 and gerak != "diam":
			gerak = "diam"
			t = 0.0
		queue_redraw()

	func _draw() -> void:
		var kaki := Vector2(size.x * 0.5, size.y - 9.0).round()
		draw_set_transform(kaki, 0.0, Vector2(1.0, 0.34))
		draw_circle(Vector2.ZERO, 30.0, Color(0.16, 0.1, 0.06, 0.16))
		draw_circle(Vector2.ZERO, 23.0, Color(0.16, 0.1, 0.06, 0.2))
		draw_set_transform(kaki, 0.0, Vector2(2, 2) if size.y >= 118.0 else Vector2.ONE)
		for a in [gerak, "diam"]:
			var ada := false
			for d in ["d", "s"]:
				var f := Art.frames("%s/%s/%s" % [who, a, d])
				if f > 0:
					var g := "%s/%s/%s/%d" % [who, a, d, int(t * Orang.LAJU.get(a, 6.0)) % f]
					var r := Art.rect(g)
					draw_texture_rect_region(Art.sheet(g), Rect2(Art.offset(g), r.size), r)
					ada = true
					break
			if ada: break
		draw_set_transform(Vector2.ZERO)
		if _emot != "" and _emot_t < 2.2 and Art.has("ikon/" + _emot):
			var naik := minf(1.0, _emot_t * 5.0)
			draw_texture(Art.icon(_emot), Vector2(size.x * 0.5 + 12, 4.0 + 8.0 * (1.0 - naik)), Color(1, 1, 1, clampf((2.2 - _emot_t) * 3.0, 0.0, 1.0)))
