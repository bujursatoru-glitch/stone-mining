class_name Drift
extends Node2D
## Daun tertiup angin dan debu cahaya di luar ruang; menjelang malam berganti kunang-kunang.
## Jumlahnya mengikuti preset grafis: Rendah 0, Seimbang 8, Tinggi 24.

const COUNT := [0, 8, 24]
const PAD := 24.0

var _bits: Array = []  ## [posisi, laju, fase, berkilau]
var _t := 0.0
var _leaf: Array[Texture2D] = []
var _dot: Texture2D
var _add := CanvasItemMaterial.new()


func _ready() -> void:
	z_index = 5
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in 4:
		_leaf.append(Fx.FRAMES.get_frame_texture("leaf", i))
	_dot = Fx.FRAMES.get_frame_texture("glow_green", 0)
	Events.settings_changed.connect(_fill)
	Events.level_ready.connect(func(_l: Level) -> void: _fill())


func _view() -> Rect2:
	var s := Vector2(Router.world.viewport.size)
	return Rect2(Router.world.camera.get_screen_center_position() - s / 2.0, s).grow(PAD)


func _fill() -> void:
	if not is_inside_tree() or Router.world == null or Router.world.level == null:
		return
	_bits.clear()
	var v := _view()
	var n: int = 0 if Router.world.level.indoor else COUNT[clampi(Settings.effects(), 0, 2)]
	for i in n:
		_bits.append([v.position + Vector2(randf(), randf()) * v.size, randf_range(14.0, 34.0), randf() * TAU, i % 3 == 0])
	visible = n > 0
	set_process(n > 0)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var v := _view()
	var night: float = Router.world.level.night if Router.world and Router.world.level else 0.0
	material = _add if night > 0.8 else null
	for b: Array in _bits:
		var p: Vector2 = b[0]
		if night > 0.8:
			p += Vector2(cos(_t * 0.7 + b[2]), sin(_t * 0.9 + b[2] * 2.0)) * b[1] * 0.4 * delta
		else:
			p += Vector2(-b[1], b[1] * 0.45 + sin(_t * 1.6 + b[2]) * 11.0) * delta
		b[0] = v.position + Vector2(fposmod(p.x - v.position.x, v.size.x), fposmod(p.y - v.position.y, v.size.y))
	queue_redraw()


func _draw() -> void:
	if Router.world == null or Router.world.level == null:
		return
	var night: float = Router.world.level.night
	for b: Array in _bits:
		var p := (b[0] as Vector2).round()
		if night > 0.8:
			var a := maxf(sin(_t * 1.4 + b[2]), 0.0)
			draw_texture_rect(_dot, Rect2(p - Vector2(12, 12), Vector2(24, 24)), false, Color(2, 2, 1, a))  # dilebihkan karena malam meredupkan semuanya
			draw_rect(Rect2(p, Vector2.ONE), Color(1.8, 1.8, 0.8, a))
		elif b[3]:
			draw_texture(_leaf[int(_t * 5.0 + b[2]) % 4], p)
		else:
			draw_rect(Rect2(p, Vector2.ONE), Color(1.0, 0.96, 0.78, 0.35 + 0.3 * sin(_t * 2.0 + b[2])))
