class_name HomeUpgrades
extends RefCounted
## Peningkatan safehouse. Tiap peningkatan menyalakan satu penanda cerita, jadi perabotnya langsung muncul di Laundry.

## id -> [bahan, syarat, ikon]
const TABLE := {
	"rumah_meja": [{"besi": 5, "kayu": 3, "kabel": 2}, "generator_nyala", &"i_rakit"],
	"rumah_dapur": [{"kayu": 3, "plastik": 3, "kain": 2}, "generator_nyala", &"i_makan"],
	"rumah_medis": [{"kain": 4, "plastik": 2, "daun_obat": 2}, "generator_nyala", &"i_hati"],
	"rumah_riset": [{"kabel": 4, "besi": 3, "baterai": 3}, "bab2_mulai", &"i_misi"],
	"rumah_barikade": [{"kayu": 5, "besi": 4}, "generator_nyala", &"i_kunci"],
	"rumah_papan": [{"kayu": 2, "kain": 1}, "generator_nyala", &"i_misi"],
}


static func has(id: String) -> bool:
	return Game.flag(id)


static func open(id: String) -> bool:
	return Game.test(TABLE[id][1])


static func needs(id: String) -> Dictionary:
	return TABLE[id][0]


static func build(id: String) -> bool:
	if has(id) or not open(id) or not Game.bag.has_all(needs(id)):
		return false
	for it: String in needs(id):
		Game.bag.remove(StringName(it), int(needs(id)[it]))
	Game.set_flag(StringName(id))
	Game.gain_xp(35)
	Sound.play("rakit")
	return true


static func count() -> int:
	var n := 0
	for id: String in TABLE:
		if has(id):
			n += 1
	return n
