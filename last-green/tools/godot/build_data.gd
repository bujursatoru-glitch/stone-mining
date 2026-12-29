extends RefCounted
## Tabel angka penyeimbang: barang, resep, robot. Menulis data/items, data/recipes, data/characters.
## Hasilnya .tres biasa; boleh disunting langsung di editor (jalankan ulang skrip ini hanya bila tabelnya yang diubah).

const C := ItemData.Category
const ITEMS := {
	"besi": [C.MATERIAL, 20, {}], "kabel": [C.MATERIAL, 20, {}], "kain": [C.MATERIAL, 20, {}], "plastik": [C.MATERIAL, 20, {}], "kayu": [C.MATERIAL, 20, {}],
	"baterai": [C.MATERIAL, 12, {}], "daun_obat": [C.MATERIAL, 12, {}], "sekring": [C.STORY, 5, {}],
	"sarden": [C.FOOD, 8, {"hunger": 32.0}], "biskuit": [C.FOOD, 8, {"hunger": 18.0}],
	"air_bersih": [C.FOOD, 8, {"thirst": 38.0}], "air_kotor": [C.FOOD, 8, {"thirst": 24.0, "health": -4.0, "effect": &"mual", "effect_time": 25.0}],
	"sup_hangat": [C.FOOD, 5, {"hunger": 48.0, "thirst": 18.0, "health": 12.0, "effect": &"hangat", "effect_time": 150.0}],
	"teh_herbal": [C.FOOD, 5, {"thirst": 28.0, "health": 18.0, "stamina": 40.0, "effect": &"hangat", "effect_time": 80.0}],
	"perban": [C.MEDICINE, 6, {"health": 30.0}], "obat": [C.MEDICINE, 4, {"health": 60.0}],
	"tongkat_mekanik": [C.WEAPON, 1, {"damage": 10.0, "stun": 0.08}], "tongkat_kejut": [C.WEAPON, 1, {"damage": 14.0, "stun": 0.3}],
	"emp": [C.GADGET, 5, {"radius": 96.0, "duration": 4.0}], "umpan_suara": [C.GADGET, 5, {"duration": 6.0}],
	"tas_besar": [C.UPGRADE, 1, {"bag_slots": 8}], "rompi": [C.UPGRADE, 1, {"armor": 0.22}], "grip": [C.UPGRADE, 1, {"stun": 0.12}],
	"kartu_akses": [C.STORY, 1, {}], "inti_daya": [C.STORY, 1, {}], "foto": [C.STORY, 5, {}], "foto_ayah": [C.STORY, 1, {}], "benih": [C.STORY, 1, {}],
	"spesimen": [C.MATERIAL, 12, {}], "penawar": [C.MEDICINE, 5, {"health": 6.0, "cleanse": 65.0}], "parang_kebun": [C.WEAPON, 1, {"damage": 16.0, "stun": 0.05}],
	"suar": [C.GADGET, 5, {"radius": 84.0, "duration": 9.0}], "masker": [C.UPGRADE, 1, {}], "pelat": [C.UPGRADE, 1, {"armor": 0.34}],
	"penenang": [C.MEDICINE, 4, {"calm": 34.0, "effect": &"mual", "effect_time": 22.0}], "peti_medis": [C.STORY, 1, {}], "berkas_sam": [C.STORY, 1, {}],
	"kaset": [C.STORY, 1, {}], "kunci_mal": [C.STORY, 1, {}], "data_verdant": [C.STORY, 5, {}], "benih_verdant": [C.STORY, 5, {}],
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
	"masker": ["masker", 1, S.WORKBENCH, {"kain": 2, "plastik": 2}, "bab2_mulai"],
	"suar": ["suar", 2, S.WORKBENCH, {"kayu": 1, "kain": 1, "baterai": 1}, "kenal_raka"],
	"parang_kebun": ["parang_kebun", 1, S.WORKBENCH, {"besi": 4, "kayu": 2, "kain": 1}, "bab2_mulai"],
	"penawar": ["penawar", 1, S.KITCHEN, {"daun_obat": 1, "air_bersih": 1}, "bab2_mulai"],
	"penenang": ["penenang", 1, S.KITCHEN, {"daun_obat": 2, "teh_herbal": 1}, "punya_abyss"],
	"penenang_riset": ["penenang", 2, S.RESEARCH, {"spesimen": 3, "obat": 1}, "rumah_riset"],
	"penawar_riset": ["penawar", 3, S.RESEARCH, {"spesimen": 2, "daun_obat": 1}, "rumah_riset"],
	"pelat": ["pelat", 1, S.RESEARCH, {"besi": 6, "spesimen": 3, "kain": 2}, "rumah_riset"],
	"obat_riset": ["obat", 2, S.RESEARCH, {"spesimen": 2, "daun_obat": 2}, "resep_riset"],
}
const ROBOTS := {
	"crawler": {"health": 30.0, "tall": 34.0, "damage": 10.0, "patrol_speed": 32.0, "chase_speed": 92.0, "body_radius": 8.0, "sight_range": 135.0, "sight_angle": 105.0, "notice_time": 0.55, "lose_time": 3.5,
		"attack_range": 54.0, "windup": 0.52, "active": 0.26, "recover": 0.85, "loot": {"besi": 1}, "extra_loot": {"kabel": 0.4, "baterai": 0.25}},
	"drone": {"health": 22.0, "tall": 58.0, "shadow": "s", "damage": 6.0, "patrol_speed": 42.0, "chase_speed": 74.0, "body_radius": 8.0, "flying": true, "sight_range": 165.0, "sight_angle": 115.0, "notice_time": 0.8, "lose_time": 4.5,
		"attack_range": 112.0, "windup": 0.95, "active": 0.2, "recover": 1.5, "loot": {"baterai": 1}, "extra_loot": {"kabel": 0.5, "plastik": 0.5}},
	"sentinel": {"health": 66.0, "tall": 52.0, "damage": 12.0, "patrol_speed": 27.0, "chase_speed": 56.0, "body_radius": 10.0, "sight_range": 185.0, "sight_angle": 85.0, "notice_time": 0.65, "lose_time": 5.0,
		"attack_range": 178.0, "windup": 0.9, "active": 0.36, "recover": 1.15, "knockback_resist": 0.5, "stun_resist": 0.25, "loot": {"besi": 2, "baterai": 1}, "extra_loot": {"kabel": 0.7, "sekring": 0.3}},
	# --- HELIX
	"hound": {"health": 34.0, "tall": 34.0, "damage": 11.0, "patrol_speed": 44.0, "chase_speed": 122.0, "body_radius": 9.0, "sight_range": 150.0, "sight_angle": 110.0, "notice_time": 0.45, "lose_time": 5.0,
		"attack_range": 96.0, "windup": 0.5, "active": 0.34, "recover": 0.95, "loot": {"besi": 1}, "extra_loot": {"kabel": 0.5, "baterai": 0.3}},
	"bulwark": {"health": 110.0, "tall": 56.0, "shadow": "l", "damage": 17.0, "patrol_speed": 24.0, "chase_speed": 52.0, "body_radius": 13.0, "sight_range": 160.0, "sight_angle": 95.0, "notice_time": 0.8, "lose_time": 5.0,
		"attack_range": 62.0, "windup": 0.85, "active": 0.35, "recover": 1.6, "knockback_resist": 0.85, "stun_resist": 0.3, "loot": {"besi": 3}, "extra_loot": {"kabel": 0.6, "baterai": 0.5}},
	"weaver": {"health": 42.0, "tall": 50.0, "damage": 9.0, "patrol_speed": 30.0, "chase_speed": 70.0, "body_radius": 9.0, "sight_range": 180.0, "sight_angle": 120.0, "notice_time": 0.6, "lose_time": 5.0,
		"attack_range": 170.0, "windup": 0.7, "active": 0.6, "recover": 1.8, "loot": {"kabel": 3}, "extra_loot": {"baterai": 0.6, "besi": 0.5}},
	"reclaimer": {"health": 40.0, "tall": 40.0, "damage": 0.0, "patrol_speed": 34.0, "chase_speed": 84.0, "body_radius": 9.0, "sight_range": 150.0, "sight_angle": 140.0, "notice_time": 0.6, "lose_time": 4.0,
		"attack_range": 10.0, "windup": 0.5, "active": 0.2, "recover": 0.6, "loot": {"baterai": 1, "kabel": 1}, "extra_loot": {"sekring": 0.4, "besi": 0.6}},
	# --- mutan
	"stalker": {"family": "mutan", "health": 52.0, "tall": 38.0, "damage": 15.0, "patrol_speed": 34.0, "chase_speed": 104.0, "body_radius": 9.0, "sight_range": 120.0, "sight_angle": 200.0, "hearing": 1.2, "notice_time": 0.35, "lose_time": 5.0,
		"attack_range": 78.0, "windup": 0.55, "active": 0.28, "recover": 1.0, "loot": {"spesimen": 1}, "extra_loot": {"daun_obat": 0.6, "kain": 0.3}},
	"grazer": {"family": "mutan", "health": 150.0, "tall": 74.0, "shadow": "l", "damage": 20.0, "patrol_speed": 22.0, "chase_speed": 62.0, "body_radius": 15.0, "sight_range": 125.0, "sight_angle": 170.0, "notice_time": 0.7, "lose_time": 4.0,
		"attack_range": 165.0, "windup": 1.0, "active": 0.75, "recover": 1.5, "knockback_resist": 0.95, "stun_resist": 0.5, "loot": {"spesimen": 2, "daun_obat": 1}, "extra_loot": {"kain": 0.6}},
	"sporeling": {"family": "mutan", "health": 14.0, "tall": 24.0, "shadow": "s", "damage": 6.0, "patrol_speed": 28.0, "chase_speed": 78.0, "body_radius": 6.0, "sight_range": 115.0, "sight_angle": 220.0, "hearing": 1.3, "notice_time": 0.4, "lose_time": 4.0,
		"attack_range": 40.0, "windup": 0.45, "active": 0.22, "recover": 0.8, "extra_loot": {"spesimen": 0.35, "daun_obat": 0.25}},
	"rift": {"family": "mutan", "health": 58.0, "tall": 36.0, "damage": 15.0, "patrol_speed": 34.0, "chase_speed": 88.0, "body_radius": 10.0, "sight_range": 140.0, "sight_angle": 360.0, "hearing": 1.3, "notice_time": 0.3, "lose_time": 5.0,
		"attack_range": 46.0, "windup": 0.95, "active": 0.3, "recover": 1.0, "loot": {"spesimen": 1}, "extra_loot": {"kain": 0.4}},
	"matriarch": {"family": "mutan", "health": 150.0, "tall": 76.0, "shadow": "l", "one_side": true, "elite": true, "damage": 16.0, "patrol_speed": 0.0, "chase_speed": 0.0, "body_radius": 18.0, "sight_range": 190.0, "sight_angle": 360.0, "notice_time": 0.8, "lose_time": 5.0,
		"attack_range": 200.0, "windup": 0.85, "active": 0.4, "recover": 1.5, "knockback_resist": 1.0, "stun_resist": 1.0, "loot": {"spesimen": 4, "daun_obat": 2}, "extra_loot": {}},
	"glassback": {"family": "mutan", "health": 118.0, "tall": 58.0, "shadow": "l", "damage": 17.0, "patrol_speed": 23.0, "chase_speed": 58.0, "body_radius": 13.0, "sight_range": 135.0, "sight_angle": 160.0, "notice_time": 0.7, "lose_time": 5.0,
		"attack_range": 70.0, "windup": 0.9, "active": 0.35, "recover": 1.4, "knockback_resist": 0.85, "stun_resist": 0.6, "loot": {"spesimen": 2}, "extra_loot": {"plastik": 0.6, "daun_obat": 0.4}},
	# --- hibrida
	"pulse": {"family": "hibrida", "health": 52.0, "tall": 50.0, "damage": 9.0, "patrol_speed": 26.0, "chase_speed": 66.0, "body_radius": 10.0, "sight_range": 140.0, "sight_angle": 300.0, "notice_time": 0.6, "lose_time": 5.0,
		"attack_range": 72.0, "windup": 0.95, "active": 0.3, "recover": 1.5, "loot": {"baterai": 2}, "extra_loot": {"spesimen": 0.5, "sekring": 0.25}},
	"railstalk": {"family": "hibrida", "health": 60.0, "tall": 44.0, "damage": 16.0, "patrol_speed": 52.0, "chase_speed": 128.0, "body_radius": 10.0, "sight_range": 190.0, "sight_angle": 140.0, "notice_time": 0.5, "lose_time": 5.0,
		"attack_range": 215.0, "windup": 0.72, "active": 0.42, "recover": 1.45, "knockback_resist": 0.3, "stun_resist": 0.15, "loot": {"besi": 2, "kabel": 1}, "extra_loot": {"spesimen": 0.4, "baterai": 0.4}},
	"bloom": {"family": "hibrida", "health": 120.0, "tall": 52.0, "shadow": "l", "elite": true, "damage": 14.0, "patrol_speed": 26.0, "chase_speed": 60.0, "body_radius": 12.0, "sight_range": 165.0, "sight_angle": 130.0, "notice_time": 0.6, "lose_time": 5.0,
		"attack_range": 92.0, "windup": 0.8, "active": 0.35, "recover": 1.4, "knockback_resist": 0.7, "stun_resist": 0.3, "loot": {"spesimen": 2, "besi": 2}, "extra_loot": {"baterai": 0.6}},
	"maw": {"family": "hibrida", "health": 130.0, "tall": 56.0, "shadow": "l", "elite": true, "damage": 24.0, "patrol_speed": 30.0, "chase_speed": 86.0, "body_radius": 14.0, "sight_range": 1.0, "sight_angle": 10.0, "hearing": 1.8, "notice_time": 9.0, "lose_time": 4.0,
		"attack_range": 78.0, "windup": 0.75, "active": 0.32, "recover": 1.5, "knockback_resist": 0.8, "stun_resist": 0.35, "loot": {"besi": 3, "spesimen": 2}, "extra_loot": {"sekring": 0.5}},
	"rootbound": {"family": "hibrida", "health": 160.0, "tall": 72.0, "shadow": "l", "elite": true, "damage": 13.0, "patrol_speed": 20.0, "chase_speed": 40.0, "body_radius": 13.0, "sight_range": 215.0, "sight_angle": 130.0, "notice_time": 0.7, "lose_time": 6.0,
		"attack_range": 205.0, "windup": 1.05, "active": 0.45, "recover": 1.5, "knockback_resist": 1.0, "stun_resist": 0.4, "loot": {"besi": 3, "spesimen": 2, "baterai": 1}, "extra_loot": {"sekring": 0.5}},
	"grafted": {"family": "hibrida", "health": 140.0, "tall": 62.0, "elite": true, "damage": 14.0, "patrol_speed": 32.0, "chase_speed": 80.0, "body_radius": 11.0, "sight_range": 180.0, "sight_angle": 130.0, "notice_time": 0.5, "lose_time": 6.0,
		"attack_range": 185.0, "windup": 0.7, "active": 0.4, "recover": 1.0, "knockback_resist": 0.6, "stun_resist": 0.35, "loot": {"spesimen": 3, "kabel": 2}, "extra_loot": {"baterai": 0.8}},
	"choir": {"family": "hibrida", "health": 130.0, "tall": 78.0, "shadow": "l", "one_side": true, "elite": true, "damage": 15.0, "patrol_speed": 0.0, "chase_speed": 0.0, "body_radius": 14.0, "sight_range": 210.0, "sight_angle": 360.0, "notice_time": 0.7, "lose_time": 6.0,
		"attack_range": 210.0, "windup": 1.0, "active": 0.4, "recover": 1.6, "knockback_resist": 1.0, "stun_resist": 1.0, "loot": {"baterai": 3, "kabel": 3}, "extra_loot": {"sekring": 1.0}},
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
