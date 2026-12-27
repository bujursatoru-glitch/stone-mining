extends RefCounted
## Tiap jenis musuh: gambar lengkap, benar-benar menyerang, punya kelemahan yang bekerja, dan mati dengan bersih.

const ALL := ["drone", "crawler", "sentinel", "hound", "bulwark", "weaver", "reclaimer", "stalker", "grazer", "sporeling", "rift", "matriarch", "bloom", "maw", "rootbound", "grafted", "choir"]
const NEEDED := ["idle", "hurt", "disabled"]

var t: Variant


func _arena(at := Vector2(20, 36), diff := 1) -> GameWorld:
	Game.new_game("Uji", diff)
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


func _bot(w: GameWorld, kind: String, off: Vector2) -> Robot:
	var id := "bala:uji:%s:%d" % [kind, randi()]
	var r := w.robots._take(kind)
	w.robots.active[id] = r
	r.deploy(w.player.global_position + off, PackedVector2Array(), id)
	r.face(-off)
	return r


func _hunt(r: Robot) -> void:
	r.senses.awareness = 1.0
	r.senses.last_seen = r.prey().global_position
	r.senses.since_seen = 0.0
	r.change("alert")


func _hit(r: Robot, damage: float, from: Vector2) -> float:
	var before := r.health
	r.take_hit({"damage": damage, "stun": 0.0, "knockback": 0.0, "from": from, "heavy": false})
	return before - r.health


func test_gambar_lengkap() -> void:
	for id: String in ALL:
		var d: RobotData = load("res://data/characters/%s.tres" % id)
		t.ok(d.frames.has_animation("windup_s") or id == "drone", id + ": ancang-ancang")
		var dirs: Array = ["s"] if d.one_side else Robot.DIRS
		for a: String in NEEDED + ([] if d.chase_speed <= 0.0 else ["move"]) + ([] if id == "reclaimer" else ["attack"]):
			for dir: String in dirs:
				t.ok(d.frames.has_animation("%s_%s" % [a, dir]), "%s: animasi %s_%s" % [id, a, dir])
		t.ok(TranslationServer.translate("musuh." + id) != "musuh." + id, "nama " + id)


## Pemain berdiri diam di depan musuh yang sudah melihatnya: setiap penyerang harus melukai, dengan ancang-ancang lebih dulu.
func test_semua_menyerang() -> void:
	for id: String in ALL:
		if id in ["reclaimer", "drone"]:
			continue
		var w := await _arena()
		var r := _bot(w, id, Vector2(56, 0) if id != "rift" else Vector2(30, 0))
		if not id in ["rift", "stalker"]:
			_hunt(r)
		var clock := [0.0, -1.0]
		var done: bool = await t.until(func() -> bool:
			clock[0] += 1.0 / 60.0
			if id == "maw":
				Events.noise.emit(w.player.global_position, 120.0, &"langkah")
			if clock[1] < 0.0 and (r.state_name() == "attack" or (id == "rift" and r.attack_kit.get("_drop") >= 0.0)):
				clock[1] = clock[0]
			return Game.health < 100.0, 16.0)
		t.ok(done, "%s melukai pemain yang diam (keadaan %s)" % [id, r.state_name()])
		if done and id != "weaver":
			t.ok(clock[0] - clock[1] > 0.33, "%s memberi aba-aba (%.2f dtk)" % [id, clock[0] - clock[1]])


func test_semua_mati_bersih() -> void:
	var w := await _arena()
	for id: String in ALL:
		var r := _bot(w, id, Vector2(90, 0))
		_hunt(r)
		await t.wait(0.15)
		r.senses.awareness = 1.0
		r.health = 0.5
		r.attack_kit.on_destroyed()
		r.change("disabled", {"destroyed": true})
		var gone: bool = await t.until(func() -> bool: return not r.visible, 6.0)
		t.ok(gone and not w.robots.active.has(r.uid), "%s kembali ke kolam setelah mati" % id)
		# Dipakai lagi dari kolam: harus hidup seperti baru.
		var again := _bot(w, id, Vector2(120, 0))
		t.ok(again == r and not again.dead and again.health == again.data.health, "%s dipakai ulang dengan benar" % id)
		await t.physics_frame
		w.robots.release(again, false)
		for n in w.level.objects.get_children():
			if n is Anchor:
				n.queue_free()


func test_kelemahan_helix() -> void:
	# Bulwark: depan memantul, belakang tembus.
	var w := await _arena()
	var b := _bot(w, "bulwark", Vector2(60, 0))
	_hunt(b)
	b.face(Vector2.LEFT)
	t.ok(_hit(b, 20.0, b.global_position + Vector2(-20, 0)) < 5.0, "bulwark menahan dari depan")
	b.face(Vector2.LEFT)
	t.ok(_hit(b, 20.0, b.global_position + Vector2(20, 0)) > 15.0, "bulwark rapuh dari belakang")
	w.robots.release(b, false)
	# Hound: menabrak tembok lalu pingsan.
	var h := _bot(w, "hound", Vector2(60, 0))
	h.attack_kit.begin()
	h.change("attack")
	h.attack_kit.set("_dir", Vector2.RIGHT)
	var wall := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 80)
	c.shape = box
	wall.add_child(c)
	wall.position = h.global_position + Vector2(42, 0)
	w.level.objects.add_child(wall)
	var dazed: bool = await t.until(func() -> bool: return h.state_name() == "disabled", 2.0)
	t.ok(dazed, "hound pingsan setelah menabrak (%s)" % h.state_name())
	wall.queue_free()
	w.robots.release(h, false)
	# Weaver: jerat menahan pemain yang menginjaknya, tetapi putus oleh guling.
	WireTrap.put(w.player.global_position, 9.0)
	await t.wait(1.2)
	t.ok(Game.health < 100.0, "jerat weaver mengenai pemain")
	# Reclaimer: memulihkan kawan, lalu membangkitkan sekali.
	var ally := _bot(w, "crawler", Vector2(150, 0))
	var rec := _bot(w, "reclaimer", Vector2(170, 20))
	ally.state.set("_wait", 99.0)
	ally.health = 5.0
	await t.wait(1.0)
	t.ok(ally.health > 9.0, "reclaimer memulihkan kawan (%.1f)" % ally.health)
	ally.health = 0.0
	ally.change("disabled", {"destroyed": true})
	var back: bool = await t.until(func() -> bool:
		return w.robots.active.keys().any(func(k: String) -> bool: return k.begins_with("bala:bangkit")), 8.0)
	t.ok(back, "reclaimer membangkitkan yang hancur (%s)" % rec.state_name())


func test_kelemahan_mutan() -> void:
	var w := await _arena()
	# Stalker: menyamar, tuli terhadap umpan, terbongkar oleh suar, kebal EMP.
	var s := _bot(w, "stalker", Vector2(140, 0))
	await t.physics_frame
	t.eq(s.state_name(), "lurk", "stalker menyamar")
	t.ok(not s.is_targetable(), "tidak bisa dibidik saat menyamar")
	s.emp(3.0)
	t.eq(s.state_name(), "lurk", "EMP tidak mempan pada mutan")
	s.burn(5.0, 2.0)
	t.ok(s.is_targetable() and s.state_name() == "disabled", "suar membongkar samaran")
	w.robots.release(s, false)
	# Grazer: memperingatkan dulu, dan tenang lagi bila pemain mundur.
	var g := _bot(w, "grazer", Vector2(120, 0))
	_hunt(g)
	await t.wait(1.2)
	t.ok(g.state_name() != "attack" and Game.health == 100.0, "grazer memberi peringatan, belum menyerang (%s)" % g.state_name())
	w.player.global_position += Vector2(-120, 0)
	var calm: bool = await t.until(func() -> bool: return g.state_name() in ["return", "patrol"], 4.0)
	t.ok(calm, "grazer tenang setelah pemain mundur (%s)" % g.state_name())
	w.robots.release(g, false)
	# Sporeling: meninggalkan awan spora.
	var p := _bot(w, "sporeling", Vector2(20, 0))
	p.health = 0.0
	p.change("disabled", {"destroyed": true})
	await t.wait(1.2)
	t.ok(Game.exposure > 0.5, "awan spora menaikkan paparan (%.1f)" % Game.exposure)
	# Rift: di langit-langit, jatuh, lalu limbung.
	Game.health = 100.0
	var x := _bot(w, "rift", Vector2(50, 0))
	await t.physics_frame
	t.ok(not x.sprite.visible and not x.is_targetable(), "rift di langit-langit")
	var fell: bool = await t.until(func() -> bool: return x.state_name() == "recover", 6.0)
	t.ok(fell and x.sprite.visible, "rift jatuh dan limbung (%s)" % x.state_name())
	w.robots.release(x, false)
	# Matriarch: kebal sampai semua sarang pecah.
	var m := _bot(w, "matriarch", Vector2(120, 0))
	await t.physics_frame
	var nests: Array = (m.attack_kit.get("nests") as Array).duplicate()
	t.eq(nests.size(), 3, "tiga sarang")
	t.ok(_hit(m, 20.0, w.player.global_position) < 3.0, "matriarch kebal selama sarang hidup")
	for n: Anchor in nests:
		n.take_hit({"damage": 99.0, "from": w.player.global_position, "knockback": 0.0})
	t.eq(m.state_name(), "disabled", "sarang habis: matriarch terbuka")
	t.ok(_hit(m, 20.0, w.player.global_position) > 20.0, "matriarch rapuh setelah sarang habis")


func test_kelemahan_hibrida() -> void:
	var w := await _arena()
	var b := _bot(w, "bloom", Vector2(110, 0))
	_hunt(b)
	b.attack_kit.set("open", false)
	t.ok(_hit(b, 20.0, w.player.global_position) < 4.0, "bloom tertutup memantulkan")
	b.emp(3.0)
	await t.wait(0.1)
	t.ok(_hit(b, 20.0, w.player.global_position) > 24.0, "EMP membuka kelopak bloom")
	w.robots.release(b, false)
	# Maw: pemain yang diam tidak ditemukan; suara umpan digigit.
	var m := _bot(w, "maw", Vector2(70, 0))
	await t.wait(3.0)
	t.ok(not m.hunting() and Game.health == 100.0, "maw tidak menemukan pemain yang diam (%s)" % m.state_name())
	Events.noise.emit(m.global_position + Vector2(60, 40), 160.0, &"umpan")
	var bit: bool = await t.until(func() -> bool: return m.state_name() == "attack", 4.0)
	t.ok(bit, "maw menggigit umpan (%s)" % m.state_name())
	await t.wait(1.2)
	t.eq(Game.health, 100.0, "gigitan umpan tidak mengenai pemain")
	w.robots.release(m, false)
	# Rootbound: menumbuhkan dinding yang hilang sendiri.
	var r := _bot(w, "rootbound", Vector2(120, 0))
	_hunt(r)
	var grew: bool = await t.until(func() -> bool: return w.level.objects.get_children().any(func(n: Node) -> bool: return n is RootWall), 5.0)
	t.ok(grew, "rootbound menumbuhkan dinding akar")
	w.robots.release(r, false)
	var clear: bool = await t.until(func() -> bool: return not w.level.objects.get_children().any(func(n: Node) -> bool: return n is RootWall), 12.0)
	t.ok(clear, "dinding akar layu sendiri")
	# Grafted: berganti modul dan rapuh saat berganti.
	Game.health = 100.0
	var g := _bot(w, "grafted", Vector2(150, 0))
	_hunt(g)
	var swapped: bool = await t.until(func() -> bool:
		Game.health = 100.0
		return g.attack_kit.get("mod") != 0, 14.0)
	t.ok(swapped and g.attack_kit.hit_factor({}) > 1.4, "grafted berganti modul dan rapuh")
	w.robots.release(g, false)
	# Choir: relai habis, drone jatuh.
	var c := _bot(w, "choir", Vector2(130, 0))
	await t.physics_frame
	t.ok(_hit(c, 20.0, w.player.global_position) < 3.0, "choir kebal selama relai menyala")
	for n: Anchor in (c.attack_kit.get("relays") as Array).duplicate():
		n.take_hit({"damage": 99.0, "from": w.player.global_position, "knockback": 0.0})
	t.eq(c.state_name(), "disabled", "relai habis: choir terbuka")


func test_kesulitan_mengubah_perilaku() -> void:
	var n := []
	for d in 4:
		Game.new_game("Uji", d)
		n.append([Game.pressure(), Game.loot_factor(), Game.enemy_sense_factor()])
	for i in 3:
		t.ok(n[i + 1][0] > n[i][0], "tekanan naik di tingkat %d" % (i + 1))
		t.ok(n[i + 1][1] < n[i][1], "jarahan turun di tingkat %d" % (i + 1))
		t.ok(n[i + 1][2] >= n[i][2], "indra musuh naik di tingkat %d" % (i + 1))


func test_pengatur_ancaman() -> void:
	var w := await _arena(Vector2(20, 36), 2)
	w.level.hunters = ["hound+hound"] as Array[String]
	var at := w.player.global_position
	for i in 12:
		var p := w.director.spot(at)
		if p.is_finite():
			t.ok(p.distance_to(at) >= 400.0, "titik muncul di luar layar (%d)" % p.distance_to(at))
	t.ok(w.director.send(), "rombongan pemburu dikirim")
	var pack := w.robots.active.values().filter(func(r: Robot) -> bool: return r.data.id == &"hound")
	t.eq(pack.size(), 2, "dua hound")
	t.eq(pack[0].state_name(), "investigate", "mereka menyelidiki, bukan langsung tahu")
	w.director.lull = 5.0
	w.director.tick(1.0)
	t.ok(w.director.lull < 5.0, "ada masa tenang")
