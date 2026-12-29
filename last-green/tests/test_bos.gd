extends RefCounted
## Tiap bos dilawan lewat sentuhan dari perkenalan sampai barang jatuhannya. Kesehatan pemain dijaga supaya semua pola sempat muncul;
## pertarungan dengan kesehatan sungguhan ada di uji tamat.

const Bot := preload("res://tests/bot.gd")

var t: Variant


func test_mother_spore() -> void:
	await _fight("metro", "terowongan", ["di_metro", "pompa_1", "pompa_2", "spora_bertemu"], "spora_kalah", ["pods", "spikes", "brood", "mist", "stun", "surge"], 3)


func test_green_maw() -> void:
	await _fight("rumah_kaca", "akar", ["masuk_rumah_kaca", "akar_terbakar", "maw_bertemu"], "maw_kalah", ["burrow", "spikes", "pods", "walls", "volley", "surge"], 3)


func test_iron_saint() -> void:
	await _fight("helix", "aula", ["di_helix", "relai_a", "daya_helix", "relai_b", "saint_bertemu"], "saint_kalah", ["charge", "slam", "leap", "grid", "stun", "surge"], 3)


func test_avatar() -> void:
	await _fight("inti", "ruang", ["pintu_ditahan", "avatar_bertemu", "dengar_radio"], "avatar_kalah", ["grid", "brood", "volley", "blink", "stun", "surge"], 3)


func test_mirror() -> void:
	await _fight("rumah_sakit", "arsip", ["punya_abyss", "benih_verdant", "masuk_rs", "tahu_sam", "mirror_bertemu"], "mirror_kalah", ["claw", "snare", "phase", "mimic", "nova", "stun"], 3)


func test_last_host() -> void:
	await _fight("reaktor", "ruang", ["punya_abyss", "avatar_kalah", "di_reaktor", "inang_bertemu"], "inang_kalah", ["grasp", "spikes", "nova", "embrace", "stun"], 3)


func _fight(level: String, mark: String, flags: Array, win: String, want: Array, phases: int) -> void:
	Settings.data["show_touch"] = 1
	Game.new_game("Uji", int(OS.get_environment("SULIT")) if OS.has_environment("SULIT") else 1)
	for id: StringName in [&"tongkat_kejut", &"masker"]:
		Game.give(id)
	Game.equip(&"tongkat_kejut") if Game.has_method("equip") else null
	for f: String in ["di_luar", "bab1_tamat", "punya_masker"] + flags:
		Game.flags[f] = true
	var w: GameWorld = await t.enter(level, mark)
	var music := w.level.music
	var b := Bot.new()
	b.t = t
	b.tough = not OS.has_environment("NYATA")
	seed(int(OS.get_environment("BENIH")) + 11)
	await b.frames(20)
	var t0 := Game.play_time
	var ok := await b.boss(260.0, win)
	var time := Game.play_time - t0
	print("   %s: %.0f detik, luka %.0f, celah %d, jatuh %d, ABYSS %d kali %.0f dtk, Instability %.0f, Blackout %d, pola %s, luka per pola %s" % [level, time, b.hurt, b.opened, b.deaths, b.shifts, b.beast_time, Game.instability, Game.stats.blackout, b.seen.keys(), b.source])
	w = Router.world  # berganti bila sempat kalah dan mencoba lagi
	var boss := w.boss as Boss if is_instance_valid(w.boss) else null
	if not t.ok(ok, "bos kalah (%s) sisa %s fase %s pola %s" % [b.fail, boss.health if boss else 0.0, boss.phase if boss else 0, boss.pattern_name if boss else ""]):
		return
	for p: String in want:
		t.ok(b.seen.has(p), "pola %s muncul" % p)
	t.ok(b.opened >= 2, "celah terbuka lebih dari sekali (%d)" % b.opened)
	t.ok(time > 25.0, "pertarungan tidak selesai sekejap (%.0f detik)" % time)
	await b.frames(60)
	t.ok(w.boss == null and Engine.time_scale == 1.0 and w.safe_spot == Vector2.INF, "arena dibereskan")
	t.eq(t.get_nodes_in_group("awan_spora").size(), 0, "tidak ada awan spora tersisa")
	t.eq(w.level.music, music, "musik area")
	for r: Robot in w.robots.active.values():
		if String(r.uid).begins_with("bala:"):
			t.ok(r.dead, "bala bantuan bos ikut roboh")
