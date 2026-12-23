class_name Peta
extends Control
## Peta dari data medan, satu pixel per petak. Dipakai peta kecil di HUD dan halaman Peta.

static var _tex: ImageTexture
static var _bridge := false

var ui: Antarmuka
var mini := false


static func texture(bridge: bool) -> ImageTexture:
	if _tex != null and _bridge == bridge:
		return _tex
	_bridge = bridge
	var m: Dictionary = Db.map
	var img := Image.create(int(m.w), int(m.h), false, Image.FORMAT_RGBA8)
	var cols := {"hutan": Color("2f6b45"), "jalan": Color("c98a55"), "kebun": Color("7a4d30"), "bata": Color("b9b3a2"), "air": Color("3a7fa0")}
	for y in int(m.h):
		for x in int(m.w):
			var c := Color("6fa05a")
			for t in ["hutan", "jalan", "kebun", "bata", "air"]:
				if (m.medan[t][y] as String).unicode_at(x) == 49:
					c = cols[t]
			img.set_pixel(x, y, c)
	for b in m.bangunan:
		for dx in range(-1, 2):
			img.set_pixel(clampi(int(b.x / 32) + dx, 0, int(m.w) - 1), clampi(int(b.y / 32) - 1, 0, int(m.h) - 1), Color("b5452f"))
	if bridge:
		var j: Dictionary = m.jembatan
		for y in range(int(j.y0), int(j.y1) + 1):
			for x in range(int(j.x0), int(j.x1) + 1):
				img.set_pixel(x, y, Color("a9713f"))
	_tex = ImageTexture.create_from_image(img)
	return _tex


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
	var tex := texture(w.sim.s.flags.get("jembatan", false))
	var me := w.player.pos / 32.0
	var src: Rect2
	if mini:
		var sz := size / 2.0
		src = Rect2((me - sz * 0.5).clamp(Vector2.ZERO, tex.get_size() - sz), sz)
	else:
		src = Rect2(Vector2.ZERO, tex.get_size())
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src)
	var k := size / src.size
	for n in w.npcs:
		var mk := Quests.marker(w.sim.s, n.id)
		var p := (n.pos / 32.0 - src.position) * k
		if mk != "":
			draw_circle(p, 3.5, Color("12211f"))
			draw_circle(p, 2.5, Color("ffd84d"))
		elif not mini:
			draw_circle(p, 2.0, Color("f6ecd2"))
	var g := Tujuan.of(w)
	if g != Vector2.INF:
		var p := ((g / 32.0 - src.position) * k).clamp(Vector2(4, 4), size - Vector2(4, 4))
		var r := 4.0 + absf(sin(Time.get_ticks_msec() / 300.0)) * 2.0
		draw_arc(p, r, 0, TAU, 16, Color("ffd84d"), 2.0)
	var c := (me - src.position) * k
	draw_circle(c, 4.0, Color("12211f"))
	draw_circle(c, 2.8, Color("ff6a4d"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("12211f"), false, 2.0)
