extends Node
## Satu atlas untuk semua sprite, ikon, dan UI, supaya jumlah draw call kecil.

var atlas: Texture2D = preload("res://art/atlas.png")
var tiles: Texture2D = preload("res://art/tiles.png")
var rec := {}
var _tex := {}
var _frames := {}


func _init() -> void:
	rec = JSON.parse_string(FileAccess.get_file_as_string("res://art/atlas.json"))


func has(n: String) -> bool:
	return rec.has(n)


func rect(n: String) -> Rect2:
	var r: Array = rec.get(n, rec["ui/titik"])
	return Rect2(r[0], r[1], r[2], r[3])


func tex(n: String) -> AtlasTexture:
	if not _tex.has(n):
		if not rec.has(n):
			push_error("Gambar tidak ada: " + n)
		var t := AtlasTexture.new()
		t.atlas = atlas
		t.region = rect(n)
		_tex[n] = t
	return _tex[n]


func icon(n: String) -> AtlasTexture:
	return tex("ikon/" + n)


## Pasang gambar pada Sprite2D dengan jangkar di kaki benda.
func put(sp: Sprite2D, n: String) -> void:
	var r: Array = rec.get(n, [])
	if r.is_empty():
		push_error("Gambar tidak ada: " + n)
		return
	sp.texture = atlas
	sp.region_enabled = true
	sp.centered = false
	sp.region_rect = Rect2(r[0], r[1], r[2], r[3])
	sp.offset = Vector2(r[4], r[5])


func sprite(n: String) -> Sprite2D:
	var sp := Sprite2D.new()
	put(sp, n)
	return sp


## Jumlah frame animasi, misalnya frames("petani/walk/s").
func frames(prefix: String) -> int:
	if not _frames.has(prefix):
		var n := 0
		while rec.has("%s/%d" % [prefix, n]):
			n += 1
		_frames[prefix] = n
	return _frames[prefix]


func palm_name(p: Palm) -> String:
	var st: String = Db.bal.tumbuh.tahap[p.growth_stage]
	if not p.bears():
		return "sawit/%s/normal/0" % st
	var m := Mutation.top(p.mutation_ids)
	var f := 2 if p.fruit >= 1.0 else (1 if p.fruit >= 0.35 else 0)
	if m != "normal" and f == 0:
		f = 1
	return "sawit/%s/%s/%d" % [st, m, f]


func item_icon(id: String) -> AtlasTexture:
	return icon(id if rec.has("ikon/" + id) else "tas")


func lot_icon(l: Dictionary) -> AtlasTexture:
	return icon("tbs_" + Mutation.top(l.m))
