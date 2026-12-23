class_name PropStream
extends Node
## Benda dekoratif dimuat per potongan peta di sekitar kamera dan memakai ulang Sprite2D dari kolam.

const C := 256
const SWAY := ["pohon", "semak", "pakis", "ilalang", "bunga", "pisang", "bambu", "padi"]

var sorted: Node2D
var flat: Node2D
var plant_mat: ShaderMaterial
var active := {}                  ## Vector2i -> Array[Sprite2D]
var _by_chunk := {}
var _pool: Array[Sprite2D] = []
var _view := Rect2i()


func setup(sorted_: Node2D, flat_: Node2D, mat: ShaderMaterial) -> void:
	sorted = sorted_
	flat = flat_
	plant_mat = mat
	for b in Db.map.benda:
		var k := Vector2i(int(b[1]) / C, int(b[2]) / C)
		if not _by_chunk.has(k):
			_by_chunk[k] = []
		_by_chunk[k].append(b)


func _exit_tree() -> void:
	for sp in _pool:
		sp.free()
	_pool.clear()


func update_view(r: Rect2) -> void:
	r = r.grow_individual(80, 40, 80, 150)
	var a := Vector2i((r.position / C).floor())
	var b := Vector2i((r.end / C).floor())
	var v := Rect2i(a, b - a)
	if v == _view:
		return
	_view = v
	for k in active.keys():
		if k.x < a.x or k.x > b.x or k.y < a.y or k.y > b.y:
			for sp in active[k]:
				sp.get_parent().remove_child(sp)
				_pool.append(sp)
			active.erase(k)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var k := Vector2i(x, y)
			if active.has(k) or not _by_chunk.has(k):
				continue
			var list: Array[Sprite2D] = []
			for e in _by_chunk[k]:
				var sp: Sprite2D = _pool.pop_back() if not _pool.is_empty() else Sprite2D.new()
				Art.put(sp, "obj/" + e[0])
				sp.position = Vector2(e[1], e[2])
				sp.modulate.a = 1.0
				var nm: String = e[0]
				sp.material = plant_mat if SWAY.any(func(s): return nm.begins_with(s)) else null
				sp.flip_h = false
				(sorted if int(e[3]) == 0 else flat).add_child(sp)
				list.append(sp)
			active[k] = list


## Benda tinggi yang menutupi pemain menjadi tembus pandang.
func fade_over(p: Vector2, delta: float) -> void:
	for k in active:
		for sp: Sprite2D in active[k]:
			if sp.region_rect.size.y < 50.0 or sp.region_rect.size.x < 26.0:
				continue
			var hide := sp.position.y > p.y + 2.0 and Rect2(sp.position + sp.offset, sp.region_rect.size).grow(-8).has_point(p - Vector2(0, 14))
			var goal := 0.42 if hide else 1.0
			if sp.modulate.a != goal:
				sp.modulate.a = move_toward(sp.modulate.a, goal, delta * 4.0)
