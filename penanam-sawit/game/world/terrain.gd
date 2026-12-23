class_name Terrain
extends Node2D
## Tanah dan air, digambar per potongan 16 x 16 petak. Potongan di luar layar tidak dikirim ke GPU.

const T := 32
const N := 16
const TERR := ["hutan", "jalan", "kebun", "bata", "air"]
const WATER := preload("res://world/air.gdshader")

var _water_mat := ShaderMaterial.new()


func _ready() -> void:
	_water_mat.shader = WATER
	for cy in range(0, ceili(float(Db.map.h) / N)):
		for cx in range(0, ceili(float(Db.map.w) / N)):
			var g := Chunk.new()
			g.setup(cx, cy, false)
			add_child(g)
			var a := Chunk.new()
			a.setup(cx, cy, true)
			a.material = _water_mat
			a.z_index = 1
			if not a.jobs.is_empty():
				add_child(a)
			else:
				a.free()


class Chunk extends Node2D:
	var jobs: Array = []        ## [posisi, daerah sumber]

	func setup(cx: int, cy: int, water: bool) -> void:
		var m: Dictionary = Db.map
		position = Vector2(cx, cy) * N * T
		for y in range(cy * N, mini((cy + 1) * N, m.h)):
			for x in range(cx * N, mini((cx + 1) * N, m.w)):
				var at := Vector2(x - cx * N, y - cy * N) * T
				if not water:
					jobs.append([at, _src(0, x, y)])
				for ti in TERR.size():
					if (ti == 4) != water:
						continue
					var rows: Array = m.medan[TERR[ti]]
					var mask := _v(rows, x, y) + _v(rows, x + 1, y) * 2 + _v(rows, x + 1, y + 1) * 4 + _v(rows, x, y + 1) * 8
					if mask > 0:
						jobs.append([at, _src(1 + ti * 15 + mask - 1, x, y)])

	static func _v(rows: Array, x: int, y: int) -> int:
		return 1 if (rows[y] as String).unicode_at(x) == 49 else 0

	static func _src(row: int, x: int, y: int) -> Rect2:
		var phase := (y % 4) * 4 + x % 4
		return Rect2((0 if row < 38 else 512) + phase * T, (row % 38) * T, T, T)

	func _draw() -> void:
		for j in jobs:
			draw_texture_rect_region(Art.tiles, Rect2(j[0], Vector2(T, T)), j[1])
