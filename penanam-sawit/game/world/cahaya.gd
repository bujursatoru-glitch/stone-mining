class_name Cahaya
extends CanvasLayer
## Siang dan malam lewat peta cahaya beresolusi rendah yang dikalikan ke seluruh layar. Murah untuk ponsel.

const K := 8
const KEYS := [[0.0, "5c6aa8"], [4.3, "5c6aa8"], [5.6, "d99c9a"], [6.6, "ffe6c9"], [8.0, "ffffff"], [15.8, "ffffff"], [17.4, "ffd9a2"], [18.4, "d98f8c"], [19.4, "7a74b4"], [20.4, "5c6aa8"], [24.0, "5c6aa8"]]
const WEATHER := {"cerah": "ffffff", "kemarau": "fff4da", "hujan": "c6d2df", "deras": "a6b6c8", "petir": "8f9cb8", "kabut": "dfe6ea", "angin": "f6f6ee"}

var tint := Color.WHITE
var night := 0.0
var flash := 0.0
var lights: Array = []            ## [posisi layar, jari-jari, warna]
var halos: Array = []             ## pendar di bohlam dan lampu depan, ditambahkan di atas segalanya
var cloud := 0.0
var camera_pos := Vector2.ZERO
var _vp := SubViewport.new()
var _bg := ColorRect.new()
var _spots := Node2D.new()
var _clouds := Node2D.new()
var _view := TextureRect.new()
var _soft: GradientTexture2D
var _halo := Node2D.new()
var _cloud_tex: Texture2D
var _wtint := Color.WHITE
var _t := 0.0


func _init() -> void:
	layer = 1
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(0.52, 0.52, 0.52), Color.BLACK])
	_soft = GradientTexture2D.new()
	_soft.gradient = g
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.022
	noise.fractal_octaves = 3
	var img := noise.get_seamless_image(128, 128)
	img.convert(Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var v := smoothstep(0.52, 0.72, img.get_pixel(x, y).r)
			img.set_pixel(x, y, Color(0.35, 0.42, 0.55, v))
	_cloud_tex = ImageTexture.create_from_image(img)
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_vp.add_child(_bg)
	_clouds.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_clouds.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_clouds.draw.connect(_draw_clouds)
	_vp.add_child(_clouds)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_spots.material = add_mat
	_spots.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_spots.draw.connect(_draw_lights)
	_vp.add_child(_spots)
	var mul := CanvasItemMaterial.new()
	mul.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_view.material = mul
	_view.texture = _vp.get_texture()
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_SCALE
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_view)
	_halo.material = add_mat
	_halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_halo.draw.connect(func():
		for l in halos:
			_halo.draw_texture_rect(_soft, Rect2(l[0] - Vector2(l[1], l[1]), Vector2(l[1], l[1]) * 2.0), false, l[2]))
	add_child(_halo)


static func sky(h: float) -> Color:
	for i in range(1, KEYS.size()):
		if h <= KEYS[i][0]:
			return Color(KEYS[i - 1][1]).lerp(Color(KEYS[i][1]), (h - KEYS[i - 1][0]) / (KEYS[i][0] - KEYS[i - 1][0]))
	return Color(KEYS[0][1])


func tick(delta: float, s: GameState, size: Vector2) -> void:
	_t += delta
	var c := sky(s.hour)
	night = clampf((1.0 - c.get_luminance()) * 1.9, 0.0, 1.0)
	_wtint = _wtint.lerp(Color(WEATHER.get(s.weather, "ffffff")), 1.0 - exp(-delta * 1.2))
	tint = c * _wtint
	flash = move_toward(flash, 0.0, delta * 3.2)
	tint = tint.lerp(Color(1, 1, 1), clampf(flash, 0.0, 1.0) * 0.85)
	cloud = 0.26 * (1.0 - night) if s.weather in ["cerah", "kemarau", "angin"] else 0.0
	var want := Vector2i((size / K).ceil())
	if _vp.size != want:
		_vp.size = want
		_bg.size = want
	_bg.color = tint
	var needed := tint.get_luminance() < 0.985 or cloud > 0.0 or not lights.is_empty()
	_view.visible = needed
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if needed else SubViewport.UPDATE_DISABLED
	_halo.queue_redraw()
	if needed:
		_spots.queue_redraw()
		_clouds.queue_redraw()


func _draw_lights() -> void:
	for l in lights:
		var r: float = l[1] / K
		_spots.draw_texture_rect(_soft, Rect2(l[0] / K - Vector2(r, r), Vector2(r, r) * 2.0), false, l[2])


func _draw_clouds() -> void:
	if cloud <= 0.01:
		return
	var off := (camera_pos + Vector2(_t * 14.0, _t * 5.0)) / 9.0
	_clouds.draw_texture_rect_region(_cloud_tex, Rect2(Vector2.ZERO, _vp.size), Rect2(off, Vector2(_vp.size) * K / 9.0), Color(1, 1, 1, cloud))
