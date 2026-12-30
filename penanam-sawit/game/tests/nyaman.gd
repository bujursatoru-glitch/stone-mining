extends DasarUji
## Pengaturan grafis rinci, tata letak tombol, suara khas tempat, dan momen kamera di permainan yang sungguh berjalan.

var m: Node
var w: World
var ui: Antarmuka


func uji_mutu_mengatur_rincian() -> bool:
	Settings.put("mutu", "hemat")
	eq([Settings.rinci("vfx"), Settings.rinci("tanaman"), Settings.rinci("warga"), Settings.rinci("tekstur")], [0, 0, 0, 0], "hemat menurunkan semua rincian")
	Settings.put("tanaman", "penuh")
	eq([Settings.rinci("tanaman"), Settings.rinci("vfx")], [2, 0], "satu rincian bisa dinaikkan sendiri")
	Settings.put("mutu", "tinggi")
	eq([Settings.values.tanaman, Settings.rinci("tanaman"), Settings.values.bayangan, Settings.shadow()], ["ikut", 2, "otomatis", 2], "memilih mutu mengembalikan rincian ke Ikut")
	eq(Settings.laju_pas(NAN), 60, "layar tanpa laju dianggap 60")
	return true


func uji_ketajaman_dan_jarak() -> bool:
	var win := get_window()
	win.size = Vector2i(1920, 1080)
	Settings.put("mutu", "tinggi")
	eq([Settings.pixel_scale, Settings.titik()], [3, 3], "penuh digambar pada titik layar")
	eq(win.content_scale_size, Vector2i(640, 360), "kanvas 640 x 360")
	var rasa := get_viewport().get_visible_rect().size
	for e in [["sedang", 2], ["sedikit", 1]]:
		Settings.put("render", e[0])
		eq([Settings.titik(), win.content_scale_mode, win.content_scale_size], [e[1], Window.CONTENT_SCALE_MODE_VIEWPORT, Vector2i(640, 360) * int(e[1])], "ketajaman " + e[0])
		yes(get_viewport().get_visible_rect().size.is_equal_approx(rasa), "luas pandangan tidak berubah pada ketajaman " + e[0])
	Settings.put("render", "ikut")
	eq(win.content_scale_mode, Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "kembali ke gambar penuh")
	eq(Settings.pandangan(), ["dekat", "biasa", "jauh"], "layar besar punya tiga jarak pandang")
	Settings.put("pandang", "jauh")
	eq([Settings.pixel_scale, win.content_scale_size], [2, Vector2i(960, 540)], "jarak jauh memperluas pandangan")
	Settings.put("pandang", "dekat")
	eq(Settings.pixel_scale, 4, "jarak dekat memperbesar")
	Settings.put("pandang", "biasa")
	win.size = Vector2i(1280, 720)
	Settings.apply_display()
	eq(Settings.pandangan(), ["dekat", "biasa"], "layar kecil tidak menawarkan jarak jauh")
	Settings.put("mutu", "hemat")
	yes(Settings.titik() >= 1 and Settings.titik() <= Settings.pixel_scale, "ketajaman hemat masuk akal")
	Settings.put("mutu", "tinggi")
	return true


func uji_tanaman_jarang_tetap_sama() -> bool:
	var n := {2: 0, 1: 0, 0: 0}
	var hias := 0
	for b in Db.map.benda:
		if not PropStream.HIAS.any(func(h): return b[0].begins_with(h)): 
			yes(not PropStream.jarang(b[0], int(b[1]) * 7 + int(b[2]) * 13, 0), "benda penting tidak pernah dihilangkan: " + b[0]) if hias < 40 else null
			continue
		hias += 1
		for l in [1, 0]:
			if PropStream.jarang(b[0], int(b[1]) * 7 + int(b[2]) * 13, l): n[l] += 1
	yes(n[1] > hias * 0.25 and n[1] < hias * 0.45 and n[0] > hias * 0.55 and n[0] < hias * 0.75, "sekitar 35 dan 65 dari 100 tumbuhan hias dijarangkan (%d, %d dari %d)" % [n[1], n[0], hias])
	return true


func _masuk() -> void:
	get_window().size = Vector2i(1280, 720)
	Settings.values.sentuh = "selalu"
	Settings.apply_display()
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await _tunggu(6)
	m.title.queue_free()
	m.title = null
	Game.sim = Sim.new_game("Rani", "Kebun Rani", 4)
	Game.sim.s.flags["latihan"] = true
	Game.slot = 1
	m._enter()
	w = m.world
	ui = m.ui
	await _tunggu(6)
	while ui.busy(): ui.closed(ui.stack[-1])
	await _tunggu(10)


func _tunggu(n: int) -> void:
	for i in n: await get_tree().process_frame


func uji_permainan_berjalan() -> bool:
	await _masuk()
	var s: GameState = w.sim.s
	# --- keramaian: pekerja kedua dan seterusnya boleh tidak tampil, tokoh selalu tampil
	s.hour = 9.5
	w.penduduk.atur_ulang()
	w.player.pos = Tempat.titik("sd_lapangan")
	w._camera(0.0, true)
	await _tunggu(30)
	var ramai := w.penduduk.tampak.size()
	Settings.put("warga", "sedikit")
	await _tunggu(20)
	var sepi := w.penduduk.tampak.size()
	yes(sepi < ramai and sepi > 0, "sepi menampilkan lebih sedikit warga (%d dari %d)" % [sepi, ramai])
	yes(w.penduduk.tampak.all(func(n): return not w.penduduk._pelengkap.has(n.id) or w.penduduk._penting(n)), "yang disembunyikan hanya pelengkap")
	yes(w.npcs.all(func(n): return not w.penduduk._pelengkap.has(n.id)), "tokoh cerita tidak pernah menjadi pelengkap")
	Settings.put("warga", "ikut")
	# --- kerapatan tumbuhan langsung berubah tanpa pindah tempat
	var hitung := func() -> int: return w.props.active.values().reduce(func(a, l): return a + l.size(), 0)
	w.player.pos = Vector2(1500, 700)
	w._camera(0.0, true)
	await _tunggu(8)
	var lebat: int = hitung.call()
	Settings.put("tanaman", "sedikit")
	await _tunggu(4)
	var jarang: int = hitung.call()
	yes(jarang < lebat, "rumput dan semak dijarangkan saat itu juga (%d dari %d)" % [jarang, lebat])
	Settings.put("tanaman", "ikut")
	await _tunggu(4)
	eq(hitung.call(), lebat, "dilebatkan lagi seperti semula")
	# --- suara khas tempat menurut jam buka
	for e in [["kafe", "kafe", 15.0, 23.5], ["laundry", "cuci", 10.0, 21.0], ["dapur_mbg", "dapur", 8.0, 23.0], ["bengkel", "bengkel", 10.0, 22.5], ["sd_lapangan", "sekolah", 9.6, 15.0]]:
		w.player.pos = Tempat.titik(e[0])
		w._camera(0.0, true)
		s.day = 2
		s.hour = e[2]
		await _tunggu(3)
		yes(Sfx._amb_goal.get(e[1], 0.0) > 0.2, "%s terdengar di %s jam %.1f (%.2f)" % [e[1], e[0], e[2], Sfx._amb_goal.get(e[1], 0.0)])
		s.hour = e[3]
		await _tunggu(3)
		yes(Sfx._amb_goal.get(e[1], 0.0) < 0.01, "%s diam saat tutup" % e[1])
	w.player.pos = Tempat.titik("pantai")
	s.hour = 10.0
	await _tunggu(3)
	yes(Sfx._amb_goal.get("ombak", 0.0) > 0.4, "ombak terdengar di pantai")
	for n in ["kafe", "cuci", "dapur", "bengkel", "sekolah", "ombak"]: yes(ResourceLoader.exists("res://audio/latar_%s.ogg" % n), "berkas suara " + n)
	for n in ["kafe", "senja"]: yes(ResourceLoader.exists("res://audio/musik_%s.ogg" % n), "berkas musik " + n)
	_suara_warga()
	await _hujan()
	await _tombol()
	await _kamera()
	await _sentuhan_tajam()
	Settings.values.sentuh = "otomatis"
	m.queue_free()
	await _tunggu(3)
	return true


## Tangis dan tawa keluar bersama geraknya, tidak dari warga yang jauh, dan tidak bertumpuk.
func _suara_warga() -> void:
	for b in Warga.BERSUARA.values(): yes(ResourceLoader.exists("res://audio/%s.ogg" % b[0]), "berkas suara warga " + b[0])
	var n: Warga = w.npcs[0]
	var asal := n.pos
	n.visible = true
	n.inside = false
	n.pos = w.player.pos + Vector2(900, 0)
	n.set_anim("diam")
	n.set_anim("tawa")
	eq(n._suara_nanti, 0, "tawa di luar pendengaran tidak dibunyikan")
	n.pos = w.player.pos + Vector2(40, 0)
	n.set_anim("diam")
	n.set_anim("tawa")
	var nanti := n._suara_nanti
	yes(nanti > Time.get_ticks_msec(), "tawa di dekat pemain dibunyikan")
	n.set_anim("diam")
	n.set_anim("tawa")
	eq(n._suara_nanti, nanti, "tawa berikutnya menunggu jedanya")
	n.set_anim("diam")
	n.pos = asal


## Mendung dulu, rintik pertama turun saat pemain bangun, lalu reda. Warga di luar bereaksi dan jalannya masih basah.
func _hujan() -> void:
	var s: GameState = w.sim.s
	s.hour = 9.5
	w.player.pos = Tempat.titik("los_desa") + Vector2(0, 60)
	w._camera(0.0, true)
	s.weather = "mendung"
	s.langit = {"jenis": "deras", "mulai": 10.0, "reda": 15.0, "turun": false}
	await _tunggu(40)
	var pesan := []
	w.pesan.connect(func(t, _i): pesan.append(t))
	s.hour = 10.0
	w.sim._hour()
	eq([s.weather, s.langit.turun], ["deras", true], "hujan mulai pada jamnya")
	yes(pesan.any(func(t): return "Rintik" in t), "pemain diberi tahu")
	for i in 240: await get_tree().process_frame
	yes(w.sky.rain > 0.3, "rintiknya kelihatan (%.2f)" % w.sky.rain)
	s.hour = 15.0
	w.sim._hour()
	yes(not WeatherLogic.is_wet(s.weather) and s.basah > 0.3, "reda, tanahnya masih basah")
	eq(WeatherLogic.tadi(s), "deras", "hari ini tetap dicatat sebagai hari hujan")
	s.langit = {}
	s.weather = "cerah"


func _tombol() -> void:
	Settings.put("tata", {})
	await _tunggu(2)
	var kanan := ui.touch.letak("interaksi").get_center()
	yes(kanan.x > ui.touch.size.x * 0.5 and ui.touch.letak_analog().get_center().x < ui.touch.size.x * 0.5, "bawaan: analog kiri, tombol kanan")
	Settings.put("kidal", true)
	yes(ui.touch.letak("interaksi").get_center().x < ui.touch.size.x * 0.5 and ui.touch.letak_analog().get_center().x > ui.touch.size.x * 0.5, "kidal menukar sisinya")
	yes(ui.touch._joy_zone(ui.touch.letak_analog().get_center()) and not ui.touch._joy_zone(Vector2(60, ui.touch.size.y - 60)), "daerah analog ikut pindah")
	Settings.put("kidal", false)
	Settings.put("pudar_tombol", 0.4)
	yes(is_equal_approx(ui.touch.self_modulate.a, 0.4), "kejelasan tombol diterapkan")
	Settings.put("pudar_tombol", 1.0)
	# seret satu tombol di penata letak
	var t := TataTombol.new(ui)
	ui.open(t)
	await _tunggu(4)
	yes(t._ada.has("analog") and t._ada.has("interaksi") and t._ada.has("tas"), "penata memuat analog dan tombol")
	var dari: Vector2 = t._ada.tas.get_center()
	var ke := Vector2(t.size.x * 0.55, t.size.y * 0.55)
	_tekan(t, dari, true)
	var g := InputEventMouseMotion.new()
	g.position = ke
	t._gui_input(g)
	_tekan(t, ke, false)
	yes((Settings.values.tata.get("tas", Vector2.ZERO) * t.size).distance_to(ke) < 1.5, "letak baru disimpan sebagai pecahan layar")
	yes(ui.touch.letak("tas").get_center().distance_to(ke) < 1.5, "tombol sungguhan ikut pindah")
	# bertumpuk ditolak
	var lama: Dictionary = Settings.values.tata.duplicate()
	_tekan(t, ke, true)
	g = InputEventMouseMotion.new()
	g.position = t._ada.interaksi.get_center()
	t._gui_input(g)
	_tekan(t, g.position, false)
	eq(Settings.values.tata, lama, "menumpuk di atas tombol lain ditolak")
	var cfg := ConfigFile.new()
	eq([cfg.load(Settings.PATH), (cfg.get_value("umum", "tata") as Dictionary).keys()], [OK, ["tas"]], "letak tombol tersimpan di berkas pengaturan")
	t._awal()
	eq(Settings.values.tata, {}, "tombol kembalikan menghapus tata letak")
	ui.closed(t)
	await _tunggu(3)


func _tekan(t: Control, p: Vector2, on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.position = p
	t._gui_input(e)


func _kamera() -> void:
	var s: GameState = w.sim.s
	var c := w.sinema
	s.weather = "cerah"
	s.hour = 10.0
	var at := Tempat.titik("kafe")
	w.player.pos = at + Vector2(60, 60)
	w._camera(0.0, true)
	await _tunggu(3)
	yes(c.boleh(), "pemain yang sedang luang boleh melihat momen kamera")
	var d := c.pilih()
	eq(d.get("nama", ""), Tempat.nama("kafe"), "tempat baru diperkenalkan")
	yes(s.flags.has("jumpa:kafe"), "tempatnya dicatat")
	yes(c.pilih().get("nama", "") != Tempat.nama("kafe"), "tidak diperkenalkan dua kali")
	c.mulai(d.ke, d.nama, d.teks, 0.3)
	yes(c.aktif and not w.control, "kendali ditahan selama kamera pergi")
	yes(not ui.touch.visible, "tombol sentuh disembunyikan")
	var jauh := 0.0
	var mulai := Time.get_ticks_msec()
	while c.aktif and Time.get_ticks_msec() - mulai < 12000:
		jauh = maxf(jauh, w._cam_pos.distance_to(w.player.pos + Vector2(0, -20)))
		await get_tree().process_frame
	yes(jauh > 40.0, "kamera sungguh bergerak (%.0f)" % jauh)
	yes(not c.aktif and w.control and ui.touch.visible, "selesai sendiri dan kendali kembali")
	c.mulai(d.ke, d.nama, d.teks, 9.0)
	await _tunggu(2)
	c._t = 0.5
	var k := InputEventKey.new()
	k.keycode = KEY_SPACE
	k.pressed = true
	c._input(k)
	yes(not c.aktif and w.control, "tekanan tombol melewatinya")
	c.mulai(d.ke, d.nama, d.teks, 9.0)
	ui.menu("atur")
	yes(not c.aktif and not w.control, "membuka menu menghentikan momen kamera")
	while ui.busy(): ui.closed(ui.stack[-1])
	for id in Db.sinema.tempat: s.flags["jumpa:" + id] = 1
	s.hour = 17.8
	c._diam = 99.0
	w.sky.rain = 0.0
	eq(c.pilih().get("nama", ""), Db.t("Senja"), "senja mendapat momennya sendiri")
	yes(c.pilih().get("nama", "") != Db.t("Senja"), "senja sekali sehari")
	Settings.put("sinema", false)
	yes(not c.boleh(), "bisa dimatikan di pengaturan")
	Settings.put("sinema", true)
	s.kejadian = [{"id": "uji"}]
	yes(not c.boleh(), "tidak muncul saat keadaan darurat")
	s.kejadian = []
	await _tunggu(2)


## Ketukan harus tetap jatuh di tombol yang benar walaupun gambarnya dikecilkan lalu diperbesar lagi.
func _sentuhan_tajam() -> void:
	for r in ["penuh", "sedikit"]:
		Settings.put("render", r)
		await _tunggu(4)
		while ui.busy(): ui.closed(ui.stack[-1])
		await _tunggu(3)
		var p := ui.touch.letak("tas").get_center() * ui.root.scale.x + ui.root.position
		var layar := p / get_viewport().get_visible_rect().size * Vector2(get_window().size)
		for on in [true, false]:
			var e := InputEventScreenTouch.new()
			e.index = 0
			e.position = layar
			e.pressed = on
			Input.parse_input_event(e)
			await _tunggu(3)
		await _tunggu(4)
		yes(ui.busy(), "ketukan pada tombol tas sampai saat ketajaman " + r)
	Settings.put("render", "ikut")
	while ui.busy(): ui.closed(ui.stack[-1])


## Jalur sungguhan dari judul ke dunia, tanpa jalan pintas uji: layar pemuatan muncul, dunia berdiri, layarnya pergi.
func uji_layar_masuk_dunia() -> bool:
	yes(Db.kiat.size() >= 12 and Db.kiat.all(func(k): return k.length() < 120), "kiat cukup banyak dan cukup pendek")
	Settings.values.panduan_sentuh = true
	Settings.values.panduan_pc = true
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await _tunggu(4)
	Game.sim = Sim.new_game("Rani", "Kebun Rani", 5)
	Game.slot = 1
	var lama: World = m.world
	var root := get_tree().root
	var tanda: Variant = root.get_meta("tes")
	root.remove_meta("tes")
	m._masuk()
	await _tunggu(3)
	var l: Array = m.get_children().filter(func(c): return c is Memuat)
	eq(l.size(), 1, "layar pemuatan tampil")
	yes(m.world == lama, "dunia belum diganti sebelum layarnya tergambar")
	var t := Time.get_ticks_msec()
	while m.world == lama and Time.get_ticks_msec() - t < 15000: await get_tree().process_frame
	yes(m.world != lama and m.title == null and m.world.sim == Game.sim, "dunia berdiri di balik layar")
	while m.get_children().any(func(c): return c is Memuat) and Time.get_ticks_msec() - t < 25000: await get_tree().process_frame
	yes(not m.get_children().any(func(c): return c is Memuat), "layar pemuatan pergi sendiri")
	root.set_meta("tes", tanda)
	m.queue_free()
	Game.sim = null
	await _tunggu(3)
	return true


## Layar masuk dunia menahan ketukan selama menutup, tetapi melepasnya begitu permainan di baliknya terlihat.
func uji_layar_muat() -> bool:
	Kit.theme()                                                # hurufnya disiapkan bersama tema
	var l := Memuat.new(GameState.new())
	add_child(l)
	l._process(0.05)
	eq(l._l.mouse_filter, Control.MOUSE_FILTER_STOP, "selama menutup, ketukan ditahan")
	yes(l.is_in_group("memuat"), "tercatat sedang memuat")
	l.usai()
	var tembus := -1.0
	for i in 60:
		l._process(0.05)
		if tembus < 0.0 and l._l.mouse_filter == Control.MOUSE_FILTER_IGNORE: tembus = l._l.modulate.a
		if l.is_queued_for_deletion(): break
	yes(tembus > 0.5 and tembus < 0.7, "ketukan tembus selagi memudar, pada kepekatan %.2f" % tembus)
	yes(not l.is_in_group("memuat") and l.is_queued_for_deletion(), "lalu layarnya hilang")
	return true
