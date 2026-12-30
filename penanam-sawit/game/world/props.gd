class_name PropStream
extends Node
## Benda dekoratif dimuat per potongan peta di sekitar kamera dan memakai ulang Sprite2D dari kolam.

const C := 256
const SWAY := ["pohon", "semak", "pakis", "ilalang", "rumput", "pisang", "bambu", "keladi", "sawit"]

## Tumbuhan kecil yang boleh dijarangkan. Tidak satu pun menghalangi jalan, jadi tidak ada dinding tak terlihat.
const HIAS := ["semak", "rumput", "pakis", "ilalang", "keladi"]

var sorted: Node2D
var _lebat := 2
var flat: Node2D
var plant_mat: ShaderMaterial
var active := {}                  ## Vector2i -> Array[Sprite2D]
var flags: Array[Sprite2D] = []   ## bendera yang sedang terlihat, dikibarkan oleh World
var putar: Array[Sprite2D] = []   ## bianglala yang sedang terlihat
var lampu: Array[Sprite2D] = []   ## lampu lalu lintas yang sedang terlihat; meta "tegak" = menghadap jalan utara-selatan
var mark := 0                     ## bertambah tiap isi berubah
var _by_chunk := {}
var _pool: Array[Sprite2D] = []
var _view := Rect2i()


func setup(sorted_: Node2D, flat_: Node2D, mat: ShaderMaterial) -> void:
	sorted = sorted_
	flat = flat_
	plant_mat = mat
	for b in Db.map.benda:
		var k := Vector2i(floori(b[1] / float(C)), floori(b[2] / float(C)))
		if not _by_chunk.has(k):
			_by_chunk[k] = []
		_by_chunk[k].append(b)


func _exit_tree() -> void:
	for sp in _pool:
		sp.free()
	_pool.clear()


static func key(nm: String) -> String:
	return nm if nm.begins_with("sawit/") else "obj/" + nm


func update_view(r: Rect2) -> void:
	var lebat := Settings.rinci("tanaman")
	if lebat != _lebat:                                   # kerapatan diganti: semua potongan disusun ulang
		_lebat = lebat
		_view = Rect2i()
		for k in active.keys(): _lepas(k)
	r = r.grow_individual(90, 90, 90, 150)
	var a := Vector2i((r.position / C).floor())
	var b := Vector2i((r.end / C).floor())
	var v := Rect2i(a, b - a)
	if v == _view:
		return
	_view = v
	mark += 1
	for k in active.keys():
		if k.x < a.x or k.x > b.x or k.y < a.y or k.y > b.y:
			_lepas(k)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var k := Vector2i(x, y)
			if active.has(k) or not _by_chunk.has(k):
				continue
			var list: Array[Sprite2D] = []
			for e in _by_chunk[k]:
				if _lebat < 2 and jarang(e[0], int(e[1]) * 7 + int(e[2]) * 13, _lebat): continue
				var sp: Sprite2D = _pool.pop_back() if not _pool.is_empty() else Sprite2D.new()
				var nm: String = e[0]
				Art.put(sp, key(nm))
				sp.position = Vector2(e[1], e[2])
				sp.modulate.a = 1.0
				sp.material = plant_mat if SWAY.any(func(s): return nm.begins_with(s)) else null
				sp.z_index = 0
				if nm.begins_with("bendera"):
					flags.append(sp)
				elif nm.begins_with("bianglala"):
					putar.append(sp)
				elif nm.begins_with("lampu_merah"):
					sp.set_meta("tegak", nm.ends_with("1"))
					lampu.append(sp)
				(sorted if int(e[3]) == 0 else flat).add_child(sp)
				list.append(sp)
			active[k] = list


func _lepas(k: Vector2i) -> void:
	for sp in active[k]:
		sp.get_parent().remove_child(sp)
		_pool.append(sp)
		flags.erase(sp)
		putar.erase(sp)
		lampu.erase(sp)
	active.erase(k)


## Tumbuhan ini dihilangkan pada kerapatan `lebat` (1 sedang, 0 jarang)? Selalu tumbuhan yang sama, jadi tidak berkedip.
static func jarang(nm: String, acak: int, lebat: int) -> bool:
	return HIAS.any(func(h): return nm.begins_with(h)) and posmod(acak, 100) < (35 if lebat == 1 else 65)


## Benda tinggi yang menutupi pemain menjadi tembus pandang.
func fade_over(p: Vector2, delta: float) -> void:
	for k in active:
		if absf(k.x * C + 128.0 - p.x) > 340.0 or k.y * C + C < p.y or k.y * C > p.y + 180.0:
			for sp: Sprite2D in active[k]:
				sp.modulate.a = 1.0
			continue
		for sp: Sprite2D in active[k]:
			if sp.region_rect.size.y < 50.0 or sp.region_rect.size.x < 26.0:
				continue
			var hide := sp.position.y > p.y + 2.0 and Rect2(sp.position + sp.offset, sp.region_rect.size).grow(-9).has_point(p - Vector2(0, 18))
			var goal := 0.42 if hide else 1.0
			if sp.modulate.a != goal:
				sp.modulate.a = move_toward(sp.modulate.a, goal, delta * 4.0)
