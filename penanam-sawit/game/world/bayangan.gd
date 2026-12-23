class_name Bayangan
extends Node2D
## Bayangan mengikuti matahari: pagi jatuh ke kanan, siang pendek, sore ke kiri. Semua siluet digambar ke satu
## gambar beresolusi dasar, lalu ditempel sekali dengan tembus pandang. Benda diam hanya digambar ulang kalau berubah.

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
var _mark := -1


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
	_show.centered = false
	_show.texture = _vp.get_texture()
	add_child(_show)


## Panjang bayangan menurut jam: +1.05 pukul 6, 0 sekitar tengah hari, -0.95 pukul 18.
static func slant(h: float) -> float:
	return clampf((12.2 - h) / 6.0, -0.95, 1.05)


func tick(view: Rect2, s: GameState, night: float, rain: float, mark: int) -> void:
	visible = Settings.values.bayangan and Settings.tier() > 0
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	if not visible:
		return
	var h := s.hour
	var dull := clampf(rain * 1.4 + (0.65 if s.weather in ["hujan", "deras", "petir", "kabut"] else 0.0), 0.0, 1.0)
	tilt = slant(h) * (1.0 - dull * 0.75) if h > 5.4 and h < 18.6 else 0.42
	var alpha := lerpf(lerpf(0.34, 0.17, dull), 0.13, clampf(night * 1.5, 0.0, 1.0))
	var o := view.position.floor()
	var want := Vector2i(view.size.ceil()) + Vector2i(2, 2)
	if _vp.size != want:
		_vp.size = want
	_vp.canvas_transform = Transform2D(0.0, -o)
	_show.position = o
	_show.modulate = Color(0.05, 0.10, 0.17, alpha)
	var step := int(tilt * 48.0)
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
