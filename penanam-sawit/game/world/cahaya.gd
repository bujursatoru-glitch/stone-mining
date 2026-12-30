class_name Cahaya
extends CanvasLayer
## Siang dan malam lewat peta cahaya beresolusi rendah yang dikalikan ke seluruh layar. Murah untuk ponsel.
## Urutannya: malam, jam biru, matahari terbit, pagi, siang, sore keemasan, matahari terbenam, jam biru, malam.

const K := 8
const KEYS := [[0.0, "5865a4"], [4.4, "5865a4"], [5.0, "7382c6"], [5.6, "dc9aa4"], [6.1, "ffc49a"], [6.9, "ffe6c4"], [8.4, "ffffff"], [15.4, "ffffff"], [16.5, "fff0d0"], [17.1, "ffdaa0"], [17.7, "ffb878"], [18.15, "f08d6e"], [18.6, "b97aa0"], [19.1, "7680c4"], [20.1, "5865a4"], [24.0, "5865a4"]]
const GELAP := [[0.0, 1.0], [4.4, 1.0], [5.2, 0.8], [6.0, 0.3], [6.8, 0.0], [17.2, 0.0], [17.9, 0.26], [18.5, 0.66], [19.4, 1.0], [24.0, 1.0]]
const WEATHER := {"cerah": "ffffff", "kemarau": "fff4da", "hujan": "c6d2df", "deras": "a6b6c8", "petir": "8f9cb8", "kabut": "dfe6ea", "mendung": "ccd3da", "angin": "f6f6ee"}

var tint := Color.WHITE
var night := 0.0
var flash := 0.0
var lights: Array = []            ## [posisi layar, jari-jari, warna]
var halos: Array = []             ## pendar di bohlam dan lampu depan, ditambahkan di atas segalanya
var cloud := 0.0
var camera_pos := Vector2.ZERO
var _vp := SubViewport.new()
var _bg := Node2D.new()
var _tepi := [Color.WHITE, Color.WHITE]  ## warna sisi barat dan timur layar
var _sinar := 0.0                  ## kuat berkas matahari rendah
var _sisi := 1.0                   ## 1 = matahari di barat (kiri), -1 = di timur
var _spots := Node2D.new()
var _clouds := Node2D.new()
var _view := TextureRect.new()
var _soft: GradientTexture2D
var _halo := Node2D.new()
var _cloud_tex: Texture2D
var _wtint := Color.WHITE
var _t := 0.0
var _ukur := Vector2i.ZERO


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
	_bg.draw.connect(func():
		var z := Vector2(_vp.size)
		_bg.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), z, Vector2(0, z.y)]), PackedColorArray([_tepi[0], _tepi[1], _tepi[1], _tepi[0]])))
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
		_draw_sinar()
		for l in halos:
			_halo.draw_texture_rect(_soft, Rect2(l[0] - Vector2(l[1], l[1]), Vector2(l[1], l[1]) * 2.0), false, l[2]))
	add_child(_halo)


## 0..1: sekuat apa matahari terbenam mewarnai dunia. Puncaknya sekitar pukul 17.50.
static func senja(h: float) -> float:
	return smoothstep(16.3, 17.6, h) * (1.0 - smoothstep(18.1, 18.8, h))


static func fajar(h: float) -> float:
	return smoothstep(5.2, 5.9, h) * (1.0 - smoothstep(6.4, 7.6, h))


static func gelap(h: float) -> float:
	for i in range(1, GELAP.size()):
		if h <= GELAP[i][0]:
			return lerpf(GELAP[i - 1][1], GELAP[i][1], (h - GELAP[i - 1][0]) / (GELAP[i][0] - GELAP[i - 1][0]))
	return 1.0


## Warna langit yang dipantulkan genangan, sawah, dan sungai.
static func pantul(h: float) -> Color:
	var c := Color(0.56, 0.64, 0.66).lerp(Color("ff9a5c"), senja(h)).lerp(Color("ffb48e"), fajar(h) * 0.9)
	return c.lerp(Color("5a4f8c"), smoothstep(18.2, 18.8, h) * (1.0 - smoothstep(19.2, 20.0, h)) * 0.6)


static func sky(h: float) -> Color:
	for i in range(1, KEYS.size()):
		if h <= KEYS[i][0]:
			return Color(KEYS[i - 1][1]).lerp(Color(KEYS[i][1]), (h - KEYS[i - 1][0]) / (KEYS[i][0] - KEYS[i - 1][0]))
	return Color(KEYS[0][1])


func tick(delta: float, s: GameState, size: Vector2) -> void:
	_t += delta
	var c := sky(s.hour)
	night = gelap(s.hour)
	_wtint = _wtint.lerp(Color(WEATHER.get(s.weather, "ffffff")), 1.0 - exp(-delta * 1.2))
	tint = c * _wtint
	flash = move_toward(flash, 0.0, delta * 3.2)
	tint = tint.lerp(Color(1, 1, 1), clampf(flash, 0.0, 1.0) * 0.85)
	cloud = move_toward(cloud, {"cerah": 0.26, "kemarau": 0.26, "angin": 0.26, "mendung": 0.4}.get(s.weather, 0.0) * (1.0 - night), delta * 0.08 if _t > 0.5 else 1.0)
	var want := Vector2i((size / K).ceil())
	if _vp.size != want:
		_vp.size = want
	var cerah: float = {"cerah": 1.0, "kemarau": 1.0, "angin": 0.8, "mendung": 0.4, "kabut": 0.35}.get(s.weather, 0.0)
	var sore := senja(s.hour)
	var pagi := fajar(s.hour)
	var kuat := maxf(sore, pagi) * cerah
	_sisi = 1.0 if s.hour > 12.0 else -1.0
	_sinar = move_toward(_sinar, kuat if Settings.rinci("vfx") > 0 else 0.0, delta * 0.5)
	var dekat := tint.lerp(Color(1.0, 0.86, 0.62) * _wtint, 0.34 * kuat)
	var jauh := tint.lerp(tint * Color(0.80, 0.74, 0.98), 0.62 * kuat)
	var baru := [dekat, jauh] if _sisi > 0.0 else [jauh, dekat]
	if not (baru[0] as Color).is_equal_approx(_tepi[0]) or not (baru[1] as Color).is_equal_approx(_tepi[1]) or _vp.size != _ukur:
		_tepi = baru
		_ukur = _vp.size
		_bg.queue_redraw()
	var needed := tint.get_luminance() < 0.985 or cloud > 0.0 or not lights.is_empty()
	_view.visible = needed
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if needed else SubViewport.UPDATE_DISABLED
	_halo.queue_redraw()
	if needed:
		_spots.queue_redraw()
		_clouds.queue_redraw()


## Matahari rendah: kabut hangat dari ufuk dan beberapa berkas miring yang bergerak pelan.
func _draw_sinar() -> void:
	if _sinar <= 0.02:
		return
	var z := _view.size
	var x0 := 0.0 if _sisi > 0.0 else z.x
	var warna := Color(0.24, 0.10, 0.03) if _sisi > 0.0 else Color(0.18, 0.09, 0.07)
	var nol := Color(0, 0, 0, 1)
	var c := _dim(warna, _sinar * 0.6)
	var x1 := x0 + _sisi * z.x * 0.72
	_halo.draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1 - _sisi * z.x * 0.2, z.y), Vector2(x0, z.y)]), PackedColorArray([c, nol, nol, c]))
	for i in 5:
		var g := fposmod(i * 0.23 + _t * 0.004 - camera_pos.y / z.y * 0.35, 1.15) - 0.15
		var a := z.y * g
		var lebar := z.y * (0.05 + 0.035 * ((i * 7) % 4))
		var hidup := 0.55 + 0.45 * sin(_t * 0.35 + i * 2.1)
		var b := _dim(Color(0.30, 0.17, 0.06), _sinar * 0.42 * hidup * clampf(minf(g + 0.15, 1.0 - g) * 5.0, 0.0, 1.0))
		var turun := z.y * 0.36
		_halo.draw_polygon(PackedVector2Array([Vector2(x0, a), Vector2(x0 + _sisi * z.x * 0.85, a + turun), Vector2(x0 + _sisi * z.x * 0.85, a + turun + lebar * 2.4), Vector2(x0, a + lebar)]), PackedColorArray([b, nol, nol, b]))


static func _dim(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, 1.0)


func _draw_lights() -> void:
	for l in lights:
		var r: float = l[1] / K
		_spots.draw_texture_rect(_soft, Rect2(l[0] / K - Vector2(r, r), Vector2(r, r) * 2.0), false, l[2])


func _draw_clouds() -> void:
	if cloud <= 0.01:
		return
	var off := (camera_pos + Vector2(_t * 14.0, _t * 5.0)) / 9.0
	_clouds.draw_texture_rect_region(_cloud_tex, Rect2(Vector2.ZERO, _vp.size), Rect2(off, Vector2(_vp.size) * K / 9.0), Color(1, 1, 1, cloud))
