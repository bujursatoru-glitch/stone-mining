extends RefCounted
## Bug yang ditemukan saat audit v2. Tiap uji memutar ulang langkah reproduksinya (lihat docs/AUDIT_v2.md).

var t: Variant


func _arena(at := Vector2(20, 36)) -> GameWorld:
	Game.new_game("Uji", 1)
	Game.flags["di_luar"] = true
	for f: String in ["p_gerak", "p_serang", "p_hindar", "p_senyap", "p_rakit", "p_lapar", "p_aksi"]:
		Game.flags[f] = true
	Game.give(&"tongkat_mekanik")
	var w: GameWorld = await t.enter("distrik", "rusun")
	w.robots._spawns.clear()
	for id: String in w.robots.active.keys():
		w.robots.release(w.robots.active[id], false)
	w.player.global_position = at * 32.0
	await t.physics_frame
	return w


func _bot(w: GameWorld, kind: String, at: Vector2) -> Robot:
	var r := w.robots._take(kind)
	var id := "uji:%s%d" % [kind, w.robots.active.size()]
	w.robots.active[id] = r
	r.deploy(at, PackedVector2Array(), id)
	r.state.set("_wait", 99.0)
	return r


## A-01: bala bantuan bos dan robot yang dipanggil alarm langsung "kehilangan jejak".
func test_a01_bala_bantuan_langsung_lupa() -> void:
	var w := await _arena(Vector2(20, 53.4))
	# Dipanggil di balik bangunan: tidak melihat pemain, tetapi tahu tempat terakhirnya.
	var r := w.robots.summon("crawler", Vector2(33, 36) * 32.0, "bala:uji")
	t.ok(not r.senses.see_now(), "robot tidak melihat pemain")
	var chased := 0
	for i in 150:
		if r.state_name() == "chase":
			chased += 1
		await t.physics_frame
	t.ok(chased > 60, "bala bantuan mengejar ke tempat terakhir pemain (%d bingkai)" % chased)


## A-02: setelah pingsan, robot mengejar posisi pemain yang tidak ia lihat.
func test_a02_robot_tahu_tanpa_melihat() -> void:
	var w := await _arena(Vector2(33, 36))
	var r := _bot(w, "crawler", Vector2(33, 36) * 32.0 + Vector2(60, 0))
	r.senses.last_seen = r.global_position + Vector2(30, 0)
	r.change("disabled", {"time": 0.4})
	w.player.global_position = Vector2(20, 53.4) * 32.0
	await t.wait(0.7)
	var guess := r.senses.last_seen
	t.ok(guess.distance_to(w.player.global_position) > 200.0, "robot tidak tahu pemain sudah pindah")
	t.ok(r.senses.since_seen > 0.3, "robot tidak menganggap pemain masih terlihat (%.2f dtk)" % r.senses.since_seen)


## A-03: robot yang tersangkut sudut berjalan di tempat selamanya.
func test_a03_robot_tersangkut() -> void:
	var w := await _arena()
	var r := _bot(w, "crawler", Vector2(33, 36) * 32.0)
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(16, 90)
	c.shape = s
	wall.add_child(c)
	wall.position = r.global_position + Vector2(40, 0)  # penghalang yang tidak ada di peta jalan
	w.level.objects.add_child(wall)
	r.change("investigate", {"at": r.global_position + Vector2(110, 0)})
	var ok: bool = await t.until(func() -> bool: return r.state_name() != "investigate", 14.0)
	t.ok(ok, "robot menyerah dan kembali berpatroli, bukan mendorong tembok selamanya (%s)" % r.state_name())
	wall.queue_free()


## A-04: robot muncul tepat di dekat pemain ketika penanda cerita menyala.
func test_a04_robot_muncul_di_depan_pemain() -> void:
	Game.new_game("Uji", 1)
	Game.flags["di_luar"] = true
	var w: GameWorld = await t.enter("distrik", "rusun")
	var s: RobotSpawn = null
	for q in w.robots._spawns:
		if q.condition == "past:utama/bebaskan_mira" and q.kind == "crawler":
			s = q
	w.player.global_position = s.global_position + Vector2(60, 0)
	await t.wait(0.5)
	Game.quests.active[&"utama"] = 9
	await t.wait(0.8)
	var near := 999.0
	for r: Robot in w.robots.active.values():
		near = minf(near, r.home.distance_to(w.player.global_position))
	t.ok(near > 150.0, "tidak ada robot baru di dekat pemain (terdekat %d)" % near)


## A-05: langkah misi yang tidak dikenal (simpanan dari versi lain) tidak boleh mengulang misi dari awal.
func test_a05_langkah_misi_hilang() -> void:
	Game.new_game("Uji", 1)
	Game.quests.active[&"utama"] = 9
	var d := Game.quests.to_data()
	if d.has("index"):
		d.active["utama"] = "langkah_yang_dihapus"
	else:
		d.active = {"utama": "langkah_yang_dihapus"}
	var q := QuestLog.new()
	q.from_data(d)
	t.ok(int(q.active.get(&"utama", 0)) >= 8, "kemajuan bertahan (langkah %d)" % int(q.active.get(&"utama", 0)))


## A-06: gerak lambat tidak boleh tertinggal saat pemain keluar dari area ketika bos roboh.
func test_a06_gerak_lambat_tertinggal() -> void:
	await _arena()
	Engine.time_scale = 0.35
	await Router.go_level("laundry", "masuk")
	await t.physics_frame
	t.eq(Engine.time_scale, 1.0, "kecepatan waktu normal setelah pindah area")
	Engine.time_scale = 1.0
