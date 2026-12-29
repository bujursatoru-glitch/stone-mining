extends RefCounted
## Data statis: semua id, terjemahan, dan syarat cerita harus saling cocok.

var t: Variant


## Terjemahan hasil kompilasi, yaitu yang benar-benar dipakai game. CSV-nya sendiri tidak ikut ke dalam APK.
class Shipped:
	var _langs: Array = [[], []]

	func _init() -> void:
		for f: String in ["ui", "cerita"]:
			_langs[0].append(load("res://localization/%s.id.translation" % f))
			_langs[1].append(load("res://localization/%s.en.translation" % f))

	func has(key: String) -> bool:
		return _langs.all(func(files: Array) -> bool: return files.any(func(tr_: Translation) -> bool: return tr_.get_message(key) != &""))


func _csv() -> Variant:
	var shipped := Shipped.new()
	if not FileAccess.file_exists("res://localization/ui.csv"):
		return shipped
	var out := {}
	for f: String in ["ui", "cerita"]:
		var fa := FileAccess.open("res://localization/%s.csv" % f, FileAccess.READ)
		fa.get_csv_line()
		while not fa.eof_reached():
			var r := fa.get_csv_line()
			if r.size() >= 3:
				t.ok(not out.has(r[0]), "kunci ganda " + r[0])
				t.ok(r[1] != "" and r[2] != "", "terjemahan kosong " + r[0])
				t.ok(shipped.has(r[0]), "terjemahan belum dikompilasi " + r[0])
				out[r[0]] = r
	return out


func test_barang_dan_resep() -> void:
	var keys: Variant = _csv()
	t.ok(DB.items.size() >= 25, "jumlah barang")
	for id: StringName in DB.items:
		var d := DB.items[id]
		t.ok(d.icon != null, "ikon %s" % id)
		t.ok(keys.has("item.%s" % id) and keys.has("item.%s.d" % id), "nama %s" % id)
	for id: StringName in DB.recipes:
		var r := DB.recipes[id]
		t.ok(DB.item(r.result) != null, "hasil resep %s" % id)
		t.ok(not r.ingredients.is_empty(), "bahan resep %s" % id)
		for i: StringName in r.ingredients:
			t.ok(DB.item(i) != null, "bahan %s di resep %s" % [i, id])
	for table: String in LootTable.TABLES:
		for row: Array in LootTable.TABLES[table]:
			t.ok(DB.item(StringName(row[0])) != null, "barang %s di tabel %s" % [row[0], table])
	for bot: String in ["crawler", "drone", "sentinel"]:
		var d: RobotData = load("res://data/characters/%s.tres" % bot)
		for i: StringName in d.loot.keys() + d.extra_loot.keys():
			t.ok(DB.item(i) != null, "hasil robot %s" % i)


func _check_cond(cond: String, where: String) -> void:
	for part in cond.split("&", false):
		var c := part.trim_prefix("!")
		if c.begins_with("quest:") or c.begins_with("done:"):
			t.ok(DB.quests.has(c.get_slice(":", 1)), "%s: misi %s" % [where, c])
		elif c.begins_with("step:") or c.begins_with("past:"):
			var p := c.substr(5).split("/")
			var ids: Array = DB.quests.get(p[0], {}).get("steps", []).map(func(s: Dictionary) -> String: return s.id)
			t.ok(p[1] in ids, "%s: langkah %s" % [where, c])
		elif c.begins_with("item:"):
			t.ok(DB.item(StringName(c.substr(5))) != null, "%s: barang %s" % [where, c])


func test_misi_dan_dialog() -> void:
	var keys: Variant = _csv()
	for q: String in DB.quests:
		t.ok(keys.has("misi." + q) and keys.has("misi.%s.ringkas" % q), "nama misi " + q)
		for s: Dictionary in DB.quests[q].steps:
			t.ok(keys.has("misi.%s.%s" % [q, s.id]), "teks langkah %s/%s" % [q, s.id])
			for need: Dictionary in s.get("collect", []):
				for i: String in need.items:
					t.ok(DB.item(StringName(i)) != null, "barang misi " + i)
				if need.items.size() > 1:
					t.ok(keys.has(need.name), "nama kelompok " + str(need.name))
		for i: String in DB.quests[q].get("reward", {}):
			t.ok(DB.item(StringName(i)) != null, "hadiah " + i)
	for d: String in DB.dialogues:
		for row: Dictionary in DB.dialogues[d]:
			if row.has("t"):
				t.ok(keys.has(row.t), "teks " + str(row.t))
			for c: Dictionary in row.get("choices", []):
				t.ok(keys.has(c.t), "teks pilihan " + str(c.t))
			if row.has("if"):
				_check_cond(row["if"], "dialog " + d)
			if row.has("bg") and row.bg != "":
				t.ok(ResourceLoader.exists("res://assets/ui/latar/%s.png" % row.bg), "latar " + str(row.bg))
			for i: String in row.get("give", {}).keys() + row.get("take", {}).keys():
				t.ok(DB.item(StringName(i)) != null, "barang dialog " + i)


func test_kunci_teks_di_kode() -> void:
	var keys: Variant = _csv()
	var re := RegEx.create_from_string("\"((?:ui|tempat|aksi|saklar|petunjuk|prolog)\\.[a-z0-9_]+)\"")
	for f in _files("res://scripts") + _files("res://tools/godot"):
		for m in re.search_all(FileAccess.get_file_as_string(f)):
			var k := m.get_string(1)
			if not k.ends_with("_"):
				t.ok(keys.has(k), "%s memakai kunci %s" % [f.get_file(), k])
	for i in 8:
		t.ok(keys.has("ui.saran_%d" % (i + 1)), "saran")
	for a: String in Settings.REMAPPABLE:
		t.ok(keys.has("aksi." + a), "aksi " + a)


func _files(dir: String) -> Array:
	var out := []
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	return out


func test_bunyi_dan_animasi() -> void:
	var re := RegEx.create_from_string("Sound\\.(?:play|play_at)\\(\"([a-z0-9_]+)\"")
	var fx := RegEx.create_from_string("Fx\\.spawn\\(\"([a-z0-9_]+)\"")
	for f in _files("res://scripts"):
		var src := FileAccess.get_file_as_string(f)
		for m in re.search_all(src):
			t.ok(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % m.get_string(1)), "%s: bunyi %s" % [f.get_file(), m.get_string(1)])
		for m in fx.search_all(src):
			t.ok(Fx.FRAMES.has_animation(m.get_string(1)), "%s: efek %s" % [f.get_file(), m.get_string(1)])
	for who: String in ["player"]:
		var sf: SpriteFrames = load("res://assets/characters/%s.tres" % who)
		for a: String in ["idle", "walk", "run", "attack1", "attack2", "attack3", "heavy", "dodge", "hurt", "interact", "use"]:
			for d: String in Player.DIRS:
				t.ok(sf.has_animation("%s_%s" % [a, d]), "animasi %s_%s" % [a, d])


func test_semua_area() -> void:
	var keys: Variant = _csv()
	var markers := {}
	for f in ResourceLoader.list_directory("res://scenes/world/levels"):
		var l: Level = (load("res://scenes/world/levels/" + f) as PackedScene).instantiate()
		markers[l.level_id] = l.get_node("Markers").get_children().map(func(m: Node) -> String: return m.name)
		t.ok(keys.has(l.title_key), "nama area " + l.level_id)
		var uids := {}
		for n in l.find_children("*", "Interactable", true, false):
			var i := n as Interactable
			t.ok(not uids.has(i.uid), "uid ganda %s" % i.uid)
			uids[i.uid] = true
			t.ok(keys.has(i.prompt), "petunjuk %s" % i.prompt)
			_check_cond(i.condition, i.uid)
			if i is Npc:
				for row in (i as Npc).talks:
					var p := row.split("|")
					_check_cond(p[0], i.uid)
					t.ok(DB.dialogues.has(p[1]), "dialog %s" % p[1])
			if i is ActionPoint:
				for d: String in [i.dialogue, i.missing_dialogue]:
					t.ok(d == "" or DB.dialogues.has(d), "dialog %s" % d)
				for it: String in i.needs.keys() + i.gives.keys():
					t.ok(DB.item(StringName(it)) != null, "barang %s" % it)
			if i is Note:
				t.ok(keys.has("catatan.%s.isi" % i.note_id), "catatan %s" % i.note_id)
			if i is LootContainer:
				t.ok(i.table == "" or LootTable.TABLES.has(i.table), "tabel %s" % i.table)
				for it: String in i.guaranteed:
					t.ok(DB.item(StringName(it)) != null, "barang %s" % it)
		for z in l.find_children("*", "AreaTrigger", true, false):
			_check_cond(z.condition, l.level_id)
			t.ok(z.dialogue == "" or DB.dialogues.has(z.dialogue), "dialog zona %s" % z.dialogue)
			t.ok(z.place == "" or keys.has(z.place), "nama tempat %s" % z.place)
		for s in l.find_children("*", "RobotSpawn", true, false):
			_check_cond(s.condition, l.level_id)
		for d in l.find_children("*", "Doorway", true, false):
			t.ok(ResourceLoader.exists("res://scenes/world/levels/%s.tscn" % d.to_level), "pintu ke %s" % d.to_level)
		l.free()
	for lid: String in markers:
		t.ok("masuk" in markers[lid] or lid in ["distrik", "taman"], "penanda masuk di " + lid)
	for q: String in DB.quests:
		for s: Dictionary in DB.quests[q].steps:
			if s.has("at"):
				t.ok(s.at[1] in markers.get(s.at[0], []), "tujuan %s/%s: %s" % [q, s.id, s.at])


## Kebuntuan cerita: setiap penanda yang ditunggu pintu, misi, atau dialog harus dinyalakan oleh sesuatu.
func test_penanda_cerita_tidak_buntu() -> void:
	if not FileAccess.file_exists("res://scripts/autoload/game.gd"):
		print("   . dilewati di dalam paket: uji ini membaca kode sumber")
		return
	var lit := {}
	var used := {}
	var need := func(cond: String, where: String) -> void:
		for part in cond.split("&", false):
			var c := part.trim_prefix("!")
			if c != "" and not c.contains(":"):
				used[c] = where
	var re := RegEx.create_from_string("set_flag\\(&?\"([a-z0-9_]+)\"")
	for f: String in _files("res://scripts"):
		for m in re.search_all(FileAccess.get_file_as_string(f)):
			lit[m.get_string(1)] = true
	for i: ItemData in DB.items.values():
		lit["punya_" + i.id] = true
	for r: RecipeData in DB.recipes.values() if DB.recipes is Dictionary else DB.recipes:
		lit["rakit_" + r.id] = true
	for h: Variant in HomeUpgrades.TABLE:
		lit[str(h if h is String or h is StringName else h.id)] = true
	for q: String in DB.quests:
		need.call(DB.quests[q].get("auto", ""), "misi " + q)
		for s: Dictionary in DB.quests[q].steps:
			if s.has("flag"):
				used[s.flag] = "misi %s/%s" % [q, s.id]
			for f: String in s.get("on_done", {}).get("set", {}):
				lit[f] = true
	for d: String in DB.dialogues:
		for row: Dictionary in DB.dialogues[d]:
			need.call(row.get("if", ""), "dialog " + d)
			for f: String in row.get("set", {}):
				if row.set[f]:
					lit[f] = true
			for c: Dictionary in row.get("choices", []):
				for f: String in c.get("set", {}):
					lit[f] = true
	for f in ResourceLoader.list_directory("res://scenes/world/levels"):
		var l: Level = (load("res://scenes/world/levels/" + f) as PackedScene).instantiate()
		need.call(l.hunter_flag, l.level_id)
		need.call(l.lit_flag, l.level_id)
		for n in l.find_children("*", "", true, false):
			for p: String in ["condition", "locked_unless", "off_flag"]:
				if p in n:
					need.call(str(n.get(p)), "%s/%s" % [l.level_id, n.name])
			for p: String in ["flag", "solved_flag", "win_flag", "met_flag"]:
				if p in n and str(n.get(p)) != "":
					lit[str(n.get(p))] = true
			if n is Npc:
				for row in (n as Npc).talks:
					need.call(row.get_slice("|", 0), "%s/%s" % [l.level_id, n.name])
		l.free()
	lit["malam"] = true  # keadaan waktu, bukan penanda (lihat Game.test)
	for f: String in used:
		t.ok(lit.has(f), "penanda '%s' dipakai %s tetapi tidak pernah dinyalakan" % [f, used[f]])
