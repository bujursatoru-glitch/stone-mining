class_name Peta
extends Control
## Peta seluruh wilayah, dua pixel per petak. Dipakai peta kecil di HUD dan halaman Peta yang bisa digeser dan diperbesar.

signal dipilih(id: String)

static var _tex: Texture2D = preload("res://art/peta.png")

const ZUM := [1.0, 1.6, 2.6, 4.0]
const SUNGAI := Color("5b907c")

var ui: Antarmuka
var mini := false
var tanda: Array = []              ## [[id, nama, ikon], ...] tempat yang digambar di halaman Peta
var pilih := ""
var zum := 0                       ## indeks ZUM
var pusat := Vector2(-1, -1)       ## titik tengah dalam pixel peta
var _geser := false
var _jauh := 0.0
var _jari := {}
var _cubit := 0.0


func _init(u: Antarmuka, mini_: bool) -> void:
	ui = u
	mini = mini_
	clip_contents = true
	if mini:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND


func _process(_d: float) -> void:
	queue_redraw()


## Dari titik dunia ke pixel peta.
static func ke_peta(p: Vector2) -> Vector2:
	return p / 16.0 - Vector2(Db.map.x0, Db.map.y0) * 2.0


func _lihat() -> Rect2:
	var full := _tex.get_size()
	if mini:
		var sz := size * 0.9
		return Rect2((ke_peta(ui.world.player.pos) - sz * 0.5).clamp(Vector2.ZERO, full - sz), sz)
	var pas := minf(full.x / size.x, full.y / size.y)            # pixel peta per satuan layar supaya kotaknya penuh
	var s := (size * pas / float(ZUM[zum])).min(full)
	return Rect2((pusat - s * 0.5).clamp(Vector2.ZERO, full - s), s)


## Perbesar atau perkecil dengan titik `di` tetap di tempatnya.
func perbesar(n: int, di := Vector2.INF) -> void:
	if di == Vector2.INF: di = size * 0.5
	var a := _lihat()
	var q := a.position + di / size * a.size
	zum = clampi(zum + n, 0, ZUM.size() - 1)
	var b := _lihat()
	pusat = q + (size * 0.5 - di) / size * b.size
	_rapat()


func _rapat() -> void:
	pusat = _lihat().get_center()


func _gui_input(e: InputEvent) -> void:
	if mini:
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: perbesar(1, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: perbesar(-1, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_geser = true
				_jauh = 0.0
			elif _geser:
				_geser = false
				if _jauh < 7.0: _ketuk(e.position)
		accept_event()
	elif e is InputEventMouseMotion and _geser:
		_jauh += e.relative.length()
		if _jauh >= 7.0:
			var r := _lihat()
			pusat -= e.relative / size * r.size
			_rapat()
		accept_event()


func _ketuk(p: Vector2) -> void:
	var r := _lihat()
	var best := ""
	var top := 15.0
	for t in tanda:
		var d := ((ke_peta(_letak(t[0])) - r.position) / r.size * size).distance_to(p)
		if d < top:
			top = d
			best = t[0]
	for e in ui.world.sim.s.kejadian:
		var d := ((ke_peta(Kejadian.pusat(e)) - r.position) / r.size * size).distance_to(p)
		if d < top and Kejadian.umum(e) and not e.has("usai"):
			top = d
			best = "kejadian:" + e.id
	if best != "":
		dipilih.emit(best)
	else:
		var q := (r.position + p / size * r.size + Vector2(Db.map.x0, Db.map.y0) * 2.0) * 16.0
		dipilih.emit("@%d,%d" % [int(q.x), int(q.y)])


## Orang dicari di dunia, tempat dari daftarnya.
func _letak(id: String) -> Vector2:
	return Tujuan.titik(ui.world, id) if id.begins_with("orang:") else Tempat.titik(id)


func _draw() -> void:
	if ui.world == null or size.x < 8.0:
		return
	var w := ui.world
	var src := _lihat()
	draw_texture_rect_region(_tex, Rect2(Vector2.ZERO, size), src)
	var k := size / src.size
	var di := func(p: Vector2) -> Vector2: return (ke_peta(p) - src.position) * k
	if not w.sim.s.flags.get("jembatan", false):
		var j: Dictionary = Db.map.jembatan
		var at: Vector2 = di.call(Vector2(j.x0 + j.x1 + 1, j.y0 + j.y1 + 1) * 16.0)
		draw_line(at - Vector2(4, 4), at + Vector2(4, 4), Color("d6452f"), 2.0)
		draw_line(at - Vector2(4, -4), at + Vector2(4, -4), Color("d6452f"), 2.0)
	for t in tanda:
		var p: Vector2 = di.call(_letak(t[0])).round()
		if not Rect2(-8, -8, size.x + 16, size.y + 16).has_point(p):
			continue
		var on: bool = t[0] == pilih
		if zum == 0 and not on:
			draw_circle(p, 4.4, Color("12211f"))
			draw_circle(p, 3.2, Color("f6ecd2"))
			continue
		draw_circle(p, 11.0 if on else 9.5, Color("12211f"))
		draw_circle(p, 9.5 if on else 8.0, Color("ffd84d") if on else Color("f6ecd2"))
		draw_texture(Art.tex("ikon_k/" + t[2]), p - Vector2(8, 8))
	for id in w.parked:
		var q: Vector2 = di.call(w.parked[id].pos)
		draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Color("4fb0d8"))
	if not mini:
		for n in w.npcs:
			if n._mark == "" and not n.inside:
				draw_circle(di.call(n.pos), 2.0, Color("f6ecd2"))
	for n in w.bertanda:
		var p: Vector2 = di.call(n.pos)
		draw_circle(p, 3.5, Color("12211f"))
		draw_circle(p, 2.5, Color("ffd84d") if n._mark != "tanya" else Color("8fe0a0"))
	for e in w.sim.s.kejadian:
		if e.has("usai") or not Kejadian.umum(e) or e.tahap == "rawat":
			continue
		var q: Vector2 = di.call(Kejadian.pusat(e)).round()
		if Rect2(-8, -8, size.x + 16, size.y + 16).has_point(q):
			draw_circle(q, 10.0, Color("12211f"))
			draw_circle(q, 8.6, Color("ffb39a") if Kejadian.gawat(e) else Color("f6ecd2"))
			draw_texture(Art.tex("ikon_k/" + Kejadian.jenis(e).ikon), q - Vector2(8, 8))
	var g := Tujuan.of(w)
	if g != Vector2.INF:
		_lingkar(di.call(g), Color("ffd84d"))
	var pn := Tujuan.penanda(w)
	if pn != Vector2.INF:
		_lingkar(di.call(pn), Color("7fd4f2"))
	var c: Vector2 = di.call(w.player.pos)
	draw_circle(c, 4.0, Color("12211f"))
	draw_circle(c, 2.8, Color("ff6a4d"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("12211f"), false, 2.0)


func _lingkar(p: Vector2, warna: Color) -> void:
	p = p.clamp(Vector2(4, 4), size - Vector2(4, 4))
	var r := 4.0 + absf(sin(Time.get_ticks_msec() / 300.0)) * 2.0
	draw_arc(p, r, 0, TAU, 16, warna, 2.0)
