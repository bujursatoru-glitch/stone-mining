class_name TabMap
extends Control
## Peta area dengan kabut: hanya bagian yang sudah dijelajahi yang tampak.

const COLORS := [Color("3b4152"), Color("8a8f94"), Color("4f8a4c"), Color("c07a4a"), Color("6e4a38"), Color("20242e"), Color("b89a6a"), Color("4fb4d8")]

var _tex: ImageTexture
var _t := 0.0


func _ready() -> void:
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	var l := Router.world.level
	var img := Image.create_empty(l.size_tiles.x, l.size_tiles.y, false, Image.FORMAT_RGBA8)
	for y in l.size_tiles.y:
		for x in l.size_tiles.x:
			var i := y * l.size_tiles.x + x
			var c: Color = COLORS[l.map_colors[i]] if i < l.map_colors.size() else COLORS[0]
			if not Router.world.fog.seen(x * 32 / 64, y * 32 / 64):
				c = Color("171c26") if (x + y) % 2 == 0 else Color("1a202b")
			img.set_pixel(x, y, c)
	_tex = ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var l := Router.world.level
	var f := get_theme_default_font()
	var k := floorf(minf((size.x - 130.0) / l.size_tiles.x, (size.y - 4.0) / l.size_tiles.y) * 2.0) / 2.0
	var area := Vector2(l.size_tiles) * k
	var o := Vector2(2, (size.y - area.y) / 2.0).round()
	draw_rect(Rect2(o - Vector2(2, 2), area + Vector2(4, 4)), UiKit.INK)
	draw_texture_rect(_tex, Rect2(o, area), false)
	var legend: Array = []
	var pos := func(p: Vector2) -> Vector2: return o + p / 32.0 * k
	for d: Doorway in l.find_children("*", "Doorway", true, false):
		var p := d.global_position
		if not Router.world.fog.seen(int(p.x / 64.0), int(p.y / 64.0)):
			continue
		var at: Vector2 = pos.call(p)
		var home := d.to_level == "laundry"
		var ic := DB.ui_icon(&"i_rumah" if home else (&"i_kunci" if d.is_locked() else &"i_kembali"))
		if home or d.is_locked():
			draw_texture_rect(ic, Rect2(at - Vector2(7, 11), Vector2(14, 14)), false)
		else:
			draw_circle(at, 3.0, UiKit.INK)
			draw_circle(at, 2.0, UiKit.CREAM)
	for s: Array in [[Game.quests.tracked, UiKit.AMBER]] + Game.quests.active.keys().filter(func(q: StringName) -> bool: return q != Game.quests.tracked).map(func(q: StringName) -> Array: return [q, Color("7fd0e8")]):
		var st := Game.quests.step(s[0])
		if st.has("at"):
			var g := Router.world.point_for(str(st.at[0]), str(st.at[1]))
			if g.is_finite():
				var at: Vector2 = pos.call(g)
				var r := 4.0 + sin(_t * 4.0)
				draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r - 1), at + Vector2(r + 1, 0), at + Vector2(0, r + 1), at + Vector2(-r - 1, 0)]), UiKit.INK)
				draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), s[1])
				legend.append([s[1], tr("misi.%s" % s[0])])
	var me: Vector2 = pos.call(Router.world.player.global_position)
	var dir := Router.world.player.dir_vector()
	draw_colored_polygon(PackedVector2Array([me + dir * 7.0, me + dir.rotated(2.5) * 5.5, me + dir.rotated(-2.5) * 5.5]), UiKit.INK)
	draw_colored_polygon(PackedVector2Array([me + dir * 5.5, me + dir.rotated(2.5) * 4.0, me + dir.rotated(-2.5) * 4.0]), Color("ff8a7a"))
	var x := o.x + area.x + 10.0
	var y := o.y + 12.0
	draw_string(f, Vector2(x, y), tr(l.title_key), HORIZONTAL_ALIGNMENT_LEFT, size.x - x, UiKit.fs(13), UiKit.CREAM)
	y += 16.0
	draw_string(f, Vector2(x, y), tr("ui.terjelajah") % int(Router.world.fog.ratio() * 100.0), HORIZONTAL_ALIGNMENT_LEFT, size.x - x, UiKit.fs(10), UiKit.DIM)
	legend.push_front([Color("ff8a7a"), Game.player_name])
	for row: Array in legend:
		y += 17.0
		draw_rect(Rect2(x, y - 7, 7, 7), row[0])
		draw_multiline_string(f, Vector2(x + 12, y), row[1], HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 12, UiKit.fs(10), 2, UiKit.CREAM)
	if not Game.places.is_empty():
		y += 24.0
		draw_string(f, Vector2(x, y), tr("ui.tempat"), HORIZONTAL_ALIGNMENT_LEFT, size.x - x, UiKit.fs(11), UiKit.AMBER)
		for p: String in Game.places.slice(-8):
			y += 13.0
			if y < size.y:
				draw_string(f, Vector2(x, y), tr(p), HORIZONTAL_ALIGNMENT_LEFT, size.x - x, UiKit.fs(10), UiKit.DIM)
