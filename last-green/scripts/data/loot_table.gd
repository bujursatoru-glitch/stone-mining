class_name LootTable
extends RefCounted
## Isi wadah acak. Benihnya diambil dari id wadah + benih permainan, jadi isi wadah tidak berubah saat dimuat ulang.

## nama tabel -> daftar [id barang, min, maks, peluang]
const TABLES := {
	"dapur": [["sarden", 1, 1, 0.65], ["biskuit", 1, 2, 0.5], ["air_bersih", 1, 1, 0.45], ["air_kotor", 1, 2, 0.4], ["plastik", 1, 2, 0.35]],
	"lemari": [["kain", 1, 3, 0.85], ["perban", 1, 1, 0.3], ["plastik", 1, 2, 0.25], ["baterai", 1, 1, 0.2]],
	"laci": [["baterai", 1, 1, 0.4], ["kabel", 1, 2, 0.45], ["kain", 1, 1, 0.35], ["obat", 1, 1, 0.12], ["plastik", 1, 2, 0.3]],
	"bengkel": [["besi", 2, 3, 0.9], ["kabel", 1, 2, 0.6], ["baterai", 1, 1, 0.35], ["plastik", 1, 2, 0.3]],
	"toko": [["sarden", 1, 2, 0.5], ["biskuit", 1, 2, 0.55], ["air_bersih", 1, 2, 0.5], ["plastik", 1, 2, 0.3]],
	"medis": [["perban", 1, 2, 0.8], ["obat", 1, 1, 0.45], ["kain", 1, 2, 0.4]],
	"sampah": [["plastik", 1, 3, 0.75], ["besi", 1, 1, 0.45], ["kain", 1, 1, 0.35], ["air_kotor", 1, 1, 0.25], ["kabel", 1, 1, 0.25]],
	"mobil": [["besi", 1, 2, 0.75], ["kabel", 1, 2, 0.55], ["baterai", 1, 1, 0.4], ["kain", 1, 1, 0.25]],
	"kardus": [["plastik", 1, 2, 0.6], ["kayu", 1, 2, 0.45], ["biskuit", 1, 1, 0.25], ["kain", 1, 1, 0.3]],
	"alam": [["daun_obat", 1, 2, 1.0]],
	"kayu": [["kayu", 1, 3, 1.0]],
}


static func roll(table: String, uid: String, guaranteed: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	for id: String in guaranteed:
		out[StringName(id)] = int(guaranteed[id])
	if not TABLES.has(table):
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d" % [uid, Game.world_seed])
	for row: Array in TABLES[table]:
		if rng.randf() < float(row[3]) * Game.loot_factor():
			var n := rng.randi_range(row[1], row[2])
			out[StringName(row[0])] = int(out.get(StringName(row[0]), 0)) + n
	if out.is_empty():
		var first: Array = TABLES[table][0]
		out[StringName(first[0])] = 1
	return out
