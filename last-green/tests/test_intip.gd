extends RefCounted
var t: Variant
func test_peta() -> void:
	for id: String in OS.get_environment("PETA").split(","):
		var w: GameWorld = await t.enter(id, "masuk")
		var l := w.level
		print(id)
		for y in l.size_tiles.y:
			var s := ""
			for x in l.size_tiles.x:
				s += "." if l.grid.is_free(Vector2(x + 0.5, y + 0.5) * 32.0) else "#"
			print("%2d %s" % [y, s])
