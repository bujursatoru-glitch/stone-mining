extends RefCounted
## Tabel angka penyeimbang: barang, resep, robot. Menulis data/items, data/recipes, data/characters.
## Hasilnya .tres biasa; boleh disunting langsung di editor (jalankan ulang skrip ini hanya bila tabelnya yang diubah).

const C := ItemData.Category
const ITEMS := {
	"besi": [C.MATERIAL, 20, {}], "kabel": [C.MATERIAL, 20, {}], "kain": [C.MATERIAL, 20, {}], "plastik": [C.MATERIAL, 20, {}], "kayu": [C.MATERIAL, 20, {}],
	"baterai": [C.MATERIAL, 12, {}], "daun_obat": [C.MATERIAL, 12, {}], "sekring": [C.MATERIAL, 5, {}],
	"sarden": [C.FOOD, 8, {"hunger": 32.0}], "biskuit": [C.FOOD, 8, {"hunger": 18.0}],
	"air_bersih": [C.FOOD, 8, {"thirst": 38.0}], "air_kotor": [C.FOOD, 8, {"thirst": 24.0, "health": -4.0, "effect": &"mual", "effect_time": 25.0}],
	"sup_hangat": [C.FOOD, 5, {"hunger": 48.0, "thirst": 18.0, "health": 12.0, "effect": &"hangat", "effect_time": 150.0}],
	"teh_herbal": [C.FOOD, 5, {"thirst": 28.0, "health": 18.0, "stamina": 40.0, "effect": &"hangat", "effect_time": 80.0}],
	"perban": [C.MEDICINE, 6, {"health": 30.0}], "obat": [C.MEDICINE, 4, {"health": 60.0}],
	"tongkat_mekanik": [C.WEAPON, 1, {"damage": 10.0, "stun": 0.08}], "tongkat_kejut": [C.WEAPON, 1, {"damage": 14.0, "stun": 0.3}],
	"emp": [C.GADGET, 5, {"radius": 96.0, "duration": 4.0}], "umpan_suara": [C.GADGET, 5, {"duration": 6.0}],
	"tas_besar": [C.UPGRADE, 1, {"bag_slots": 8}], "rompi": [C.UPGRADE, 1, {"armor": 0.22}], "grip": [C.UPGRADE, 1, {"stun": 0.12}],
	"kartu_akses": [C.STORY, 1, {}], "inti_daya": [C.STORY, 1, {}], "foto": [C.STORY, 5, {}], "benih": [C.STORY, 1, {}],
}
## id -> [hasil, jumlah, tempat, bahan, penanda pembuka]
const S := RecipeData.Station
const RECIPES := {
	"perban": ["perban", 1, S.FIELD, {"kain": 2}, ""],
	"umpan_suara": ["umpan_suara", 1, S.FIELD, {"baterai": 1, "plastik": 1, "kabel": 1}, ""],
	"tongkat_kejut": ["tongkat_kejut", 1, S.WORKBENCH, {"tongkat_mekanik": 1, "kabel": 2, "baterai": 2, "besi": 2}, "kenal_raka"],
	"emp": ["emp", 2, S.WORKBENCH, {"baterai": 2, "kabel": 1, "besi": 1}, "kenal_raka"],
	"grip": ["grip", 1, S.WORKBENCH, {"plastik": 2, "kain": 2, "kabel": 1}, "resep_grip"],
	"obat": ["obat", 1, S.WORKBENCH, {"daun_obat": 2, "kain": 1, "air_bersih": 1}, "resep_obat"],
	"sup_hangat": ["sup_hangat", 1, S.KITCHEN, {"sarden": 1, "air_bersih": 1}, ""],
	"teh_herbal": ["teh_herbal", 1, S.KITCHEN, {"daun_obat": 1, "air_bersih": 1}, ""],
	"air_bersih": ["air_bersih", 1, S.KITCHEN, {"air_kotor": 2}, ""],
}
const ROBOTS := {
	"crawler": {"health": 30.0, "damage": 10.0, "patrol_speed": 32.0, "chase_speed": 92.0, "body_radius": 8.0, "sight_range": 135.0, "sight_angle": 105.0, "notice_time": 0.55, "lose_time": 3.5,
		"attack_range": 54.0, "windup": 0.52, "active": 0.26, "recover": 0.85, "loot": {"besi": 1}, "extra_loot": {"kabel": 0.4, "baterai": 0.25}},
	"drone": {"health": 22.0, "damage": 6.0, "patrol_speed": 42.0, "chase_speed": 74.0, "body_radius": 8.0, "flying": true, "sight_range": 165.0, "sight_angle": 115.0, "notice_time": 0.8, "lose_time": 4.5,
		"attack_range": 112.0, "windup": 0.95, "active": 0.2, "recover": 1.5, "loot": {"baterai": 1}, "extra_loot": {"kabel": 0.5, "plastik": 0.5}},
	"sentinel": {"health": 66.0, "damage": 12.0, "patrol_speed": 27.0, "chase_speed": 56.0, "body_radius": 10.0, "sight_range": 185.0, "sight_angle": 85.0, "notice_time": 0.65, "lose_time": 5.0,
		"attack_range": 178.0, "windup": 0.9, "active": 0.36, "recover": 1.15, "knockback_resist": 0.5, "stun_resist": 0.25, "loot": {"besi": 2, "baterai": 1}, "extra_loot": {"kabel": 0.7, "sekring": 0.3}},
}


func run(_args: PackedStringArray) -> void:
	for d: String in ["items", "recipes", "characters"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/" + d))
	for id: String in ITEMS:
		var r := ItemData.new()
		r.id = id
		r.icon = load("res://assets/ui/ikon_item/%s.tres" % id)
		r.category = ITEMS[id][0]
		r.stack_limit = ITEMS[id][1]
		for k: String in ITEMS[id][2]:
			r.set(k, ITEMS[id][2][k])
		if RECIPES.has(id):
			r.recipe = id
		ResourceSaver.save(r, "res://data/items/%s.tres" % id)
	for id: String in RECIPES:
		var row: Array = RECIPES[id]
		var r := RecipeData.new()
		r.id = id
		r.result = row[0]
		r.amount = row[1]
		r.station = row[2]
		for k: String in row[3]:
			r.ingredients[StringName(k)] = row[3][k]
		r.unlock_flag = row[4]
		ResourceSaver.save(r, "res://data/recipes/%s.tres" % id)
	for id: String in ROBOTS:
		var r := RobotData.new()
		r.id = id
		r.frames = load("res://assets/enemies/%s.tres" % id)
		for k: String in ROBOTS[id]:
			if k == "loot":
				for i: String in ROBOTS[id].loot:
					r.loot[StringName(i)] = ROBOTS[id].loot[i]
			elif k == "extra_loot":
				for i: String in ROBOTS[id].extra_loot:
					r.extra_loot[StringName(i)] = ROBOTS[id].extra_loot[i]
			else:
				r.set(k, ROBOTS[id][k])
		ResourceSaver.save(r, "res://data/characters/%s.tres" % id)
	print("data selesai: %d barang, %d resep, %d robot" % [ITEMS.size(), RECIPES.size(), ROBOTS.size()])
