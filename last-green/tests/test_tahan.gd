extends RefCounted
## Uji ketahanan: MENIT (bawaan 30) menit waktu permainan berkeliling, bertarung, menggeledah, buka-tutup menu,
## simpan-muat, dan istirahat. Memeriksa tidak ada kebocoran node atau memori.

const Bot := preload("res://tests/bot.gd")
const AREAS := ["distrik", "laundry", "metro", "taman", "mal", "rumah_kaca", "taman", "metro", "distrik", "minimarket", "apotek", "bengkel", "rumah2", "laundry", "rusun", "apt12"]

var t: Variant


func test_tahan() -> void:
	Settings.data["show_touch"] = 1
	Game.new_game("Uji", 0)
	Game.give(&"tongkat_kejut")
	Game.give(&"perban", 8)
	for f: String in ["di_luar", "masuk_minimarket", "daya_minimarket", "mira_bebas", "di_laundry", "kenal_raka", "generator_nyala", "lihat_gerbang", "lihat_metro",
			"gerbang_terbuka", "b07_bertemu", "b07_kalah", "bab1_tamat", "bab2_mulai", "punya_masker", "di_metro", "pompa_1", "pompa_2", "lihat_banjir", "spora_bertemu", "pesan_ibu", "bab2_tamat", "di_taman", "masuk_mal", "kunci_kebun", "masuk_rumah_kaca", "mira_ikut", "raka_ikut", "spora_kalah"]:
		Game.flags[f] = true
	Game.quests.active.clear()
	Game.quests.done.append(&"utama")
	await t.enter("laundry", "masuk")
	seed(int(OS.get_environment("BENIH")) + 1)
	var b := Bot.new()
	b.t = t
	var minutes := float(OS.get_environment("MENIT")) if OS.get_environment("MENIT") != "" else 30.0
	var frames0 := Engine.get_physics_frames()
	var nodes := []
	var mem := []
	var trips := 0
	while (Engine.get_physics_frames() - frames0) / 3600.0 < minutes:
		while await b.settle():
			pass
		var to: String = AREAS[trips % AREAS.size()]
		trips += 1
		if not await b.goto_level(to):
			await b.frames(30)
			continue
		var pts := b.world.level.markers.get_children()
		await b.walk((pts[randi() % pts.size()] as Node2D).global_position, 20.0, 25.0)
		if randf() < 0.7:
			await b.loot_nearest(700.0)
		while await b.settle():
			pass
		b.fail = ""
		for tab: String in ["bag", "craft", "skill", "quest", "map", "system"]:
			b.ui.menu.open(tab)
			b.ui._sync()
			await b.frames(4)
		b.ui.menu.close()
		await b.frames(4)
		if to == "laundry":
			Game.rest()
			SaveGame.save(1)
			await Router.load_slot(1)
			await b.frames(30)
			nodes.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
			mem.append(OS.get_static_memory_usage() / 1048576.0)
	print("   %d kali pindah area, %d robot, %d wadah, %d jatuh" % [trips, Game.stats.robot, Game.stats.wadah, b.deaths])
	print("   node di laundry: %s" % [nodes])
	print("   memori (MB): %s" % [mem.map(func(m: float) -> String: return "%.1f" % m)])
	t.ok(nodes.size() >= 2, "cukup banyak putaran")
	if nodes.size() >= 2:
		t.ok(nodes[-1] <= nodes[0] + 60, "jumlah node stabil (%d -> %d)" % [nodes[0], nodes[-1]])
		t.ok(mem[-1] < mem[mini(1, mem.size() - 1)] * 1.15 + 4.0, "memori stabil")
	SaveGame.erase(1)
	SaveGame.erase(0)
