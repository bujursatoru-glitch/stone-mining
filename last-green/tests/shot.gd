extends SceneTree
## Alat potret layar untuk pemeriksaan visual:
##   xvfb-run -a godot --path . --resolution 1280x720 -s tests/shot.gd -- <folder> <area:x:y[:bendera,bendera][:aksi]> ...
## x,y dalam petak (32 px); gunakan nama penanda dengan format area:@penanda


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_run.call_deferred(args)


func _run(args: PackedStringArray) -> void:
	await process_frame
	var game := root.get_node("Game")
	var router := root.get_node("Router")
	root.get_node("Settings").put("show_touch", 1, false)
	for i in range(1, args.size()):
		var p := args[i].split(":")
		if p[0].begins_with("scene="):
			change_scene_to_file("res://scenes/%s.tscn" % p[0].substr(6))
			await _wait(float(p[1]) if p.size() > 1 else 1.5)
			await _save(args[0], "%02d_%s" % [i + int(OS.get_environment("OFFSET")), p[0].substr(6).get_file()])
			continue
		var hard := RegEx.create_from_string("sulit=(\\d)").search(args[i])
		game.new_game("Sam", int(hard.get_string(1)) if hard else 1)
		game.world_seed = 5
		var place := p[1]
		var rest := 2
		if place.begins_with("@"):
			game.marker = place.substr(1)
		else:
			game.position = Vector2(float(p[1]), float(p[2])) * 32.0
			rest = 3
		game.level_id = p[0]
		game.give(&"tongkat_mekanik", 1, true)
		if p.size() > rest and p[rest] != "":
			for f in p[rest].split(","):
				if f.begins_with("cfg."):
					var kv := f.substr(4).split("=")
					root.get_node("Settings").put(kv[0], kv[1] if kv[0] == "language" else float(kv[1]), false)
				elif f.begins_with("item="):
					game.give(StringName(f.substr(5)), 3, true, true)
				elif f.begins_with("sulit="):
					pass
				else:
					game.flags[f] = true
		router.world = null  # sama seperti Router._swap
		change_scene_to_file("res://scenes/world/game.tscn")
		await _wait(1.0)
		if p.size() > rest + 1:
			await _act(p[rest + 1], router)
		await _save(args[0], "%02d_%s" % [i + int(OS.get_environment("OFFSET")), p[0]])
	quit()


func _act(what: String, router: Node) -> void:
	var ui: Node = router.world.ui
	var c := what.split("=")
	match c[0]:
		"menu": ui.menu.open(c[1])
		"talk": ui.start_dialogue(c[1])
		"note": ui.open(&"note", c[1])
		"open": ui.open(StringName(c[1]))
		"press": router.world.player.press(c[1])
		"weather":  # weather=2
			(load("res://scripts/world/weather.gd") as GDScript).set("forced", int(c[1]))
		"far":  # far=1 : seluruh area dalam satu gambar (untuk memeriksa tata letak)
			var w: Node = router.world
			w.camera.set_process(false)
			w.camera.set_physics_process(false)
			w.camera.position_smoothing_enabled = false
			for side in 4:
				w.camera.set_limit(side, [-99999, -99999, 99999, 99999][side])
			(w.viewport.get_parent() as SubViewportContainer).stretch = false
			w.viewport.size = Vector2i(1600, 960)
			var box: Rect2 = w.level.bounds()
			var z := minf(1600.0 / box.size.x, 960.0 / box.size.y)
			w.camera.zoom = Vector2(z, z)
			w.camera.offset = Vector2.ZERO
			w.camera.global_position = box.get_center()
			w.level.get_node("Cahaya").color = Color(0.92, 0.94, 1.0)
			w.level.set_process(false)
			ui.visible = false
		"mon":  # mon=hound+maw=1.2  : musuh di sekitar pemain, sedang memburu
			var at: Vector2 = router.world.player.global_position
			router.world.robots._spawns.clear()
			root.get_node("Game").health = 100.0
			for i in c[1].split("+").size():
				var kind := c[1].split("+")[i]
				router.world.robots.summon(kind, at + [Vector2(110, 0), Vector2(-110, 10), Vector2(0, -80), Vector2(20, 90), Vector2(-90, -70), Vector2(110, 80)][i], "bala:potret:%d" % i)
		"abyss":  # abyss=rend+hound+maw=0.2=60 : wujud ABYSS sedang memakai jurus; angka terakhir Instability
			var p: Node2D = router.world.player
			var part := c[1].split("+")
			router.world.robots._spawns.clear()
			root.get_node("Game").instability = float(c[3]) if c.size() > 3 else 20.0
			p.abyss.put(true)
			for i in range(1, part.size()):
				router.world.robots.summon(part[i], p.global_position + [Vector2(86, 6), Vector2(-120, -30), Vector2(30, 90)][i - 1], "bala:potret:%d" % i)
			await _wait(0.4)
			p.facing = 2
			if part[0] != "idle":
				p.change(part[0])
	ui._sync()
	await _wait(float(c[2]) if c.size() > 2 else 1.0)


## Menunggu tanpa menggambar (lebih cepat di mesin tanpa GPU). Perlu --fixed-fps 60; hapus bila game memakai partikel GPU.
func _wait(sec: float) -> void:
	RenderingServer.render_loop_enabled = false
	await create_timer(sec, true).timeout
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame


func _save(dir: String, name_: String) -> void:
	if OS.has_environment("DEBUG_SHOT"):
		var w: Node = root.get_node("Router").world
		if w:
			print(name_, " cam ", w.camera.global_position, w.camera.get_screen_center_position(), " player ", w.player.global_position, " vp ", w.viewport.size, " mod ", w.level.get_node("Cahaya").color, " paused ", paused)
	await RenderingServer.frame_post_draw
	var rt: Node = root.get_node("Router").world
	var tex: Texture2D = rt.viewport.get_texture() if rt and rt.viewport.size.x == 1600 else root.get_texture()
	tex.get_image().save_png("%s/%s.png" % [dir, name_])
