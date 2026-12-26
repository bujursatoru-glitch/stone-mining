extends Node
## Memuat semua data statis: barang, resep, misi, dialog, dan data gambar dunia.

var items: Dictionary[StringName, ItemData] = {}
var recipes: Dictionary[StringName, RecipeData] = {}
var quests: Dictionary = {}
var dialogues: Dictionary = {}
var _icons: Dictionary = {}


func _ready() -> void:
	for r: ItemData in _load_all("res://data/items/"):
		items[r.id] = r
	for r: RecipeData in _load_all("res://data/recipes/"):
		recipes[r.id] = r
	for f in ResourceLoader.list_directory("res://data/quests/"):
		if f.ends_with(".json"):
			quests.merge(read_json("res://data/quests/" + f))
	for f in ResourceLoader.list_directory("res://data/dialogue/"):
		if f.ends_with(".json"):
			dialogues.merge(read_json("res://data/dialogue/" + f))


func item(id: StringName) -> ItemData:
	return items.get(id)


func ui_icon(icon_name: StringName) -> Texture2D:
	if not _icons.has(icon_name):
		var path := "res://assets/ui/ikon/%s.tres" % icon_name
		_icons[icon_name] = load(path) if ResourceLoader.exists(path) else null
	return _icons[icon_name]


static func read_json(path: String) -> Dictionary:
	var res: Variant = load(path) if ResourceLoader.exists(path) else null
	if res is JSON and res.data is Dictionary:
		return res.data
	push_error("JSON tidak terbaca: " + path)
	return {}


func _load_all(dir: String) -> Array:
	var out := []
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with(".tres") or f.ends_with(".res"):
			out.append(load(dir + f))
	return out
