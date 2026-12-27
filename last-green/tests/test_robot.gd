extends RefCounted
## Perilaku robot, pertarungan, bos, dan kekalahan. Dijalankan di area sungguhan.

var t: Variant


func _arena(at := Vector2(20, 36)) -> GameWorld:
	Game.new_game("Uji", 1)
	Game.flags["bicara"] = {}
	Game.flags["di_luar"] = true
	for f: String in ["p_gerak", "p_serang", "p_hindar", "p_senyap", "p_rakit", "p_lapar", "p_aksi"]:
		Game.flags[f] = true
	Game.give(&"tongkat_mekanik")
	var w: GameWorld = await t.enter("distrik", "rusun")
	w.robots._spawns.clear()
	for id: String in w.robots.active.keys():
		w.robots.release(w.robots.active[id], false)
	w.player.global_position = at * 32.0
	w.player.face(Vector2.RIGHT)
	await t.physics_frame
	return w


func _bot(w: GameWorld, kind: String, off: Vector2, look := Vector2.LEFT) -> Robot:
	var r := w.robots._take(kind)
	w.robots.active["uji:" + kind + str(w.robots.active.size())] = r
	r.deploy(w.player.global_position + off, PackedVector2Array(), "uji:" + kind + str(w.robots.active.size()))
	r.face(look)
	return r


func test_siklus_robot() -> void:
	var w := await _arena()
	var r := _bot(w, "crawler", Vector2(120, 0))
	r.state.set("_wait", 99.0)
	t.eq(r.state_name(), "patrol", "mulai patroli")
	var seen := []
	var hp := Game.health
	for i in 420:
		if seen.is_empty() or seen[-1] != r.state_name():
			seen.append(r.state_name())
		if r.state_name() == "patrol":
			r.face(w.player.global_position - r.global_position)
		await t.physics_frame
	t.ok("alert" in seen and "chase" in seen and "attack" in seen and "recover" in seen, "urutan keadaan %s" % [seen])
	t.ok(Game.health < hp, "serangan mengenai pemain yang diam")
	# Pemain menghilang: robot kehilangan target, mencari, lalu pulang.
	Game.health = 100.0
	w.player.global_position = Vector2(20, 53.6) * 32.0
	r.senses.sees = false
	r.senses.last_seen = r.global_position + Vector2(40, 0)
	var home := r.home
	var back: bool = await t.until(func() -> bool: return r.state_name() in ["return", "patrol"], 14.0)
	t.ok(back, "kehilangan target (keadaan %s)" % r.state_name())
	var ok: bool = await t.until(func() -> bool: return r.state_name() == "patrol", 14.0)
	t.ok(ok and r.global_position.distance_to(home) < 40.0, "kembali ke pos (jarak %d)" % r.global_position.distance_to(home))


func test_serangan_pemain() -> void:
	var w := await _arena()
	var r := _bot(w, "crawler", Vector2(26, 0), Vector2.RIGHT)
	var hp := r.health
	w.player.press("attack")
	await t.until(func() -> bool: return r.health < hp, 1.0)
	t.eq(hp - r.health, 20.0, "serangan senyap dua kali lipat")
	var n := 1
	while not r.dead and n < 12:
		await t.until(func() -> bool: return w.player.state_name() in ["idle", "move"], 1.5)
		w.player.global_position = r.global_position - Vector2(24, 0)
		w.player.invulnerable = 0.2
		w.player.press("attack")
		n += 1
		await t.wait(0.42)
	t.ok(r.dead and n <= 4, "crawler kalah dalam %d serangan" % n)
	await t.wait(1.0)
	t.eq(Game.stats.robot, 1, "statistik robot")
	w.player.global_position = r.global_position
	await t.wait(1.5)
	t.ok(Game.bag.count(&"besi") >= 1, "hasil robot terambil")


func test_kombo_dan_stamina() -> void:
	var w := await _arena()
	var seen := {}
	for i in 90:
		if i % 8 == 0:
			w.player.press("attack")
		seen[String(w.player.sprite.animation).get_slice("_", 0)] = true
		await t.physics_frame
	t.ok(seen.has("attack1") and seen.has("attack2") and seen.has("attack3"), "kombo tiga pukulan %s" % [seen.keys()])
	await t.wait(1.2)
	var st := Game.stamina
	w.player.press("dodge")
	await t.wait(0.12)
	t.eq(w.player.state_name(), "dodge", "menghindar")
	t.ok(Game.stamina < st and w.player.invulnerable > 0.0, "dodge memakai stamina dan kebal sesaat")
	var hp := Game.health
	w.player.take_hit({"damage": 20.0, "knockback": 0.0, "from": Vector2.ZERO})
	t.eq(Game.health, hp, "kebal saat berguling")
	await t.wait(0.8)
	Game.stamina = 0.0
	w.player.press("dodge")
	await t.wait(0.1)
	t.ok(w.player.state_name() != "dodge", "tanpa stamina tidak bisa menghindar")


func test_drone_memanggil_bantuan() -> void:
	var w := await _arena()
	var d := _bot(w, "drone", Vector2(90, -10))
	var c := _bot(w, "crawler", Vector2(260, 30), Vector2.RIGHT)
	d.senses.awareness = 1.0
	d.senses.last_seen = w.player.global_position
	d.change("alert")
	var called: bool = await t.until(func() -> bool: return c.hunting(), 6.0)
	t.ok(called, "crawler datang setelah drone memindai (drone: %s)" % d.state_name())


func test_sentinel_menembak() -> void:
	var w := await _arena()
	var s := _bot(w, "sentinel", Vector2(130, 0))
	s.senses.awareness = 1.0
	s.senses.last_seen = w.player.global_position
	s.change("alert")
	var hit: bool = await t.until(func() -> bool: return Game.health < 100.0, 6.0)
	t.ok(hit, "peluru mengenai pemain")
	t.ok(w._shots.size() <= 6, "peluru dipakai ulang dari kolam (%d)" % w._shots.size())


func test_alat() -> void:
	var w := await _arena()
	var r := _bot(w, "crawler", Vector2(60, 0), Vector2.RIGHT)
	Game.give(&"emp", 1)
	t.eq(Game.gadget, &"emp", "alat terpasang otomatis")
	w.player.press("gadget")
	var off: bool = await t.until(func() -> bool: return r.state_name() == "disabled", 1.5)
	t.ok(off, "EMP melumpuhkan robot")
	t.eq(Game.bag.count(&"emp"), 0, "EMP terpakai satu")
	await t.until(func() -> bool: return r.state_name() != "disabled", 6.0)
	t.ok(not r.dead and r.state_name() != "disabled", "robot pulih setelah EMP")
	w.robots.release(r, false)
	await t.wait(0.6)
	var c := _bot(w, "crawler", Vector2(0, 170), Vector2.DOWN)
	w.player.face(Vector2.DOWN)
	Game.give(&"umpan_suara", 1)
	w.player.press("gadget")
	var lured: bool = await t.until(func() -> bool: return c.state_name() == "investigate", 3.0)
	t.ok(lured, "umpan suara menarik robot (%s)" % c.state_name())


func test_bos() -> void:
	Game.new_game("Uji", 1)
	Game.give(&"tongkat_kejut")
	Game.give(&"emp", 3)
	for f: String in ["di_luar", "lihat_gerbang", "gerbang_terbuka", "b07_bertemu"]:
		Game.flags[f] = true
	Game.quests.active[&"utama"] = 13
	var w: GameWorld = await t.enter("distrik", "gerbang")
	w.player.global_position = Vector2(63, 46.6) * 32.0
	var up: bool = await t.until(func() -> bool: return w.boss != null and (w.boss as Brute).awake, 5.0)
	if not t.ok(up, "arena memulai pertarungan"):
		return
	var b := w.boss as Brute
	t.ok(w.player.control, "kendali kembali ke pemain")
	var used := {}
	var stunned := false
	var phase2 := false
	var time := 0.0
	var hit_front := 0.0
	while not b.dead and time < 150.0:
		used[b.pattern_name] = true
		stunned = stunned or b.exposed
		phase2 = phase2 or b.phase == 2
		Game.health = maxf(Game.health, 70.0)
		Game.stamina = 100.0
		# Pemain otomatis: menjauh saat bos bersiap, mendekat dan memukul saat intinya terbuka.
		var to := b.global_position - w.player.global_position
		if b.exposed:
			w.player.velocity = Vector2.ZERO
			if to.length() > 44.0:
				w.player.global_position += to.normalized() * 2.4
			else:
				w.player.face(to)
				w.player.press("attack")
		else:
			var side := to.normalized().rotated(PI / 2.0)
			var next := w.player.global_position + (side * 1.6 - to.normalized() * (1.4 if to.length() < 150.0 else -0.6))
			if b.arena.grow(-26.0).has_point(next):
				w.player.global_position = next
			else:
				w.player.global_position = w.player.global_position.move_toward(b.arena.get_center(), 2.0)
		if b.phase == 1 and hit_front == 0.0 and not b.exposed:
			var hp := b.health
			b.take_hit({"damage": 10.0, "from": w.player.global_position, "knockback": 0.0})
			hit_front = hp - b.health
		time += 1.0 / 60.0
		await t.physics_frame
	print("   bos: %.0f detik, pola %s" % [time, used.keys()])
	t.ok(hit_front > 0.0 and hit_front < 5.0, "zirah menahan serangan (%.1f dari 10)" % hit_front)
	t.ok(stunned, "bos pusing setelah menabrak tembok")
	t.ok(phase2, "masuk fase dua")
	t.ok(used.has("slam") and used.has("charge") and used.has("sweep"), "pola lengkap")
	t.ok(b.dead, "bos bisa dikalahkan")
	var done: bool = await t.until(func() -> bool: return Game.flag("b07_kalah"), 8.0)
	t.ok(done and Engine.time_scale == 1.0, "penanda kemenangan")
	await t.wait(1.0)
	w.player.global_position = b.global_position + Vector2(0, 40)
	await t.until(func() -> bool: return Game.bag.count(&"inti_daya") > 0, 4.0)
	t.eq(Game.bag.count(&"inti_daya"), 1, "satu inti daya")
	t.ok(Game.test("step:utama/pasang_inti"), "misi maju setelah bos")
	# Kembali lagi: bos tidak muncul dua kali.
	w = await t.enter("distrik", "gerbang")
	t.eq(w.level.find_children("*", "Brute", true, false).size(), 0, "bos tidak muncul lagi")


func test_kalah_dan_coba_lagi() -> void:
	Game.new_game("Uji", 1)
	Game.give(&"tongkat_mekanik")
	Game.flags["di_luar"] = true
	var w: GameWorld = await t.enter("distrik", "rusun")
	Game.give(&"besi", 5)
	t.ok(SaveGame.save(0), "simpan")
	Game.give(&"besi", 3)
	w.player.take_hit({"damage": 500.0, "knockback": 50.0, "from": w.player.global_position + Vector2(5, 0)})
	t.eq(w.player.state_name(), "dead", "pemain jatuh")
	await t.wait(2.6)
	t.ok(w.ui.overlay is GameOver, "layar kalah muncul")
	await Router.load_slot(0)
	await t.physics_frame
	t.eq(Game.bag.count(&"besi"), 5, "kembali ke simpanan terakhir")
	t.ok(Game.health == 100.0 and Router.world.player.state_name() == "idle", "pemain pulih")
	# Kalah lagi setelah memuat simpanan: layar kalah harus tetap lengkap dengan tombolnya.
	Router.world.player.take_hit({"damage": 500.0, "knockback": 50.0, "from": Vector2.ZERO})
	await t.wait(2.6)
	var over := Router.world.ui.overlay as GameOver
	t.ok(over != null and over.find_children("*", "Button", true, false).size() == 2, "layar kalah kedua lengkap")
	SaveGame.erase(0)


## Kalah dari bos: simpanan ada di luar arena dan pemain mulai lagi dengan badan bugar.
func test_kalah_dari_bos() -> void:
	Game.new_game("Uji", 1)
	Game.give(&"tongkat_kejut")
	for f: String in ["di_luar", "lihat_gerbang", "gerbang_terbuka", "b07_bertemu"]:
		Game.flags[f] = true
	Game.quests.active[&"utama"] = 13
	var w: GameWorld = await t.enter("distrik", "gerbang")
	Game.health = 21.0
	w.player.global_position = Vector2(63, 46.6) * 32.0
	await t.until(func() -> bool: return w.boss != null and (w.boss as Brute).awake, 5.0)
	var arena := (w.boss as Brute).arena
	w.player.take_hit({"damage": 500.0, "knockback": 0.0, "from": Vector2.ZERO})
	t.eq(w.player.state_name(), "dead", "pemain jatuh")
	t.eq(SaveGame.latest(), SaveGame.AUTO, "ada simpanan sebelum bos")
	await Router.load_slot(SaveGame.latest(), true)
	await t.wait(0.5)
	w = Router.world
	t.ok(not arena.has_point(w.player.global_position), "muncul di luar arena (%s)" % w.player.global_position)
	t.ok(w.boss == null and w.player.control, "pertarungan belum mulai, pemain bebas bergerak")
	t.eq(Game.health, Game.HP_MAX, "kesehatan pulih penuh")
	w.player.global_position = Vector2(63, 46.6) * 32.0
	t.ok(await t.until(func() -> bool: return w.boss != null and (w.boss as Brute).awake, 5.0), "masuk lagi memulai bos")
	SaveGame.erase(0)
