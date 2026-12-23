extends Node
## Ambil gambar dunia untuk diperiksa mata. Jalankan dengan layar (xvfb):
## godot --path . res://tests/potret.tscn --resolution 1280x720 -- keluaran.png tempat jam cuaca [hari-bot]


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	var a := OS.get_cmdline_user_args()
	var sim := Sim.new_game("Uji", "Kebun Uji", 3)
	if a.size() > 4 and int(a[4]) > 0:
		var bot := Bot.new(sim)
		bot.play(int(a[4]))
		sim.s.active_vehicle = ""
	var at: Array = Db.map.tempat[a[1]] if Db.map.tempat.has(a[1]) else [float(a[1].get_slice(",", 0)), float(a[1].get_slice(",", 1))]
	sim.s.player_pos = Vector2(at[0], at[1])
	sim.s.hour = float(a[2])
	sim.s.weather = a[3]
	for x in a:                                # misalnya gersang:0.9 sungai:0.1 basah:1 hari:66
		if ":" in x:
			match x.get_slice(":", 0):
				"hari": sim.s.day = int(x.get_slice(":", 1))
				_: sim.s.set(x.get_slice(":", 0), float(x.get_slice(":", 1)))
	Game.sim = sim
	Game.paused = true
	var w := World.new()
	add_child(w)
	w.setup(sim)
	w.light._wtint = Color(Cahaya.WEATHER[a[3]])
	w.sky.rain = {"hujan": 0.45, "deras": 1.0, "petir": 0.85}.get(a[3], 0.0)
	w.sky.fog = 1.0 if a[3] == "kabut" else 0.0
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if a.has("lampu"): w.light._vp.get_texture().get_image().save_png(a[0] + ".peta.png")
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
