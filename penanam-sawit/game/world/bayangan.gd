class_name Bayangan
extends Node2D
## Bayangan mengikuti matahari: terbit di timur (kanan peta) jadi pagi jatuh ke kiri, siang pendek, sore panjang ke kanan, lalu memudar
## saat matahari terbenam dan diganti bayangan bulan yang tipis. Semua siluet digambar ke satu gambar, lalu ditempel sekali dengan tepi
## lembut. Mutu ringan memakai gambar setengah ukuran. Benda diam hanya digambar ulang kalau berubah.

const DALAM := 0.42                ## seberapa jauh bayangan naik di layar per satuan tinggi

var casters: Callable              ## mengisi benda diam: func(pena: Bayangan)
var movers: Callable               ## mengisi benda bergerak, tiap frame
var tilt := 0.0                    ## geser mendatar per satuan tinggi
var _vp := SubViewport.new()
var _still := Node2D.new()
var _live := Node2D.new()
var _show := Sprite2D.new()
var _pen: Node2D
var _step := -999
var _bahan := ShaderMaterial.new()
var _k := 1.0                      ## besar gambar siluet dibanding layar dasar
var _mark := -1
var _bulat: GradientTexture2D      ## noda lembut di kaki, untuk mutu hemat
var _tapak := Node2D.new()
var kaki: Callable                 ## letak dan lebar kaki yang terlihat: func() -> [[Vector2, float], ...]


func _init() -> void:
	_vp.disable_3d = true
	_vp.transparent_bg = true
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/bayangan.gdshader")
	for n: Node2D in [_still, _live]:
		n.material = m
		_vp.add_child(n)
	_still.draw.connect(func(): _pen = _still; casters.call(self))
	_live.draw.connect(func(): _pen = _live; movers.call(self))
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	_bulat = GradientTexture2D.new()
	_bulat.width = 32
	_bulat.height = 32
	_bulat.gradient = g
	_bulat.fill = GradientTexture2D.FILL_RADIAL
	_bulat.fill_from = Vector2(0.5, 0.5)
	_bulat.fill_to = Vector2(1.0, 0.5)
	_tapak.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tapak.draw.connect(func():
		for k in kaki.call():
			_tapak.draw_texture_rect(_bulat, Rect2(k[0] - Vector2(k[1], k[1] * 0.34), Vector2(k[1], k[1] * 0.34) * 2.0), false, Color(0.05, 0.09, 0.15, 0.42)))
	add_child(_tapak)
	_show.centered = false
	_show.texture = _vp.get_texture()
	_bahan.shader = preload("res://world/bayangan_halus.gdshader")
	_bahan.set_shader_parameter("siluet", _vp.get_texture())
	_show.material = _bahan
	add_child(_show)


## Panjang bayangan menurut jam: 1.4 ke kiri saat matahari terbit, 0 sekitar tengah hari, 1.5 ke kanan menjelang terbenam.
static func slant(h: float) -> float:
	return clampf((h - 12.1) / 4.1, -1.4, 1.5)


## Seberapa kuat matahari membentuk bayangan: 0 saat gelap, 1 saat siang.
static func surya(h: float) -> float:
	return smoothstep(5.7, 6.6, h) * (1.0 - smoothstep(17.6, 18.4, h))


static func bulan(h: float) -> float:
	return maxf(smoothstep(18.9, 20.0, h), 1.0 - smoothstep(4.4, 5.3, h))


func tick(view: Rect2, s: GameState, night: float, rain: float, mark: int) -> void:
	var mutu := Settings.shadow()
	visible = Settings.values.bayangan != "mati"
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mutu > 0 else SubViewport.UPDATE_DISABLED
	_show.visible = mutu > 0
	if not visible:
		return
	_tapak.queue_redraw()                                      # noda di kaki selalu ada, supaya orang tidak tampak melayang
	if mutu < 1:
		return
	var h := s.hour
	var dull := clampf(rain * 1.4 + (0.65 if s.weather in ["hujan", "deras", "petir", "kabut"] else (0.5 if s.weather == "mendung" else 0.0)), 0.0, 1.0)
	var siang := surya(h)
	tilt = slant(h) * (1.0 - dull * 0.75) if h > 5.3 and h < 18.65 else -0.42
	var alpha := lerpf(0.44, 0.20, dull) * siang + 0.14 * bulan(h) * (1.0 - dull * 0.5)
	_show.visible = alpha > 0.005
	var k := 1.0 if mutu > 1 else 0.5
	var o := (view.position * 0.5).floor() * 2.0            # bergeser per dua titik supaya siluetnya tidak berkedip saat kamera bergerak
	var want := Vector2i((view.size * k).ceil()) + Vector2i(3, 3)
	if _vp.size != want:
		_vp.size = want
	_vp.canvas_transform = Transform2D(0.0, Vector2(k, k), 0.0, -o * k)
	_show.position = o
	if k != _k or _step == -999:
		_k = k
		_show.scale = Vector2.ONE / k
		_bahan.set_shader_parameter("halus", mutu > 1)
		_bahan.set_shader_parameter("sebar", 1.5 if mutu > 1 else 1.0)
	# menjelang senja bayangannya keunguan, pagi kebiruan
	_bahan.set_shader_parameter("warna", Color(0.05, 0.10, 0.17, alpha).lerp(Color(0.17, 0.07, 0.22, alpha), Cahaya.senja(h) * 0.8))
	var step := int(tilt * (160.0 if mutu > 1 else 90.0))
	if step != _step or mark != _mark:
		_step = step
		_mark = mark
		_still.queue_redraw()
	_live.queue_redraw()


## Bayangan satu gambar yang berdiri di titik `at`.
func cast(n_tex: Texture2D, src: Rect2, off: Vector2, at: Vector2, flip := false) -> void:
	_pen.draw_set_transform_matrix(Transform2D(Vector2(-1.0 if flip else 1.0, 0.0), Vector2(-tilt, DALAM), at))
	_pen.draw_texture_rect_region(n_tex, Rect2(off, src.size), src)


func cast_sprite(sp: Sprite2D, at: Vector2) -> void:
	cast(sp.texture, sp.region_rect, sp.offset, at, sp.scale.x < 0.0)


## Bayangan bangunan: tapak yang ditarik ke arah bayangan setinggi `tall`.
func cast_block(at: Vector2, x0: float, x1: float, depth: float, tall: float) -> void:
	_pen.draw_set_transform_matrix(Transform2D(0.0, at))
	var d := Vector2(tilt * tall, -tall * DALAM)
	var base := PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, -depth), Vector2(x0, -depth)])
	var all := base.duplicate()
	for p in base:
		all.append(p + d)
	_pen.draw_colored_polygon(Geometry2D.convex_hull(all), Color.WHITE)
