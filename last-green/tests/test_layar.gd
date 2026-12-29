extends RefCounted
## Alur layar lewat sentuhan: judul, permainan baru, prolog, menu, pengaturan, tata letak tombol, simpan, dan muat.

const Bot := preload("res://tests/bot.gd")

var t: Variant


func test_alur_judul() -> void:
	Settings.data["show_touch"] = 1
	var tr_ := func(k: String) -> String: return t.root.tr(k)
	for s in SaveGame.SLOTS + 1:
		SaveGame.erase(s)
	t.change_scene_to_file("res://scenes/menus/title.tscn")
	await t.scene_changed
	var b := Bot.new()
	b.t = t
	b.shots = OS.get_environment("REKAM")
	await b.frames(20)
	await b.press(tr_.call("ui.kredit"))
	await b.frames(10)
	await b.snap("kredit")
	_inside("kredit")
	await b.press(tr_.call("ui.setelan"))
	await b.frames(10)
	await b.snap("setelan_judul")
	_inside("pengaturan")
	await b.press("English")
	await b.frames(10)
	t.eq(TranslationServer.get_locale(), "en", "bahasa berganti")
	await b.press("Bahasa Indonesia")
	await b.frames(10)
	await b.press(tr_.call("ui.main_baru"))
	await b.frames(10)
	await b.snap("main_baru")
	_inside("main baru")
	await b.press(tr_.call("ui.sulit_2"))
	await b.press(tr_.call("ui.mulai"))
	await b.frames(80)
	await b.snap("prolog")
	for i in 40:  # ketuk sampai prolog selesai
		if Router.world:
			break
		await b.tap(Vector2(320, 180))
		await b.frames(12)
		if i == 9:
			await b.frames(90)
			await b.snap("prolog_padam")
		if i == 16:
			await b.frames(120)
			await b.snap("prolog_tunas")
	await b.frames(60)
	t.ok(Router.world != null and Game.level_id == "rusun", "prolog masuk ke Rusun Melati (%s)" % b.fail)
	t.eq(int(Game.difficulty), 2, "kesulitan yang dipilih terpakai")
	await b.snap("mulai")
	# Menu di dalam permainan.
	await b.tap(b.ui.touch.center("bag"))
	await b.frames(6)
	t.ok(b.ui.menu.visible and t.paused, "tombol tas membuka menu dan menjeda")
	for k: String in ["ui.tab_rakit", "ui.tab_misi", "ui.tab_peta", "ui.tab_sistem"]:
		if tr_.call(k) != k:
			await b.press(tr_.call(k))
			await b.frames(4)
	b.ui.menu.open("system")
	await b.frames(4)
	for k: String in ["ui.set_audio", "ui.set_kontrol", "ui.set_akses"]:
		await b.press(tr_.call(k))
		await b.frames(6)
		await b.snap(k.get_slice(".", 1))
	await b.press(tr_.call("ui.set_kontrol"))
	await b.press(tr_.call("ui.atur_letak"))
	await b.frames(8)
	await b.snap("tata_letak")
	var before := b.ui.touch.center("attack")
	b._touch(0, before, true)
	await b.frames(3)
	for i in 5:
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = t.root.get_final_transform() * (before + Vector2(-8, -6) * (i + 1))
		Input.parse_input_event(e)
		await b.frames(2)
	b._touch(0, before + Vector2(-40, -30), false)
	await b.frames(4)
	await b.press(tr_.call("ui.selesai"))
	await b.frames(6)
	t.ok(b.ui.touch.center("attack").distance_to(before + Vector2(-40, -30)) < 4.0, "tombol serang berpindah (%s -> %s)" % [before, b.ui.touch.center("attack")])
	Settings.put("layout", {}, false)
	b.ui.menu.close()
	await b.frames(6)
	t.ok(not t.paused, "menu tertutup, permainan jalan lagi")
	# Simpan manual lalu muat dari judul.
	Game.give(&"besi", 4)
	Events.open_screen.emit(&"save", null)
	await b.frames(6)
	await b.press(tr_.call("ui.simpan"))
	await b.frames(6)
	await b.snap("simpan")
	var slot := ""
	for n in t.root.find_children("*", "Button", true, false):
		if (n as Button).is_visible_in_tree() and tr_.call("ui.kosong") in (n as Button).text:
			slot = n.text
			break
	await b.press(slot)
	await b.frames(20)
	t.ok(not SaveGame.peek(1).is_empty(), "simpanan manual tertulis (%s)" % b.fail)
	Router.to_title()
	for i in 200:
		if Router.world == null and not Router.busy:
			break
		await b.frames(1)
	await b.frames(40)
	Game.new_game("Kosong", 0)
	await b.press(tr_.call("ui.muat"))
	await b.frames(10)
	await b.snap("muat")
	_inside("muat")
	for n in t.root.find_children("*", "Button", true, false):
		if (n as Button).is_visible_in_tree() and (tr_.call("ui.slot") % 1) in (n as Button).text:
			slot = n.text
	await b.press(slot)
	await b.frames(80)
	t.eq(Game.bag.count(&"besi"), 4, "simpanan manual termuat dari layar judul")
	for s in SaveGame.SLOTS + 1:
		SaveGame.erase(s)


## Semua tombol yang terlihat harus berada di dalam layar.
func _inside(what: String) -> void:
	var view: Rect2 = t.root.get_visible_rect().grow(1.0)
	for n in t.root.find_children("*", "Button", true, false):
		if n.is_visible_in_tree() and not n.find_parent("*Scroll*"):
			t.ok(view.encloses(n.get_global_rect()), "%s: tombol di dalam layar %s" % [what, n.get_global_rect()])


func test_tombol_kembali_android() -> void:
	Settings.data["show_touch"] = 1
	Game.new_game("Uji", 1)
	var w: GameWorld = await t.enter("rusun", "mulai")
	t.root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await t.process_frame
	t.ok(w.ui.menu.visible, "tombol kembali membuka menu")
	t.root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await t.process_frame
	t.ok(not w.ui.menu.visible, "tombol kembali menutup menu")
	t.root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await t.process_frame
	t.ok(w.ui.menu.visible and t.paused, "aplikasi ke latar belakang menjeda permainan")
	w.ui.menu.close()


## Perangkat lemah: grafik turun sendiri setelah tersendat lama, tidak karena sendatan sesaat, dan tidak pernah di bawah Rendah.
func test_grafik_turun_otomatis() -> void:
	Settings.data["graphics"] = 2
	Settings.data["auto_graphics"] = true
	var g := FrameGuard.new()
	t.root.add_child(g)
	g.set_process(false)
	var run := func(sec: float, fps: float) -> void:
		for i in int(sec * 10.0):
			g.feed(0.1, fps)
	run.call(20.0, 58.0)
	t.eq(Settings.effects(), 2, "lancar: preset tetap")
	run.call(3.0, 14.0)
	run.call(10.0, 55.0)
	run.call(3.0, 14.0)
	t.eq(Settings.effects(), 2, "sendatan sesaat diabaikan")
	run.call(9.0, 18.0)
	t.eq(Settings.effects(), 1, "tersendat lama: turun satu tingkat")
	run.call(40.0, 18.0)
	t.eq(Settings.effects(), 0, "berhenti di Rendah")
	Settings.data["auto_graphics"] = false
	Settings.data["graphics"] = 2
	run.call(40.0, 10.0)
	t.eq(Settings.effects(), 2, "bisa dimatikan")
	g.queue_free()
	Settings.data["auto_graphics"] = true
	Settings.data["graphics"] = 1


## Ruang uji (tests/ruang_uji.tscn): tiap pilihan cerita dan bos membuka area yang benar.
func test_ruang_uji() -> void:
	var folder := SaveGame.folder
	var room: Node = (load("res://tests/ruang_uji.tscn") as PackedScene).instantiate()
	t.root.add_child(room)
	await t.scene_changed
	for table: Dictionary in [room.BOSSES, room.STORY]:
		for k: String in table:
			room._go(table[k][0], table[k][1], table[k][2], table[k][3] if table[k].size() > 3 else "")
			await t.scene_changed
			await t.frames(20)
			t.eq(Router.world.level.level_id, table[k][0], "ruang uji: " + k)
			if table[k].size() > 3:
				t.ok(not Game.flag(table[k][3]) and not Router.world.level.find_children("*", "BossArena", true, false).is_empty(), k + " siap dilawan")
	room.queue_free()
	SaveGame.folder = folder
