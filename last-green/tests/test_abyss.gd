extends RefCounted
## Wujud ABYSS milik Sam: berubah dan kembali, enam kekuatan, tenaga, empat tahap Instability, simpanan, dan tombol sentuh.

var t: Variant


func _arena(at := Vector2(20, 36)) -> GameWorld:
	Game.new_game("Uji", 1)
	Game.flags["bicara"] = {}
	Game.flags["di_luar"] = true
	Game.flags["punya_abyss"] = true
	for f: String in ["p_gerak", "p_serang", "p_hindar", "p_senyap", "p_rakit", "p_lapar", "p_aksi", "p_abyss", "p_retak", "p_sebagian"]:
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
	var r := w.robots._take(kind)
	var id := "uji:%s%d" % [kind, w.robots.active.size()]
	w.robots.active[id] = r
	r.deploy(w.player.global_position + off, PackedVector2Array(), id)
	r.face(-off)
	return r


## Menahan musuh supaya diam selama kekuatan pemain diuji.
func _still(r: Robot) -> void:
	r.change("disabled", {"time": 99.0})
	r.sprite.speed_scale = 1.0


func _tap(p: Player) -> void:
	TouchControls.abyss = true
	await t.frames(4)
	TouchControls.abyss = false
	await t.physics_frame


func _become(p: Player) -> bool:
	await _tap(p)
	return await t.until(func() -> bool: return p.abyss.on and p.state_name() in ["idle", "move"], 2.0)


func test_berubah_dan_kembali() -> void:
	var w := await _arena()
	var p := w.player
	await _tap(p)
	t.eq(p.state_name(), "shift", "ketukan memulai perubahan")
	t.ok(String(p.sprite.animation).begins_with("transform"), "animasi berubah diputar (%s)" % p.sprite.animation)
	var on: bool = await t.until(func() -> bool: return p.abyss.on, 2.0)
	t.ok(on and p.sprite.sprite_frames == Abyss.BEAST, "menjadi ABYSS dengan gambarnya sendiri")
	await t.until(func() -> bool: return p.state_name() == "idle", 1.0)
	var e := Game.energy
	var i := Game.instability
	await t.frames(60)
	t.ok(Game.energy < e - 2.0 and Game.instability > i, "tenaga turun (%.1f) dan Instability naik (%.1f)" % [Game.energy - e, Game.instability - i])
	await _tap(p)
	var off: bool = await t.until(func() -> bool: return not p.abyss.on and p.state_name() == "idle", 2.0)
	t.ok(off and p.sprite.sprite_frames == Abyss.HUMAN, "kembali menjadi manusia")
	e = Game.energy
	await t.frames(60)
	t.ok(Game.energy > e, "tenaga pulih dalam wujud manusia")


func test_tanpa_abyss() -> void:
	var w := await _arena()
	Game.flags.erase("punya_abyss")
	await _tap(w.player)
	await t.frames(20)
	t.ok(not w.player.abyss.on and w.player.state_name() == "idle", "belum bisa berubah sebelum ABYSS bangun")
	t.ok(not w.ui.touch.visible_id("abyss"), "tombolnya juga belum tampil")


func test_tenaga_habis() -> void:
	var w := await _arena()
	var p := w.player
	await _become(p)
	Game.energy = 1.0
	var forced: bool = await t.until(func() -> bool: return not p.abyss.on, 2.0)
	t.ok(forced and p.state_name() == "shift", "tenaga habis memaksa kembali")
	t.ok(String(p.sprite.animation).begins_with("exhaust"), "animasi kelelahan (%s)" % p.sprite.animation)
	var up: bool = await t.until(func() -> bool: return p.state_name() == "idle", 2.5)
	t.ok(up, "lalu bisa bergerak lagi")
	Game.energy = 5.0
	await _tap(p)
	await t.frames(10)
	t.ok(not p.abyss.on and p.state_name() == "idle", "tidak bisa berubah dengan tenaga hampir kosong")


func test_pedang_sulur() -> void:
	var w := await _arena()
	var p := w.player
	await _become(p)
	var r := _bot(w, "sentinel", Vector2(52, 0))
	_still(r)
	var hp := r.health
	for n in 3:
		p.press("attack")
		await t.until(func() -> bool: return p.state_name() == "rend", 1.0)
		await t.frames(20)
	t.ok(r.health < hp - 30.0 or r.dead, "tiga sabetan melukai (%.0f -> %.0f)" % [hp, r.health])
	t.ok(float(Game.wear.get("tongkat_mekanik", 0.0)) == 0.0, "senjata tidak aus oleh cakar ABYSS")


func test_cambuk_menarik_dan_melempar() -> void:
	var w := await _arena()
	var p := w.player
	var r := _bot(w, "crawler", Vector2(150, 0))
	r.data = r.data.duplicate()
	r.data.health = 200.0
	r.health = 200.0
	r.state.set("_wait", 99.0)
	await _become(p)
	var gap := r.global_position.distance_to(p.global_position)
	p.press("heavy")
	await t.until(func() -> bool: return p.state_name() == "lash", 1.0)
	await t.frames(50)
	t.ok(r.global_position.distance_to(p.global_position) < gap - 60.0, "musuh ringan tertarik (%.0f -> %.0f)" % [gap, r.global_position.distance_to(p.global_position)])
	t.eq(r.state_name(), "disabled", "dan limbung")
	var other := _bot(w, "crawler", r.global_position - p.global_position + Vector2(90, 0))
	_still(other)
	var hp := other.health
	r.change("disabled", {"time": 5.0})
	p.face(Vector2.RIGHT)
	await t.until(func() -> bool: return p.state_name() == "idle", 1.0)
	p.press("heavy")
	await t.until(func() -> bool: return p.state_name() == "lash", 1.0)
	await t.frames(30)
	t.ok(other.health < hp or other.dead, "musuh limbung dilempar ke kawannya")


func test_cambuk_barang_dan_kait() -> void:
	var w := await _arena()
	var p := w.player
	w.drop_item(&"besi", 2, p.global_position + Vector2(110, 0))
	await t.frames(30)
	await _become(p)
	var n := Game.bag.count(&"besi")
	p.face(Vector2.RIGHT)
	p.press("heavy")
	await t.frames(80)
	t.ok(Game.bag.count(&"besi") == n + 2, "barang tersapu ke tangan")
	var h := Hook.new()
	h.position = p.global_position + Vector2(140, 0)
	h.landing = Vector2(-4, 12)
	w.level.objects.add_child(h)
	await t.until(func() -> bool: return p.state_name() == "idle", 1.0)
	p.face(Vector2.RIGHT)
	p.press("heavy")
	await t.until(func() -> bool: return p.state_name() == "lash", 1.0)
	var there: bool = await t.until(func() -> bool: return p.state_name() == "idle", 1.6)
	t.ok(there and p.global_position.distance_to(h.global_position + h.landing) < 26.0, "titik kait membawa Sam menyeberang (sisa %.0f)" % p.global_position.distance_to(h.global_position + h.landing))
	t.ok(p.get_collision_mask_value(1), "tabrakan menyala lagi")


func test_cambuk_sebagian() -> void:
	var w := await _arena()
	var p := w.player
	var r := _bot(w, "crawler", Vector2(90, 0))
	_still(r)
	var hp := r.health
	TouchControls.abyss = true
	await t.until(func() -> bool: return p.state_name() == "lash", 1.0)
	t.eq(p.state_name(), "lash", "menahan tombol mencambuk dengan satu lengan")
	await t.frames(30)
	TouchControls.abyss = false
	await t.frames(20)
	t.ok(not p.abyss.on, "tetap manusia")
	t.ok(r.health < hp or r.dead, "dan melukai musuh")


func test_perisai() -> void:
	var w := await _arena()
	var p := w.player
	await _become(p)
	p.press("gadget")
	await t.until(func() -> bool: return p.state_name() == "ward", 1.0)
	p.invulnerable = 0.0
	var hp := Game.health
	var r := _bot(w, "crawler", Vector2(40, 0))
	r.change("chase")
	p.take_hit({"damage": 30.0, "from": p.global_position + Vector2(30, 0), "knockback": 100.0, "source": r})
	t.eq(Game.health, hp, "pukulan tertahan perisai")
	t.eq(r.state_name(), "disabled", "tangkisan tepat waktu melimbungkan penyerang")
	await t.until(func() -> bool: return p.state_name() == "idle", 2.5)
	p.invulnerable = 0.0
	p.take_hit({"damage": 20.0, "from": p.global_position + Vector2(30, 0), "knockback": 100.0})
	t.ok(Game.health < hp and Game.health > hp - 15.0, "tanpa perisai zirah ABYSS tetap mengurangi luka (%.1f)" % (hp - Game.health))


func test_rift_menembus() -> void:
	var w := await _arena()
	var p := w.player
	await _become(p)
	var from := p.global_position
	p.face(Vector2.RIGHT)
	p.press("dodge")
	await t.until(func() -> bool: return p.state_name() == "rift", 1.0)
	t.ok(p.invulnerable > 0.1, "kebal saat melesat")
	await t.until(func() -> bool: return p.state_name() != "rift", 1.0)
	t.ok(p.global_position.x - from.x > 80.0, "melesat %.0f piksel" % (p.global_position.x - from.x))


func test_indra_dan_overdrive() -> void:
	var w := await _arena()
	var p := w.player
	await _become(p)
	var r := _bot(w, "sentinel", Vector2(60, 0))
	_still(r)
	w.player.use_quick(0)
	await t.until(func() -> bool: return p.abyss.sense > 0.0, 1.5)
	t.ok(p.abyss.sense > 5.0, "Predator Sense aktif")
	await t.until(func() -> bool: return p.state_name() == "idle", 1.5)
	var i := Game.instability
	var hp := r.health
	w.player.use_quick(1)
	await t.until(func() -> bool: return p.abyss.overdrive > 0.0, 1.5)
	t.ok(p.abyss.overdrive > 7.0 and Game.instability > i + 12.0, "Overdrive aktif, Instability melonjak %.0f" % (Game.instability - i))
	t.ok(r.health < hp or r.dead, "ledakannya melukai sekitar")
	t.ok(p.abyss.damage() > Game.abyss_damage() * 1.5, "pukulan lebih kuat")


func test_tahap_instability() -> void:
	await _arena()
	var seen: Array[int] = []
	var note := func(now: int, _b: int) -> void: seen.append(now)
	Events.abyss_stage.connect(note)
	for v: float in [26.0, 26.0, 26.0]:
		Game.destabilize(v)
	Events.abyss_stage.disconnect(note)
	t.eq(seen, [1, 2, 3] as Array[int], "tiap tahap diberitahukan")
	var before := Game.instability
	for k in 600:
		Game.settle(1.0)
	t.eq(Game.instability, 75.0, "mengendap hanya sampai batas tahap (dari %.0f)" % before)
	Game.give(&"penenang")
	t.ok(Game.can_use(&"penenang"), "serum bisa dipakai")
	Game.energy = 80.0
	Game.use_item(&"penenang")
	t.ok(Game.instability < 45.0 and Game.energy < 40.0 and Game.effects.has("mual"), "serum menurunkan Instability dengan biaya")
	var hungry := Game.hunger
	Game.rest()
	t.ok(Game.instability < 20.0 and Game.hunger < hungry - 12.0, "istirahat menenangkan, dibayar dengan lapar")


func test_override() -> void:
	var w := await _arena()
	var p := w.player
	await _become(p)
	Game.instability = 78.0
	p.abyss._next = 0.1
	await t.until(func() -> bool: return p.abyss.want != "", 1.0)
	t.ok(p.abyss.want in Abyss.CHALLENGE, "tantangan muncul (%s)" % p.abyss.want)
	var i := Game.instability
	p.press(p.abyss.want)
	t.ok(p.abyss.want == "" and Game.instability < i, "menekan tombol yang benar mengembalikan kendali")
	Game.instability = 78.0
	p.abyss._next = 0.1
	await t.until(func() -> bool: return p.abyss.want != "", 1.0)
	var lost: bool = await t.until(func() -> bool: return p.state_name() == "frenzy", 4.0)
	t.ok(lost, "dibiarkan, ABYSS mengambil alih sebentar")
	var back: bool = await t.until(func() -> bool: return p.state_name() == "idle", 3.0)
	t.ok(back and Game.stats.blackout == 0, "lalu kendali kembali tanpa Blackout")


func test_blackout() -> void:
	var w := await _arena()
	Game.set_flag(&"mira_ikut")
	await t.frames(3)
	var p := w.player
	t.ok(is_instance_valid(w.companion), "Mira ikut")
	Game.health = 90.0
	Game.instability = 99.9
	Game.destabilize(5.0)
	var mad: bool = await t.until(func() -> bool: return p.state_name() == "frenzy", 1.0)
	t.ok(mad and p.abyss.on, "Instability penuh mengambil alih tubuh")
	var fell: bool = await t.until(func() -> bool: return Game.stats.blackout == 1, 8.0)
	t.ok(fell and not p.abyss.on, "lalu tumbang")
	t.ok(Game.health < 50.0 and Game.health > 0.0 and Game.energy < 5.0, "akibatnya nyata tetapi tidak mematikan (%.0f)" % Game.health)
	t.ok(Game.instability < 40.0, "Instability mereda")
	t.ok(Game.flag("melukai_teman"), "teman di dekatnya terluka")
	var up: bool = await t.until(func() -> bool: return p.state_name() == "idle", 3.0)
	t.ok(up, "pemain bisa bergerak lagi")


func test_mati_dalam_wujud() -> void:
	var w := await _arena()
	var p := w.player
	await _become(p)
	Game.health = 2.0
	p.invulnerable = 0.0
	p.take_hit({"damage": 60.0, "from": p.global_position + Vector2(10, 0), "knockback": 10.0, "heavy": true})
	t.ok(p.state_name() == "dead" and not p.abyss.on and String(p.sprite.animation).begins_with("defeat"), "kalah dalam wujud manusia")


func test_orang_dan_dialog() -> void:
	var w := await _arena()
	var p := w.player
	var n := Npc.new()
	n.who = "mira"
	n.talks = PackedStringArray(["|uji"])
	n.position = p.global_position + Vector2(24, 0)
	w.level.objects.add_child(n)
	await _become(p)
	p.face(Vector2.RIGHT)
	await t.frames(20)
	t.ok(p.target == n, "Mira terjangkau")
	p.press("interact")
	await t.frames(10)
	t.ok(p.state_name() != "interact" and not w.ui.dialogue.active, "tidak bisa bicara sebagai ABYSS")
	Events.dialogue_started.emit()
	t.ok(not p.abyss.on, "dialog mengembalikan wujud manusia")


func test_simpanan() -> void:
	await _arena()
	Game.energy = 42.0
	Game.instability = 61.0
	Game.stats.blackout = 2
	var d := Game.to_data()
	var back: Dictionary = JSON.parse_string(JSON.stringify(d))
	Game.new_game("X", 0)
	Game.from_data(back)
	t.ok(absf(Game.energy - 42.0) < 0.01 and absf(Game.instability - 61.0) < 0.01 and Game.stats.blackout == 2, "tenaga dan Instability tersimpan")
	back.erase("abyss")
	(back.count as Dictionary).erase("blackout")
	Game.from_data(back)
	t.ok(Game.energy == 100.0 and Game.instability == 0.0 and Game.stats.blackout == 0, "simpanan lama tetap terbaca")
	t.eq(Game.player_name, "Sam", "nama tokoh selalu Sam")


func test_tombol_sentuh() -> void:
	var w := await _arena()
	var touch := w.ui.touch
	Settings.put("show_touch", 1, false)
	await t.frames(3)
	var e := InputEventScreenTouch.new()
	e.index = 3
	e.position = touch.center("abyss")
	e.pressed = true
	touch._input(e)
	t.ok(TouchControls.abyss, "tombol ABYSS terbaca")
	await t.frames(5)
	e.pressed = false
	touch._input(e)
	t.ok(not TouchControls.abyss, "dan dilepas")
	var on: bool = await t.until(func() -> bool: return w.player.abyss.on, 2.0)
	t.ok(on, "berubah lewat layar sentuh")
	t.ok(not touch.visible_id("quick_3") and touch.visible_id("quick_1"), "tombol cepat berganti arti")
	for id: String in TouchControls.LAYOUT:
		for o: String in TouchControls.LAYOUT:
			if id < o and id != "stick" and o != "stick":
				var gap := touch.center(id).distance_to(touch.center(o)) - touch.radius(id) - touch.radius(o)
				t.ok(gap > -2.0, "tombol %s dan %s tidak bertumpuk (%.0f)" % [id, o, gap])
