extends "res://tests/kontrol.gd"
## Satu giliran kerja penuh lewat permainan sungguhan: buka papan kerja, mulai, kerjakan titiknya, mainkan permainan kecilnya, lalu terima upah.
## godot --headless --path . res://tests/gim.tscn -- sentuh | ketik

const GILIRAN := ["mekanik", "pedagang", "pemadam", "guru"]      ## bersama-sama memakai keenam jenis permainan

var pakai_jari := true
var jenis_main := {}


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	pakai_jari = not OS.get_cmdline_user_args().has("ketik")
	SaveStore.dir = "user://gim"
	for i in range(1, 4): SaveStore.erase(i)
	Settings.values.sentuh = "selalu" if pakai_jari else "mati"
	Settings.values.getar = false
	get_window().size = Vector2i(1280, 720)
	Settings.apply_display()
	main = load("res://main.tscn").instantiate()
	add_child(main)
	ui = main.ui
	await _wait()
	Game.start_new(1, "Uji", "Kebun Uji")
	var s := Game.sim.s
	s.level = 12
	s.flags["jembatan"] = true
	s.rehat = 0.0
	main._enter()
	w = main.world
	Engine.time_scale = 3.0
	for id in GILIRAN:
		await _kerja(id)
	for g in [["beda", "arisan"], ["tawar", "sponsor"], ["ring", "sparring"]]:
		await _lepas(g[0], g[1])
	for j in Db.gims:
		yes(jenis_main.has(j), "jenis permainan dimainkan: " + j)
	for id in ["angkot_desa", "ojek", "bus"]:
		await _angkutan(id)
	Kendali.lepas()
	print("gim: %d benar, %d salah" % [ok_n, bad])
	get_tree().quit(1 if bad > 0 else 0)


## Permainan milik cerita, dibuka langsung seperti saat langkahnya dikerjakan.
func _lepas(j: String, isi: String) -> void:
	var dapat := [-1.0]
	Gim.buka(ui, j, isi, func(v: float): dapat[0] = v)
	await _secs(0.3)
	await _main(ui.stack[-1]._page)
	yes(dapat[0] >= 70.0, "%s: nilainya diterima, %s" % [j, dapat[0]])
	yes(not ui.busy(), j + ": jendelanya tertutup")
	while ui.busy(): ui.closed(ui.stack[-1])
	# kesalahan juga harus terbaca: semua dijawab keliru, nilainya rendah
	Gim.buka(ui, j, isi, func(v: float): dapat[0] = v)
	await _secs(0.3)
	var g: Gim = ui.stack[-1]._page
	g.mulai()
	var sisa := 60.0
	while g.babak == "main" and sisa > 0.0:
		await get_tree().process_frame
		sisa -= get_process_delta_time()
		if g is GimTawar and g.jawab >= 0:
			g.lanjut()
		elif g.jalan():
			if g is GimBeda and g.jawab < 0: g.pilih((g.beda + 1) % (g.baris.size() + 1))
			elif g is GimTawar: g.pilih(_terbaik(g, -1.0))
			elif g is GimRing and g.fase == "isyarat": g.pilih((g.gerak + 1) % 3)
	yes(g.babak == "hasil" and g.nilai() < 45.0, "%s: jawaban keliru bernilai rendah, %d" % [j, g.nilai()])
	g._akhiri()
	await _secs(0.3)
	yes(not ui.busy() and dapat[0] < 45.0, j + ": nilai rendah diterima")


## Kalimat yang paling menguntungkan kedua pihak. `arah` -1 untuk yang paling buruk.
func _terbaik(g: GimTawar, arah := 1.0) -> int:
	var b: Dictionary = g.d.babak[g.hasil.size()]
	var best := 0
	for i in 3:
		if arah * minf(b.p[g.acak[i]][1], b.p[g.acak[i]][2]) > arah * minf(b.p[g.acak[best]][1], b.p[g.acak[best]][2]):
			best = i
	return best


## Tekan sebuah tombol di layar: dengan jari, atau dengan fokus lalu Enter.
func pencet(b: Button) -> void:
	if pakai_jari:
		var p := get_viewport().get_screen_transform() * b.get_global_rect().get_center()
		for t in [true, false]:
			var e := InputEventScreenTouch.new()
			e.index = 0
			e.position = p
			e.pressed = t
			Input.parse_input_event(e)
			await _wait(2)
	else:
		b.focus_mode = Control.FOCUS_ALL
		b.grab_focus()
		await ketuk(KEY_ENTER)
	await _wait(2)


func cari(teks: String) -> Button:
	for b in ui.stack[-1].find_children("*", "Button", true, false):
		if b.text.strip_edges() == teks and b.is_visible_in_tree():
			return b
	return null


## Tombol interaksi: E, atau tombol di kanan bawah layar.
func pakai() -> void:
	if pakai_jari:
		await jari(0, pusat("interaksi"), true)
		await jari(0, pusat("interaksi"), false)
	else:
		await ketuk(KEY_E)
	await _wait(3)


func _kerja(id: String) -> void:
	var s := Game.sim.s
	var d := Kerja.def(id)
	s.hour = float(d.jam[0]) + 1.0
	s.energy = s.max_energy()
	while Tempat.libur(s, d.tempat) or not Kerja.hari_kerja(s, d):
		s.day += 1
	var uang := s.money
	w.player.pos = w.grid.unstuck(Tempat.titik(d.tempat) + Vector2(0, 4), Pemain.HALF)
	await _secs(0.4)
	if not await _lewat_papan(id):
		eq_mulai(id)
	yes(Tugas.dari(s, "kerja") == id, id + ": giliran dimulai")
	var jaga := 0
	while Tugas.ada(s) and jaga < 60:
		jaga += 1
		var l := Tugas.sasaran(s)
		if l.is_empty():
			break
		w.player.pos = w.grid.unstuck(Vector2(l[0].at[0], l[0].at[1]) if l[0].at is Array else l[0].at, Pemain.HALF)
		w.player.stop()
		await _secs(0.5)
		yes(w.target.get("jenis", "") == "tugas", "%s: penanda kerja bisa dipakai, %s" % [id, w.target.get("jenis", "-")])
		await pakai()
		await _secs(0.3)
		if ui.busy() and ui.stack[-1]._page is Gim:
			await _main(ui.stack[-1]._page)
		else:
			await _secs(1.6)
	yes(not Tugas.ada(s), id + ": giliran selesai")
	await _secs(0.6)
	yes(ui.busy() and ui.stack[-1]._page is HalHasil, id + ": jendela hasil terbuka")
	yes(s.money > uang, id + ": upah diterima")
	yes(Kerja.catatan(s, id).bintang >= 2, "%s: dikerjakan dengan baik, bintang %d" % [id, Kerja.catatan(s, id).bintang])
	if ui.busy():
		var b := cari(Db.t("Selesai"))
		yes(b != null, id + ": tombol Selesai ada")
		if b != null:
			await pencet(b)
	await _secs(0.4)
	yes(not ui.busy(), id + ": kembali ke dunia")
	while ui.busy(): ui.closed(ui.stack[-1])


## Naik angkutan umum lewat tombol yang sama dengan pemain: naik, pilih tujuan, lalu minta berhenti atau lewati perjalanan.
func _angkutan(id: String) -> void:
	var s := Game.sim.s
	s.hour = 9.0
	s.weather = "cerah"
	s.active_vehicle = ""
	w.traffic.atur_ulang()
	var m: Mobil = w.traffic.per_id[id]
	for i in 400:
		if m.st == "singgah" and m.ke >= 0 and (not m.dekat or m.wait > 3.0):
			w.pindah(w.traffic._samping(m))
			w.player.face(m.pos - w.player.pos, true)              # pemain yang mau naik menghadap kendaraannya
			m.wait = 12.0
			break
		await _secs(0.3)
	for i in 60:                                               # mesin yang sibuk perlu beberapa bingkai untuk memuat tempat baru
		m.wait = maxf(m.wait, 12.0)
		await _secs(0.2)
		if w.target.get("jenis", "") == "umum":
			break
	yes(w.target.get("jenis", "") == "umum" and w.target.get("id", "") == id, "%s: sasaran %s, kendaraan %s sejauh %d, layar %s, kendali %s, sibuk %.1f %s" % [id, w.target, m.st, w.player.pos.distance_to(m.pos), ui.stack.map(func(l): return "%s %s" % [l.get_script().get_global_name(), l.get("lines") if l is Dialog else (l._page.get_script().get_global_name() if "_page" in l and l._page != null else "")]), w.control, w.player.busy, w.player.anim])
	var uang := s.money
	await pakai()
	yes(ui.busy() and ui.stack[-1]._page is HalAngkut, id + ": halaman angkutan terbuka")
	if not ui.busy():
		return
	var l := w.tumpang.daftar(m)
	var b: Button = null
	for x: Button in ui.stack[-1].find_children("*", "Button", true, false):
		if x.text.begins_with(l[1].nama): b = x
	yes(b != null, "%s: tombol tujuan %s" % [id, l[1].nama])
	await pencet(b)
	await _secs(0.5)
	yes(w.tumpang.m == m and not ui.busy() and not Game.paused and not w.player.visible, id + ": pemain duduk di dalam")
	yes(s.money == uang - int(l[1].ongkos), id + ": ongkos dibayar")
	yes(ui.hud._ride.visible, id + ": papan kendaraan tampil")
	yes((m.varian == "motor_ob") == (id == "ojek"), id + ": gambar boncengan")
	await _secs(4.0)
	yes(w.player.pos.distance_to(m.pos) < 1.0 and w.view.has_point(m.pos), "%s: kamera ikut, jarak %d, menumpang %s, jam %.2f" % [id, w.player.pos.distance_to(m.pos), w.tumpang.m != null, s.hour])
	if id == "bus":                                    # Spasi atau tombol aksi: langsung sampai
		if pakai_jari:
			await jari(0, pusat("aksi"), true)
			await jari(0, pusat("aksi"), false)
		else:
			await ketuk(KEY_SPACE)
		await _secs(4.0)
		yes(w.tumpang.m == null and w.player.visible and w.player.pos.distance_to(l[1].at) < 90.0, "%s: langsung sampai, jarak %d" % [id, w.player.pos.distance_to(l[1].at)])
		yes(w.control and not Game.paused, id + ": kembali bisa berjalan")
	else:
		await pakai()
		await _secs(11.0)
		yes(w.tumpang.m == null and w.player.visible, id + ": turun setelah minta berhenti")
	yes(m.varian != "motor_ob", id + ": boncengan kosong lagi")
	while ui.busy(): ui.closed(ui.stack[-1])


## Tempat yang dijaga orang membuka percakapan, bukan papan. Kerjanya dimulai langsung.
func eq_mulai(id: String) -> void:
	var why := Kerja.mulai(Game.sim, id)
	yes(why == "", "%s: mulai lewat orangnya, %s" % [id, why])


## Mulai lewat halaman tempatnya, seperti pemain. Kembali false kalau tempat itu tidak punya pintu.
func _lewat_papan(id: String) -> bool:
	await pakai()
	await _secs(0.3)
	if not ui.busy():
		yes(false, id + ": tidak ada yang terbuka di " + str(Kerja.def(id).tempat))
		return false
	if ui.stack[-1] is Dialog:
		while ui.busy(): ui.closed(ui.stack[-1])
		return false
	for i in 4:
		var b := cari(Db.t("Mulai kerja"))
		if b != null:
			var gulung: Array = ui.stack[-1].find_children("*", "ScrollContainer", true, false)
			if not gulung.is_empty():
				gulung[0].ensure_control_visible(b)
				await _wait(3)
			await pencet(b)
			await _secs(0.4)
			while ui.busy(): ui.closed(ui.stack[-1])
			return Tugas.ada(Game.sim.s)
		ui.stack[-1].next_tab(1)
		await _wait(3)
	while ui.busy(): ui.closed(ui.stack[-1])
	return false


# ---------------------------------------------------------------- memainkan
func _main(g: Gim) -> void:
	jenis_main[g.jenis] = true
	yes(g.babak == "siap", "%s: mulai dari petunjuk" % g.jenis)
	await pencet(cari(Db.t("Mulai")))
	yes(g.babak == "main", "%s: permainan berjalan" % g.jenis)
	var sisa := 90.0
	while g.babak == "main" and sisa > 0.0:
		await get_tree().process_frame
		sisa -= get_process_delta_time()
		if (g is GimKuis or g is GimTawar) and g.jawab >= 0:
			await _tekan(g)
			continue
		if not g.jalan():
			continue
		if g is GimIrama:
			if absf(g.jarum - g.pita) < float(g.d.lebar) * 0.34:
				await _tekan(g)
		elif g is GimTahan:
			await _tahan(g)
		elif g is GimPilah:
			await _pilih(g, int(g.kini[2]))
		elif g is GimUrut:
			await _pilih(g, g.acak.find(g.maju))
		elif g is GimKuis:
			await _pilih(g, g.acak.find(0))
		elif g is GimBeda:
			if g.jawab < 0: await _pilih(g, g.beda)
		elif g is GimTawar:
			await _pilih(g, _terbaik(g))
		elif g is GimRing:
			if g.fase == "isyarat": await _pilih(g, g.gerak)
		elif g is GimKasir:
			var kurang: int = g.bayar - g.total() - g.nampan
			var i := GimKasir.UANG.size() - 1
			while i >= 0 and GimKasir.UANG[i] > kurang:
				i -= 1
			if i >= 0: await _pilih(g, i)
			else: await _tekan(g)
	Kendali.lepas()
	yes(g.babak == "hasil", "%s: selesai dimainkan" % g.jenis)
	yes(g.nilai() >= 70.0, "%s: nilai %d" % [g.jenis, g.nilai()])
	await _secs(0.3)
	var b := cari(Db.t("Lanjut"))
	yes(b != null, "%s: tombol Lanjut ada" % g.jenis)
	if b != null:
		await pencet(b)
	await _secs(0.3)


func _tekan(g: Gim) -> void:
	if pakai_jari:
		await pencet(cari(Db.t({"irama": "Sekarang!", "kasir": "Serahkan", "kuis": "Lanjut", "tawar": "Lanjut"}[g.jenis])))
	else:
		await ketuk(KEY_SPACE)


func _pilih(g: Gim, i: int) -> void:
	if not pakai_jari:
		await ketuk(KEY_1 + i)
		return
	if g is GimBeda:                                   # barisnya tombol tanpa tulisan sendiri
		var l := g.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
		yes(l.size() == g.baris.size() + 1, "beda: setiap baris punya tombol")
		await pencet(l[i])
		return
	var teks: String
	match g.jenis:
		"tawar": teks = g.d.babak[g.hasil.size()].p[g.acak[i]][0]
		"ring": teks = [Db.t("Hindari"), Db.t("Tangkis"), Db.t("Balas")][i]
		"pilah": teks = g.d.wadah[i][0]
		"urut": teks = g.d.langkah[g.acak[i]]
		"kuis": teks = g.kini.p[g.acak[i]]
		"kasir": teks = "+" + Fmt.num(GimKasir.UANG[i])
	var b := cari(teks)
	yes(b != null, "%s: pilihan terlihat: %s" % [g.jenis, teks])
	if b != null:
		await pencet(b)


## Tahan dan lepas mengikuti pita, sampai permainannya selesai.
func _tahan(g: GimTahan) -> void:
	var naik := false
	var tombol_ := cari(Db.t("Tahan"))
	var p := get_viewport().get_screen_transform() * tombol_.get_global_rect().get_center()
	while g.babak == "main" and g.jalan():
		await get_tree().process_frame
		var mau: bool = g.letak + g.laju * 0.35 < g._pita(g.t + 0.2)
		if mau == naik:
			continue
		naik = mau
		if pakai_jari:
			var e := InputEventScreenTouch.new()
			e.index = 0
			e.position = p
			e.pressed = naik
			Input.parse_input_event(e)
		else:
			await tombol(KEY_SPACE, naik)
	if pakai_jari:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = p
		e.pressed = false
		Input.parse_input_event(e)
	else:
		await tombol(KEY_SPACE, false)
