extends Node
## Rekam potongan gerak menjadi satu lembar untuk diperiksa mata: jalan, belok, lari, dan mengemudi.
## godot --path . res://tests/potret_gerak.tscn --resolution 640x360 -- keluaran.png


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	var out: String = OS.get_cmdline_user_args()[0]
	var sim := Sim.new_game("Uji", "Kebun Uji", 3)
	sim.s.hour = 9.0
	sim.s.weather = "cerah"
	sim.s.level = 20
	for v in ["motor", "pickup"]:
		sim.s.vehicles[v] = {"bbm": 9.0, "kondisi": 90.0, "mogok": false, "lots": []}
	sim.s.player_pos = Vector2(1100, 1560)
	Game.sim = sim
	var w := World.new()
	add_child(w)
	w.setup(sim)
	w.control = true
	Engine.max_fps = 60
	var sheet := Image.create(12 * 100, 5 * 90, false, Image.FORMAT_RGB8)
	var row := 0
	for part in [["", false], ["", true], ["motor", false], ["pickup", false], ["pickup", false]]:
		if w.player.vehicle != part[0]: w.player.mount(part[0])
		w.player.pos = Vector2(1100, 1560)
		w.player.anim = ""
		for f in 12:
			var a := 0.0 if f < 4 else (f - 3) * PI / 8.0 * (1.0 if row != 4 else -1.0)
			Kendali.stick = Vector2.from_angle(a)
			if part[1]: Input.action_press("lari")
			else: Input.action_release("lari")
			for i in 7: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			var c := (w.player.pos - w.view.position + Vector2(0, -22)) * (img.get_width() / w.view.size.x)
			sheet.blit_rect(img, Rect2i(int(c.x) - 50, int(c.y) - 45, 100, 90), Vector2i(f * 100, row * 90))
		row += 1
	Kendali.stick = Vector2.ZERO
	sheet.resize(2400, 900, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out)
	get_tree().quit()
