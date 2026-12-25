extends Node
## Uji kontrol dengan peristiwa masukan sungguhan: sentuhan banyak jari, papan ketik ponsel, WASD, dan tetikus.
## godot --headless --path . res://tests/kontrol.tscn

var main: Node
var ui: Antarmuka
var w: World
var ok_n := 0
var bad := 0


func yes(c: bool, what: String) -> void:
	if c:
		ok_n += 1
	else:
		bad += 1
		print("  SALAH: ", what)


func _wait(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


## Untuk keterangan saat gagal: apa yang sedang menahan pemain.
func _keadaan() -> String:
	return " [kendali %s, jeda %s, sibuk %.2f, ingatan '%s' %.2f, sasaran %s, di %s]" % [w.control, Game.paused, w.player.busy, w._mau, w._mau_sisa, w._find_target(false, 12.0).get("id", "-"), w.player.pos.round()]


func _secs(t: float) -> void:
	while t > 0.0:
		await get_tree().process_frame
		t -= get_process_delta_time()


func jari(i: int, p: Vector2, tekan: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = _layar(p)
	e.pressed = tekan
	Input.parse_input_event(e)
	await _wait()


func geser(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = _layar(p)
	Input.parse_input_event(e)
	await _wait()


## Titik antarmuka menjadi titik layar sungguhan, kebalikan dari yang dikerjakan mesin.
func _layar(p: Vector2) -> Vector2:
	return get_viewport().get_screen_transform() * (p * ui.root.scale.x + ui.root.position)


func tombol(kode: int, tekan: bool, gema := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = kode
	e.keycode = kode
	e.pressed = tekan
	e.echo = gema
	Input.parse_input_event(e)
	await _wait(2)


func ketuk(kode: int) -> void:
	await tombol(kode, true)
	await tombol(kode, false)


func pusat(n: String) -> Vector2:
	return ui.touch._act[n].get_center()


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	SaveStore.dir = "user://kontrol"
	for i in range(1, 4): SaveStore.erase(i)
	Settings.values.sentuh = "selalu"
	Settings.values.getar = false
	get_window().size = Vector2i(1280, 720)
	Settings.apply_display()
	main = load("res://main.tscn").instantiate()
	add_child(main)
	ui = main.ui
	await _wait()
	Game.start_new(1, "Uji", "Kebun Uji")
	main._enter()
	w = main.world
	w.player.pos = Vector2(Db.map.tempat.rumah[0], Db.map.tempat.rumah[1] + 50)
	await _wait()
	await _analog()
	await _bersamaan()
	await _tertinggal()
	await _papan_ketik()
	await _pc()
	_sendat()
	Kendali.lepas()
	print("kontrol: %d benar, %d salah" % [ok_n, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _analog() -> void:
	yes(Sentuh.olah(Vector2(0.1, 0.05)) == Vector2.ZERO, "zona mati")
	yes(is_equal_approx(Sentuh.olah(Vector2(1.0, 0.0)).length(), 1.0), "analog penuh bernilai satu")
	yes(Sentuh.olah(Vector2(0.3, 0.0)).length() < 0.25, "gerak halus dekat zona mati")
	var b: Vector2 = ui.touch._rumah()
	var x := w.player.pos.x
	await jari(0, b, true)
	await geser(0, b + Vector2(-200, 0))
	await _secs(0.8)
	yes(w.player.pos.x < x - 30.0, "analog menggerakkan pemain ke kiri")
	yes(Kendali.stick.length() <= 1.001, "batas gerak analog")
	yes(ui.touch._base == b, "letak analog tetap")
	x = w.player.pos.x
	Settings.berubah.emit()                        # misalnya mutu gambar turun otomatis saat jari menekan
	ui.touch.refresh()
	await _secs(0.4)
	yes(ui.touch._base == b and w.player.pos.x < x - 10.0, "perubahan pengaturan tidak melepas analog")
	await jari(0, b, false)
	x = w.player.pos.x
	await _secs(0.4)
	yes(Kendali.stick == Vector2.ZERO and absf(w.player.pos.x - x) < 6.0, "berhenti saat analog dilepas")


func _bersamaan() -> void:
	var b: Vector2 = ui.touch._rumah()
	await jari(0, b, true)
	await geser(0, b + Vector2(40, 0))
	await _secs(0.3)
	await jari(1, pusat("lari"), true)
	await jari(1, pusat("lari"), false)
	yes(Kendali.run() and ui.touch._finger == 0, "tombol lari menyala sambil memegang analog")
	var x := w.player.pos.x
	await _secs(0.8)
	yes(w.player.anim == "lari" and w.player.pos.x > x + 60.0, "berlari dengan dua jari, anim %s" % w.player.anim)
	await jari(1, pusat("lari"), true)
	await jari(1, pusat("lari"), false)
	yes(not Kendali.run(), "ketukan kedua memadamkan lari")
	await jari(1, pusat("lari"), true)
	ui.touch._process(0.7)                          # layar tersendat tepat saat tombol diketuk
	await jari(1, pusat("lari"), false)
	yes(Kendali.run(), "ketukan saat layar tersendat tetap terbaca sebagai ketukan")
	await jari(1, pusat("lari"), true)
	await jari(1, pusat("lari"), false)
	# jari kedua membuka tas, lalu menutupnya, sementara analog tidak pernah dilepas
	await jari(1, pusat("tas"), true)
	await jari(1, pusat("tas"), false)
	yes(ui.stack.size() == 1, "tas terbuka oleh jari kedua")
	yes(ui.touch._finger == 0, "analog tetap dikenali saat jendela terbuka")
	await _wait(12)
	var x_btn: Button = null
	for q: Button in ui.root.find_children("*", "Button", true, false):
		if q.tooltip_text == Db.t("Tutup") and q.is_visible_in_tree(): x_btn = q
	var at := (x_btn.get_global_rect().get_center() - ui.root.position) / ui.root.scale.x
	await jari(1, at, true)
	await jari(1, at, false)
	await _wait(4)
	yes(ui.stack.is_empty(), "jari kedua menutup jendela saat analog masih dipegang")
	x = w.player.pos.x
	await _secs(0.7)
	yes(w.player.pos.x > x + 20.0, "analog langsung berfungsi lagi tanpa diangkat")
	# tombol interaksi sambil bergerak
	await jari(2, pusat("interaksi"), true)
	yes(ui.touch._finger == 0, "tombol interaksi tidak melepas analog")
	await jari(2, pusat("interaksi"), false)
	while ui.busy(): ui.closed(ui.stack[-1])
	await jari(0, b, false)
	# jari pertama di tombol, jari kedua di analog
	await jari(0, pusat("aksi"), true)
	await jari(1, b, true)
	await geser(1, b + Vector2(-40, 0))
	await jari(0, pusat("aksi"), false)
	while ui.busy(): ui.closed(ui.stack[-1])
	x = w.player.pos.x
	await _until_free()
	await _secs(0.6)
	yes(w.player.pos.x < x - 15.0, "analog dengan jari kedua")
	await jari(1, b, false)
	yes(Kendali.stick == Vector2.ZERO, "tidak ada masukan tertinggal")


func _until_free() -> void:
	while w.player.busy > 0.0:
		await get_tree().process_frame


func _tertinggal() -> void:
	var b: Vector2 = ui.touch._rumah()
	# jari diangkat saat jendela terbuka
	await jari(0, b, true)
	await geser(0, b + Vector2(40, 0))
	ui.menu("tas")
	await _wait()
	await jari(0, b + Vector2(40, 0), false)
	ui.closed(ui.stack[-1])
	var x := w.player.pos.x
	await _secs(0.5)
	yes(absf(w.player.pos.x - x) < 6.0, "jari yang diangkat di balik jendela tidak meninggalkan gerak")
	# lepasnya jari tidak pernah dilaporkan sistem, lalu jari yang sama menyentuh lagi
	await jari(0, b, true)
	await geser(0, b + Vector2(40, 0))
	ui.touch.terima(_sentuhan(0, b, true))
	yes(ui.touch._finger == 0, "sentuhan ulang dikenali")
	ui.notification(NOTIFICATION_APPLICATION_PAUSED)
	yes(Kendali.stick == Vector2.ZERO and ui.touch._finger < 0, "aplikasi ditinggalkan: semua dilepas")
	await jari(0, b, false)
	# tombol lari padam sendiri setelah berhenti
	await jari(1, pusat("lari"), true)
	await jari(1, pusat("lari"), false)
	await _secs(1.2)
	yes(not Kendali.tombol_lari, "tombol lari tidak terkunci")
	# menekan interaksi saat masih bekerja: diingat, tidak hilang
	w.player.pos = Vector2(Db.map.tempat.rumah[0], Db.map.tempat.rumah[1] - 6)
	w.player.face(Vector2.UP, true)
	w.player.play_action("ambil", 0.25)
	w.interact()
	yes(ui.stack.is_empty(), "belum terbuka selagi bekerja")
	for i in 40:                                       # waktu dunia melambat kalau mesin ujinya sibuk
		if ui.busy(): break
		await _secs(0.08)
	yes(ui.busy(), "tombol interaksi yang ditekan terlalu cepat tetap dijalankan" + _keadaan())
	while ui.busy(): ui.closed(ui.stack[-1])


func _sentuhan(i: int, p: Vector2, tekan: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p * ui.root.scale.x + ui.root.position
	e.pressed = tekan
	return e


func _papan_ketik() -> void:
	var b: Vector2 = ui.touch._rumah()
	var at := w.player.pos
	var f := HalBaru.new()
	ui.window([f], 0, Vector2(400, 250))
	await _wait()
	f._a.grab_focus()
	await _wait()
	yes(Settings.mengetik(), "kolom tulisan aktif")
	var k := ui.root.scale
	var sz := ui.root.size
	var px := Settings.pixel_scale
	var win := get_window()
	var asal := win.size
	win.size = Vector2i(asal.x, asal.y / 3)          # papan ketik memotong tinggi layar
	Settings.apply_display()
	ui.fit()
	await _wait()
	yes(ui.root.scale == k and ui.root.size == sz and Settings.pixel_scale == px, "skala layar tidak berubah saat papan ketik muncul")
	yes(ui._turn == null, "tidak muncul ajakan memutar layar")
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	yes(ui.stack.size() == 1 and not Settings.mengetik(), "tombol kembali hanya menutup papan ketik")
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	yes(ui.stack.size() == 1, "tombol kembali yang datang beruntun tidak menutup jendela")
	win.size = asal
	Settings.apply_display()
	await _wait()
	f._a.grab_focus()
	f._a.text_submitted.emit("Budi")
	await _wait()
	yes(f._b.has_focus() and ui.stack.size() == 1, "Enter pindah ke kolom kedua, bukan memulai permainan")
	f._b.text_submitted.emit("Kebun")
	await _wait()
	yes(ui.stack.size() == 1 and not Settings.mengetik(), "Enter di kolom terakhir menutup papan ketik saja")
	await _secs(0.6)
	ui.closed(ui.stack[-1])
	yes(w.player.pos == at and main.world == w, "pemain tidak berpindah dan dunia tidak diulang")
	await jari(0, b, true)
	await geser(0, b + Vector2(40, 0))
	await _secs(0.5)
	yes(w.player.pos.x > at.x + 10.0, "analog normal setelah papan ketik ditutup")
	await jari(0, b, false)
	ui.jeda()
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	yes(ui.stack.is_empty(), "tanpa papan ketik, tombol kembali menutup jendela")


## HP lambat: ketukan kedua baru terbaca sesudah gambar yang tersendat. Jamnya diisi sendiri supaya hasilnya pasti.
func _sendat() -> void:
	var e := InputEventAction.new()
	e.action = "kiri"
	e.pressed = true
	for d in [[3, 720, true], [30, 420, false], [3, 1300, false]]:             # [banyak gambar, milidetik antar ketukan, lari?]
		Kendali.lepas()
		Kendali.catat(e, 5000000)
		for i in d[0]: Kendali.jaga(5000000 + i)
		Kendali.catat(e, 5000000 + d[1])
		yes(Kendali.kilat == d[2], "ketuk dua kali berjarak %d ms dan %d gambar" % [d[1], d[0]])
	Kendali.lepas()


func _pc() -> void:
	Settings.values.sentuh = "mati"
	Settings.berubah.emit()
	await _wait()
	yes(not ui.touch.visible, "tombol sentuh hilang di PC")
	w.player.pos = Vector2(-1587, 1738)                # lapangan desa: tidak ada kendaraan lewat yang menahan pemain
	for d in [[KEY_D, Vector2.RIGHT], [KEY_A, Vector2.LEFT], [KEY_S, Vector2.DOWN], [KEY_W, Vector2.UP]]:
		var p := w.player.pos
		await tombol(d[0], true)
		await _secs(0.35)
		yes(w.player.anim == "jalan", "berjalan, bukan berlari: " + w.player.anim + _keadaan())
		await tombol(d[0], false)
		yes((w.player.pos - p).dot(d[1]) > 8.0, "arah %s" % d[1])
		await _secs(0.4)
	# ketuk dua kali lalu tahan
	var p := w.player.pos
	await ketuk(KEY_D)
	await tombol(KEY_D, true)
	await _secs(0.5)
	yes(Kendali.kilat and w.player.anim == "lari", "ketuk dua kali berarti lari")
	await tombol(KEY_W, true)
	await tombol(KEY_D, false)
	await _secs(0.2)
	yes(Kendali.run(), "ganti arah tidak menghentikan lari")
	await tombol(KEY_W, false)
	await _secs(0.3)
	yes(not Kendali.run(), "lari berakhir setelah tombol dilepas")
	await ketuk(KEY_D)
	await _secs(0.5)
	await tombol(KEY_D, true)
	yes(not Kendali.kilat, "dua ketukan yang jauh tidak berarti lari")
	await tombol(KEY_SHIFT, true)
	await _secs(0.4)
	yes(w.player.anim == "lari", "Shift untuk lari")
	await tombol(KEY_SHIFT, false)
	await tombol(KEY_D, false)
	await _secs(0.4)
	# klik tanah tidak menggerakkan pemain
	p = w.player.pos
	for q in [Vector2(90, 200), Vector2(400, 160), Vector2(320, 220)]:
		for t in [true, false]:
			var m := InputEventMouseButton.new()
			m.button_index = MOUSE_BUTTON_LEFT
			m.position = _layar(q)
			m.global_position = m.position
			m.pressed = t
			Input.parse_input_event(m)
			await _wait(2)
	await _secs(0.8)
	yes(w.player.pos.distance_to(p) < 1.0 and w.player.path.is_empty(), "klik tetikus tidak menggerakkan pemain")
	while ui.busy(): ui.closed(ui.stack[-1])
	# tombol jendela
	for d in [[KEY_I, "HalTas"], [KEY_M, "HalPeta"], [KEY_J, "HalMisi"], [KEY_ESCAPE, "HalJeda"]]:
		await ketuk(d[0])
		yes(ui.stack.size() == 1 and ui.stack[-1]._page.get_script().get_global_name() == d[1], "tombol membuka " + d[1])
		await ketuk(KEY_ESCAPE)
		yes(ui.stack.is_empty(), "Esc menutup " + d[1])
	# E membuka pintu, Spasi menggarap pohon, F naik kendaraan
	w.player.pos = Vector2(Db.map.tempat.rumah[0], Db.map.tempat.rumah[1] - 6)
	await _secs(0.2)
	await ketuk(KEY_E)
	yes(ui.busy(), "E membuka rumah")
	while ui.busy(): ui.closed(ui.stack[-1])
	var k: String = Game.sim.s.palms.keys().filter(func(q): return Game.sim.s.palms[q].is_ripe())[0]
	w.player.pos = w.palms[k].position + Vector2(0, 22)
	await _secs(0.2)
	yes(not w.garapan.is_empty(), "ada yang bisa digarap")
	await ketuk(KEY_SPACE)
	await _secs(1.6)
	yes(Game.sim.s.stat("panen") >= 1.0, "Spasi memanen")
	while ui.busy(): ui.closed(ui.stack[-1])
	Game.sim.s.vehicles["sepeda"] = {"bbm": 0.0, "kondisi": 100.0, "mogok": false, "lots": [], "x": w.player.pos.x + 30.0, "y": w.player.pos.y + 20.0, "arah": 4}
	w.refresh_parked()
	await _until_free()
	await ketuk(KEY_F)
	yes(w.player.vehicle == "sepeda", "F naik kendaraan")
	await _secs(0.3)
	await ketuk(KEY_F)
	yes(w.player.vehicle == "", "F turun kendaraan")
	# kendaraan yang parkir di samping pintu tidak merebut tombol interaksi, ke mana pun pemain menghadap
	w.player.pos = Vector2(Db.map.tempat.rumah[0], Db.map.tempat.rumah[1] - 6)
	Game.sim.s.vehicles["sepeda"].merge({"x": w.player.pos.x + 14.0, "y": w.player.pos.y + 14.0}, true)
	w.refresh_parked()
	await _until_free()
	await _secs(0.2)
	yes(w.target.get("jenis", "") == "pintu" and w.dekat_kendaraan, "pintu didahulukan dari sepeda di sampingnya, sasaran %s" % w.target.get("teks", "-"))
	# panduan PC memuat kalimat yang diminta dan tidak muncul di Android
	ui.panduan()
	await _wait()
	var teks: Array = ui.stack[-1].find_children("*", "Label", true, false).map(func(l): return l.text)
	for t in ["SELAMAT DATANG DI VERSI PC", "Gunakan WASD untuk bergerak.", "Tekan dua kali tombol arah untuk berlari.", "Tekan E untuk berinteraksi dengan NPC dan objek.", "Tekan I untuk membuka inventory.", "Tekan M untuk melihat peta.", "Tekan ESC untuk membuka menu."]:
		yes(teks.has(t), "panduan PC: " + t)
	ui.closed(ui.stack[-1])
	Settings.values.sentuh = "selalu"
	Settings.berubah.emit()
	ui.panduan()
	await _wait()
	teks = ui.stack[-1].find_children("*", "Label", true, false).map(func(l): return l.text)
	yes(not teks.any(func(t): return "WASD" in t or "ESC" in t or "Tekan E" in t), "panduan Android tanpa petunjuk papan ketik")
	ui.closed(ui.stack[-1])
