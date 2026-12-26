extends RefCounted
## Alat bantu menyusun area: ubin, properti, benda interaktif, penanda. Dipakai build_levels.gd.

const T := 32.0
const DIRS := ["s", "se", "e", "ne", "n", "nw", "w", "sw"]
const GREEN_IDS := ["beringin", "pohon1", "pohon2", "pohon3", "pisang", "semak1", "semak2", "semak3", "rumput1", "rumput2", "bunga1", "bunga2"]

var root: Level
var id := ""
var w := 0
var h := 0
var objects: Node2D
var markers: Node2D
var decals: Node2D
var glows: Node2D
var triggers: Node2D
var rng := RandomNumberGenerator.new()
var tiles: Dictionary = {}
var solid: TileMapLayer
var feet: Array[Rect2] = []
var _tileset: TileSet
var _n := 0
var _names: Dictionary = {}


func start(id_: String, title: String, w_: int, h_: int, indoor: bool, tile_seed: int) -> void:
	id = id_
	w = w_
	h = h_
	rng.seed = tile_seed
	_tileset = load("res://assets/environment/ubin.tres")
	tiles = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/ubin.json"))
	root = Level.new()
	root.name = id.to_pascal_case()
	root.level_id = id
	root.title_key = title
	root.indoor = indoor
	root.size_tiles = Vector2i(w, h)
	root.surface.resize(w * h)
	root.map_colors.resize(w * h)
	if indoor:
		root.ambience = "suasana_dalam"


func finish_tiles() -> void:
	solid = layer("Solid")
	solid.visible = false
	decals = _group("Dekal")
	objects = _group("Objects")
	objects.y_sort_enabled = true
	glows = _group("Cahaya2D")
	triggers = _group("Zona")
	markers = _group("Markers")
	var c := CanvasModulate.new()
	c.name = "Cahaya"
	_add(root, c)


func _group(n: String) -> Node2D:
	var g := Node2D.new()
	g.name = n
	_add(root, g)
	return g


func _add(parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = root


func layer(n: String, half := false) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = n
	l.tile_set = _tileset
	if half:
		l.position = Vector2(-T / 2.0, -T / 2.0)
	_add(root, l)
	return l


func tile(l: TileMapLayer, x: int, y: int, name_: String) -> void:
	l.set_cell(Vector2i(x, y), 0, Vector2i(tiles[name_][0], tiles[name_][1]))


func pick(names: Array) -> String:
	return names[rng.randi() % names.size()]


## Ubin peralihan (dual-grid): tepi antar permukaan digambar dari isi empat petak di sekitar tiap sudut.
func dual(l: TileMapLayer, prefix: Array, inside: Callable, full: Array) -> void:
	for y in h + 1:
		for x in w + 1:
			var i := 0
			if inside.call(x - 1, y - 1): i |= 1
			if inside.call(x, y - 1): i |= 2
			if inside.call(x - 1, y): i |= 4
			if inside.call(x, y): i |= 8
			if i == 15 and not full.is_empty():
				tile(l, x, y, pick(full))
			elif i > 0:
				tile(l, x, y, "%s_%d" % [pick(prefix), i])


# ---------------------------------------------------------------- objek
func _name(base: String) -> String:
	_n += 1
	return "%s_%d" % [base.to_pascal_case(), _n]


func prop(pid: String, x: float, y: float, flip := false, is_solid := true) -> Prop:
	var p := Prop.new()
	return _place(p, pid, x, y, flip, is_solid) as Prop


func _place(p: Prop, pid: String, x: float, y: float, flip := false, is_solid := true) -> Prop:
	assert(not PropLib.info(pid).is_empty(), "properti tidak ada: " + pid)
	p.id = pid
	p.flip = flip
	p.solid = is_solid
	p.name = _name(pid)
	p.position = Vector2(x, y).round()
	_add(objects, p)
	if is_solid:
		var f := PropLib.foot(pid)
		if f.has_area():
			feet.append(Rect2(f.position + p.position, f.size))
	return p


func flag_prop(pid: String, x: float, y: float, condition: String, then := "", appear := false) -> FlagProp:
	var p := FlagProp.new()
	p.condition = condition
	p.id_when_true = then
	p.appear = appear
	return _place(p, pid, x, y) as FlagProp


func thing(n: Interactable, pid: String, x: float, y: float, uid := "", flip := false) -> Interactable:
	assert(pid == "" or not PropLib.info(pid).is_empty(), "properti tidak ada: " + pid)
	n.name = _name(pid if pid != "" else "titik")
	n.uid = uid if uid != "" else "%s:%s" % [id, String(n.name).to_snake_case()]
	n.prop_id = pid
	n.flip = flip
	n.position = Vector2(x, y).round()
	_add(objects, n)
	if pid != "":
		var f := PropLib.foot(pid)
		if f.has_area():
			feet.append(Rect2(f.position + n.position, f.size))
	return n


func loot(pid: String, x: float, y: float, table: String, sure := {}, flip := false, uid := "") -> LootContainer:
	var n := LootContainer.new()
	n.table = table
	for k: String in sure:
		n.guaranteed[k] = sure[k]
	var done: String = {"lemari": "lemari_buka", "laci": "laci_buka", "rak": "rak_kosong", "kulkas": "kulkas_buka", "peti": "peti_buka"}.get(pid, "")
	n.prop_done = done
	return thing(n, pid, x, y, uid, flip) as LootContainer


func note(nid: String, pid: String, x: float, y: float, flag := "", gives := {}) -> Note:
	var n := Note.new()
	n.note_id = nid
	n.flag = flag
	for k: String in gives:
		n.gives[k] = gives[k]
	return thing(n, pid, x, y, "catatan:" + nid) as Note


func door(to: String, mark: String, x: float, y: float, reach := 12.0) -> Doorway:
	var n := Doorway.new()
	n.to_level = to
	n.to_marker = mark
	n.reach = reach
	return thing(n, "", x, y, "%s:pintu_%s" % [id, to]) as Doorway


func action(pid: String, x: float, y: float, prompt: String, uid := "") -> ActionPoint:
	var n := ActionPoint.new()
	n.prompt = prompt
	return thing(n, pid, x, y, uid) as ActionPoint


func npc(who: String, x: float, y: float, look: String, anim: String, condition: String, talks: Array) -> Npc:
	var n := Npc.new()
	n.who = who
	n.look = look
	n.anim = anim
	n.condition = condition
	n.hide_when_false = condition != ""
	n.talks = PackedStringArray(talks)
	return thing(n, "", x, y, "%s:%s" % [id, who]) as Npc


func mark(n: String, x: float, y: float, look := "s") -> void:
	var m := Marker2D.new()
	m.name = n
	m.position = Vector2(x, y).round()
	m.set_meta("arah", DIRS.find(look))
	_add(markers, m)


func robot(kind: String, x: float, y: float, route: Array, condition := "", permanent := false) -> void:
	var s := RobotSpawn.new()
	s.kind = kind
	s.name = _name(kind)
	s.position = Vector2(x, y).round()
	var pts := PackedVector2Array()
	for p: Array in route:
		pts.append(Vector2(p[0], p[1]))
	s.route = pts
	s.condition = condition
	s.permanent = permanent
	_add(markers, s)


func glow(kind: String, x: float, y: float, strength := 0.8, flicker := 0.0, night_only := false, condition := "", scale_ := 1.0) -> void:
	var g := Glow.new()
	g.kind = kind
	g.strength = strength
	g.flicker = flicker
	g.night_only = night_only
	g.condition = condition
	g.name = _name("cahaya")
	g.position = Vector2(x, y).round()
	g.scale = Vector2.ONE * scale_
	_add(glows, g)


func decal(did: String, x: float, y: float, flip := false) -> void:
	var d := FloorDecal.new()
	d.id = did
	d.flip_h = flip
	d.name = _name(did)
	d.position = Vector2(x, y).round()
	_add(decals, d)


func zone(x: float, y: float, zw: float, zh: float, opt: Dictionary) -> AreaTrigger:
	var z := AreaTrigger.new()
	z.size = Vector2(zw, zh)
	z.position = Vector2(x, y).round()
	z.name = _name("zona")
	for k: String in opt:
		z.set(k, opt[k])
	_add(triggers, z)
	return z


func free_spot(p: Vector2, pad: float) -> bool:
	for r in feet:
		if r.grow(pad).has_point(p):
			return false
	return true


func save() -> void:
	var ps := PackedScene.new()
	var err := ps.pack(root)
	assert(err == OK)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/world/levels"))
	ResourceSaver.save(ps, "res://scenes/world/levels/%s.tscn" % id)
	print("%s: %d objek, %d kelompok lain" % [id, objects.get_child_count(), root.get_child_count()])
	root.free()


# ---------------------------------------------------------------- interior dari peta huruf
## '#' tembok, '.' lantai utama, 'k' lantai keramik, 'c' beton, 'w' kayu. Dua baris '#' tepat di atas lantai menjadi muka dinding.
func interior(map: Array, wall: String, main_floor: String) -> void:
	var at := func(x: int, y: int) -> String:
		return (map[y] as String)[x] if y >= 0 and y < h and x >= 0 and x < w else "#"
	var face := {}
	for y in h:
		for x in w:
			if at.call(x, y) != "#" and at.call(x, y - 1) == "#":
				face[Vector2i(x, y - 1)] = "l"
				face[Vector2i(x, y - 2)] = "u"
	var base := layer("Lantai")
	var walls := layer("Dinding")
	var tops := layer("Atap", true)
	var kinds := {".": main_floor, "k": "ceramic", "K": "ceramic_d", "c": "concrete", "w": "wood"}
	for y in range(-1, h + 1):
		for x in range(-1, w + 1):
			var ch: String = at.call(x, y)
			if ch == "#":
				tile(base, x, y, "void0")
			else:
				tile(base, x, y, "%s%d" % [kinds[ch], rng.randi() % 4 if kinds[ch] != "wood" else x % 4])
				if y * w + x < w * h:
					root.surface[y * w + x] = 2
	for c: Vector2i in face:
		tile(walls, c.x, c.y, "%s_%s%d" % [wall, face[c], rng.randi() % 3])
	dual(tops, ["top"], func(x: int, y: int) -> bool: return at.call(x, y) == "#" and not face.has(Vector2i(x, y)), [])
	finish_tiles()
	for y in h:
		for x in w:
			var is_wall: bool = at.call(x, y) == "#"
			if is_wall:
				tile(solid, x, y, "solid")
			root.map_colors[y * w + x] = 5 if is_wall else 6
	for x in range(-1, w + 1):
		tile(solid, x, -1, "solid")
		tile(solid, x, h, "solid")
	for y in h:
		tile(solid, -1, y, "solid")
		tile(solid, w, y, "solid")
