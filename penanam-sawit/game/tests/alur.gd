extends Node
## Memainkan permainan lewat dunia dan antarmuka sungguhan: berjalan, mengetuk, menekan tombol di jendela.
## godot --headless --path . res://tests/alur.tscn -- [awal|usaha|kendaraan|akhir]

var main: Node
var ui: Antarmuka
var w: World
var s: GameState
var ok_n := 0
var bad := 0


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	var part: String = (OS.get_cmdline_user_args() + PackedStringArray(["awal"]))[0]
	SaveStore.dir = "user://alur_" + part
	for i in range(1, 4): SaveStore.erase(i)
	Engine.time_scale = 16.0
	Engine.max_fps = 0
	main = load("res://main.tscn").instantiate()
	add_child(main)
	ui = main.ui
	await _wait(3)
	await call("_" + part)
	print("%s: %d benar, %d salah" % [part, ok_n, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func yes(c: bool, what: String) -> void:
	if c:
		ok_n += 1
	else:
		bad += 1
		print("  SALAH: ", what)


## Tunggu sampai syarat benar, paling lama sekian detik permainan.
func until(f: Callable, what: String, secs := 40.0) -> bool:
	var t := 0.0
	while t < secs:
		if f.call():
			ok_n += 1
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	bad += 1
	print("  SALAH (habis waktu): ", what, " pos ", w.player.pos if w != null else Vector2.ZERO, " layar ", ui.stack)
	return false


## Tekan tombol yang teksnya diawali `text`.
func click(text: String) -> bool:
	for i in 90:
		for b: Button in ui.root.find_children("*", "Button", true, false):
			if b.text.begins_with(text) and b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion():
				b.pressed.emit()
				await _wait(2)
				ok_n += 1
				return true
		for d in ui.stack:
			if d is Dialog and d._text.visible_characters >= 0:
				d._next()
		await get_tree().process_frame
	bad += 1
	print("  SALAH: tombol tidak ada: ", text, " di ", ui.root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return b.text))
	return false


func close_all() -> void:
	while ui.busy():
		ui.closed(ui.stack[-1])
		await _wait(1)


func start(seed_ := 5, days := 0) -> void:
	Game.start_new(1, "Uji", "Kebun Uji")
	var sim := Sim.new_game("Uji", "Kebun Uji", seed_)
	if days > 0:
		Bot.new(sim).play(days)
		sim.s.hour = 8.0
	Game.sim = sim
	main._enter()
	w = main.world
	s = sim.s
	await _wait(3)


## Datangi satu sasaran lalu pakai. Bot berjalan lewat `go_to`; pemain sungguhan memakai WASD atau analog.
func tap(p: Vector2) -> void:
	var t := w._target_at(p)
	if t.is_empty():
		yes(false, "tidak ada sasaran di %s" % p)
		return
	if w.player.pos.distance_to(t.pos) > t.r:
		var side: Vector2 = (w.player.pos - t.pos).normalized() * 20.0 if t.jenis == "titik" else Vector2(0, 14)
		w.player.go_to(t.pos + side)
		await until(func(): return w.player.path.is_empty(), "berjalan ke sasaran", 90.0)
	if not ui.busy():
		var full := w.describe(t)
		if not full.is_empty(): w.use(full)
	await _wait(2)


func act_on(k: String, tool: String, f: Callable, what: String) -> void:
	w.tool = tool
	await tap(w.palms[k].position)
	await until(f, what)
	await until(func(): return w.player.busy <= 0.0, "selesai bergerak")
	await close_all()


# ---------------------------------------------------------------- hari pertama sampai menjual dan menanam
func _awal() -> void:
	main._title_pick("baru")
	await click("Mulai")
	await click("Mulai bertani")
	w = main.world
	s = Game.sim.s
	yes(ui.busy(), "dialog pembuka tampil")
	while ui.busy():
		await click("Lanjut" if ui.stack[-1]._i < ui.stack[-1].lines.size() - 1 else "Selesai")
	yes(w.control, "pemain bisa bergerak")
	var ripe: Array = s.palms.keys().filter(func(k): return s.palms[k].is_ripe())
	yes(ripe.size() >= 1, "ada pohon matang di awal")
	await act_on(ripe[0], "auto", func(): return s.stat("panen") >= 1.0, "panen dengan mengetuk pohon")
	yes(s.bag.total_kg() > 0.0, "tandan masuk tas")
	for k in s.palms.keys().slice(0, 2):
		var before: float = s.palms[k].weeds
		if before > 5.0:
			await act_on(k, "sabit", func(): return s.palms[k].weeds < before, "sabit " + k)
	for k in s.palms.keys().slice(0, 3):
		var before: float = s.palms[k].water
		await act_on(k, "gembor", func(): return s.palms[k].water > before + 5.0, "siram " + k)
	for k in ripe.slice(1):
		await act_on(k, "auto", func(): return not s.palms[k].is_ripe(), "panen " + k)
	for k in s.palms.keys():
		if Quests.ready_to_finish(s, "u1"): break
		await act_on(k, "sabit", func(): return s.palms[k].weeds < 20.0, "sabit lagi")
	yes(Quests.ready_to_finish(s, "u1"), "misi pertama siap diserahkan")
	main._talk("pak_tani")
	await click("Selesaikan")
	yes(s.quests.u1.st == "selesai", "misi pertama selesai")
	await click("Misi")
	await click("Siap")
	yes(s.quests.get("u2", {}).get("st", "") == "aktif", "misi kedua diterima")
	await close_all()
	# menjual ke Pak Joko lewat pintunya
	s.hour = 9.0
	var lapak: Dictionary = Db.map.bangunan.filter(func(b): return b.id == "lapak")[0]
	await tap(Vector2(lapak.pintu[0], lapak.pintu[1]))
	await until(func(): return ui.busy(), "berjalan ke lapak dan membukanya", 90.0)
	if ui.stack[-1] is Dialog:                       # Pak Joko berdiri di depan lapaknya
		await click("Jual tandan")
	var money := s.money
	await click("Jual semua")
	yes(s.money > money and s.bag.lots.is_empty(), "uang bertambah setelah menjual")
	await close_all()
	# bibit, bersihkan, tanam
	var nur: Dictionary = Db.map.bangunan.filter(func(b): return b.id == "pembibitan")[0]
	await tap(Vector2(nur.pintu[0], nur.pintu[1]))
	await until(func(): return ui.busy(), "berjalan ke pembibitan", 90.0)
	if ui.stack[-1] is Dialog:
		await click("Lihat bibit")
	var had := s.bag.count("bibit_rakyat")
	await click(Fmt.rp(Game.sim.price_of("bibit_rakyat")))
	await click(Fmt.rp(Game.sim.price_of("bibit_rakyat")))
	yes(s.bag.count("bibit_rakyat") == had + 2, "dua bibit dibeli, punya %d" % s.bag.count("bibit_rakyat"))
	await close_all()
	var empty: Array = s.spots.keys().filter(func(k): return k.begins_with("pemula") and not s.palms.has(k))
	for k in empty.slice(0, 2):
		if Game.sim.suggest(k) == "bersihkan":
			await act_on(k, "auto", func(): return Game.sim.suggest(k) != "bersihkan", "bersihkan " + k)
		await act_on(k, "auto", func(): return s.palms.has(k), "tanam " + k)
	yes(s.palms.size() == 7, "tujuh pohon")
	# tidur lewat pintu rumah
	var door: Dictionary = Db.map.bangunan.filter(func(b): return b.id == "rumah")[0]
	await tap(Vector2(door.pintu[0], door.pintu[1] - 12))
	await until(func(): return ui.busy(), "masuk rumah", 90.0)
	yes(Istirahat.tolak(s) != "", "siang hari belum bisa tidur sampai besok")
	while ui.busy(): ui.closed(ui.stack[-1])
	s.hour = 20.0
	main._door("rumah")
	await _wait(2)
	await click("Tidur")
	await until(func(): return s.day == 2 and ui.busy() and ui.stack[-1] is Layar, "laporan pagi")
	await _wait(60)
	await click("Mulai hari")
	yes(w.control and not Game.paused, "hari kedua berjalan")
	yes(Quests.ready_to_finish(s, "u2") or s.stat("jual_kg") < 60.0, "langkah misi kedua terhitung")
	# begadang
	s.hour = 23.95
	await until(func(): return s.day == 3, "lewat tengah malam")
	s.hour = 1.95
	await until(func(): return ui.busy() and ui.stack[-1] is Layar and s.hour >= 6.0, "tertidur lewat pukul dua", 60.0)
	yes(s.energy < s.max_energy(), "energi tidak penuh setelah tertidur di kebun")
	await _wait(60)
	await close_all()
	# simpan, muat, dan bandingkan
	yes(Game.save_now() == "", "simpan")
	var money2 := s.money
	main.show_title()
	await _wait(5)
	yes(main.title != null and ui.world == null, "kembali ke judul")
	main._title_pick("lanjut")
	await _wait(5)
	yes(Game.sim.s.money == money2 and Game.sim.s.palms.size() == 7, "muat ulang sama")


# ---------------------------------------------------------------- bangunan, pekerja, dokumen, hutan, sungai, semua warga
func _usaha() -> void:
	await start(3, 9)
	s.money = 90000000
	s.level = 12
	s.karier = 7
	s.vehicles = {}
	s.active_vehicle = ""
	w.player.mount("")
	w.refresh_everything()
	for id in ["gudang", "timbang"]:
		if s.has_fac(id): continue
		main._ask("lot", id)
		await click("Bangun")
		yes(s.has_fac(id), "bangun " + id)
		await close_all()
	main._service("pak_rahmat")
	for i in 12:
		if s.docs.size() >= Db.docs.size() or not await click_maybe("Urus"): break
	await close_all()
	yes(s.docs.size() >= 1, "dokumen diurus: %s" % [s.docs])
	var had := s.workers.size()
	ui.menu("pekerja")
	if not s.candidates.is_empty() and s.workers.size() < 3:
		await click("Rekrut")
		yes(s.workers.size() > had, "rekrut pekerja")
	await close_all()
	# hutan dan sungai
	if s.forage.is_empty(): s.forage = [{"i": 0, "id": "rotan"}]
	var f: Dictionary = s.forage[0]
	w.sync_world()
	var n := s.bag.count(f.id)
	w.player.pos = w.grid.unstuck(Vector2(Db.map.hutan[int(f.i)][0], Db.map.hutan[int(f.i)][1] + 30), w.player.half)
	await tap(Vector2(Db.map.hutan[int(f.i)][0], Db.map.hutan[int(f.i)][1]))
	await until(func(): return s.bag.count(f.id) > n, "ambil hasil hutan")
	await until(func(): return w.player.busy <= 0.0, "selesai")
	if s.trash.is_empty(): s.trash = [0]
	w.sync_world()
	var t: int = int(s.trash[0])
	w.player.pos = w.grid.unstuck(Vector2(Db.map.sampah[t][0] + 26, Db.map.sampah[t][1]), w.player.half)
	await tap(Vector2(Db.map.sampah[t][0], Db.map.sampah[t][1]))
	await until(func(): return not s.trash.has(t) and not s.trash.has(float(t)), "pungut sampah")
	await until(func(): return w.player.busy <= 0.0, "selesai")
	yes(not Db.plots.any(func(p): return "hutan" in p.id), "hutan tidak dijual")
	# setiap warga, setiap giliran bicara, dan hadiah
	s.bag.add("madu", Db.npcs.size())
	for d in Db.npcs:
		for turn in 5:
			main._talk(d.id)
			yes(ui.stack.size() == 1 and ui.stack[-1].lines[0] != "", "bicara " + d.id)
			await _wait(1)
			await close_all()
		main._talk(d.id)
		await click("Beri hadiah")
		await click("Madu")
		await close_all()
		yes(int(s.gifted.get(d.id, 0)) == s.day, "hadiah untuk " + d.id)
	# semua papan, pintu, dan lahan
	for ember in w._targets.values():
		for x in ember.duplicate():
			if x.jenis in ["petunjuk", "papan", "lot", "pintu"]:
				main._ask(x.jenis, x.id)
				await _wait(1)
				await close_all()
	yes(true, "semua pintu dan papan terbuka tanpa galat")
	# gudang: pindah semua bolak-balik
	s.bag.add_lot({"m": [], "q": "B", "kg": 20.0, "n": 1})
	main._ask("lot", "gudang")
	await click("Simpan semua")
	yes(s.bag.lots.is_empty() and s.store.total_kg() >= 20.0, "tandan pindah ke gudang")
	await click("Ambil semua")
	yes(s.bag.total_kg() > 0.0, "tandan kembali ke tas")
	await close_all()


func click_maybe(text: String) -> bool:
	for b: Button in ui.root.find_children("*", "Button", true, false):
		if b.text.begins_with(text) and b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion():
			b.pressed.emit()
			await _wait(2)
			return true
	return false


# ---------------------------------------------------------------- setiap kendaraan dikemudikan acak: tidak boleh macet
func _kendaraan() -> void:
	await start(3, 2)
	s.money = 900000000
	s.level = 20
	s.karier = 7
	for d in Db.docs: s.docs[d.id] = 0
	for f in Db.facilities: s.facilities[f.id] = {"lv": 1, "kondisi": 100.0, "mogok": false}
	# jembatan rusak menahan pejalan
	yes(not s.flags.get("jembatan", false), "jembatan masih rusak")
	w.player.pos = w.grid.unstuck(Vector2(Db.map.tempat.jembatan[0] - 60, Db.map.tempat.jembatan[1]), w.player.half)
	Kendali.stick = Vector2.RIGHT
	var x0 := w.player.pos.x
	await _secs(8.0)
	yes(w.player.pos.x < Db.map.jembatan.x0 * 32.0 + 130.0, "tidak bisa menyeberang jembatan rusak")
	Kendali.stick = Vector2.ZERO
	s.flags["jembatan"] = true
	w.refresh_bridge()
	w.player.go_to(Vector2(Db.map.tempat.pelabuhan[0], Db.map.tempat.pelabuhan[1] + 10))
	await until(func(): return w.player.pos.x > 2500.0, "menyeberang lewat jalur otomatis", 90.0)
	w.player.stop()
	await close_all()
	main._service("andi")
	for v in Db.vehicles:
		if not s.vehicles.has(v.id):
			await click(Fmt.rp(v.harga))
		yes(s.vehicles.has(v.id), "beli " + v.id)
	await close_all()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for v in Db.vehicles:
		if not v.get("air", false):                        # kendaraan darat mulai dari jalan desa, bukan dari dermaga tempat perahu tadi merapat
			w.player.mount("")
			w.player.pos = w.grid.unstuck(Vector2(700, 1515), Vector2(v.badan[0], v.badan[1]))
		yes(w.player.mount(v.id) == "", "naik " + v.id)
		var travelled := 0.0
		var stuck := 0
		for leg in 26:
			s.vehicles[v.id].bbm = maxf(5.0, float(v.tangki))
			s.vehicles[v.id].kondisi = 90.0
			var from := w.player.pos
			Kendali.stick = Vector2.from_angle(rng.randf() * TAU)
			await _secs(1.3)
			travelled += from.distance_to(w.player.pos)
			var here := w.player.pos
			if w.grid.slide(here, w.player.half, Vector2.ZERO, w.player.afloat()).distance_to(here) > 0.5: stuck += 1
			# dari mana pun harus ada arah keluar
			var free := false
			for a in 8:
				if w.grid.slide(here, w.player.half, Vector2.from_angle(a * TAU / 8) * 6.0, w.player.afloat()).distance_to(here) > 3.0: free = true
			if not free: stuck += 1
		Kendali.stick = Vector2.ZERO
		yes(stuck == 0, "%s macet %d kali" % [v.id, stuck])
		yes(travelled > 500.0, "%s bergerak %d" % [v.id, int(travelled)])
	# kehabisan bahan bakar tetap bisa bergerak pelan atau turun
	w.player.mount("motor")
	s.vehicles.motor.bbm = 0.0
	Kendali.stick = Vector2.LEFT
	var p0 := w.player.pos
	await _secs(2.0)
	Kendali.stick = Vector2.RIGHT
	await _secs(2.0)
	yes(w.player.pos.distance_to(p0) > 0.0 or w.player.mount("") == "", "tanpa bahan bakar tidak terjebak")
	Kendali.stick = Vector2.ZERO
	s.bag.add("bbm", 1)
	yes(Game.sim.refuel() and s.vehicles.motor.bbm > 0.0, "isi bahan bakar")
	# turun lewat tombol, kendaraan tinggal di tempatnya, lalu naik lagi dengan mendekat
	w.toggle_vehicle()
	await until(func(): return w.player.vehicle == "" and w.player.busy <= 0.0, "turun dari motor")
	for v in s.vehicles:
		if v != "motor": s.vehicles[v].x += 2000.0       # kendaraan lain diparkir jauh, supaya yang terdekat pasti motornya
	w.refresh_parked()
	yes(w.parked.has("motor") and w.parked.motor.pos.distance_to(w.player.pos) < 70.0, "motor terparkir di dekat pemain")
	w.toggle_vehicle()
	yes(w.player.vehicle == "motor" and not w.parked.has("motor"), "naik lagi ke motor yang sama")
	# mogok di jalan, lalu diperbaiki dengan kit
	s.vehicles.motor.mogok = true
	Kendali.stick = Vector2.LEFT
	await _secs(1.0)
	p0 = w.player.pos
	await _secs(1.0)
	yes(w.player.pos.distance_to(p0) < 2.0, "kendaraan mogok tidak jalan")
	Kendali.stick = Vector2.ZERO
	s.bag.add("kit_servis", 1)
	main._ask("mogok", "motor")
	await click("Perbaiki")
	yes(not s.vehicles.motor.mogok, "mogok diperbaiki")
	await close_all()
	# perahu hanya bisa ditinggalkan di tepi
	w._dismount()
	await until(func(): return w.player.busy <= 0.0, "turun lagi")
	yes(w.player.mount("perahu") == "" and w.player.afloat() and w.grid.is_water(w.player.pos), "perahu di air")
	w.player.pos = w.grid.unstuck(Vector2(Db.map.sungai[30][0], 30 * 64), w.player.half, true)
	yes(not w._dismount(), "tidak bisa turun di tengah sungai")
	Kendali.stick = Vector2.LEFT
	for i in 40:
		await _secs(0.3)
		if w._shore(): break
	Kendali.stick = Vector2.ZERO
	yes(w._dismount() and not w.grid.is_water(w.player.pos), "turun di tepi sungai")


func _secs(t: float) -> void:
	while t > 0.0:
		await get_tree().process_frame
		t -= minf(get_process_delta_time(), 0.05)


# ---------------------------------------------------------------- malam penghargaan, lalu tetap bermain
func _akhir() -> void:
	Game.start_new(1, "Uji", "Kebun Uji")
	var sim := Sim.new_game("Uji", "Kebun Uji", 1)
	var bot := Bot.new(sim)
	for d in 90:
		if sim.award_ready(): break
		bot.day()
		if sim.s.quests.get("u11", {}).get("st", "") == "selesai": break
	yes(sim.award_ready() or sim.s.quests.get("u11", {}).get("st", "") == "selesai", "bot sampai di akhir cerita, hari %d" % sim.s.day)
	if not sim.award_ready():
		sim.s.quests.u11 = {"st": "aktif"}
		sim.s.flags.erase("penghargaan")
	Game.sim = sim
	main._enter()
	w = main.world
	s = sim.s
	s.hour = 19.0
	await _wait(3)
	yes(sim.award_ready(), "undangan berlaku")
	main._door("balai")
	yes(ui.busy() and ui.stack[-1] is Penghargaan, "malam penghargaan dimulai")
	for i in 5: await click("Lanjut")
	await click("Kembali ke kebun")
	yes(not ui.busy() and not sim.award_ready(), "penghargaan diterima sekali")
	var day := s.day
	main._sleep(false)
	await until(func(): return s.day == day + 1 and ui.busy(), "permainan berlanjut setelah tamat")
