class_name Menu
extends Control
## Menu utama, jeda, simpanan, galeri, dan kredit. Pengaturan, pembuat karakter, peta, dan tas punya berkas sendiri.

signal mulai_baru
signal muat_slot(i: int)
signal tutup
signal ke_judul
signal putar_galeri(id: String)
const TEPI := 64
var u: Node
var asal := ""      # "judul", "jeda", "cipta", atau "main" (dibuka langsung dari permainan)
var _isi: Control
var _kembali := Callable()

func siapkan(utama: Node) -> void:
	u = utama
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Ui.tema()
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false

func _ganti(c: Control, kembali := Callable()) -> void:
	Ui.bersih(self)
	_isi = c
	_kembali = kembali
	add_child(c)
	visible = true
	mouse_filter = MOUSE_FILTER_STOP
	var b := _tombol_pertama(c)
	if b and not Setelan.sentuh(): Ui.fokus(b)

func _tombol_pertama(n: Node) -> Control:
	for c in n.get_children():
		if c is Control and c.focus_mode == FOCUS_ALL and not (c is Button and c.disabled) and not c.has_meta("lewat") and not c is ScrollContainer: return c
		var r := _tombol_pertama(c)
		if r: return r
	return null

func sembunyi() -> void:
	Ui.bersih(self)
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	asal = ""

func _balik() -> void:
	match asal:
		"judul": judul()
		"main": tutup.emit()
		"kelas": jeda_kelas()
		_: jeda()

func _input(e: InputEvent) -> void:
	if not visible or not e.is_action_pressed("jeda") or e.is_echo(): return
	if _kembali.is_valid():
		get_viewport().set_input_as_handled()
		_kembali.call()

func bertumpuk() -> bool: return _kembali.is_valid()          # sedang membuka halaman di atas judul atau jeda

func kembali_android() -> bool:
	## tombol kembali Android: mundur satu halaman
	if not visible: return false
	if _kembali.is_valid(): _kembali.call()
	elif asal == "judul": _yakin("Keluar dari permainan?", "", func(): get_tree().quit(), judul, "Keluar")
	return true

func _penuh() -> Control:
	var r := Control.new()
	r.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	return r

func halaman(jd: String, sub := "", lebar := 0, gelap := .80) -> VBoxContainer:
	## kerangka halaman penuh: panah kembali, judul, lalu ruang isi. Mengembalikan wadah isinya.
	var r := _penuh()
	var bg := ColorRect.new()
	bg.color = Color(.022, .034, .030, gelap)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	r.add_child(bg)
	var v := Ui.vbox(18)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.offset_left = TEPI
	v.offset_right = -TEPI
	v.offset_top = 30
	v.offset_bottom = -26
	if lebar > 0:
		v.anchor_left = .5
		v.anchor_right = .5
		v.offset_left = -lebar / 2.0
		v.offset_right = lebar / 2.0
	r.add_child(v)
	var h := Ui.hbox(16)
	v.add_child(h)
	var b := Ui.tombol_ikon("kiri", func(): _kembali.call(), 48)
	h.add_child(b)
	var t := Ui.vbox(0)
	t.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(Ui.isi(t))
	t.add_child(Ui.judul(jd, 32))
	if sub: t.add_child(Ui.mini(sub))
	var isi := Ui.vbox(12)
	v.add_child(Ui.isi(isi, true, true))
	Ui.muncul(v)
	r.set_meta("kepala", h)
	r.set_meta("isi", isi)
	return isi

func _akar(isi: Control) -> Control: return isi.get_parent().get_parent()

# ---------- menu utama ----------
func judul() -> void:
	asal = "judul"
	var r := _penuh()
	r.add_child(Ui.kabut(Vector2.ZERO, Vector2(.62, 0), .94))
	r.add_child(Ui.kabut(Vector2(0, 1), Vector2(0, .72), .55))
	var v := Ui.vbox(0)
	v.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	v.offset_left = 84
	v.offset_right = 640
	v.offset_top = 34
	v.offset_bottom = -58
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(v)
	v.add_child(Ui.label("Aku Seorang", 28, Ui.KUNYIT, "Lora-Italic"))
	v.add_child(Ui.label("Guru Honorer", 66, Ui.KERTAS, "Lora-SemiBold"))
	var tg := Ui.label("Mereka mendidik generasi masa depan. Tetapi siapa yang memperjuangkan masa depan mereka?", 17, Ui.REDUP, "Jakarta-Regular", true)
	tg.custom_minimum_size.x = 430
	tg.size_flags_horizontal = SIZE_SHRINK_BEGIN
	v.add_child(tg)
	v.add_child(Ui.jarak(24))
	var t := Game.terakhir()
	if t >= 0:
		var d := Game.info(t)
		v.add_child(Ui.Butir.new("Lanjutkan", func(): muat_slot.emit(t), "%s %s, hari ke-%d, pukul %s" % ["Pak" if d.gender == "l" else "Bu", d.nama, int(d.hari), Game.jam_teks(float(d.jam))]))
	v.add_child(Ui.Butir.new("Permainan Baru", func(): mulai_baru.emit()))
	if t >= 0: v.add_child(Ui.Butir.new("Muat Permainan", slot.bind(false)))
	v.add_child(Ui.Butir.new("Galeri Adegan", galeri))
	v.add_child(Ui.Butir.new("Pengaturan", pengaturan))
	v.add_child(Ui.Butir.new("Kredit", kredit))
	v.add_child(Ui.Butir.new("Keluar", func(): get_tree().quit()))
	var n := 0
	for c in v.get_children():
		if c is Ui.Butir: Ui.muncul(c, Vector2(-18, 0), .30, .05 * n)
		n += 1
	var k := Ui.label("Karya fiksi. Tokoh dan peristiwanya rekaan, besaran honor hanya skenario cerita.   v%s" % str(ProjectSettings.get_setting("application/config/version")), 13, Color(Ui.KERTAS, .5))
	k.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	k.offset_left = 84
	k.offset_top = -40
	k.offset_bottom = -20
	r.add_child(k)
	_ganti(r)

# ---------- jeda ----------
func jeda() -> void:
	asal = "jeda"
	var r := _penuh()
	var bg := ColorRect.new()
	bg.color = Color(.022, .034, .030, .42)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	r.add_child(bg)
	r.add_child(Ui.kabut(Vector2.ZERO, Vector2(.60, 0), .92))
	var v := Ui.vbox(0)
	v.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	v.offset_left = 84
	v.offset_right = 560
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(v)
	v.add_child(Ui.label("%s, hari ke-%d" % [Game.nama_hari(), int(Game.S.hari)], 17, Ui.KUNYIT, "Jakarta-SemiBold"))
	v.add_child(Ui.label(Game.jam_teks(), 58, Ui.KERTAS, "Lora-SemiBold"))
	v.add_child(Ui.jarak(18))
	for x: Array in [["Lanjutkan", func(): tutup.emit()], ["Peta Desa", peta], ["Tas", tas], ["Simpan Permainan", slot.bind(true)], ["Muat Permainan", slot.bind(false)], ["Pengaturan", pengaturan], ["Simpan dan Keluar", func(): if Game.simpan(0): ke_judul.emit()]]:
		v.add_child(Ui.Butir.new(x[0], x[1], "", 23))
	var tj := Game.tujuan()
	if tj:
		var w := Ui.vbox(4)
		w.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
		w.offset_left = -480
		w.offset_right = -TEPI
		w.offset_top = -150
		w.offset_bottom = -48
		w.alignment = BoxContainer.ALIGNMENT_END
		r.add_child(w)
		for x: Array in [[tj.judul, 15, Ui.KUNYIT, "Jakarta-SemiBold"], [tj.teks, 20, Ui.KERTAS, "Jakarta-SemiBold"]]:
			var l := Ui.bayangan(Ui.label(x[0], x[1], x[2], x[3], true))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			w.add_child(l)
	Ui.muncul(v, Vector2(-22, 0))
	_ganti(r, func(): tutup.emit())

func jeda_kelas() -> void:
	## jeda di tengah pelajaran: waktu kelas berhenti. Menyimpan baru bisa sesudah pelajaran selesai.
	asal = "kelas"
	var r := _penuh()
	var bg := ColorRect.new()
	bg.color = Color(.022, .034, .030, .62)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	r.add_child(bg)
	r.add_child(Ui.kabut(Vector2.ZERO, Vector2(.60, 0), .92))
	var v := Ui.vbox(0)
	v.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	v.offset_left = 84
	v.offset_right = 640
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(v)
	v.add_child(Ui.label("Pelajaran dijeda", 44, Ui.KERTAS, "Lora-SemiBold"))
	v.add_child(Ui.label("Permainan tersimpan otomatis sesudah pelajaran selesai.", 16, Ui.REDUP))
	v.add_child(Ui.jarak(18))
	v.add_child(Ui.Butir.new("Lanjutkan pelajaran", sembunyi))
	v.add_child(Ui.Butir.new("Pengaturan", pengaturan))
	_ganti(r, sembunyi)

# ---------- simpanan ----------
func slot(menyimpan: bool) -> void:
	var v := halaman("Simpan Permainan" if menyimpan else "Muat Permainan", "", 860)
	for i in Game.SLOT:
		if menyimpan and i == 0: continue
		v.add_child(_kartu_slot(i, menyimpan))
	_ganti(_akar(v), _balik)

func _kartu_slot(i: int, menyimpan: bool) -> Control:
	var d := Game.info(i)
	var rusak := d.has("rusak")
	var ada := not d.is_empty() and not rusak
	var p := Ui.panel(12, Color(1, 1, 1, .055), 14)
	var h := Ui.hbox(18)
	p.add_child(h)
	h.add_child(_potret(i, ada))
	var t := Ui.vbox(2)
	t.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(Ui.isi(t))
	t.add_child(Ui.label("Simpanan otomatis" if i == 0 else "Slot %d" % i, 14, Ui.KUNYIT, "Jakarta-SemiBold"))
	if ada:
		t.add_child(Ui.label("%s %s, guru %s" % ["Pak" if d.gender == "l" else "Bu", d.nama, Game.MAPEL[int(d.mapel)]], 20, Ui.KERTAS, "Jakarta-SemiBold"))
		t.add_child(Ui.mini("Hari ke-%d pukul %s, %s" % [int(d.hari), Game.jam_teks(float(d.jam)), Game.rp(int(d.uang))]))
		t.add_child(Ui.mini("Disimpan " + str(d.get("waktu_simpan", "")), Color(Ui.REDUP, .7)))
	else: t.add_child(Ui.label("Berkas rusak dan cadangannya tidak terbaca" if rusak else "Kosong", 18, Ui.REDUP))
	var b := Ui.vbox(6)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(b)
	var utama: Button
	if menyimpan:
		var simpan := func():
			if Game.simpan(i): Game.notif.emit("Tersimpan di slot %d" % i, "baik")
			slot(true)
		utama = Ui.tombol("Timpa" if ada else "Simpan", func(): _yakin("Timpa simpanan di slot %d?" % i, "Simpanan lama di slot ini akan diganti.", simpan, slot.bind(true), "Timpa") if ada else simpan.call(), true)
	else:
		utama = Ui.tombol("Muat", func(): muat_slot.emit(i), true)
		utama.disabled = not ada
		if utama.disabled: utama.visible = false
	utama.custom_minimum_size.x = 120
	b.add_child(utama)
	if not d.is_empty() and i > 0:
		b.add_child(Ui.tombol("Hapus", func(): _yakin("Hapus slot %d?" % i, "Progres di dalamnya hilang permanen.", func(): Game.hapus(i); slot(menyimpan), slot.bind(menyimpan), "Hapus")))
	return p

func _potret(i: int, ada: bool) -> Control:
	var k := Ui.panel(0, Color(1, 1, 1, .05), 8)
	k.custom_minimum_size = Vector2(192, 108)
	k.clip_contents = true
	var im := Image.new()
	if ada and FileAccess.file_exists(Game.path_potret(i)) and im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(Game.path_potret(i))) == OK:
		var t := TextureRect.new()
		t.texture = ImageTexture.create_from_image(im)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		k.add_child(t)
	else:
		var c := CenterContainer.new()
		c.add_child(Ui.Ikon.new("buku", 30, Color(Ui.REDUP, .5)))
		k.add_child(c)
	return k

func _yakin(t: String, ket: String, ya: Callable, tidak: Callable, kata := "Ya") -> void:
	var p := Ui.panel(28)
	p.custom_minimum_size.x = 460
	var v := Ui.vbox(8)
	p.add_child(v)
	v.add_child(Ui.judul(t, 25))
	if ket: v.add_child(Ui.label(ket, 17, Ui.REDUP, "Jakarta-Regular", true))
	v.add_child(Ui.jarak(8))
	var h := Ui.hbox()
	v.add_child(h)
	h.add_child(Ui.isi(Ui.tombol("Batal", tidak)))
	h.add_child(Ui.isi(Ui.tombol(kata, ya, true)))
	_ganti(Ui.tengah(p, .72), tidak)

# ---------- halaman lain ----------
func pengaturan(tab := 0) -> void:
	var p := Pengaturan.new()
	p.menu = self
	p.tab = tab
	_ganti(p, func(): if p.boleh_keluar(): _balik())

func peta() -> void: _ganti(LayarPeta.buat(self), _balik)
func tas() -> void:
	var v := halaman("Tas", "Barang yang kamu bawa hari ini", 940)
	LayarTas.isi(self, v)
	_ganti(_akar(v), _balik)

func galeri() -> void:
	var v := halaman("Galeri Adegan", "Adegan terbuka setelah kamu melihatnya di dalam cerita", 980)
	var g := Ui.grid(2, 12)
	v.add_child(Ui.gulir(g))
	var s := Game.baca_json("res://data/sinema.json")
	for id: String in s:
		var ada := Game.galeri_ada(id)
		var p := Ui.panel(16, Color(1, 1, 1, .06 if ada else .03), 12)
		var h := Ui.hbox(14)
		p.add_child(h)
		var ik := Ui.Ikon.new("putar" if ada else "gembok", 26, Ui.KUNYIT if ada else Color(Ui.REDUP, .5))
		ik.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(ik)
		var l := Ui.label(s[id].nama if ada else "Belum terbuka", 19, Ui.KERTAS if ada else Color(Ui.REDUP, .6), "Jakarta-SemiBold", true)
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(Ui.isi(l))
		if ada: h.add_child(Ui.tombol("Putar", func(): putar_galeri.emit(id)))
		else: p.custom_minimum_size.y = 82
		g.add_child(Ui.isi(p))
	_ganti(_akar(v), _balik)

func kredit() -> void:
	var k := LayarKredit.new()
	k.selesai.connect(_balik)
	_ganti(k, _balik)

func pencipta(selesai: Callable, batal: Callable) -> void:
	asal = "cipta"
	Game.S = Game.baru()
	Game.S.nama = ""
	var c := Pencipta.new()
	c.u = u
	c.selesai = selesai
	c.batal = batal
	_ganti(c, batal)
