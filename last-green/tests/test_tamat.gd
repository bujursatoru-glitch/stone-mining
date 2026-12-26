extends RefCounted
## Bab 1 dimainkan dari awal sampai akhir oleh pemain otomatis lewat sentuhan, tanpa jalan pintas.

const Bot := preload("res://tests/bot.gd")

var t: Variant


func test_bab1() -> void:
	Settings.data["show_touch"] = 1
	Settings.data["language"] = "id"
	Game.new_game("Uji", 1)
	await t.enter("rusun", "mulai")
	var b := Bot.new()
	b.t = t
	b.pick = int(OS.get_environment("PILIH"))
	b.shots = OS.get_environment("REKAM")
	seed(int(OS.get_environment("BENIH")) + 7)
	if b.shots != "":
		RenderingServer.render_loop_enabled = false  # hidup lagi hanya saat memotret; perlu --fixed-fps 60
	var ok := await play(b)
	t.ok(ok, "Bab 1 tamat (%s)" % b.fail)
	print("   selesai: waktu %s, robot %d, wadah %d, jatuh %d, sentuhan %d" % [UiKit.time_text(Game.play_time), Game.stats.robot, Game.stats.wadah, b.deaths, b.taps])


func play(b: Bot) -> bool:
	var last := ""
	var tries := 0
	while not Game.flag("bab1_tamat"):
		while await b.settle():
			pass
		var s := Game.quests.step(&"utama")
		if s.is_empty():
			break
		if s.id == last:
			tries += 1
			if tries > 6:
				b.fail = "macet di langkah %s: %s" % [last, b.fail]
				return false
		else:
			b.note("== %s (kesehatan %d, lapar %d, haus %d)" % [s.id, Game.health, Game.hunger, Game.thirst])
			last = s.id
			tries = 0
			await b.snap(String(s.id))
		b.fail = ""
		await step(b, s)
	while b.ui and b.ui.dialogue.active:
		await b.settle()
	await b.frames(20)
	t.ok(b.ui.overlay is ChapterEnd, "layar akhir bab muncul")
	await b.snap("akhir_bab")
	await b.press(t.root.tr("ui.terus_jelajah"))
	await b.frames(10)
	t.ok(not t.paused, "permainan berlanjut setelah akhir bab")
	return Game.flag("bab1_tamat")


func step(b: Bot, s: Dictionary) -> void:
	var here := func() -> bool: return Game.quests.step(&"utama").get("id", "") != s.id
	match String(s.id):
		"ambil_tongkat":
			await b.gather(here, "rusun")
		"keluar":
			await b.goto_level("distrik")
			await b.walk(b.world.level.marker("rusun") + Vector2(0, 30), 10.0, 10.0, here)
		"cari_bekal", "bahan_generator":
			await b.gather(here, s.at[0] if s.has("at") else "")
		"daya_minimarket":
			await b.goto_level("minimarket")
			for i in [0, 2]:
				var sw := b.by_uid("minimarket:saklar%d" % i)
				if not here.call() and not sw.is_done():
					await b.use(sw)
		"bebaskan_mira", "bicara_raka":
			await b.goto_level(s.at[0])
			for n: Npc in b.things("Npc"):
				if n.who == ("mira" if s.id == "bebaskan_mira" else "raka"):
					await b.use(n)
					break
		"perbaiki_generator":
			await b.goto_level("laundry")
			await b.use(b.by_uid("laundry:generator"))
		"rakit_senjata":
			var need := DB.recipes[&"tongkat_kejut"].ingredients
			await b.gather(func() -> bool: return Game.bag.has_all(need), "")
			await b.goto_level("laundry")
			await b.craft(&"tongkat_kejut", "laundry:meja")
		"kartu":
			await b.goto_level("laundry")
			for n: Npc in b.things("Npc"):
				if n.who == "raka":
					await b.use(n)
					break
			await b.goto_level("distrik")
			await b.use(b.by_uid("distrik:pos_ronda"))
		"gerbang":
			await b.goto_level("distrik")
			await b.use(b.by_uid("distrik:terminal"))
		"kalahkan_b07":
			await b.goto_level("distrik")
			await b.boss()
		"pasang_inti":
			for i in 40:
				if Game.bag.count(&"inti_daya") > 0:
					break
				for p in b.world.level.find_children("*", "Pickup", true, false):
					if p.item == &"inti_daya":
						await b.walk(p.global_position, 8.0, 20.0)
						break
				await b.frames(10)
			await b.goto_level("laundry")
			await b.use(b.by_uid("laundry:inti"))
		_:
			await b.goto_level(s.at[0])
			await b.walk(b.world.level.marker(s.at[1]), 8.0, 30.0, here)
			await b.frames(20)


## Tiga misi sampingan, dari percakapan pertama sampai hadiah.
func test_sampingan() -> void:
	Settings.data["show_touch"] = 1
	Game.new_game("Uji", 1)
	Game.give(&"tongkat_kejut")
	Game.give(&"perban", 5)
	for f: String in ["di_luar", "masuk_minimarket", "daya_minimarket", "mira_bebas", "di_laundry", "kenal_raka", "generator_nyala"]:
		Game.flags[f] = true
	Game.quests.active[&"utama"] = 10
	await t.enter("laundry", "masuk")
	var b := Bot.new()
	b.t = t
	b.shots = OS.get_environment("REKAM")
	await b.frames(20)
	await _talk(b, "raka")
	await _talk(b, "mira")
	await b.use(_note(b, "peta_raka"))
	for q: StringName in [&"s_obat", &"s_foto", &"s_taman"]:
		t.ok(Game.quests.active.has(q), "misi %s dimulai (%s)" % [q, b.fail])
	var all := func() -> bool: return Game.test("item:obat&item:perban") and Game.bag.count(&"foto") >= 3
	t.ok(await b.gather(all, "apotek"), "obat dan foto terkumpul (%s)" % b.fail)
	await b.goto_level("distrik")
	await b.use(b.by_uid("distrik:tunas"))
	t.ok(Game.bag.count(&"benih") == 1, "benih didapat (%s)" % b.fail)
	await b.goto_level("laundry")
	await b.use(b.by_uid("laundry:kebun"))
	await _talk(b, "raka")
	await _talk(b, "mira")
	for q: String in ["s_obat", "s_foto", "s_taman"]:
		t.ok(Game.test("done:" + q), "misi %s selesai (%s)" % [q, b.fail])
	t.ok(Game.armor == &"rompi" and Game.bag.capacity == 24, "hadiah diterima")
	t.eq([Game.bag.count(&"foto"), Game.bag.count(&"benih")], [0, 0], "barang misi diserahkan")


func _talk(b: Bot, who: String) -> void:
	for n: Npc in b.things("Npc"):
		if n.who == who:
			await b.use(n)
	await b.frames(5)


func _note(b: Bot, id: String) -> Note:
	for n: Note in b.things("Note"):
		if n.note_id == id:
			return n
	return null
