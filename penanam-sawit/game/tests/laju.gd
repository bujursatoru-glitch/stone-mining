extends Node
## Ukur waktu skrip per bingkai pada kebun besar. godot --headless --path . res://tests/laju.tscn


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	SaveStore.dir = "user://laju_simpanan"
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	main.title.queue_free()
	main.title = null
	var sim := Sim.new_game("Rani", "Kebun Rani", 3)
	Bot.new(sim).play(48)
	sim.s.hour = 9.0
	Game.sim = sim
	main._enter()
	for spot in [["rumah", Vector2(848, 1147)], ["perkebunan", Vector2(900, 1900)], ["kota", Vector2(3300, 1000)]]:
		main.world.player.pos = main.world.grid.unstuck(spot[1], main.world.player.half)
		main.world._camera(0.0, true)
		await _run(20)
		var t: Array = await _run(240)
		t.sort()
		print("%s: rata-rata %.2f ms, persentil 95 %.2f ms, terlama %.2f ms, %d pohon, %d simpul" % [spot[0], t.reduce(func(a, b): return a + b) / t.size(), t[int(t.size() * 0.95)], t[-1], sim.s.palms.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	get_tree().quit()


func _run(n: int) -> Array:
	var out := []
	for i in n:
		await get_tree().process_frame
		main_move(i)
		out.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	return out


func main_move(i: int) -> void:
	Kendali.stick = Vector2.from_angle(i * 0.03)
