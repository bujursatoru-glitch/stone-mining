class_name Senja
extends Control
## Menikmati matahari terbenam dari bangku: pemandangan sungai, beberapa kalimat pendek, lalu hari sudah malam. Ketuk untuk melewati.

var ui: Antarmuka
var world: World
var _t := 0.0
var _lama := 13.0
var _bahan := ShaderMaterial.new()
var _gambar := ColorRect.new()
var _depan := Node2D.new()
var _tulis: Label
var _baris: Array = []
var _teman: Array = []            ## [gambar, letak]
var _usai := false


## Ada yang bisa dilihat sekarang: cuaca terbuka dan matahari sudah rendah.
static func bisa(s: GameState) -> bool:
	return s.hour >= 16.9 and s.hour < 18.25 and s.weather in ["cerah", "berawan", "kemarau", "angin"] and not Layanan.sudah(s, "senja")


func _init(u: Antarmuka, w: World) -> void:
	ui = u
	world = w
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	var n := FastNoiseLite.new()
	n.frequency = 0.03
	n.fractal_octaves = 3
	_bahan.shader = preload("res://ui/senja.gdshader")
	_bahan.set_shader_parameter("derau", ImageTexture.create_from_image(n.get_seamless_image(128, 128)))
	_gambar.material = _bahan
	_gambar.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_gambar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_gambar)
	_depan.draw.connect(_draw_depan)
	add_child(_depan)
	_tulis = Kit.outline(Kit.strong("", 13, Color("fff3d6"), true), Color("1b1020"), 5)
	_tulis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_tulis)
	_baris = Db.badan.kata_senja.duplicate()
	_baris.shuffle()
	_baris = _baris.slice(0, 3)
	# yang duduk atau berdiri di dekat pemain ikut melihat
	for o in world.penduduk.tampak:
		if _teman.size() < 3 and o.gaya != "tamu" and o.pos.distance_to(world.player.pos) < 90.0 and Art.has("%s/diam/u/0" % o.who):
			_teman.append([o.who, (o.pos.x - world.player.pos.x) * 0.55, o.id])
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.8)
	Sfx.music("malam")
	Sfx.ambience("burung", 0.8)


func _process(d: float) -> void:
	_t += d
	var k := maxf(1.0, floorf(size.y / 180.0))
	_bahan.set_shader_parameter("kotak", (size / k).floor())
	_bahan.set_shader_parameter("t", clampf((_t - 0.5) / (_lama - 2.0), 0.0, 1.0))
	_bahan.set_shader_parameter("detik", _t)
	var i := int(_t / (_lama / 3.0))
	var sisa := fmod(_t, _lama / 3.0)
	if i < _baris.size():
		_tulis.text = _baris[i]
		_tulis.modulate.a = clampf(minf(sisa * 1.4, (_lama / 3.0 - sisa) * 1.8), 0.0, 1.0)
	_tulis.custom_minimum_size.x = minf(size.x - 60.0, 420.0)
	_tulis.reset_size()
	_tulis.position = Vector2((size.x - _tulis.size.x) * 0.5, size.y * 0.09).round()
	_depan.queue_redraw()
	if _t > _lama: close()


## Bangku, pemain, dan teman-temannya tampak dari belakang, dengan nyiur di kedua sisi.
func _draw_depan() -> void:
	var g := clampf((_t - 0.5) / (_lama - 2.0), 0.0, 1.0)
	var gelap := Color(0.13, 0.08, 0.16).lerp(Color(0.06, 0.05, 0.12), g)
	var tanah := size.y * 0.86
	var pts := PackedVector2Array([Vector2(0, size.y), Vector2(0, tanah - 10)])
	for i in 25:
		pts.append(Vector2(size.x * i / 24.0, tanah - 8.0 * sin(i * 0.26 + 0.4) - 2.0 * sin(i * 1.7)))
	pts.append(size)
	_depan.draw_colored_polygon(pts, gelap)
	var ayun := sin(_t * 0.7) * 0.012
	for e in [["obj/pohon_kelapa0", 0.10, 2.0, 1.0], ["obj/pohon_kelapa1", 0.90, 1.8, -1.0], ["sawit/dewasa/normal/0", 0.80, 1.4, 1.0], ["obj/ilalang0", 0.27, 1.0, 1.0], ["obj/ilalang1", 0.70, 1.0, -1.0], ["obj/ilalang0", 0.985, 1.2, 1.0]]:
		_siluet(e[0], Vector2(size.x * e[1], tanah + 6.0), e[2], e[3], gelap, ayun if e[2] > 1.2 else ayun * 2.0)
	var tengah := Vector2(size.x * 0.40, tanah + 5.0)
	_siluet("obj/bangku", tengah + Vector2(0, 2), 1.5, 1.0, gelap.lightened(0.06))
	var f := int(_t * 2.0) % 4
	_siluet("%s/duduk/u/%d" % [world.player.who, f], tengah + Vector2(-6, 0), 1.5, 1.0, Color(0.42, 0.30, 0.40).lerp(gelap, g * 0.75), 0.0, true)
	for i in _teman.size():
		_siluet("%s/diam/u/%d" % [_teman[i][0], f], tengah + Vector2(56.0 + i * 34.0, 6), 1.5, 1.0, Color(0.42, 0.30, 0.40).lerp(gelap, g * 0.75), 0.0, true)


func _siluet(n: String, at: Vector2, k: float, balik: float, warna: Color, miring := 0.0, isi := false) -> void:
	if not Art.has(n):
		return
	var r := Art.rect(n)
	_depan.draw_set_transform_matrix(Transform2D(Vector2(k * balik, 0), Vector2(miring * k, k), at.round()))
	if isi:                                       # orang masih terlihat warnanya, hanya temaram
		_depan.draw_texture_rect_region(Art.sheet(n), Rect2(Art.offset(n), r.size), r, warna.lightened(0.35))
	else:
		_depan.draw_texture_rect_region(Art.sheet(n), Rect2(Art.offset(n), r.size), r, Color(warna.r * 0.9, warna.g * 0.9, warna.b * 0.9, 1.0))
	_depan.draw_set_transform_matrix(Transform2D.IDENTITY)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and _t > 1.0: close()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_pressed() and _t > 1.0 and not e is InputEventMouse:
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if _usai:
		return
	_usai = true
	var s := world.sim.s
	Layanan.tandai(s, "senja")
	Layanan.lewat(world.sim, maxf(0.1, 18.3 - s.hour))
	s.energy = minf(s.max_energy(), s.energy + 12.0)
	s.bump("senja")
	for o in _teman:
		Hubungan.tambah(s, o[2], 2.0, 1.0)
		Batin.rasa(s, o[2], "senang", 0.4)
	world.sim.after()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.7)
	tw.tween_callback(func():
		ui.closed(self)
		ui.toast(Db.t("Senja membuat badan enteng. Energi +12."), "matahari_senja"))
