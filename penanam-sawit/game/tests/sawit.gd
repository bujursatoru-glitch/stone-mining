extends DasarUji
## Uji pertumbuhan sawit: lamanya dari tanam sampai panen, dan tanda siap panen yang terlihat pemain.


func _tumbuh(rawat: bool) -> Array:
	var p := Palm.new()
	p.seed_type = "rakyat"
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var s := game().s
	s.weather = "cerah"
	var env := WeatherLogic.env(s)
	env.merge({"tanah": 1.0, "mutu_tanah": 60.0}, true)
	var jam := 0
	var dewasa := 0
	while not p.is_ripe() and jam < 2000:
		if rawat and jam % 24 == 0:
			p.water = 100.0
			p.fertility = 90.0
			p.weeds = 0.0
			p.pests = 0.0
		Growth.tick_hour(p, env, rng)
		jam += 1
		if dewasa == 0 and p.bears(): dewasa = jam
	return [dewasa, jam]


func uji_lama_tumbuh() -> bool:
	var a := _tumbuh(true)
	yes(a[1] <= 24 * 4, "terawat: panen pertama jam ke-%d, paling lama empat hari" % a[1])
	yes(a[1] >= 24 * 2, "tetap butuh kesabaran: %d jam" % a[1])
	yes(a[0] < a[1], "berbuah sesudah dewasa")
	var b := _tumbuh(false)
	yes(b[1] > a[1] * 1.15, "yang dibiarkan jauh lebih lambat: %d jam" % b[1])
	var menit: float = a[1] * float(Db.bal.waktu.detik_per_hari) / 24.0 / 60.0
	yes(menit < 65.0, "%d menit bermain tanpa tidur" % int(menit))
	for j in [[1, "1 jam"], [23.2, "1 hari"], [30, "1 hari 6 jam"], [48, "2 hari"], [130, "5 hari"]]: eq(Growth.lama(j[0]), j[1], "sebutan waktu")
	return true


func uji_tanda() -> bool:
	get_window().size = Vector2i(1280, 720)
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	for i in 3: await get_tree().process_frame
	Game.sim = game(7)
	Game.slot = 1
	var s := Game.sim.s
	s.hour = 10.0
	m._enter()
	for i in 8: await get_tree().process_frame
	for i in 5:
		if m.ui.busy(): m.ui.stack[-1].close()
		await get_tree().process_frame
	var w: World = m.world
	var kunci: Array = s.palms.keys()
	for k in kunci:
		s.palms[k].growth_stage = Palm.PRODUKTIF
		s.palms[k].fruit = 0.4
		s.palms[k].ripe_hours = 0.0
		w.refresh_palm(k)
	var v: PalmView = w.palms[kunci[0]]
	eq(v.tanda, "", "belum matang tidak bertanda")
	w.player.pos = v.position + Vector2(0, 30)
	for i in 40: await get_tree().process_frame
	yes(v.keterangan.contains("lagi"), "didekati: %s, %s, %s, %s" % [v.keterangan, w.player.pos, v.position, w.tanda_sawit._kini])
	m.ui.hud.refresh()
	yes(not m.ui.hud._panen.visible, "tombol panen hilang kalau tidak ada yang matang")
	s.palms[kunci[0]].fruit = 1.0
	w.refresh_palm(kunci[0])
	eq(v.tanda, "siap", "matang bertanda")
	yes(v._brondol.visible, "brondolannya jatuh")
	for i in 4: await get_tree().process_frame
	eq(w.tanda_sawit.siap, 1, "lencananya tergambar")
	m.ui.hud.refresh()
	yes(m.ui.hud._panen.visible and m.ui.hud._panen.text == "1", "tombolnya menghitung")
	w.player.pos = w.grid.unstuck(v.position + Vector2(0, 500), Pemain.HALF)
	m.ui.hud.ke_panen()
	eq(s.penanda, "@%d,%d" % [int(v.position.x), int(v.position.y)], "menunjuk pohonnya")
	yes(Tujuan.penanda(w).distance_to(v.position) < 2.0, "panahnya mengarah ke sana")
	s.palms[kunci[0]].ripe_hours = 100.0
	w.refresh_palm(kunci[0])
	eq(v.tanda, "lewat", "lewat matang berbeda tandanya")
	s.palms[kunci[0]].fruit = 0.1
	w.refresh_palm(kunci[0])
	yes(v.tanda == "" and not v._brondol.visible, "sesudah dipanen tandanya hilang")
	m.queue_free()
	await get_tree().process_frame
	Game.sim = null
	return true
