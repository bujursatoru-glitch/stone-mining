class_name Ponsel
extends Control
## Ponsel dalam game: pesan, jadwal, uang, tugas, sekolah, murid.

signal tutup
signal tunggu(jam: float)
var u: Node
var tab := 0
const TAB := [["pesan", "Pesan"], ["kalender", "Jadwal"], ["uang", "Uang"], ["tugas", "Tugas"], ["sekolah", "Sekolah"], ["murid", "Murid"]]

func siapkan(utama: Node) -> void: u = utama; set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Ui.tema(); mouse_filter = MOUSE_FILTER_STOP; visible = false
func buka(t := -1) -> void:
	visible = true
	if t >= 0: tab = t
	_gambar()
func _input(e: InputEvent) -> void: if visible and (e.is_action_pressed("jeda") or e.is_action_pressed("hp")): get_viewport().set_input_as_handled(); visible = false; tutup.emit()

func _gambar() -> void:
	Ui.bersih(self); var bg := ColorRect.new(); bg.color = Color(.02, .035, .03, .45); bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT); bg.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: visible = false; tutup.emit()); add_child(bg)
	var bz := PanelContainer.new(); var sb := Ui.kotak(Color("0b0f0e"), 34, 12, Color(1, 1, 1, .18), 2); sb.shadow_size = 18; sb.shadow_color = Color(0, 0, 0, .45); bz.add_theme_stylebox_override("panel", sb); bz.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE); bz.offset_left = -520; bz.offset_right = -28; bz.offset_top = 14; bz.offset_bottom = -14; add_child(bz)
	var ly := PanelContainer.new(); ly.add_theme_stylebox_override("panel", Ui.kotak(Color("16211e"), 24, 16)); bz.add_child(ly); var v := Ui.vbox(10); ly.add_child(v); var h := Ui.hbox(); v.add_child(h); h.add_child(Ui.isi(Ui.label(Game.jam_teks(), 17, Ui.REDUP, "Jakarta-SemiBold"))); h.add_child(Ui.label("%s, hari ke-%d" % [Game.nama_hari(), Game.S.hari], 15, Ui.REDUP)); var x := Ui.tombol("Tutup", func(): visible = false; tutup.emit()); x.custom_minimum_size.y = 38; h.add_child(x)
	v.add_child(Ui.judul(TAB[tab][1], 28)); var b := Ui.vbox(9); v.add_child(Ui.gulir(b)); [_pesan, _jadwal, _uang, _tugas, _sekolah, _murid][tab].call(b)
	var bar := Ui.hbox(4); v.add_child(bar)
	for i in TAB.size(): var t := Button.new(); t.custom_minimum_size = Vector2(0, 58); Ui.isi(t); var c := Ui.KUNYIT if i == tab else Ui.REDUP; var ik := Ui.Ikon.new(TAB[i][0], 24, c); t.add_child(ik); ik.set_anchors_and_offsets_preset(PRESET_CENTER_TOP); ik.offset_left = -12; ik.offset_top = 8; var l := Ui.label(TAB[i][1], 12, c, "Jakarta-SemiBold"); l.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); l.offset_top = -22; l.offset_bottom = -4; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.add_child(l); t.pressed.connect(func(): tab = i; Sfx.main("klik", -8); _gambar()); bar.add_child(t)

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
	for j: float in [7.25, 9.5, 12.0, 15.0, 17.3, 19.5]: var t := Ui.tombol(Game.jam_teks(j), func(): visible = false; tutup.emit(); tunggu.emit(j)); t.disabled = Game.S.jam >= j - .02; g.add_child(Ui.isi(t))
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
	_kartu(b, "SMP Cahaya Rimba", "Sekolah fiktif di Sotek. Tiga ruang kelas, satu laboratorium yang terkunci, dan satu petak plafon yang hilang di VIII-B.")
	for x in [["Kemampuan mengajar", "mengajar"], ["Reputasi profesional", "reputasi"]]: var v := _kartu(b, x[0], "", "%d" % int(Game.S[x[1]])); v.add_child(Ui.bar(Game.S[x[1]], Ui.KUNYIT, 100, 7))
	b.add_child(Ui.label("Jurnal mengajar", 18, Ui.KUNYIT, "Jakarta-Bold")); if Game.S.jurnal.is_empty(): b.add_child(Ui.mini("Belum ada jurnal."))
	for i in range(Game.S.jurnal.size() - 1, -1, -1): var j: Dictionary = Game.S.jurnal[i]; _kartu(b, j.topik, j.catatan + "\nHadir %d, izin %d, alpa %d. Metode %s." % [j.hadir, j.izin, j.alpa, j.metode], "Hari %d" % j.hari)

func _murid(b: Control) -> void:
	for id: String in Game.MURID:
		var m: Dictionary = Game.S.murid[id]; var ct := ""; for c in m.catatan: ct += "\nHari %d: %s" % [int(c[0]), c[1]]
		var v := _kartu(b, Game.NPC[id], m.sifat + ct, "Hadir %d, tidak %d" % [m.hadir, m.absen]); var g := Ui.grid(2, 8); v.add_child(g)
		for x in [["Paham", m.paham, Ui.KUNYIT], ["Minat", m.minat, Ui.hijau()]]: g.add_child(Ui.label(x[0], 14, Ui.REDUP)); g.add_child(Ui.isi(Ui.bar(x[1], x[2], 100, 7)))
