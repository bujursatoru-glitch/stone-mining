class_name Ponsel
extends Control
## Ponsel dalam game: layar utama berisi aplikasi pesan, jadwal, uang, tugas, sekolah, murid, peta, dan tas.

signal tutup
signal tunggu(jam: float)
const APL := [["pesan", "Pesan", "4e9f74"], ["kalender", "Jadwal", "d9664f"], ["uang", "Uang", "c78a2c"], ["tugas", "Tugas", "4b86b4"], ["sekolah", "Sekolah", "8a6bb0"], ["murid", "Murid", "3f9a9a"], ["peta", "Peta", "6b8f3c"], ["tas", "Tas", "a5654b"]]
const LEBAR := 440
var u: Node
var tab := -1                  # -1 = layar utama ponsel
var _bodi: PanelContainer
var _layar: Control

func siapkan(utama: Node) -> void:
	u = utama
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Ui.tema()
	mouse_filter = MOUSE_FILTER_STOP
	visible = false

func buka(t := -1) -> void:
	visible = true
	tab = t
	Ui.bersih(self)
	var bg := ColorRect.new()
	bg.color = Color(.02, .035, .03, .38)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: tutup_layar())
	add_child(bg)
	Ui.muncul(bg, Vector2.ZERO, .15)
	_bodi = PanelContainer.new()
	var sb := Ui.kotak(Color("07090a"), 40, 9, Color(1, 1, 1, .20), 2)
	sb.shadow_size = 22
	sb.shadow_color = Color(0, 0, 0, .42)
	_bodi.add_theme_stylebox_override("panel", sb)
	_bodi.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	_bodi.offset_left = -LEBAR - 48
	_bodi.offset_right = -48
	_bodi.offset_top = 14
	_bodi.offset_bottom = -14
	add_child(_bodi)
	Ui.muncul(_bodi, Vector2(0, 60), .24)
	_gambar()

func tutup_layar() -> void:
	if not visible: return
	visible = false
	Ui.bersih(self)
	tutup.emit()

func kembali() -> void:
	## tombol kembali Android: dari aplikasi ke layar utama, dari layar utama menutup ponsel
	if tab >= 0: _ke(-1)
	else: tutup_layar()

func _input(e: InputEvent) -> void:
	if not visible or not (e.is_action_pressed("jeda") or e.is_action_pressed("hp")): return
	get_viewport().set_input_as_handled()
	if tab >= 0 and e.is_action_pressed("jeda"): _ke(-1)
	else: tutup_layar()

func _ke(i: int) -> void:
	Sfx.main("klik", -8)
	if i >= 6:
		tutup_layar()
		u.buka_halaman(APL[i][0])
		return
	tab = i
	_gambar()

func _gambar() -> void:
	Ui.bersih(_bodi)
	_layar = PanelContainer.new()
	_layar.clip_children = CLIP_CHILDREN_AND_DRAW
	_layar.add_theme_stylebox_override("panel", Ui.kotak(Color("131c1a"), 32))
	_bodi.add_child(_layar)
	if tab < 0 and ResourceLoader.exists("res://assets/ui/muat.jpg"):
		var g := TextureRect.new()
		g.texture = load("res://assets/ui/muat.jpg")
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		g.modulate = Color(.42, .47, .46)
		_layar.add_child(g)
	var m := MarginContainer.new()
	for k: String in ["left", "right"]: m.add_theme_constant_override("margin_" + k, 20)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 8)
	_layar.add_child(m)
	var v := Ui.vbox(10)
	m.add_child(v)
	var h := Ui.hbox(8)
	v.add_child(h)
	h.add_child(Ui.isi(Ui.label(Game.jam_teks(), 15, Ui.KERTAS, "Jakarta-Bold")))
	h.add_child(Ui.label(["4G", "H+"][absi(int(u.pemain.global_position.x / 60.0)) % 2], 13, Ui.REDUP, "Jakarta-SemiBold"))
	h.add_child(Ui.label("%d%%" % int(clampf(100 - (Game.S.jam - 5.5) * 5, 12, 100)), 13, Ui.REDUP, "Jakarta-SemiBold"))
	if tab < 0: _beranda(v)
	else:
		var j := Ui.hbox(10)
		v.add_child(j)
		j.add_child(Ui.tombol_ikon("kiri", _ke.bind(-1), 44))
		var t := Ui.judul(APL[tab][1], 27)
		t.size_flags_vertical = SIZE_SHRINK_CENTER
		j.add_child(t)
		var b := Ui.vbox(9)
		v.add_child(Ui.gulir(b))
		[_pesan, _jadwal, _uang, _tugas, _sekolah, _murid][tab].call(b)
		Ui.muncul(b, Vector2(24, 0), .18)
	# garis beranda: ketuk untuk kembali ke layar utama atau menutup ponsel
	var gb := Button.new()
	gb.custom_minimum_size.y = 44
	gb.focus_mode = FOCUS_NONE
	for k: String in ["normal", "hover", "pressed"]: gb.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	var gr := Panel.new()
	gr.add_theme_stylebox_override("panel", Ui.kotak(Color(1, 1, 1, .55), 3))
	gr.mouse_filter = MOUSE_FILTER_IGNORE
	gr.set_anchors_and_offsets_preset(PRESET_CENTER)
	gr.offset_left = -62
	gr.offset_right = 62
	gr.offset_top = -2
	gr.offset_bottom = 3
	gb.add_child(gr)
	gb.pressed.connect((func(): if tab < 0: tutup_layar() else: _ke(-1)), CONNECT_DEFERRED)
	v.add_child(gb)

func _beranda(v: VBoxContainer) -> void:
	v.add_child(Ui.isi(Control.new(), true, true))
	var j := Ui.label(Game.jam_teks(), 76, Ui.KERTAS, "Lora-SemiBold")
	j.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(j)
	var hr := Ui.label("%s, hari ke-%d" % [Game.nama_hari(), Game.S.hari], 17, Color(Ui.KERTAS, .85), "Jakarta-SemiBold")
	hr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hr)
	v.add_child(Ui.isi(Control.new(), true, true))
	var tj := Game.tujuan()
	if tj:
		var p := Ui.panel(14, Color(.03, .05, .045, .66), 16)
		var w := Ui.vbox(2)
		p.add_child(w)
		w.add_child(Ui.label(tj.judul, 14, Ui.KUNYIT, "Jakarta-SemiBold"))
		w.add_child(Ui.label(tj.teks, 17, Ui.KERTAS, "Jakarta-SemiBold", true))
		v.add_child(p)
	v.add_child(Ui.jarak(8))
	var g := Ui.grid(4, 6)
	v.add_child(g)
	var baru := (Game.S.pesan as Array).filter(func(x): return not x.b).size()
	for i in APL.size():
		var c := Ui.vbox(4)
		g.add_child(Ui.isi(c))
		var b := Button.new()
		b.custom_minimum_size = Vector2(66, 66)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		for k: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, Ui.kotak(Color(APL[i][2]).lightened(.12 if k == "hover" else 0.0), 19))
		b.add_theme_stylebox_override("focus", Ui.kotak(Color.TRANSPARENT, 19, 0, Ui.KERTAS, 2))
		var ik := Ui.Ikon.new(APL[i][0], 32, Color.WHITE)
		ik.position = Vector2(17, 17)
		b.add_child(ik)
		if i == 0 and baru > 0:
			var bd := Ui.label(str(baru), 13, Color.WHITE, "Jakarta-Bold")
			bd.add_theme_stylebox_override("normal", Ui.kotak(Color("d8432f"), 11))
			bd.custom_minimum_size = Vector2(22, 22)
			bd.position = Vector2(49, -6)
			bd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			bd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			b.add_child(bd)
		b.pressed.connect(_ke.bind(i), CONNECT_DEFERRED)
		c.add_child(b)
		var l := Ui.label(APL[i][1], 14, Ui.KERTAS, "Jakarta-SemiBold")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
	v.add_child(Ui.jarak(6))

func _kartu(b: Control, j: String, t: String, k := "", w := Ui.KERTAS) -> VBoxContainer:
	var p := Ui.panel(13, Color(1, 1, 1, .055), 14); var v := Ui.vbox(4); p.add_child(v); var h := Ui.hbox(); v.add_child(h); h.add_child(Ui.isi(Ui.label(j, 18, w, "Jakarta-SemiBold", true))); if k: h.add_child(Ui.label(k, 15, Ui.REDUP))
	if t: v.add_child(Ui.label(t, 16, Ui.REDUP, "Jakarta-Regular", true))
	b.add_child(p); return v

func _pesan(b: Control) -> void:
	if Game.S.pesan.is_empty(): b.add_child(Ui.mini("Belum ada pesan."))
	for i in range(Game.S.pesan.size() - 1, -1, -1): var m: Dictionary = Game.S.pesan[i]; _kartu(b, Game.NPC.get(m.d, m.d), m.t, "Hari %d, %s" % [m.h, Game.jam_teks(m.j)], Ui.KERTAS if m.b else Ui.KUNYIT); m.b = true
	b.add_child(Ui.label("Kontak", 18, Ui.KUNYIT, "Jakarta-Bold"))
	if Game.S.rel.is_empty():
		b.add_child(Ui.mini("Nomor rekan kerja akan muncul setelah kamu berkenalan."))
	for k in ["syahrani", "ratna", "bayu", "lestari", "imah", "karim"]: if Game.S.rel.has(k): var v := _kartu(b, Game.NPC[k], {"syahrani": "Kepala sekolah", "ratna": "Guru senior, kurikulum", "bayu": "Guru PJOK honorer", "lestari": "Tata usaha", "imah": "Pemilik warung", "karim": "Ayah Rangga, nelayan sungai"}[k]); v.add_child(Ui.bar(Game.rel(k), Ui.hijau(), 100, 7))

func _jadwal(b: Control) -> void:
	for x in [["07.30 – 08.50", "Mengajar %s, VIII-B" % Game.mapel(), 7.5], ["09.30 – 10.00", "Istirahat di kantin dan halaman", 9.5], ["12.40", "Murid pulang", 12.67], ["14.00", "Ruang guru dan Tata Usaha tutup", 14.0], ["18.10", "Matahari terbenam", 18.17]]: _kartu(b, x[1], "", x[0], Ui.REDUP if Game.S.jam > x[2] else Ui.KERTAS)
	b.add_child(Ui.label("Tunggu sampai", 18, Ui.KUNYIT, "Jakarta-Bold")); var g := Ui.grid(3, 8); b.add_child(g)
	for j: float in [7.25, 9.5, 12.0, 15.0, 17.3, 19.5]: var t := Ui.tombol(Game.jam_teks(j), func(): tutup_layar(); tunggu.emit(j)); t.disabled = Game.S.jam >= j - .02; g.add_child(Ui.isi(t))
	b.add_child(Ui.mini("Waktu dipercepat; orang-orang tetap mengikuti jadwalnya."))

func _uang(b: Control) -> void:
	_kartu(b, Game.rp(Game.S.uang), "Uang di dompet", "", Ui.KUNYIT); _kartu(b, Game.rp(int(Game.S.honor.tertunda)), "Honor tercatat, belum dibayar. Sudah diterima %s." % Game.rp(int(Game.S.honor.diterima)))
	var tg := u.meja.daftar_tagihan() as Array; if tg: b.add_child(Ui.label("Tagihan", 18, Ui.KUNYIT, "Jakarta-Bold")); for t in tg: _kartu(b, t.n, t.k, Game.rp(t.h))
	b.add_child(Ui.label("Catatan", 18, Ui.KUNYIT, "Jakarta-Bold")); for i in range(Game.S.buku.size() - 1, maxi(-1, Game.S.buku.size() - 25), -1): var r: Array = Game.S.buku[i]; var h := Ui.hbox(); h.add_child(Ui.isi(Ui.label("%s" % r[3], 16, Ui.KERTAS, "Jakarta-Regular", true))); h.add_child(Ui.label("Hari %d" % int(r[0]), 14, Ui.REDUP)); h.add_child(Ui.label(("+" if r[2] > 0 else "") + Game.rp(int(r[2])), 16, Ui.hijau() if r[2] > 0 else Ui.merah(), "Jakarta-SemiBold")); b.add_child(h)

func _tugas(b: Control) -> void:
	for id: String in Game.S.misi:
		var m: Dictionary = Game.S.misi[id]; var d: Dictionary = Game.misi_def[id]; if m.selesai: continue
		var v := _kartu(b, d.judul, Game.isi(d.tahap[int(m.tahap)].t), "Utama" if d.get("utama", false) else "Sampingan", Ui.KUNYIT if Game.S.aktif == id else Ui.KERTAS)
		if Game.S.aktif != id: var t := Ui.tombol("Lacak tugas ini", func(): Game.S.aktif = id; Game.misi_berubah.emit(); _gambar()); t.custom_minimum_size.y = 42; v.add_child(t)
	var sl: Array = Game.S.misi.keys().filter(func(k): return Game.S.misi[k].selesai)
	if sl: b.add_child(Ui.label("Selesai", 18, Ui.KUNYIT, "Jakarta-Bold")); for k in sl: _kartu(b, Game.misi_def[k].judul, "", "", Ui.REDUP)

func _sekolah(b: Control) -> void:
	_kartu(b, "SMP7", "Sekolah rekaan di Desa Sotek. Tiga ruang kelas, satu laboratorium yang terkunci, dan satu petak plafon yang hilang di VIII-B.")
	for x in [["Kemampuan mengajar", "mengajar"], ["Reputasi profesional", "reputasi"]]: var v := _kartu(b, x[0], "", "%d" % int(Game.S[x[1]])); v.add_child(Ui.bar(Game.S[x[1]], Ui.KUNYIT, 100, 7))
	b.add_child(Ui.label("Jurnal mengajar", 18, Ui.KUNYIT, "Jakarta-Bold")); if Game.S.jurnal.is_empty(): b.add_child(Ui.mini("Belum ada jurnal."))
	for i in range(Game.S.jurnal.size() - 1, -1, -1): var j: Dictionary = Game.S.jurnal[i]; _kartu(b, j.topik, j.catatan + "\nHadir %d, izin %d, alpa %d. Metode %s." % [j.hadir, j.izin, j.alpa, j.metode], "Hari %d" % j.hari)

func _murid(b: Control) -> void:
	for id: String in Game.MURID:
		var m: Dictionary = Game.S.murid[id]; var ct := ""; for c in m.catatan: ct += "\nHari %d: %s" % [int(c[0]), c[1]]
		var v := _kartu(b, Game.NPC[id], m.sifat + ct, "Hadir %d, tidak %d" % [m.hadir, m.absen]); var g := Ui.grid(2, 8); v.add_child(g)
		for x in [["Paham", m.paham, Ui.KUNYIT], ["Minat", m.minat, Ui.hijau()]]: g.add_child(Ui.label(x[0], 14, Ui.REDUP)); g.add_child(Ui.isi(Ui.bar(x[1], x[2], 100, 7)))
