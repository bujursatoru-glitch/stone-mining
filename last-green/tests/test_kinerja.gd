extends RefCounted
## Ukuran kinerja tiap area: lama muat, waktu CPU per bingkai, node, musuh, memori; dengan layar juga panggilan gambar dan memori tekstur.
## Angkanya milik mesin yang menjalankan uji, bukan ponsel. Gunanya membandingkan area dan preset serta menangkap kemunduran.
##   AREA=metro,mal  GRAFIK=0|1|2

const Bot := preload("res://tests/bot.gd")
const AREAS := ["rusun", "distrik", "minimarket", "laundry", "apotek", "rumah2", "bengkel", "apt12", "metro", "taman", "mal", "rumah_kaca", "helix", "inti", "reaktor", "rumah_sakit"]
const FLAGS := ["di_luar", "masuk_minimarket", "daya_minimarket", "mira_bebas", "di_laundry", "kenal_raka", "generator_nyala", "lihat_gerbang", "gerbang_terbuka", "b07_bertemu", "b07_kalah", "bab1_tamat",
	"punya_masker", "di_metro", "di_taman", "masuk_mal", "kunci_kebun", "masuk_rumah_kaca", "lihat_metro"]

const MARKERS := {"distrik": "rusun", "taman": "metro"}

var t: Variant


func test_area() -> void:
	var only := OS.get_environment("AREA")
	var level := int(OS.get_environment("GRAFIK")) if OS.has_environment("GRAFIK") else 0
	var drawn := DisplayServer.get_name() != "headless"
	Settings.data["graphics"] = level
	Settings.data["show_touch"] = 1
	print("   preset %d%s" % [level, "" if drawn else ", tanpa layar"])
	for area: String in AREAS if only == "" else Array(only.split(",")):
		Game.new_game("Uji", 2)
		for f: String in FLAGS:
			Game.flags[f] = true
		RenderingServer.render_loop_enabled = false  # gambar hanya di bingkai terakhir; perlu --fixed-fps 60
		var w: GameWorld = await t.enter(area, MARKERS.get(area, "masuk"))
		await t.wait(1.0)
		var bot := Bot.new()  # tutup dialog pembuka; saat terjeda, angkanya tidak berarti
		bot.t = t
		while await bot.settle():
			pass
		# Musuh yang paling ramai sekaligus: enam pengejar di sekitar pemain.
		for i in 6:
			w.robots.summon(["crawler", "hound", "drone", "stalker", "sporeling", "maw"][i], w.player.global_position + Vector2.from_angle(i * TAU / 6.0) * 90.0, "bala:ukur:%d" % i)
		w.player.set_physics_process(false)
		Game.health = 100.0
		await t.wait(0.5)
		t.ok(not t.paused, "%s: permainan berjalan saat diukur" % area)
		var worst := 0
		var total := 0
		var n := 240
		for i in n:
			var a := Time.get_ticks_usec()
			await t.process_frame
			var took := Time.get_ticks_usec() - a
			total += took
			worst = maxi(worst, took)
			Game.health = 100.0
		if drawn:
			RenderingServer.render_loop_enabled = true
			for i in 5:
				await t.process_frame
		var draws := RenderingServer.viewport_get_render_info(w.viewport.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		print("   %-11s muat %4d ms | bingkai %5.2f ms, terlama %5.1f | node %4d | musuh %d | memori %3d MB%s" % [area, PerfView.load_ms, total / 1000.0 / n, worst / 1000.0,
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), w.robots.active.size(), int(OS.get_static_memory_usage() / 1048576.0),
			(" | gambar %d | tekstur %d MB" % [draws, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0)]) if drawn else ""])
		if not drawn:
			t.ok(total / 1000.0 / n < 8.0, "%s: logika per bingkai di bawah 8 ms" % area)
		t.ok(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) < 3500, "%s: jumlah node terkendali" % area)
