class_name Pengaturan
extends Control
## Halaman pengaturan. Tab grafis bekerja dengan rancangan (_d): perubahan baru berlaku setelah tombol Terapkan ditekan.

const TAB := [["layar", "Grafis dan Performa"], ["kendali", "Kontrol"], ["suara", "Audio"], ["teks", "Teks dan Akses"]]
const TINGKAT := ["Rendah", "Sedang", "Tinggi", "Ultra"]
## kunci: [nama, pilihan, nilai, penjelasan]
const BARIS := {
	"tekstur": ["Kualitas tekstur", ["Sangat rendah", "Rendah", "Sedang", "Tinggi"], [0, 1, 2, 3], "Ketajaman permukaan tanah, dinding, dan pakaian. Paling berpengaruh pada pemakaian memori."],
	"bayang": ["Bayangan", ["Mati", "Rendah", "Sedang", "Tinggi", "Ultra"], [0, 1, 2, 3, 4], "Ketajaman dan jangkauan bayangan matahari. Pilihan Mati memakai bayangan hasil hitung awal pada bangunan."],
	"shader": ["Kualitas shader", TINGKAT, [0, 1, 2, 3], "Kerumitan permukaan: relief, noda cuaca, kilap, dan tembus cahaya pada daun dan kulit."],
	"skala": ["Skala render", ["50%", "60%", "67%", "75%", "85%", "92%", "100%"], [.5, .6, .67, .75, .85, .92, 1.0], "Resolusi gambar 3D. Menurunkannya adalah cara paling ampuh menambah kecepatan; teks tetap tajam."],
	"aa": ["Anti-aliasing", ["Mati", "FXAA", "MSAA 2x", "MSAA 4x"], [0, 1, 2, 3], "Menghaluskan tepi bergerigi."],
	"ao": ["Ambient occlusion", ["Mati", "Hasil bake", "Bake dan kontak", "Ditambah SSAO"], [0, 1, 2, 3], "Bayangan lembut di sudut ruangan dan di bawah benda."],
	"pantul": ["Pantulan", ["Mati", "Langit", "Langit dan sungai"], [0, 1, 2], "Pantulan pada kaca, genangan, motor, dan permukaan sungai."],
	"veg": ["Kepadatan vegetasi", ["Sangat jarang", "Jarang", "Sedang", "Lebat"], [.2, .4, .7, 1.0], "Jumlah rumput, semak, dan pakis."],
	"pandang": ["Jarak pandang", ["Sangat dekat", "Dekat", "Sedang", "Jauh", "Sangat jauh"], [.45, .65, .85, 1.0, 1.4], "Sejauh apa pohon, perabot, dan orang masih digambar."],
	"lod": ["Detail jarak jauh", TINGKAT, [0, 1, 2, 3], "Kapan benda diganti bentuk yang lebih sederhana, dan sejauh mana kaki tokoh dihitung menapak."],
	"partikel": ["Partikel", ["Mati", "Sedikit", "Penuh"], [0, 1, 2], "Daun gugur, debu cahaya, asap dapur, kunang-kunang, dan percik hujan."],
	"pasca": ["Efek akhir", ["Mati", "Warna", "Warna dan pendar"], [0, 1, 2], "Penyesuaian warna dan pendar pada cahaya terang."],
	"adaptif": ["Resolusi adaptif", ["Mati", "Aktif"], [0, 1], "Skala render turun otomatis saat gim melambat, lalu naik lagi saat longgar."],
	"fps": ["Batas FPS", ["30", "45", "60", "90", "120", "Tanpa batas"], [30, 45, 60, 90, 120, 0], "Batas rendah menghemat baterai dan menjaga perangkat tetap dingin."],
	"vsync": ["V-Sync", ["Mati", "Aktif", "Adaptif"], [0, 1, 2], "Menyamakan gambar dengan layar supaya tidak robek."]}
const URUT := [["Gambar", ["tekstur", "bayang", "shader", "ao", "pantul", "aa", "pasca"]], ["Dunia", ["veg", "pandang", "lod", "partikel"]], ["Kecepatan", ["skala", "adaptif", "fps", "vsync"]]]
const ISTILAH := {"tekstur": "tekstur", "bayang": "bayangan", "shader": "shader", "ao": "ambient occlusion", "aa": "anti-aliasing", "pantul": "pantulan", "veg": "vegetasi", "pandang": "jarak pandang", "skala": "skala render"}
var menu: Menu
var tab := 0
var _d := {}                   # rancangan setelan grafis
var _lk := {}                  # kunci -> Langkah
var _nilai := {}               # kunci -> nilai yang tersedia di perangkat ini
var _isi: VBoxContainer
var _kaki: HBoxContainer
var _ket: Label
var _peringatan: Label
var _preset: Ui.Langkah
var _beban: Ui.Bar
var _beban_l: Label
var _fps: Label
var _terapkan: Button
var _rebind := ""
var _hasil := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_d = Setelan.g.duplicate()
	_bangun()
	Ui.muncul(self, Vector2.ZERO, .16)

func _bangun() -> void:
	Ui.bersih(self)
	_lk.clear()
	var bg := ColorRect.new()
	bg.color = Color(.022, .034, .030, .80)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var h := Ui.hbox(44)
	h.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	h.offset_left = Menu.TEPI
	h.offset_right = -Menu.TEPI
	h.offset_top = 30
	h.offset_bottom = -26
	add_child(h)
	h.add_child(_navigasi())
	var tengah := Ui.vbox(12)
	h.add_child(Ui.isi(tengah, true, true))
	_isi = Ui.vbox(2)
	tengah.add_child(Ui.gulir(_isi))
	_kaki = Ui.hbox(12)
	tengah.add_child(_kaki)
	if tab == 0:
		h.add_child(_samping())
		_grafis()
	elif tab == 1: _kontrol()
	elif tab == 2: _audio()
	else: _akses()
	if tab != 0: _tambah_keterangan(tengah)

func _lebar() -> int: return 340 if Setelan.v.teks < 1.08 else 270

func _navigasi() -> Control:
	var v := Ui.vbox(4)
	v.custom_minimum_size.x = 236
	var a := Ui.hbox(14)
	v.add_child(a)
	var b := Ui.tombol_ikon("kiri", func(): menu._kembali.call(), 48)
	a.add_child(b)
	var j := Ui.judul("Pengaturan", 27)
	j.size_flags_vertical = SIZE_SHRINK_CENTER
	a.add_child(j)
	v.add_child(Ui.jarak(14))
	for i in TAB.size():
		var t := Ui.tombol(TAB[i][1], _pindah.bind(i), false, TAB[i][0])
		t.set_meta("lewat", i != tab)
		t.add_theme_font_size_override("font_size", int(16 * Setelan.v.teks))
		var s := t.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		s.bg_color = Color(1, 1, 1, .11) if i == tab else Color.TRANSPARENT
		if i == tab:
			s.border_color = Ui.KUNYIT
			s.border_width_left = 3
		t.add_theme_stylebox_override("normal", s)
		if i != tab: t.add_theme_color_override("font_color", Ui.REDUP)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)
	return v

func _pindah(i: int) -> void:
	if i == tab: return
	if tab == 0 and _berubah():
		_tanya("Simpan perubahan grafis?", "Perubahan belum diterapkan.", "Terapkan", func(): _pasang(func(): tab = i; _bangun()), func(): _d = Setelan.g.duplicate(); tab = i; _bangun(), "Buang")
		return
	tab = i
	_bangun()

func boleh_keluar() -> bool:
	if get_node_or_null("tanya") or Setelan.menerapkan: return false
	if tab != 0 or not _berubah(): return true
	_tanya("Simpan perubahan grafis?", "Perubahan belum diterapkan.", "Terapkan", func(): _pasang(func(): menu._balik()), func(): menu._balik(), "Buang")
	return false

# ---------- baris ----------
func _baris(t: String, ket: String, kendali: Control) -> Control:
	var h := Ui.hbox(14)
	h.custom_minimum_size.y = 50
	h.mouse_filter = MOUSE_FILTER_PASS
	var l := Ui.label(t, 18, Ui.KERTAS, "Jakarta-Regular", true)
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(Ui.isi(l))
	kendali.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(kendali)
	var tampil := func(): if _ket: _ket.text = ket
	h.mouse_entered.connect(tampil)
	kendali.mouse_entered.connect(tampil)
	kendali.focus_entered.connect(tampil)
	_isi.add_child(h)
	return h

func _judul_bagian(t: String) -> void:
	_isi.add_child(Ui.jarak(8 if _isi.get_child_count() else 0))
	_isi.add_child(Ui.bagian(t))

func _tambah_keterangan(w: Control) -> void:
	_ket = Ui.label("", 15, Ui.REDUP, "Jakarta-Regular", true)
	_ket.custom_minimum_size.y = 42
	w.add_child(_ket)

func _geser(t: String, k: String, a: float, z: float, st: float, f: String, kali := 1.0, ket := "") -> void:
	var h := Ui.hbox(14)
	h.custom_minimum_size.x = 380
	var s := HSlider.new()
	s.min_value = a
	s.max_value = z
	s.step = st
	s.value = Setelan.v[k]
	s.custom_minimum_size.y = 44
	h.add_child(Ui.isi(s))
	var l := Ui.label(f % (Setelan.v[k] * kali), 17, Ui.KERTAS, "Jakarta-SemiBold")
	l.custom_minimum_size.x = 62
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(l)
	s.value_changed.connect(func(x: float): l.text = f % (x * kali); Setelan.atur(k, x))
	s.focus_entered.connect(func(): if _ket: _ket.text = ket)
	_baris(t, ket, h)

func _saklar(t: String, k: String, ket := "") -> void: _baris(t, ket, Ui.Saklar.new(Setelan.v[k], func(on: bool): Setelan.atur(k, on)))

func _pilih(t: String, k: String, o: Array, ket := "") -> void:
	var nama := o.map(func(x): return x[1])
	var i := 0
	for j in o.size(): if o[j][0] == Setelan.v[k]: i = j
	var l := Ui.Langkah.new(nama, i)
	l.diubah.connect(func(j: int): Setelan.atur(k, o[j][0]))
	_baris(t, ket, l)

# ---------- grafis ----------
func _tersedia(k: String) -> Array:
	## [nama pilihan, nilai] yang benar-benar didukung perangkat dan API gambar ini
	var n: Array = BARIS[k][1].duplicate()
	var x: Array = BARIS[k][2].duplicate()
	if k == "aa" and Setelan.gl:
		n.remove_at(1)
		x.remove_at(1)
		if Setelan.aa_efektif(2) == 0: return [["Tidak didukung GPU ini"], [0]]
	if k == "ao" and not Setelan.ssao_ada():
		n.pop_back()
		x.pop_back()
	if k == "pasca" and Setelan.rapuh():
		n.pop_back()
		x.pop_back()
	return [n, x]

func _indeks(k: String) -> int:
	var v := float(_d[k])
	if k == "aa": v = float(Setelan.aa_efektif(v))
	var x: Array = _nilai[k]
	var i := 0
	for j in x.size(): if absf(float(x[j]) - v) < absf(float(x[i]) - v): i = j
	return i

func _grafis() -> void:
	if Setelan.pc():
		var lp := Ui.Saklar.new(Setelan.v.penuh, func(on: bool): Setelan.atur("penuh", on))
		var ikut := func(): lp.set_pressed_no_signal(Setelan.v.penuh)          # F11 selagi halaman ini terbuka
		Setelan.berubah.connect(ikut)
		lp.tree_exiting.connect(func(): Setelan.berubah.disconnect(ikut), CONNECT_ONE_SHOT)
		_baris("Layar penuh", "Bisa juga dengan F11 atau Alt+Enter.", lp)
	_preset = Ui.Langkah.new(Setelan.PRESET + ["Kustom"], Setelan.preset_dari(_d))
	_preset.custom_minimum_size.x = _lebar()
	_preset.diubah.connect(_pilih_preset)
	_baris("Preset", "Satu pilihan untuk semua setelan di bawah. Mengubah salah satunya menjadikan preset ini Kustom.", _preset)
	for b: Array in URUT:
		_judul_bagian(b[0])
		for k: String in b[1]:
			var t := _tersedia(k)
			_nilai[k] = t[1]
			var l := Ui.Langkah.new(t[0], _indeks(k))
			l.custom_minimum_size.x = _lebar()
			l.redup = t[0].size() == 1
			l.diubah.connect(func(i: int): _d[k] = float(_nilai[k][i]); _segarkan())
			_lk[k] = l
			_baris(BARIS[k][0], BARIS[k][3] + (" Di HP hanya bekerja pada skala render 100% tanpa resolusi adaptif dan SSAO, dan menggantikan pendar." if k == "aa" and Setelan.gl and Setelan.hp and _nilai[k].size() > 1 else ""), l)
	_saklar("Tampilkan FPS", "tampil_fps", "Angka kecil di kiri bawah saat bermain: rata-rata FPS dan bingkai terlama dalam satu detik terakhir.")
	_kaki.add_child(Ui.isi(Ui.tombol("Deteksi Otomatis", _deteksi)))
	_kaki.add_child(Ui.isi(Ui.tombol("Reset", _reset)))
	_terapkan = Ui.tombol("Terapkan", _tekan_terapkan, true)
	_kaki.add_child(Ui.isi(_terapkan))
	_segarkan()

func _pilih_preset(i: int) -> void:
	if i >= Setelan.PRESET.size():
		_preset.i = Setelan.preset_dari(_d)
		return
	var p := Setelan.isi_preset(i)
	for k: String in p: _d[k] = p[k]
	for k: String in _lk: _lk[k].i = _indeks(k)
	_segarkan()

func _samping() -> Control:
	var v := Ui.vbox(6)
	v.custom_minimum_size.x = 268
	var a := Setelan.alat()
	v.add_child(Ui.bagian("Perangkat ini"))
	v.add_child(Ui.label(a.gpu, 17, Ui.KERTAS, "Jakarta-SemiBold", true))
	v.add_child(Ui.mini("%s RAM, %d inti, %s" % ["%.1f GB" % a.ram if a.ram > 0 else "? GB", a.inti, a.api]))
	v.add_child(Ui.mini("Disarankan: " + Setelan.PRESET[Setelan.saran()], Ui.KERTAS))
	if Setelan.aman: v.add_child(Ui.label("Mode aman: gambar 3D gagal muncul atau gim tertutup saat menyiapkannya, jadi sekarang memakai Sangat Rendah. Tekan Terapkan untuk mencoba setelanmu lagi.", 15, Ui.merah(), "Jakarta-SemiBold", true))
	v.add_child(Ui.jarak(8))
	v.add_child(Ui.bagian("Perkiraan beban"))
	_beban = Ui.bar(0, Ui.KUNYIT, 268, 6)
	v.add_child(_beban)
	_beban_l = Ui.mini("")
	v.add_child(_beban_l)
	_fps = Ui.mini("")
	v.add_child(_fps)
	v.add_child(Ui.jarak(8))
	_peringatan = Ui.label("", 15, Ui.merah(), "Jakarta-SemiBold", true)
	v.add_child(_peringatan)
	_ket = Ui.label("", 15, Ui.REDUP, "Jakarta-Regular", true)
	v.add_child(_ket)
	return v

func _process(_x: float) -> void:
	if tab != 0 or _fps == null or not is_instance_valid(_fps): return
	var uk := get_viewport().get_visible_rect().size
	var jd := Vector2(DisplayServer.window_get_size()) * get_viewport().scaling_3d_scale if uk.x > 0 else uk
	_fps.text = "Sekarang %d FPS, 3D %d x %d" % [Engine.get_frames_per_second(), jd.x, jd.y]

func _berubah() -> bool:
	for k: String in Setelan.G: if not is_equal_approx(float(_d[k]), float(Setelan.g[k])): return true
	return false

func _segarkan() -> void:
	_preset.i = Setelan.preset_dari(_d)
	var b := Setelan.beban(_d)
	var w := Setelan.berat(_d)
	_beban.nilai = b * 100
	_beban.warna = Ui.merah() if w else Ui.KUNYIT
	_beban_l.text = "GPU %d%% dari Ultra, tekstur sekitar %d MB" % [int(round(b * 100)), Setelan.memori_tekstur(_d)]
	_peringatan.text = "Terlalu berat untuk perangkat ini: %s. Gim bisa patah-patah atau tertutup sendiri." % ", ".join(w) if w and _berubah() else _hasil
	_peringatan.add_theme_color_override("font_color", Ui.merah() if (w and _berubah()) or "hanya" in _hasil else Ui.hijau())
	_peringatan.visible = _peringatan.text != ""
	_terapkan.disabled = not _berubah() and not Setelan.aman
	_terapkan.modulate.a = .75 if _terapkan.disabled else 1.0

func _tekan_terapkan() -> void:
	var w := Setelan.berat(_d)
	if w: _tanya("Setelan ini berat", "Bagian yang melebihi kemampuan perangkat: %s. Gim bisa patah-patah atau tertutup sendiri. Kamu bisa menurunkannya lagi kapan saja di sini." % ", ".join(w), "Tetap Terapkan", _pasang)
	else: _pasang()

func _pasang(lalu := Callable()) -> void:
	await Setelan.terapkan_grafis(_d)
	_hasil = "Setelan diterapkan dan disimpan."
	_segarkan()
	if lalu.is_valid(): lalu.call()
	else: _nilai_hasil()

func _nilai_hasil() -> void:
	## Setelan tidak pernah kembali sendiri. Bila ternyata berat, katakan saja dan sarankan preset yang lebih ringan.
	var g := Setelan.g.duplicate()
	await get_tree().create_timer(2.5).timeout
	if tab != 0 or Setelan.menerapkan or g != Setelan.g: return
	var fps := int(Engine.get_frames_per_second())
	var p := Setelan.preset_dari(g)
	var turun: String = "preset " + Setelan.PRESET[clampi((p if p < Setelan.KUSTOM else Setelan.saran() + 1) - 1, 0, 4)] if p != 0 else "skala render yang lebih kecil"
	_hasil = "Diterapkan. %d FPS di adegan ini." % fps if fps >= mini(24, int(Setelan.q("fps")) if Setelan.q("fps") > 0 else 24) else "Diterapkan, tetapi hanya %d FPS di adegan ini. Coba %s." % [fps, turun]
	_segarkan()

func _reset() -> void:
	_d = Setelan.isi_preset(Setelan.saran())
	await Setelan.terapkan_grafis(_d, false)
	_hasil = "Kembali ke saran perangkat: %s." % Setelan.PRESET[Setelan.saran()]
	_bangun()

func _deteksi() -> void:
	if Setelan.menerapkan: return
	Setelan.menerapkan = true
	var t: TutupBeku = await menu.u.tutup_beku("Mengukur kecepatan perangkat")
	var r: Dictionary = await Setelan.deteksi(func(x: float): t.nilai = x * 100)
	Setelan.menerapkan = false
	_d = Setelan.isi_preset(r.preset)
	_hasil = "Hasil: %s, %d FPS pada adegan ini. Tekan Terapkan untuk memakainya." % [Setelan.PRESET[r.preset], int(r.fps)]
	_bangun()
	await t.buka()

# ---------- pertanyaan ----------
func _tanya(jd: String, ket: String, ya: String, cb: Callable, tidak := Callable(), kata_tidak := "Batal") -> Label:
	_tutup_tanya()
	var p := Ui.panel(28)
	p.custom_minimum_size.x = 480
	var v := Ui.vbox(8)
	p.add_child(v)
	v.add_child(Ui.judul(jd, 25))
	var l := Ui.label(ket, 17, Ui.REDUP, "Jakarta-Regular", true)
	v.add_child(l)
	v.add_child(Ui.jarak(8))
	var h := Ui.hbox()
	v.add_child(h)
	h.add_child(Ui.isi(Ui.tombol(kata_tidak, func(): _tutup_tanya(); if tidak.is_valid(): tidak.call())))
	var b := Ui.tombol(ya, func(): _tutup_tanya(); cb.call(), true)
	h.add_child(Ui.isi(b))
	var m := Ui.tengah(p, .55)
	m.name = "tanya"
	add_child(m)
	if not Setelan.sentuh(): Ui.fokus(b)
	return l

func _tutup_tanya() -> void:
	var m := get_node_or_null("tanya")
	if m:
		remove_child(m)
		m.queue_free()

# ---------- tab lain ----------
func _kontrol() -> void:
	_geser("Sensitivitas kamera", "sens", .2, 2.5, .1, "%.1f")
	_saklar("Balik sumbu vertikal", "balik_y")
	_geser("Sudut pandang kamera", "fov", 50, 80, 1, "%d°", 1.0, "Lebar pandangan. Sudut besar memperlihatkan lebih banyak, tetapi menambah beban.")
	_pilih("Tampilan kontrol", "sentuh", [[-1, "Otomatis"], [0, "PC"], [1, "Layar sentuh"]])
	if Setelan.sentuh() or not Setelan.pc(): _geser("Ukuran tombol sentuh", "tombol", .7, 1.5, .1, "%d%%", 100)
	if Setelan.sentuh() or not Setelan.pc(): _saklar("Tata letak tangan kiri", "kidal", "Menukar sisi joystick dan tombol aksi.")
	_judul_bagian("Papan tik")
	for a: String in Setelan.AKSI:
		var t := Ui.tombol("Tekan tombol…" if _rebind == a else Setelan.nama_kunci(a), func(): _rebind = a; _bangun(), _rebind == a)
		t.custom_minimum_size = Vector2(170, 42)
		_baris(Setelan.NAMA_AKSI[a], "Tekan, lalu pilih tombol baru.", t)

func _audio() -> void:
	for x: Array in [["Volume utama", "v_utama"], ["Musik", "v_musik"], ["Suasana", "v_suasana"], ["Efek", "v_efek"]]: _geser(x[0], x[1], 0, 1, .05, "%d%%", 100)
	_isi.add_child(Ui.jarak(6))
	_isi.add_child(Ui.mini("Dialog belum bersuara. Semua percakapan tampil sebagai teks."))

func _akses() -> void:
	_geser("Ukuran teks percakapan", "subtitle", .8, 1.6, .1, "%d%%", 100)
	_geser("Ukuran teks menu", "teks", .85, 1.25, .05, "%d%%", 100, "Berlaku penuh setelah halaman ini dibuka lagi.")
	_pilih("Mode buta warna", "warna", [[0, "Normal"], [1, "Protanopia"], [2, "Deuteranopia"], [3, "Tritanopia"]], "Status selalu disertai ikon atau teks, tidak hanya warna.")
	_saklar("Gerak kamera", "gerak_kamera", "Ayunan kecil saat naik motor dan saat bercakap-cakap. Matikan bila mudah pusing.")
	_saklar("Peta kecil", "peta")
	_saklar("Penanda tujuan", "bantu", "Titik penunjuk arah menuju tugas yang sedang dilacak.")

func _input(e: InputEvent) -> void:
	if _rebind == "" or not e is InputEventKey or not e.pressed: return
	get_viewport().set_input_as_handled()
	if e.keycode != KEY_ESCAPE or _rebind == "jeda": Setelan.atur_kunci(_rebind, e.physical_keycode if e.physical_keycode else e.keycode)
	_rebind = ""
	_bangun()
