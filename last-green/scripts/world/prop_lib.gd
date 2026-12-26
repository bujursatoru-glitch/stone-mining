class_name PropLib
extends RefCounted
## Data gambar properti, bangunan, dan dekal: potongan atlas, titik jangkar, dan tapak tabrakan.

const FILES := {"properti": "res://data/world/properti.json", "bangunan": "res://data/world/bangunan.json", "dekal": "res://data/world/dekal.json"}
const ATLAS := {"properti": "res://assets/environment/properti.png", "bangunan": "res://assets/environment/bangunan.png", "dekal": "res://assets/environment/dekal.png"}

static var _data: Dictionary = {}


static func info(id: String) -> Dictionary:
	if _data.is_empty():
		for kind: String in FILES:
			var j := JSON.new()
			if j.parse(FileAccess.get_file_as_string(FILES[kind])) == OK:
				for k: String in j.data:
					var row: Dictionary = j.data[k]
					row["kind"] = kind
					_data[k] = row
	return _data.get(id, {})


static func region(id: String) -> Rect2:
	var r: Array = info(id).get("r", [0, 0, 1, 1])
	return Rect2(r[0], r[1], r[2], r[3])


static func anchor(id: String) -> Vector2:
	var a: Array = info(id).get("a", [0, 0])
	return Vector2(a[0], a[1])


## Kotak tapak relatif terhadap jangkar (jangkar = tengah tepi depan).
static func foot(id: String) -> Rect2:
	var f: Variant = info(id).get("foot")
	return Rect2(-f[0] / 2.0, -f[1], f[0], f[1]) if f is Array else Rect2()


static func setup_sprite(s: Sprite2D, id: String) -> void:
	var d := info(id)
	if d.is_empty():
		return
	s.texture = load(ATLAS[d.kind])
	s.region_enabled = true
	s.region_rect = region(id)
	s.centered = false
	s.offset = -anchor(id)
