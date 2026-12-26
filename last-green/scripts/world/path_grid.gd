class_name PathGrid
extends RefCounted
## Peta jalan untuk robot: petak 16 px, dihitung sekali saat area dimuat.

const CELL := 16.0

var _grid := AStarGrid2D.new()
var _region: Rect2i


func build(bounds: Rect2, blocked: Array[Rect2]) -> void:
	_region = Rect2i((bounds.position / CELL).floor(), (bounds.size / CELL).ceil())
	_grid.region = _region
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = Vector2(CELL, CELL) / 2.0
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for r in blocked:
		set_rect(r, true)


func set_rect(r: Rect2, solid: bool) -> void:
	# Longgarkan 5 px agar badan robot tidak menggesek sudut.
	var g := r.grow(5.0)
	var a := Vector2i((g.position / CELL).floor())
	var b := Vector2i((g.end / CELL).ceil())
	var area := Rect2i(a, b - a).intersection(_region)
	if area.has_area():
		_grid.fill_solid_region(area, solid)


func cell(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).floor()).clamp(_region.position, _region.end - Vector2i.ONE)


func is_free(p: Vector2) -> bool:
	return not _grid.is_point_solid(cell(p))


func nearest_free(p: Vector2) -> Vector2i:
	var c := cell(p)
	if not _grid.is_point_solid(c):
		return c
	for r in range(1, 6):
		var best := Vector2i.MAX
		var best_d := INF
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r:
					continue
				var q := c + Vector2i(x, y)
				if _region.has_point(q) and not _grid.is_point_solid(q):
					var d := _grid.get_point_position(q).distance_squared_to(p)
					if d < best_d:
						best_d = d
						best = q
		if best != Vector2i.MAX:
			return best
	return c


func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	return _grid.get_point_path(nearest_free(from), nearest_free(to), true)


## Garis lurus tanpa petak padat (pemeriksaan murah sebelum mencari jalan).
func clear_line(from: Vector2, to: Vector2) -> bool:
	var n := int(from.distance_to(to) / 8.0) + 1
	for i in n + 1:
		if _grid.is_point_solid(cell(from.lerp(to, float(i) / n))):
			return false
	return true
