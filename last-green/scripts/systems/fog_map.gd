class_name FogMap
extends RefCounted
## Kabut peta: petak 64 px yang sudah pernah dilihat pemain.

const CELL := 64.0

var level: Level
var cols := 0
var rows := 0
var _last := Vector2i(-99, -99)


func bind(l: Level) -> void:
	level = l
	cols = ceili(l.bounds().size.x / CELL)
	rows = ceili(l.bounds().size.y / CELL)
	_last = Vector2i(-99, -99)
	if not Game.fog.has(l.level_id) or (Game.fog[l.level_id] as PackedByteArray).size() != cols * rows:
		var b := PackedByteArray()
		b.resize(cols * rows)
		Game.fog[l.level_id] = b


func reveal(at: Vector2) -> void:
	var c := Vector2i((at / CELL).floor())
	if c == _last:
		return
	_last = c
	var b: PackedByteArray = Game.fog[level.level_id]
	for y in range(c.y - 3, c.y + 4):
		for x in range(c.x - 5, c.x + 6):
			if x >= 0 and y >= 0 and x < cols and y < rows and Vector2(x - c.x, (y - c.y) * 1.5).length() < 5.2:
				b[y * cols + x] = 1
	Game.fog[level.level_id] = b


func seen(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < cols and y < rows and (Game.fog[level.level_id] as PackedByteArray)[y * cols + x] == 1


func ratio() -> float:
	var n := 0
	for v in Game.fog[level.level_id] as PackedByteArray:
		n += v
	return float(n) / maxf(cols * rows, 1.0)
