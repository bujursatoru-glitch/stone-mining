extends RefCounted
## Semua area bisa dijelajahi: pintu, wadah, tokoh, dan tujuan misi harus terjangkau dari pintu masuk.

var t: Variant


func test_jangkauan() -> void:
	for f in ResourceLoader.list_directory("res://scenes/world/levels"):
		var lid := f.get_basename()
		Game.new_game("Uji", 1)
		# Buka semua penghalang cerita supaya seluruh area diperiksa.
		for fl: String in ["di_luar", "daya_minimarket", "gerbang_terbuka", "b07_kalah", "mira_bebas", "punya_masker", "di_metro", "pompa_1", "pompa_2",
				"spora_kalah", "pesan_ibu", "di_taman", "daya_mal", "laras_selamat", "kenal_kamp", "kunci_kebun", "akar_terbakar", "maw_kalah",
				"malam_bersama", "daya_helix", "relai_a", "relai_b", "saint_kalah", "raka_gugur", "avatar_kalah"]:
			Game.flags[fl] = true
		var w: GameWorld = await t.enter(lid, {"distrik": "rusun", "taman": "metro"}.get(lid, "masuk"))
		for i in 3:
			await t.physics_frame
		var g := w.level.grid
		var start := w.player.global_position
		t.ok(g.is_free(start), "%s: titik masuk bebas" % lid)
		for m in w.level.markers.get_children():
			var p: Vector2 = m.global_position
			var near := g._grid.get_point_position(g.nearest_free(p))
			var route := g.path(start, p)
			t.ok(route.size() > 0 and route[-1].distance_to(near) < 20.0, "%s: penanda %s terjangkau" % [lid, m.name])
			if m is RobotSpawn:
				t.ok(g.is_free(p), "%s: %s tidak di dalam benda" % [lid, m.name])
				for r: Vector2 in (m as RobotSpawn).route:
					t.ok(g.is_free(p + r), "%s: rute %s %s bebas" % [lid, m.name, r])
		for n in w.level.find_children("*", "Interactable", true, false):
			var i := n as Interactable
			var best := INF
			var reach: Vector2 = (i._shape.shape as RectangleShape2D).size / 2.0
			for a in 24:
				var dir := Vector2.from_angle(a * TAU / 24.0)
				var q := i.focus_point() + dir * (reach + Vector2(12, 12))
				if g.is_free(q):
					var route := g.path(start, q)
					if route.size() > 0:
						best = minf(best, route[-1].distance_to(q))
			t.ok(best < 24.0, "%s: %s terjangkau" % [lid, i.name])


func test_masuk_keluar_gedung() -> void:
	Game.new_game("Uji", 1)
	Game.flags["di_luar"] = true
	Game.give(&"besi", 7)
	var w: GameWorld = await t.enter("distrik", "rusun")
	var c: LootContainer = null
	for n in w.level.find_children("*", "LootContainer", true, false):
		if n.uid == "distrik:gerobak":
			c = n
	c.interact(w.player)
	var had := Game.bag.count(&"biskuit")
	t.ok(had >= 1 and c.is_done(), "gerobak digeledah")
	for trip: Array in [["minimarket", "masuk"], ["distrik", "minimarket"], ["apotek", "masuk"], ["distrik", "apotek"]]:
		await Router.go_level(trip[0], trip[1])
		await t.physics_frame
		t.eq(w.level.level_id, trip[0], "area aktif")
		t.ok(w.player.global_position.distance_to(w.level.marker(trip[1])) < 6.0, "pemain di penanda %s" % trip[1])
	t.eq(Game.bag.count(&"besi"), 7, "isi tas tetap")
	for n in w.level.find_children("*", "LootContainer", true, false):
		if n.uid == "distrik:gerobak":
			t.ok(n.is_done() and not n.can_interact(), "gerobak tetap kosong setelah kembali")
	t.eq(Game.bag.count(&"biskuit"), had, "biskuit tidak bertambah")
