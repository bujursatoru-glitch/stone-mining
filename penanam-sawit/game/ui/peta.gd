class_name Peta
extends Control
## Peta seluruh wilayah, dua pixel per petak. Dipakai peta kecil di HUD dan halaman Peta.

static var _tex: Texture2D = preload("res://art/peta.png")

var ui: Antarmuka
var mini := false


func _init(u: Antarmuka, mini_: bool) -> void:
	ui = u
	mini = mini_
	clip_contents = true
	if mini:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if ui.world == null or size.x < 8.0:
		return
	var w := ui.world
	var tex := _tex
	var me := w.player.pos / 16.0
	var src: Rect2
	if mini:
		var sz := size * 0.9
		src = Rect2((me - sz * 0.5).clamp(Vector2.ZERO, tex.get_size() - sz), sz)
	else:
		src = Rect2(Vector2.ZERO, tex.get_size())
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src)
	var k := size / src.size
	if not w.sim.s.flags.get("jembatan", false):
		var j: Dictionary = Db.map.jembatan
		var at := (Vector2(j.x0 + j.x1 + 1, j.y0 + j.y1 + 1) - src.position) * k
		draw_line(at - Vector2(4, 4), at + Vector2(4, 4), Color("d6452f"), 2.0)
		draw_line(at - Vector2(4, -4), at + Vector2(4, -4), Color("d6452f"), 2.0)
	for id in w.parked:
		var q: Vector2 = (w.parked[id].pos / 16.0 - src.position) * k
		draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Color("4fb0d8"))
	for n in w.npcs:
		var mk := Quests.marker(w.sim.s, n.id)
		var p := (n.pos / 16.0 - src.position) * k
		if mk != "":
			draw_circle(p, 3.5, Color("12211f"))
			draw_circle(p, 2.5, Color("ffd84d"))
		elif not mini and not n.inside:
			draw_circle(p, 2.0, Color("f6ecd2"))
	var g := Tujuan.of(w)
	if g != Vector2.INF:
		var p := ((g / 16.0 - src.position) * k).clamp(Vector2(4, 4), size - Vector2(4, 4))
		var r := 4.0 + absf(sin(Time.get_ticks_msec() / 300.0)) * 2.0
		draw_arc(p, r, 0, TAU, 16, Color("ffd84d"), 2.0)
	var c := (me - src.position) * k
	draw_circle(c, 4.0, Color("12211f"))
	draw_circle(c, 2.8, Color("ff6a4d"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("12211f"), false, 2.0)
