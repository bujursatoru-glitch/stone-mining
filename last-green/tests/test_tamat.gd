extends RefCounted
## Bab 1 dimainkan dari awal sampai akhir oleh pemain otomatis lewat sentuhan, tanpa jalan pintas.

const Bot := preload("res://tests/bot.gd")

var t: Variant


func test_bab1() -> void:
	Settings.data["show_touch"] = 1
	Settings.data["language"] = "id"
	Game.new_game("Uji", int(OS.get_environment("SULIT")) if OS.has_environment("SULIT") else 1)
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


## Seluruh cerita tanpa berhenti: membuka mata di rusun sampai layar tamat.
func test_penuh() -> void:
	Settings.data["show_touch"] = 1
	Settings.data["language"] = "id"
	Game.new_game("Uji", int(OS.get_environment("SULIT")) if OS.has_environment("SULIT") else 1)
	await t.enter("rusun", "mulai")
	var b := Bot.new()
	b.t = t
	b.pick = int(OS.get_environment("PILIH"))
	seed(int(OS.get_environment("BENIH")) + 7)
	var ok := await play(b)
	t.ok(ok, "Bab 1 tamat (%s)" % b.fail)
	if ok:
		ok = await play_story(b)
		t.ok(ok, "cerita tamat (%s)" % b.fail)
	print("   selesai: sulit %d, waktu %s, robot %d, wadah %d, jatuh %d, sentuhan %d" % [Game.difficulty, UiKit.time_text(Game.play_time), Game.stats.robot, Game.stats.wadah, b.deaths, b.taps])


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
	for i in 60:
		if b.chapters_seen > 0:
			break
		await b.settle()
		await b.frames(5)
	t.ok(b.chapters_seen > 0, "layar akhir bab muncul")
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


## Bab 2 sampai layar tamat, langkah demi langkah menurut penunjuk misi. Mulai dari keadaan setelah Bab 1.
func test_cerita() -> void:
	Settings.data["show_touch"] = 1
	Settings.data["language"] = "id"
	Game.new_game("Uji", int(OS.get_environment("SULIT")) if OS.has_environment("SULIT") else 1)
	var from := OS.get_environment("DARI")  # melanjutkan dari simpanan bab tertentu
	if from != "":
		Game.from_data(JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [OS.get_environment("SIMPAN"), from])))
		if OS.has_environment("SULIT"):
			Game.difficulty = int(OS.get_environment("SULIT")) as Game.Difficulty
	else:
		after_bab1()
	await t.enter(Game.level_id, Game.marker)
	var b := Bot.new()
	b.t = t
	b.pick = int(OS.get_environment("PILIH"))
	b.shots = OS.get_environment("REKAM")
	seed(int(OS.get_environment("BENIH")) + 7)
	if b.shots != "":
		RenderingServer.render_loop_enabled = false
	var ok := await play_story(b)
	t.ok(ok, "cerita tamat (%s)" % b.fail)
	print("   selesai: waktu %s, robot %d, wadah %d, jatuh %d, sentuhan %d, tas %s" % [UiKit.time_text(Game.play_time), Game.stats.robot, Game.stats.wadah, b.deaths, b.taps, Game.bag.slots.map(func(x: Variant) -> String: return "" if x == null else "%s:%s" % [x.id, x.n])])


## Keadaan pemain yang baru menamatkan Bab 1 (barang sesuai rata-rata uji bab1).
static func after_bab1() -> void:
	for f: String in ["di_luar", "masuk_minimarket", "daya_minimarket", "mira_bebas", "di_laundry", "kenal_raka", "generator_nyala", "lihat_gerbang", "gerbang_terbuka", "b07_bertemu", "b07_kalah"]:
		Game.flags[f] = true
	for id: StringName in [&"tongkat_mekanik", &"tongkat_kejut"]:
		Game.give(id)
	for row: Array in [[&"perban", 4], [&"sarden", 2], [&"air_bersih", 3], [&"besi", 5], [&"kabel", 2], [&"kain", 3], [&"plastik", 2], [&"kayu", 3]]:
		Game.give(row[0], row[1])
	Game.quests.active.clear()
	Game.quests.done.append(&"utama")
	Game.level_id = "laundry"
	Game.marker = "masuk"
	Game.set_flag(&"bab1_tamat")


func main_quest() -> StringName:
	for q: StringName in Game.quests.active:
		if Game.quests.is_main(q):
			return q
	return &""


func play_story(b: Bot) -> bool:
	var last := ""
	var tries := 0
	var chapter := &""
	for guard in 400:
		while await b.settle():
			pass
		if b.ui.overlay is EndingView:
			return await _ending(b)
		var q := main_quest()
		if q == &"":
			await b.frames(10)
			if Game.flag("tamat"):
				continue
			b.fail = "tidak ada misi utama yang aktif; selesai %s" % [Game.quests.done]
			return false
		if q != chapter:
			chapter = q
			if OS.has_environment("SIMPAN"):
				Game.position = b.player.global_position
				var f := FileAccess.open("%s/%s.json" % [OS.get_environment("SIMPAN"), q], FileAccess.WRITE)
				f.store_string(JSON.stringify(Game.to_data()))
		var s := Game.quests.step(q)
		var key := "%s/%s" % [q, s.id]
		if key == last:
			tries += 1
			if tries > 6:
				b.fail = "macet di langkah %s: %s" % [last, b.fail]
				if OS.has_environment("GAGAL"):  # keadaan saat macet, untuk diperiksa
					Game.position = b.player.global_position
					FileAccess.open(OS.get_environment("GAGAL"), FileAccess.WRITE).store_string(JSON.stringify(Game.to_data()))
				return false
		else:
			b.note("== %s (kesehatan %d, jatuh %d, luka bos %d)" % [key, Game.health, b.deaths, b.hurt])
			last = key
			tries = 0
			await b.snap(key.replace("/", "_"))
		b.fail = ""
		await story_step(b, q, s)
		await b.frames(6)
	b.fail = "terlalu lama"
	return false


## Satu langkah misi, hanya memakai petunjuk yang juga dilihat pemain: area tujuan, penanda, dan benda di sana.
func story_step(b: Bot, q: StringName, s: Dictionary) -> void:
	var here := func() -> bool: return Game.quests.step(q).get("id", "") != s.id
	if s.has("collect"):
		await b.gather(here, "")
		return
	if s.id == "masker":
		var need := DB.recipes[&"masker"].ingredients
		await b.gather(func() -> bool: return Game.bag.has_all(need), "")
		await b.goto_level("laundry")
		await b.craft(&"masker", "laundry:meja")
		return
	if not s.has("at"):
		await b.frames(30)
		return
	if not await b.goto_level(s.at[0]):
		return
	if here.call():
		return
	if s.id == "tahan":  # malam rumah jatuh: berdiri di depan pintu laundry sampai semuanya selesai
		var siege := b.world.level.find_children("*", "Siege", true, false)[0] as Siege
		await b.walk(siege.global_position + Vector2(0, 40), 20.0, 40.0, func() -> bool: return siege._on)
		if await t.until(func() -> bool: return siege._on, 4.0):
			b.note("malam itu: %d gelombang, pintu %.0f" % [await _hold(b, siege), siege.hp if is_instance_valid(siege) else 0.0])
		return
	if s.id == "bebaskan":
		await _free_laras(b, here)
		return
	var n := b.by_flag(s.flag)
	if n is ActionPoint:
		var needs: Dictionary = n.needs
		if not needs.is_empty() and not Game.bag.has_all(needs):
			b.note("mencari %s" % needs)
			await b.gather(func() -> bool: return Game.bag.has_all(needs), "")
			if not Game.bag.has_all(needs):
				b.note("bahan habis: istirahat dulu")
				await b.goto_level("taman" if Game.flag("rumah_jatuh") else "laundry")
				Game.rest()
			await b.goto_level(s.at[0])
			n = b.by_flag(s.flag)
		await b.use(n)
	elif n is PowerSwitch:
		await _power(b, n.group, here)
	elif n is BossArena:
		if b.deaths > _lost.get(s.flag, b.deaths):
			await _prepare(b)
			await b.goto_level(s.at[0])
		_lost[s.flag] = b.deaths
		await _rest_up(b)
		b.hurt = 0.0
		b.opened = 0
		var ok := await b.boss(260.0, s.flag)
		b.note("bos %s: %s, luka %d, celah %d, senjata %s aus %d%%" % [s.flag, "menang" if ok else "belum", b.hurt, b.opened, Game.weapon, Game.wear.get(String(Game.weapon), 0.0)])
	else:
		for npc: Npc in b.things("Npc"):
			if npc.who == s.at[1] and npc.can_interact():
				await b.use(npc)
				return
		await b.walk(b.world.level.marker(s.at[1]), 8.0, 40.0, here)
		await b.frames(20)
		if not here.call():  # sudah di tempat: bicara dengan orang terdekat
			var near: Npc = null
			for npc: Npc in b.things("Npc"):
				if npc.can_interact() and npc.global_position.distance_to(b.player.global_position) < (160.0 if near == null else near.global_position.distance_to(b.player.global_position)):
					near = npc
			if near:
				await b.use(near)
			else:
				for ap: ActionPoint in b.things("ActionPoint"):
					if ap.can_interact() and ap.global_position.distance_to(b.player.global_position) < 120.0:
						await b.use(ap)
						break


## Kalah dari bos: pulang, cari obat, dan pakai poin keahlian sebelum mencoba lagi.
var _lost := {}
func _prepare(b: Bot) -> void:
	var medic := func() -> int: return Game.bag.count(&"perban") + 2 * Game.bag.count(&"obat")
	var bandage := func() -> void:
		while Crafting.craft(DB.recipes[&"perban"], RecipeData.Station.FIELD):
			pass
	for id: String in ["keras_kepala", "tangan_cermat", "perut_baja", "tangan_cermat", "bangkit_lagi", "ayunan_mantap", "langkah_balas", "demi_mereka", "penghancur"]:
		SkillTree.learn(id)
	bandage.call()
	await b.gather(func() -> bool:
		bandage.call()
		return medic.call() >= 6)
	if Game.worn(Game.weapon):  # senjata tumpul: pulang ke meja kerja
		await b.goto_level("taman" if Game.flag("rumah_jatuh") else "laundry")
		Game.repair(Game.weapon)
	b.note("bersiap lagi: perban %d, obat %d, keahlian %s" % [Game.bag.count(&"perban"), Game.bag.count(&"obat"), Game.skills.keys()])


## Sebelum bos: minum dan membalut bila perlu, seperti pemain yang hati-hati.
func _rest_up(b: Bot) -> void:
	while await b.loot_nearest(420.0):  # wadah di dekat pintu arena
		pass
	for i in 6:
		if Game.health > 75.0:
			return
		b._hp_low = 0.0
		for id: StringName in [&"perban", &"obat"]:
			if Game.bag.count(id) > 0:
				b.player.use_item(id)
				await b.frames(150)
				break


func _power(b: Bot, group: String, here: Callable) -> void:
	for i in b.things("PowerSwitch").size():
		for sw: PowerSwitch in b.things("PowerSwitch"):
			if sw.group == group and sw.index == i and not here.call() and (sw.pattern[i] == "1") != sw.is_done():
				await b.use(sw)
				break


## Genap: diam-diam mengambil kunci. Ganjil: menyalakan listrik dan menghadapi yang datang.
func _free_laras(b: Bot, here: Callable) -> void:
	if b.pick % 2 == 0:
		for c: LootContainer in b.things("LootContainer"):
			if c.guaranteed.has("kunci_mal") and not c.is_done():
				await b.use(c)
	elif not Game.flag("daya_mal"):
		await _power(b, "mal", func() -> bool: return Game.flag("daya_mal"))
	if not here.call():
		await b.use(b.by_flag("laras_selamat"))


func _ending(b: Bot) -> bool:
	await b.snap("tamat_awal")
	var v := b.ui.overlay as EndingView
	for i in 60:
		if v._done:
			break
		await b.tap(Vector2(320, 180))
		await b.frames(40)
	t.ok(v._done, "ringkasan akhir muncul")
	t.ok(Settings.get("data").get("finished", false), "tingkat Abyss terbuka")
	t.ok((Settings.value("endings") as Array).has(EndingView.choice()), "akhir %s tercatat" % EndingView.choice())
	await b.frames(60)
	await b.snap("tamat_ringkasan")
	b.note("tamat; misi selesai: %s" % [Game.quests.done])
	var done := Game.flag("tamat")
	# Keputusan bisa diulang dari simpanan tepat sebelum percakapan terakhir.
	await b.press(t.root.tr("ui.ulang_pilihan"))
	t.ok(await t.until(func() -> bool: return not Router.busy and Router.world != null and not Game.flag("keputusan"), 6.0), "kembali ke sebelum keputusan")
	t.ok(Game.flag("inang_kalah") and Game.quests.step(&"bab5").get("id", "") == "ibu", "Ibu menunggu di sana")
	return done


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
	t.ok(Game.armor == &"rompi" and Game.bag.capacity == 32, "hadiah diterima")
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


## Misi sampingan Bab 2 sampai 4: Apartemen 12, Protokol yang Hilang, Satu Kursi Kosong, dan Kebun Terakhir.
func test_sampingan2() -> void:
	Settings.data["show_touch"] = 1
	Game.new_game("Uji", 1)
	after_bab1()
	for f: String in ["bab2_mulai", "punya_masker", "di_metro", "tahu_warga", "pompa_1", "pompa_2", "lihat_banjir", "spora_kalah", "spora_bertemu", "pesan_ibu", "bab2_tamat",
			"di_taman", "masuk_mal", "dengar_laras", "daya_mal", "laras_selamat", "punya_abyss"]:
		Game.flags[f] = true
	Game.quests.active.clear()
	Game.quests.done.append(&"bab2")
	Game.quests.active[&"bab3"] = 4
	Game.give(&"kayu", 4)
	Game.give(&"besi", 4)
	Game.give(&"perban", 4)
	await t.enter("laundry", "masuk")
	var b := Bot.new()
	b.t = t
	b.shots = OS.get_environment("REKAM")
	seed(int(OS.get_environment("BENIH")) + 3)
	await b.frames(20)
	# Kursi
	await _talk(b, "raka")
	t.ok(Game.quests.active.has(&"s_kursi"), "misi kursi dimulai (%s)" % b.fail)
	await _talk(b, "raka")
	t.ok(Game.flag("kursi_dibuat") and Game.test("done:s_kursi"), "kursi dibuat (%s)" % b.fail)
	# Radio lalu Apartemen 12
	await b.use(b.by_uid("laundry:radio"))
	t.ok(Game.quests.active.has(&"s_apt12"), "sinyal Apartemen 12 (%s)" % b.fail)
	# Rumah jatuh: tujuan yang tersisa pindah ke kamp, dan tidak ada misi yang buntu
	Game.quests.active[&"s_taman"] = 0
	Game.flags["rumah_medis"] = true
	for f: String in ["malam_bersama", "pilih_raka", "rumah_jatuh", "bab3_tamat", "janji_kamp", "kunci_kebun", "masuk_rumah_kaca", "akar_terbakar", "maw_kalah", "maw_bertemu"]:
		Game.set_flag(StringName(f))
	t.ok(Game.quests.lost.has(&"s_taman") and not Game.quests.active.has(&"s_taman"), "misi kebun laundry hilang bersama rumahnya")
	t.ok(not Game.flag("rumah_medis"), "peningkatan rumah ikut hilang")
	t.ok(Game.test("done:s_kursi") and not Game.quests.lost.has(&"s_kursi"), "misi kursi yang sudah selesai tetap selesai")
	await b.goto_level("apt12")
	await b.use(b.by_uid("apt12:radio"))
	t.ok(Game.bag.count(&"kaset") == 1, "kaset diambil (%s)" % b.fail)
	await b.use(_note(b, "apt12_karantina"))
	# Dua berkas VERDANT lain
	await b.goto_level("metro")
	await b.use(_note(b, "metro_ibu"))
	await b.goto_level("rumah_kaca")
	await b.use(_note(b, "kaca_verdant"))
	t.ok(Game.bag.count(&"data_verdant") == 3, "tiga berkas VERDANT (%d) (%s)" % [Game.bag.count(&"data_verdant"), b.fail])
	# Benih
	await b.use(b.by_uid("rumah_kaca:benih"))
	await b.goto_level("taman")
	for i in 3:
		await b.use(b.by_flag("bedeng_%d" % (i + 1)))
	t.ok(Game.flag("kebun_tumbuh") and Game.test("done:s_kebun"), "kebun ditanami (%s)" % b.fail)
	t.eq(Game.quests.step(&"s_protokol").get("at", []), ["taman", "mira"], "tujuan misi pindah ke kamp")
	for i in 3:
		await _talk(b, "mira")
	t.ok(Game.test("done:s_apt12"), "kaset diserahkan (%s)" % b.fail)
	t.ok(Game.flag("resep_riset") and Game.test("done:s_protokol"), "protokol dipecahkan (%s)" % b.fail)
	t.eq([Game.bag.count(&"kaset"), Game.bag.count(&"data_verdant"), Game.bag.count(&"benih_verdant")], [0, 0, 0], "barang misi diserahkan")
	print("   jatuh %d, waktu %s" % [b.deaths, UiKit.time_text(Game.play_time)])


## Bertarung di depan pintu sampai serangan selesai. Mengembalikan jumlah gelombang yang datang.
func _hold(b: Bot, siege: Siege) -> int:
	var waves := 0
	var limit := 200.0
	while is_instance_valid(siege) and siege._on and limit > 0.0:
		waves = maxi(waves, siege.wave + 1)
		Game.health = maxf(Game.health, 60.0)
		if await b.settle():
			continue
		var foe: Robot = null
		for r: Robot in Router.world.robots.active.values():
			if not r.dead and String(r.uid).begins_with("bala:rumah") and (foe == null or r.global_position.distance_to(b.player.global_position) < foe.global_position.distance_to(b.player.global_position)):
				foe = r
		if foe and foe.global_position.distance_to(b.player.global_position) < 90.0:
			await b._fight(foe)
		elif foe and is_instance_valid(siege) and foe.global_position.distance_to(siege.global_position) < 260.0:
			await b.walk(foe.global_position, 60.0, 0.4)
		elif b.player.global_position.distance_to(siege.global_position) > 60.0:
			await b.walk(siege.global_position + Vector2(0, 40), 20.0, 0.5)
		else:
			b.stick(Vector2.ZERO)
		limit -= 1.0 / 60.0
		await b.frame()
	b.stick(Vector2.ZERO)
	return waves


## Serangan ke rumah aman pada tingkat Mimpi Buruk: tiga gelombang, pintu bertahan atau rusak lalu diperbaiki.
func test_serangan() -> void:
	Settings.data["show_touch"] = 1
	Game.new_game("Uji", 2)
	after_bab1()
	for f: String in ["bab2_mulai", "punya_masker", "di_metro", "pesan_ibu", "bab2_tamat"]:
		Game.flags[f] = true
	await t.enter("laundry", "matras" if false else "masuk")
	var b := Bot.new()
	b.t = t
	await b.frames(10)
	t.ok(Siege.due(), "serangan mungkin terjadi pada Mimpi Buruk")
	Game.set_flag(&"serangan")
	Game.give(&"perban", 8)
	await b.goto_level("distrik")
	var siege := Router.world.level.find_children("*", "Siege", true, false)[0] as Siege
	t.ok(await t.until(func() -> bool: return siege._on, 8.0), "serangan dimulai")
	t.ok(Game.quests.active.has(&"s_bertahan"), "misi bertahan muncul")
	var waves := await _hold(b, siege)
	b.stick(Vector2.ZERO)
	print("   gelombang %d, pintu %.0f/%.0f" % [waves, siege.hp, siege.hp_max])
	t.eq(waves, 3, "tiga gelombang")
	t.ok(Game.flag("serangan_ditahan") or Game.flag("pintu_rusak"), "serangan berakhir")
	t.ok(not Game.flag("serangan"), "serangan tidak terulang sendiri")
	# Pintu rusak bisa diperbaiki.
	Game.set_flag(&"pintu_rusak")
	Game.give(&"kayu", 2)
	Game.give(&"besi", 2)
	for r: Robot in Router.world.robots.active.values():
		if not r.dead:
			r.change("disabled", {"destroyed": true})
	await b.use(b.by_uid("distrik:pintu_rusak"))
	t.ok(not Game.flag("pintu_rusak"), "pintu diperbaiki (%s)" % b.fail)
