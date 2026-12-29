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


## A-07: penunjuk tujuan harus menemukan pintu berikutnya dari area mana pun, dan pintunya benar-benar ada.
func test_a07_penunjuk_antar_area() -> void:
	var doors := {}
	for f in ResourceLoader.list_directory("res://scenes/world/levels"):
		var l: Level = (load("res://scenes/world/levels/" + f) as PackedScene).instantiate()
		doors[l.level_id] = l.find_children("*", "Doorway", true, false).map(func(d: Doorway) -> String: return d.to_level)
		l.free()
	for a: String in doors:
		for b: String in doors:
			if a != b:
				var n := WorldMap.next_step(a, b)
				t.ok(n in doors[a], "dari %s ke %s lewat pintu %s" % [a, b, n])


## A-08: tiap area punya musik yang benar-benar ada, termasuk musik saat dikejar.
func test_a08_musik_area() -> void:
	for f in ResourceLoader.list_directory("res://scenes/world/levels"):
		var l: Level = (load("res://scenes/world/levels/" + f) as PackedScene).instantiate()
		for m: String in [l.music, l.combat_music]:
			if m == "" and l.level_id in ["inti", "reaktor"]:
				continue  # sengaja hening: inti sampai HELIX bangun, reaktor sampai inangnya bangun
			t.ok(m != "" and ResourceLoader.exists("res://assets/audio/musik/%s.ogg" % m), "%s: musik '%s'" % [l.level_id, m])
		l.free()


## A-10: aplikasi ditutup di tengah dialog penting; ceritanya harus berlanjut dari kalimat yang sama.
func test_a10_dialog_terputus() -> void:
	Game.new_game("Uji", 1)
	for f: String in ["bab1_tamat", "punya_masker", "di_metro", "pompa_1", "pompa_2", "spora_kalah", "mira_ikut"]:
		Game.flags[f] = true
	Game.quests.done.append(&"utama")
	Game.quests.active[&"bab2"] = 8
	var w: GameWorld = await t.enter("metro", "radio")
	Game.set_flag(&"pesan_ibu")
	w.talk("pesan_ibu")
	for i in 3:
		w.ui.dialogue._advance()
	var row := w.ui.dialogue._i
	await t.process_frame
	await t.process_frame
	t.ok(SaveGame.save(0), "tersimpan di tengah dialog")
	Game.new_game("Lain", 0)
	t.ok(SaveGame.restore(0), "dimuat")
	w = await t.enter(Game.level_id, Game.marker)
	await t.process_frame
	await t.process_frame
	t.ok(w.ui.dialogue.active and w.ui.dialogue._id == "pesan_ibu", "dialog diteruskan")
	t.eq(w.ui.dialogue._i, row, "baris yang sama")
	t.ok(w.ui.dialogue._bg.texture != null, "gambar adegan ikut kembali")
	for i in 60:
		if not w.ui.dialogue.active:
			break
		if w.ui.dialogue._choosing:
			w.ui.dialogue._choose(DB.dialogues["pesan_ibu"][w.ui.dialogue._i].choices[0])
		else:
			w.ui.dialogue._advance()
	t.ok(Game.flag("bab2_tamat") and Game.quests.active.has(&"bab3"), "Bab 2 tetap bisa tamat")
	t.ok(not Game.flag("mira_ikut") and Game.talk.is_empty(), "keadaan bersih setelah dialog")


## A-11: perkenalan bos hanya diputar sekali walaupun pemain kalah lalu mencoba lagi.
func test_a11_perkenalan_bos_sekali() -> void:
	Game.new_game("Uji", 1)
	Game.give(&"tongkat_kejut")
	for f: String in ["bab1_tamat", "punya_masker", "di_metro", "pompa_1", "pompa_2", "lihat_banjir"]:
		Game.flags[f] = true
	var w: GameWorld = await t.enter("metro", "terowongan")
	w.player.global_position = w.level.marker("arena")
	t.ok(await t.until(func() -> bool: return w.ui.dialogue.active, 6.0), "perkenalan diputar")
	w.ui.dialogue.skip()
	t.ok(await t.until(func() -> bool: return w.boss != null and w.boss.awake, 6.0), "bos mulai")
	await t.wait(0.3)
	t.ok(SaveGame.restore(0), "mencoba lagi")
	w = await t.enter(Game.level_id, Game.marker)
	t.ok(w.boss == null, "mulai di luar arena")
	w.player.global_position = w.level.marker("arena")
	t.ok(await t.until(func() -> bool: return w.boss != null and w.boss.awake, 6.0), "bos mulai lagi")
	t.ok(not w.ui.dialogue.active, "tanpa mengulang perkenalan")


## A-12: fase Mother Spore berganti saat tudungnya terbuka; pompanya harus kembali bisa dinyalakan.
func test_a12_pompa_macet_saat_ganti_fase() -> void:
	Game.new_game("Uji", 1)
	for f: String in ["bab1_tamat", "punya_masker", "di_metro", "pompa_1", "pompa_2", "lihat_banjir", "spora_bertemu"]:
		Game.flags[f] = true
	var w: GameWorld = await t.enter("metro", "terowongan")
	w.player.global_position = w.level.marker("arena")
	if not t.ok(await t.until(func() -> bool: return w.boss != null and w.boss.awake, 6.0), "bos mulai"):
		return
	for s: ArenaSwitch in t.get_nodes_in_group("saklar_bos"):
		s.on = true
	Events.boss_switch.emit()
	t.ok(w.boss.exposed, "tudung terbuka")
	w.boss.take_hit({"damage": 900.0, "from": w.player.global_position, "knockback": 0.0, "heavy": true})
	t.eq(w.boss.phase, 2, "satu pukulan besar hanya memindahkan satu fase")
	t.ok(not w.boss.exposed, "tudung menutup")
	for s: ArenaSwitch in t.get_nodes_in_group("saklar_bos"):
		t.ok(not s.on, "pompa bisa dinyalakan lagi")


## A-13: simpanan versi 0.1.0 yang sudah menamatkan Bab 1 harus langsung mendapat Bab 2.
func test_a13_simpanan_lama_lanjut_bab2() -> void:
	Game.new_game("Uji", 1)
	Game.quests.active.clear()
	Game.quests.done.append(&"utama")
	Game.flags["bab1_tamat"] = true
	Game.flags["mira_bebas"] = true
	Game.level_id = "laundry"
	Game.marker = "masuk"
	var d := Game.to_data()
	for k: String in ["talk", "weather", "wear", "xp", "skills", "exposure"]:
		d.erase(k)  # tidak ada di versi lama
	Game.quests.active.erase(&"bab2")
	d.quests = Game.quests.to_data()
	Game.from_data(d)
	await t.enter(Game.level_id, Game.marker)
	await t.wait(0.3)
	t.ok(Game.quests.active.has(&"bab2"), "misi Bab 2 aktif: %s" % [Game.quests.active])


## A-16: pindah area dari koordinat yang di area baru berada di dalam arena bos atau zona cerita. Tidak boleh ada yang terpicu dari jauh.
func test_a16_pemicu_dari_area_lama() -> void:
	Game.new_game("Uji", 1)
	for f: String in ["di_luar", "gerbang_terbuka", "b07_kalah", "bab1_tamat", "punya_masker", "di_metro", "di_taman", "rumah_jatuh", "bab4_tamat", "di_helix", "daya_helix", "relai_a", "relai_b", "saint_bertemu"]:
		Game.flags[f] = true
	var w: GameWorld = await t.enter("taman", "metro")
	w.player.global_position = Vector2(1184, 760)  # di helix, titik ini tengah aula Iron Saint
	await t.wait(0.2)
	await Router.go_level("helix", "masuk")
	await t.wait(1.0)
	t.ok(w.boss == null, "bos tidak mulai selagi pemain di pintu masuk")
	w.player.global_position = w.level.marker("arena")
	t.ok(await t.until(func() -> bool: return w.boss != null, 3.0), "bos tetap mulai saat pemain benar-benar masuk")
	# Zona cerita: titik tengah tiap zona di metro dicoba dari distrik.
	var zones: Array = []
	Game.new_game("Uji", 1)
	w = await t.enter("metro", "masuk")
	for z in w.level.find_children("*", "AreaTrigger", true, false):
		zones.append([z.global_position, z.flag, z.size])
	t.ok(zones.size() >= 2, "ada zona untuk dicoba (%d)" % zones.size())
	for z: Array in zones:
		Game.new_game("Uji", 1)
		Game.flags["pompa_1"] = false
		w = await t.enter("distrik", "rusun")
		w.player.global_position = z[0]
		await t.wait(0.1)
		await Router.go_level("metro", "taman")
		await t.wait(0.4)
		t.ok(not Game.flag(String(z[1])), "zona %s tidak terpicu dari jauh" % z[1])


## Memuat simpanan dari area lain sambil simpanan otomatis diminta: posisi dari simpanan tidak boleh tertimpa.
func test_muat_simpanan_posisi_tidak_tertimpa() -> void:
	Game.new_game("Uji", 1)
	Game.flags["di_luar"] = true
	var w: GameWorld = await t.enter("laundry", "masuk")
	await t.wait(0.3)
	var spot := w.player.global_position
	t.ok(SaveGame.save(2), "tersimpan di laundry")
	w = await t.enter("distrik", "gerbang")
	await t.wait(0.3)
	t.ok(w.player.global_position.distance_to(spot) > 300.0, "kini berada jauh di distrik")
	Router.load_slot(2)
	for i in 90:
		SaveGame.request_autosave()
		await t.physics_frame
	t.ok(await t.until(func() -> bool: return not Router.busy and Router.world != null, 5.0), "selesai memuat")
	t.eq(Game.level_id, "laundry", "area dari simpanan")
	t.ok(Router.world.player.global_position.distance_to(spot) < 6.0, "posisi dari simpanan (%s, seharusnya %s)" % [Router.world.player.global_position, spot])
	SaveGame.erase(2)



## Simpanan v2.0.0 dari tiap bab bisa dilanjutkan dalam cerita v3 dan tidak buntu.
func test_simpanan_v2_ke_v3() -> void:
	var early := ["di_luar", "gerbang_terbuka", "b07_kalah", "mira_bebas", "kenal_raka", "generator_nyala", "bab1_tamat"]
	var mid := early + ["punya_masker", "di_metro", "spora_kalah", "pesan_ibu", "bab2_tamat", "di_taman", "laras_selamat", "kenal_kamp"]
	for row: Array in [["bab2", "rapat", early, "laundry"], ["bab4", "kaca", mid + ["bab3_tamat", "janji_kamp", "kunci_kebun"], "laundry"], ["bab4", "malam", mid + ["bab3_tamat", "janji_kamp", "kunci_kebun", "maw_kalah", "benih_verdant"], "laundry"],
			["bab5", "masuk", mid + ["bab3_tamat", "janji_kamp", "maw_kalah", "benih_verdant", "malam_bersama", "bab4_tamat"], "taman"], ["bab5", "avatar", mid + ["bab3_tamat", "janji_kamp", "maw_kalah", "benih_verdant", "malam_bersama", "bab4_tamat", "di_helix", "relai_a", "relai_b", "saint_kalah", "raka_gugur"], "inti"]]:
		Game.new_game("Sena", 1)
		for f: String in row[2]:
			Game.flags[f] = true
		Game.level_id = row[3]
		Game.marker = "masuk" if row[3] != "taman" else "metro"
		var d := Game.to_data()
		d.erase("abyss")
		d.quests = {"active": {row[0]: row[1]}, "index": {}, "done": ["utama"], "tracked": row[0]}
		Game.from_data(JSON.parse_string(JSON.stringify(d)))
		var what := "%s/%s" % [row[0], row[1]]
		t.ok(Game.has_abyss(), what + ": ABYSS ikut bangun")
		t.eq(Game.player_name, Game.NAME, what + ": nama tokoh")
		var w: GameWorld = await t.enter(Game.level_id, Game.marker)
		await t.wait(0.3)
		if w.ui.dialogue.active:
			w.ui.dialogue.skip()
		var s := Game.quests.step(StringName(row[0]))
		t.ok(not s.is_empty(), what + ": misi masih berjalan")
		if s.has("at"):
			t.ok(ResourceLoader.exists("res://scenes/world/levels/%s.tscn" % s.at[0]), what + ": tujuan ada")
			t.ok(s.at[0] == w.level.level_id or WorldMap.next_step(w.level.level_id, s.at[0]) != "", "%s: jalan ke %s" % [what, s.at[0]])
		t.eq(Game.flag("rumah_jatuh"), row[0] != "bab2", what + ": keadaan rumah")


## D-02: musuh yang tersangkut jauh dari pintu tidak boleh menahan malam rumah jatuh selamanya.
func test_d02_malam_tidak_macet() -> void:
	Game.new_game("Uji", 1)
	for f: String in ["di_luar", "gerbang_terbuka", "b07_kalah", "bab1_tamat", "bab2_tamat", "punya_abyss", "kenal_raka", "mira_bebas", "malam_bersama"]:
		Game.flags[f] = true
	var w: GameWorld = await t.enter("distrik", "laundry")
	var siege := w.level.find_children("*", "Siege", true, false)[0] as Siege
	t.ok(await t.until(func() -> bool: return siege._on, 4.0), "malam itu dimulai")
	var froze := func() -> bool:
		Game.health = 100.0
		for r: Robot in w.robots.active.values():
			if String(r.uid).begins_with("bala:rumah"):
				r.set_physics_process(false)
				r.global_position = w.level.marker("arena")
		return w.ui.dialogue.active
	t.ok(await t.until(froze, 130.0), "berlanjut walau semua musuh tersangkut")
	t.eq(w.ui.dialogue._id, "rumah_jatuh", "dialog rumah jatuh")
