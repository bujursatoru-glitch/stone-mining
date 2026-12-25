class_name Menu
extends Control
## Menu utama, slot simpan, pengaturan, galeri, kredit, jeda, dan pembuat karakter.

signal mulai_baru
signal muat_slot(i: int)
signal tutup
signal ke_judul
signal putar_galeri(id: String)
var u: Node
var asal := ""      # "judul" atau "jeda"
var _isi: Control
var _rebind := ""

func siapkan(utama: Node) -> void: u = utama; set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Ui.tema(); mouse_filter = MOUSE_FILTER_IGNORE; visible = false

func _ganti(c: Control) -> void:
	Ui.bersih(self); _isi = c; add_child(c); visible = true; mouse_filter = MOUSE_FILTER_STOP
	var b := _tombol_pertama(c); if b and not Setelan.sentuh(): b.grab_focus.call_deferred()
func _tombol_pertama(n: Node) -> Button:
	for c in n.get_children():
		if c is Button and not c.disabled and c.focus_mode == FOCUS_ALL: return c
		var r := _tombol_pertama(c)
		if r: return r
	return null
func sembunyi() -> void: Ui.bersih(self); visible = false; mouse_filter = MOUSE_FILTER_IGNORE; asal = ""

func judul() -> void:
	asal = "judul"; var r := Control.new(); r.set_anchors_and_offsets_preset(PRESET_FULL_RECT); var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(.03, .05, .045, .92)); gr.set_color(1, Color(.03, .05, .045, 0)); gt.gradient = gr; gt.fill_to = Vector2(1, 0); g.texture = gt; g.set_anchors_and_offsets_preset(PRESET_FULL_RECT); g.anchor_right = .62; g.mouse_filter = MOUSE_FILTER_IGNORE; r.add_child(g)
	var v := Ui.vbox(9); v.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE); v.offset_left = 72; v.offset_right = 520; v.offset_top = 40; v.offset_bottom = -28; v.alignment = BoxContainer.ALIGNMENT_CENTER; r.add_child(v)
	v.add_child(Ui.label("Aku Seorang", 34, Ui.REDUP, "Lora-Italic")); var j := Ui.label("Guru Honorer", 64, Ui.KERTAS, "Lora-SemiBold"); v.add_child(j); var tg := Ui.label("Mereka mendidik generasi masa depan. Tetapi siapa yang memperjuangkan masa depan mereka?", 17, Ui.REDUP, "Jakarta-Regular", true); tg.custom_minimum_size.x = 430; v.add_child(tg); v.add_child(Ui.jarak(14))
	var t := Game.terakhir(); var lj := Ui.tombol("Lanjutkan", func(): muat_slot.emit(t), true); lj.disabled = t < 0; lj.visible = t >= 0; v.add_child(lj); v.add_child(Ui.tombol("Permainan Baru", func(): mulai_baru.emit(), t < 0)); v.add_child(Ui.tombol("Pilih Slot", slot.bind(false)))
	var gd := Ui.grid(2, 9); v.add_child(gd); gd.add_child(Ui.isi(Ui.tombol("Pengaturan", pengaturan))); gd.add_child(Ui.isi(Ui.tombol("Galeri", galeri))); gd.add_child(Ui.isi(Ui.tombol("Kredit", kredit))); gd.add_child(Ui.isi(Ui.tombol("Keluar", func(): get_tree().quit())))
	var d := Ui.label("Karya fiksi. Tokoh, sekolah, dan peristiwa adalah rekaan. Besaran honor hanya skenario cerita, bukan standar nasional.\nv" + str(ProjectSettings.get_setting("application/config/version")) + " · " + Setelan.perangkat(), 13, Color(Ui.KERTAS, .55), "Jakarta-Regular", true); d.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT); d.offset_left = -560; d.offset_right = -24; d.offset_top = -52; d.offset_bottom = -14; d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; r.add_child(d); _ganti(r)

func _bingkai(jd: String, isi: Control, lebar := 760, kembali := Callable()) -> void:
	var p := Ui.panel(26); p.custom_minimum_size = Vector2(lebar, 0); var v := Ui.vbox(14); p.add_child(v); var h := Ui.hbox(); v.add_child(h); h.add_child(Ui.isi(Ui.judul(jd))); h.add_child(Ui.tombol("Kembali", kembali if kembali.is_valid() else _balik)); v.add_child(Ui.garis()); v.add_child(isi); _ganti(Ui.tengah(p, .6))
func _balik() -> void:
	if asal == "judul": judul()
	else: jeda()

func jeda() -> void:
	asal = "jeda"; var p := Ui.panel(28); p.custom_minimum_size = Vector2(400, 0); var v := Ui.vbox(10); p.add_child(v); v.add_child(Ui.judul("Jeda")); v.add_child(Ui.mini("%s, hari ke-%d pukul %s" % [Game.nama_hari(), Game.S.hari, Game.jam_teks()])); v.add_child(Ui.jarak(6)); v.add_child(Ui.tombol("Lanjutkan", func(): tutup.emit(), true)); v.add_child(Ui.tombol("Simpan Permainan", slot.bind(true))); v.add_child(Ui.tombol("Muat Permainan", slot.bind(false))); v.add_child(Ui.tombol("Pengaturan", pengaturan))
	v.add_child(Ui.tombol("Simpan & Keluar ke Menu", func(): if Game.simpan(0): ke_judul.emit())); _ganti(Ui.tengah(p, .6))

func slot(menyimpan: bool) -> void:
	var v := Ui.vbox(10)
	for i in Game.SLOT:
		if menyimpan and i == 0: continue
		var d := Game.info(i); var h := Ui.hbox(10); var t := "Kosong"
		if d.has("rusak"): t = "Berkas rusak dan cadangannya tidak terbaca"
		elif d: t = "%s %s · %s · Hari %d · %s\n%s" % ["Pak" if d.gender == "l" else "Bu", d.nama, Game.MAPEL[int(d.mapel)], int(d.hari), Game.rp(int(d.uang)), str(d.get("waktu_simpan", ""))]
		var tx := Ui.isi(Ui.label(("Otomatis" if i == 0 else "Slot %d" % i) + "\n" + t, 17, Ui.KERTAS, "Jakarta-Regular", true)); h.add_child(tx); var ok := not d.is_empty() and not d.has("rusak")
		if menyimpan: h.add_child(Ui.tombol("Timpa" if ok else "Simpan", func(): if Game.simpan(i): Game.notif.emit("Tersimpan di slot %d" % i, "baik"); slot(true), true))
		else: var b := Ui.tombol("Muat", func(): muat_slot.emit(i), true); b.disabled = not ok; h.add_child(b)
		if not d.is_empty() and i > 0: h.add_child(Ui.tombol("Hapus", func(): _yakin("Hapus slot %d? Progres di dalamnya hilang permanen." % i, func(): Game.hapus(i); slot(menyimpan), func(): slot(menyimpan))))
		v.add_child(h); v.add_child(Ui.garis())
	_bingkai("Simpan Permainan" if menyimpan else "Pilih Slot", v, 780)

func _yakin(t: String, ya: Callable, tidak: Callable) -> void:
	var p := Ui.panel(28); p.custom_minimum_size.x = 480; var v := Ui.vbox(16); p.add_child(v); v.add_child(Ui.label(t, 21, Ui.KERTAS, "Jakarta-SemiBold", true)); var h := Ui.hbox(); v.add_child(h); h.add_child(Ui.isi(Ui.tombol("Batal", tidak))); h.add_child(Ui.isi(Ui.tombol("Ya, hapus", ya))); _ganti(Ui.tengah(p, .6))

# ---------- pengaturan ----------
func pengaturan(tab := 0) -> void:
	var v := Ui.vbox(10); var h := Ui.hbox(8); v.add_child(h); var nama := ["Grafis", "Kontrol", "Audio", "Teks & Akses"]
	for i in nama.size(): h.add_child(Ui.isi(Ui.tombol(nama[i], pengaturan.bind(i), i == tab)))
	var b := Ui.vbox(12); var s := Ui.gulir(b); s.custom_minimum_size.y = 400; v.add_child(s); b.add_child(Ui.jarak(2))
	match tab:
		0:
			_pilih(b, "Kualitas grafis", "grafis", [[-1, "Otomatis"], [0, "Rendah"], [1, "Sedang"], [2, "Tinggi"], [3, "Ultra"]]); _geser(b, "Skala resolusi 3D", "skala", .5, 1.0, .05, "%d%%", 100); _pilih(b, "Batas FPS", "fps", [[30, "30"], [60, "60"], [90, "90"], [0, "Bebas"]]); _geser(b, "Sudut pandang", "fov", 50, 85, 1, "%d derajat"); _saklar(b, "Mode hemat baterai (30 FPS)", "hemat")
			b.add_child(Ui.mini("Terpilih sekarang: " + ["Rendah", "Sedang", "Tinggi", "Ultra"][Setelan.grafis()] + ". Kualitas mengatur bayangan, kepadatan rumput, jarak detail, dan anti-aliasing."))
		1:
			_geser(b, "Sensitivitas kamera", "sens", .2, 2.5, .1, "%.1f"); _saklar(b, "Balik sumbu vertikal", "balik_y"); _pilih(b, "Tampilan kontrol", "sentuh", [[-1, "Otomatis"], [0, "PC"], [1, "Sentuh"]]); _geser(b, "Ukuran tombol sentuh", "tombol", .7, 1.5, .1, "%d%%", 100); _saklar(b, "Tata letak kidal (joystick di kanan)", "kidal"); _saklar(b, "Peta kecil", "peta"); _saklar(b, "Penanda tujuan", "bantu"); b.add_child(Ui.label("Tombol keyboard", 19, Ui.KUNYIT, "Jakarta-Bold")); var g := Ui.grid(4); b.add_child(g)
			for a: String in Setelan.AKSI: g.add_child(Ui.isi(Ui.label(Setelan.NAMA_AKSI[a], 17))); var t := Ui.tombol("Tekan tombol..." if _rebind == a else Setelan.nama_kunci(a), func(): _rebind = a; pengaturan(1), _rebind == a); t.custom_minimum_size = Vector2(150, 44); g.add_child(t)
		2:
			for x in [["Volume utama", "v_utama"], ["Musik", "v_musik"], ["Suasana", "v_suasana"], ["Efek", "v_efek"]]: _geser(b, x[0], x[1], 0, 1, .05, "%d%%", 100)
			b.add_child(Ui.mini("Dialog belum bersuara; semuanya tampil sebagai subtitle."))
		3:
			_geser(b, "Ukuran subtitle", "subtitle", .8, 1.6, .1, "%d%%", 100); _geser(b, "Ukuran teks menu", "teks", .85, 1.25, .05, "%d%%", 100); _pilih(b, "Mode buta warna", "warna", [[0, "Normal"], [1, "Protanopia"], [2, "Deuteranopia"], [3, "Tritanopia"]]); _saklar(b, "Gerakan kamera dan efek gerak", "gerak_kamera")
			b.add_child(Ui.mini("Status di layar selalu disertai ikon atau teks, tidak hanya warna."))
	_bingkai("Pengaturan", v, 820); _tab = tab
var _tab := 0
func _input(e: InputEvent) -> void:
	if _rebind != "" and e is InputEventKey and e.pressed:
		get_viewport().set_input_as_handled()
		if e.keycode != KEY_ESCAPE or _rebind == "jeda":
			Setelan.atur_kunci(_rebind, e.physical_keycode if e.physical_keycode else e.keycode)
	elif visible and e.is_action_pressed("jeda") and _rebind == "" and asal == "jeda" and _isi: get_viewport().set_input_as_handled(); tutup.emit(); return
	else: return
	_rebind = ""; pengaturan(1)

func _baris(b: Control, t: String) -> HBoxContainer: var h := Ui.hbox(14); b.add_child(h); var l := Ui.label(t, 18); l.custom_minimum_size.x = 270; l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l); return h
func _geser(b: Control, t: String, k: String, a: float, z: float, st: float, f: String, kali := 1.0) -> void:
	var h := _baris(b, t); var s := HSlider.new(); s.min_value = a; s.max_value = z; s.step = st; s.value = Setelan.v[k]; s.custom_minimum_size.y = 40; Ui.isi(s); var l := Ui.label(f % (Setelan.v[k] * kali), 17, Ui.KUNYIT); l.custom_minimum_size.x = 90; l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(s); h.add_child(l); s.value_changed.connect(func(x): l.text = f % (x * kali); Setelan.atur(k, x))
func _pilih(b: Control, t: String, k: String, o: Array) -> void:
	var h := _baris(b, t); for x in o: var bt := Ui.tombol(x[1], func(): Setelan.atur(k, x[0]); pengaturan(_tab), Setelan.v[k] == x[0]); bt.custom_minimum_size.y = 42; bt.add_theme_font_size_override("font_size", 15); h.add_child(Ui.isi(bt))
func _saklar(b: Control, t: String, k: String) -> void: var h := _baris(b, t); h.get_child(0).custom_minimum_size.x = 420; h.add_child(Ui.isi(Control.new())); var bt := Ui.tombol("Aktif" if Setelan.v[k] else "Mati", func(): Setelan.atur(k, not Setelan.v[k]); pengaturan(_tab), Setelan.v[k]); bt.custom_minimum_size = Vector2(120, 42); h.add_child(bt)

func galeri() -> void:
	var v := Ui.vbox(10); var g := Game.baca_json("res://data/sinema.json")
	for id: String in g: var ada := Game.galeri_ada(id); var h := Ui.hbox(); h.add_child(Ui.isi(Ui.label(g[id].nama if ada else "Belum terbuka", 19, Ui.KERTAS if ada else Ui.REDUP))); var b := Ui.tombol("Putar" if ada else "Terkunci", func(): putar_galeri.emit(id)); b.disabled = not ada; h.add_child(b); v.add_child(h)
	_bingkai("Galeri Adegan", v, 640)

func kredit() -> void:
	var v := Ui.vbox(8)
	for x in [["Pengembang proyek & gagasan", "Muhammad Samsuri Al Aziz"], ["Pembuatan game, model Blender, naskah, dan audio", "Dibuat dengan Claude Code"], ["Mesin", "Godot Engine 4.6 (lisensi MIT)"], ["Dasar anatomi", "MakeHuman base mesh (CC0). Pakaian, rambut, tekstur, dan animasi dibuat untuk game ini."], ["Huruf", "Plus Jakarta Sans, Kalam, Lora (SIL Open Font License)"], ["Catatan", "Ini karya fiksi. SMP Cahaya Rimba dan semua tokohnya tidak nyata. Kalimat para tokoh adalah dialog rekaan, bukan kutipan narasumber."], ["Untuk", "Para guru honorer, yang datang sebelum bel berbunyi."]]: v.add_child(Ui.label(x[0], 15, Ui.KUNYIT, "Jakarta-SemiBold")); v.add_child(Ui.label(x[1], 19, Ui.KERTAS, "Jakarta-Regular", true)); v.add_child(Ui.jarak(2))
	_bingkai("Kredit", v, 720)

# ---------- pembuat karakter ----------
func pencipta(selesai: Callable, batal: Callable) -> void:
	asal = "cipta"; Game.S = Game.baru(); Game.S.nama = ""; _cipta(selesai, batal)

func _cipta(selesai: Callable, batal: Callable) -> void:
	var S := Game.S; u.pemain.bentuk(); u.pratinjau(); var r := Control.new(); r.set_anchors_and_offsets_preset(PRESET_FULL_RECT); r.mouse_filter = MOUSE_FILTER_IGNORE; var p := Ui.panel(24); p.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE); p.offset_left = -600; p.offset_right = -20; p.offset_top = 16; p.offset_bottom = -16; r.add_child(p); var luar := Ui.vbox(10); p.add_child(luar); luar.add_child(Ui.judul("Siapa kamu?", 30)); var v := Ui.vbox(10); luar.add_child(Ui.gulir(v)); var ul := func(): _cipta(selesai, batal)
	var h := Ui.hbox(); v.add_child(h); for x in [["p", "Perempuan"], ["l", "Laki-laki"]]: h.add_child(Ui.isi(Ui.tombol(x[1], func(): S.gender = x[0]; S.rupa.rambut = 0; S.rupa.kepala = false; ul.call(), S.gender == x[0])))
	v.add_child(Ui.mini("Nama panggilan")); var n := LineEdit.new(); n.text = S.nama; n.placeholder_text = "Tulis namamu"; n.max_length = 14; n.text_changed.connect(func(t): S.nama = t.strip_edges()); v.add_child(n)
	v.add_child(Ui.mini("Warna kulit")); var hk := Ui.hbox(8); v.add_child(hk)
	for i in 4:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 40)
		var c: Color = [Color("e3b48f"), Color("c98f66"), Color("a06a48"), Color("71472f")][i]
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, Ui.kotak(c, 10, 4, Ui.KUNYIT if S.rupa.tone == i else Color(1, 1, 1, .15), 4 if S.rupa.tone == i else 1))
		b.pressed.connect(func(): S.rupa.tone = i; ul.call()); hk.add_child(Ui.isi(b))
	v.add_child(Ui.mini("Rambut")); var hr := Ui.hbox(8); v.add_child(hr); var gy: Array = ["Rapi", "Cepak", "Ikal"] if S.gender == "l" else ["Kuncir", "Bob", "Panjang"]
	for i in 3:
		var b := Ui.tombol(gy[i], func():
			S.rupa.rambut = i
			if S.gender == "p":
				S.rupa.kepala = false
			ul.call(), S.rupa.rambut == i and not (S.gender == "p" and S.rupa.kepala)); hr.add_child(Ui.isi(b))
	hr.add_child(Ui.isi(Ui.tombol("Peci" if S.gender == "l" else "Kerudung", func(): S.rupa.kepala = not S.rupa.kepala; ul.call(), S.rupa.kepala)))
	v.add_child(Ui.mini("Pakaian")); var hb := Ui.hbox(8); v.add_child(hb); for x in [["hitamputih", "Hitam putih"], ["batik", "Batik"], ["keki", "Keki"]]: hb.add_child(Ui.isi(Ui.tombol(x[1], func(): S.rupa.baju = x[0]; ul.call(), S.rupa.baju == x[0])))
	hb.add_child(Ui.isi(Ui.tombol("Kacamata", func(): S.rupa.kacamata = not S.rupa.kacamata; ul.call(), S.rupa.kacamata)))
	v.add_child(Ui.mini("Mata pelajaran (menentukan aktivitas utama di kelas)")); var g := Ui.grid(3, 8); v.add_child(g)
	for i in Game.MAPEL.size(): var b := Ui.tombol(Game.MAPEL[i], func(): S.mapel = i; ul.call(), S.mapel == i); b.add_theme_font_size_override("font_size", 16); b.custom_minimum_size.y = 46; g.add_child(Ui.isi(b))
	var bw := Ui.hbox()
	luar.add_child(bw)
	bw.add_child(Ui.isi(Ui.tombol("Batal", batal)))
	bw.add_child(Ui.isi(Ui.tombol("Mulai Mengabdi", func():
		if S.nama.length() < 2: Game.notif.emit("Tulis nama minimal 2 huruf.", "buruk"); n.grab_focus(); return
		selesai.call(), true)))
	var sc := 0
	if _isi: for x in _isi.find_children("*", "ScrollContainer", true, false): sc = x.scroll_vertical
	_ganti(r); if sc: var s2: ScrollContainer = r.find_children("*", "ScrollContainer", true, false)[0]; s2.set_deferred("scroll_vertical", sc); await get_tree().process_frame; if is_instance_valid(s2): s2.scroll_vertical = sc
