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
				"rumah_jatuh", "benih_verdant", "tahu_sam", "mirror_kalah", "bab4_tamat", "daya_helix", "relai_a", "relai_b", "saint_kalah", "pintu_ditahan", "avatar_kalah", "inang_kalah"]:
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
		# Tempat yang hanya dicapai dengan Hook Lash: titik mendarat setiap kait yang terlihat dari tempat yang terjangkau.
		var starts: Array[Vector2] = [start]
		for h: Hook in t.get_nodes_in_group("kait"):
			starts.append(h.global_position + h.landing)
			t.ok(g.is_free(h.global_position + h.landing), "%s: titik mendarat %s bebas" % [lid, h.name])
		for n in w.level.find_children("*", "Interactable", true, false):
			var i := n as Interactable
			var best := INF
			var reach: Vector2 = (i._shape.shape as RectangleShape2D).size / 2.0
			for a in 24:
				var dir := Vector2.from_angle(a * TAU / 24.0)
				var q := i.focus_point() + dir * (reach + Vector2(12, 12))
				if g.is_free(q):
					for from in starts:
						var route := g.path(from, q)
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


## Penghalang cerita dan pintu arena tidak boleh menyisakan celah. Badan pemain dikecilkan 1 px di tiap sisi lalu "dialirkan" per 2 px
## dari satu sisi; sisi seberang tidak boleh tercapai. (Kejadian A-14: pemain terjepit keluar dari arena Mother Spore.)
func test_penghalang_rapat() -> void:
	for row: Array in [
		# area, bendera yang sudah ada, bendera pembuka penghalang, arah menyeberang (bawaan atas-bawah)
		["minimarket", [], "daya_minimarket"],
		["distrik", ["di_luar"], "gerbang_terbuka"],
		["metro", ["punya_masker", "di_metro"], "pompa_1&pompa_2"],
		["metro", ["punya_masker", "di_metro", "pompa_1", "pompa_2"], "spora_kalah", Vector2(62, 0)],
		["rumah_kaca", ["di_taman", "kunci_kebun"], "akar_terbakar"],
		["mal", ["di_taman"], "laras_selamat"],
		["helix", ["di_taman", "bab4_tamat"], "relai_a&relai_b"],
		["helix", ["di_taman", "bab4_tamat", "relai_a", "relai_b"], "saint_kalah"],
	]:
		Game.new_game("Uji", 1)
		for f: String in row[1]:
			Game.flags[f] = true
		var w: GameWorld = await t.enter(row[0], {"distrik": "rusun", "taman": "metro"}.get(row[0], "masuk"))
		for i in 3:
			await t.physics_frame
		var at := Vector2.ZERO
		var n := 0
		for p in w.level.find_children("*", "Prop", true, false):
			if String(p.get("condition") if "condition" in p else "") == row[2] and p.is_visible_in_tree():
				at += p.global_position
				n += 1
		if not t.ok(n > 0, "%s: penghalang %s ada" % [row[0], row[2]]):
			continue
		at /= n
		_sealed(w, at, row[3] if row.size() > 3 else Vector2(0, 62), "%s, penghalang %s" % [row[0], row[2]])


func _sealed(w: GameWorld, at: Vector2, across: Vector2, what: String) -> void:
	var a := _open_near(w, at + across)
	var b := _open_near(w, at - across)
	if t.ok(a != Vector2.INF and b != Vector2.INF, "%s: kedua sisi bisa diinjak" % what):
		t.ok(_spread(w, a, b, Rect2(at - Vector2(120, 120), Vector2(240, 240))) == Vector2.INF, "%s: rapat (dari %s ke %s)" % [what, a, b])


## Selama bos hidup, gerbang yang tertutup di belakang pemain juga harus rapat.
func test_arena_rapat() -> void:
	for row: Array in [["distrik", ["di_luar", "gerbang_terbuka", "b07_bertemu"], "rusun"], ["metro", ["punya_masker", "di_metro", "pompa_1", "pompa_2", "spora_bertemu"], "terowongan"],
			["rumah_kaca", ["di_taman", "kunci_kebun", "akar_terbakar", "maw_bertemu"], "akar"], ["helix", ["di_taman", "bab4_tamat", "relai_a", "relai_b", "saint_bertemu"], "aula"],
			["inti", ["bab4_tamat", "pintu_ditahan", "avatar_bertemu", "dengar_radio"], "ruang"],
			["rumah_sakit", ["benih_verdant", "masuk_rs", "tahu_sam", "mirror_bertemu"], "arsip"], ["reaktor", ["avatar_kalah", "di_reaktor", "inang_bertemu"], "ruang"]]:
		Game.new_game("Uji", 1)
		for f: String in row[1]:
			Game.flags[f] = true
		var w: GameWorld = await t.enter(row[0], row[2])
		if await t.until(func() -> bool: return w.ui.dialogue.active, 0.5):
			w.ui.dialogue.skip()
		w.player.global_position = w.level.marker("arena")
		if not t.ok(await t.until(func() -> bool: return w.boss != null and w.boss.awake, 6.0), "%s: bos mulai" % row[0]):
			continue
		var arena := w.level.find_children("*", "BossArena", true, false)[0] as BossArena
		if arena.gate_prop != "":
			_sealed(w, arena.global_position + arena.gate_at, Vector2(0, 62), "%s, gerbang arena" % row[0])


func _query(w: GameWorld) -> PhysicsShapeQueryParameters2D:
	var own := w.player.find_children("*", "CollisionShape2D", false, false)[0] as CollisionShape2D
	var q := PhysicsShapeQueryParameters2D.new()
	var s: Shape2D = own.shape.duplicate()
	if s is CapsuleShape2D:
		s.radius -= 1.0
		s.height -= 2.0
	elif s is CircleShape2D:
		s.radius -= 1.0
	else:
		(s as RectangleShape2D).size -= Vector2(2, 2)
	q.shape = s
	q.transform = own.transform
	q.collision_mask = 1 | 64
	q.exclude = [w.player.get_rid()]
	return q


func _open_near(w: GameWorld, p: Vector2) -> Vector2:
	var q := _query(w)
	var base := q.transform
	for r in 6:
		for i in 8:
			var at := p + Vector2.from_angle(i * TAU / 8.0) * r * 6.0
			q.transform = base.translated(at)
			if w.player.get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty():
				return at
	return Vector2.INF


func _spread(w: GameWorld, from: Vector2, to: Vector2, box: Rect2) -> Vector2:
	var q := _query(w)
	var base := q.transform
	var space := w.player.get_world_2d().direct_space_state
	var seen := {Vector2i.ZERO: true}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		var at := from + Vector2(c) * 2.0
		if at.distance_to(to) < 6.0:
			return at
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var k := c + d
			var p := from + Vector2(k) * 2.0
			if seen.has(k) or not box.has_point(p):
				continue
			seen[k] = true
			q.transform = base.translated(p)
			if space.intersect_shape(q, 1).is_empty():
				queue.append(k)
	return Vector2.INF


## Setiap penanda yang dirujuk pintu, titik ulang bos, misi, dan naskah harus ada dan bisa dipijak.
## Bila tidak ada, pemain akan muncul di tengah peta yang mungkin ruang kosong.
func test_semua_rujukan_penanda() -> void:
	var refs := {}  # area -> {penanda: asal}
	var note := func(area: String, mark: String, from: String) -> void:
		if not refs.has(area):
			refs[area] = {}
		refs[area][mark] = from
	note.call("rusun", "mulai", "permainan baru")
	for f in ResourceLoader.list_directory("res://scenes/world/levels"):
		var lid := f.get_basename()
		var level := (load("res://scenes/world/levels/" + lid + ".tscn") as PackedScene).instantiate()
		for d in level.find_children("*", "Doorway", true, false):
			note.call(d.to_level, d.to_marker, "pintu %s/%s" % [lid, d.name])
		for a in level.find_children("*", "BossArena", true, false):
			note.call(lid, a.retry_mark, "titik ulang bos")
		level.free()
	for q: StringName in DB.quests:
		for s: Dictionary in DB.quests[q].steps:
			if s.has("at"):
				if not refs.get(s.at[0], {}).has(s.at[1]):
					note.call(s.at[0], s.at[1], "misi %s" % q)
	for id: String in DB.dialogues:
		for row: Dictionary in DB.dialogues[id]:
			if row.has("go"):
				note.call(row.go[0], row.go[1], "dialog %s" % id)
	var total := 0
	for area: String in refs:
		Game.new_game("Uji", 1)
		var w: GameWorld = await t.enter(area, refs[area].keys()[0])
		for mark: String in refs[area]:
			total += 1
			if t.ok(w.level.has_marker(mark), "%s: penanda '%s' ada (dipakai %s)" % [area, mark, refs[area][mark]]):
				if String(refs[area][mark]).begins_with("misi"):
					continue  # hanya penunjuk arah; pemain tidak pernah muncul di sini (keterjangkauannya diuji test_jangkauan)
				var p := w.level.marker(mark)
				t.ok(w.level.grid._grid.get_point_position(w.level.grid.nearest_free(p)).distance_to(p) < 24.0, "%s: '%s' di tempat yang bisa dipijak" % [area, mark])
	t.ok(total >= 40, "cukup banyak rujukan diperiksa (%d)" % total)
