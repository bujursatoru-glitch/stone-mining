extends Node
## Data permainan dari res://data/*.json. Logika hanya membaca dari sini, tidak menyimpan angka sendiri.

var bal: Dictionary
var seeds: Array
var muts: Array
var items: Dictionary
var tools: Dictionary
var vehicles: Array
var plots: Array
var facilities: Array
var workers: Dictionary
var weather: Dictionary
var events: Array
var docs: Array
var quests: Array
var npcs: Array
var achievements: Array
var map: Dictionary

var _index := {}


func _init() -> void:
	bal = load_json("balance")
	seeds = load_json("seeds")
	muts = load_json("mutations")
	items = load_json("items")
	tools = load_json("tools")
	vehicles = load_json("vehicles")
	plots = load_json("plots")
	facilities = load_json("facilities")
	workers = load_json("workers")
	weather = load_json("weather")
	events = load_json("events")
	docs = load_json("docs")
	quests = load_json("quests")
	npcs = load_json("npcs")
	achievements = load_json("achievements")
	map = load_json("map")
	for pair in [["seed", seeds], ["mut", muts], ["vehicle", vehicles], ["plot", plots], ["fac", facilities], ["event", events], ["doc", docs], ["quest", quests], ["npc", npcs], ["ach", achievements], ["petak", map.petak], ["lot", map.lot]]:
		var d := {}
		for e in pair[1]:
			d[e.id] = e
		_index[pair[0]] = d
	for s in seeds:
		items[s.item] = {"nama": s.nama, "harga": s.harga, "level": s.level, "toko": "rina", "teks": s.teks, "bibit": s.id}


static func load_json(name: String) -> Variant:
	var text := FileAccess.get_file_as_string("res://data/%s.json" % name)
	var data: Variant = JSON.parse_string(text)
	if data == null:
		push_error("Data %s.json rusak atau tidak ada" % name)
	return data


## Ambil satu entri menurut jenis dan id, misalnya Db.get_def("seed", "rakyat").
func get_def(kind: String, id: String) -> Dictionary:
	return _index[kind].get(id, {})


func has_def(kind: String, id: String) -> bool:
	return _index[kind].has(id)
