@tool
class_name Prop
extends StaticBody2D
## Benda dunia: mobil, pohon, rumah, perabot. Cukup isi "id"; gambar dan tabrakan diambil dari PropLib.

## Benda setinggi ini menghalangi pandangan robot.
const SIGHT_HEIGHT := 40.0
## Tanaman yang bergoyang tertiup angin (kecuali pada grafik Rendah).
const GREENS := ["beringin", "pohon1", "pohon2", "pohon3", "pisang", "semak1", "semak2", "semak3", "rumput1", "rumput2", "bunga1", "bunga2"]

@export var id: String = "":
	set(v):
		id = v
		_rebuild()
@export var flip := false:
	set(v):
		flip = v
		_rebuild()
@export var solid := true:
	set(v):
		solid = v
		_rebuild()

var sprite: Sprite2D
var _shapes: Array[CollisionShape2D] = []
static var _sway: ShaderMaterial


func _ready() -> void:
	_rebuild()
	if id in GREENS and not Engine.is_editor_hint():
		_apply_sway()
		Events.settings_changed.connect(_apply_sway)


func _apply_sway() -> void:
	if _sway == null:
		_sway = ShaderMaterial.new()
		_sway.shader = load("res://shaders/sway.gdshader")
	sprite.material = _sway if Settings.effects() > Settings.Graphics.LOW else null


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if sprite == null:
		sprite = Sprite2D.new()
		add_child(sprite, false, Node.INTERNAL_MODE_FRONT)
	for s in _shapes:
		s.queue_free()
	_shapes.clear()
	PropLib.setup_sprite(sprite, id)
	if flip:
		sprite.flip_h = true
		var r := PropLib.region(id)
		sprite.offset.x = PropLib.anchor(id).x - r.size.x
	else:
		sprite.flip_h = false
	collision_layer = 0
	collision_mask = 0
	var rects := foot_rects()
	if solid and not rects.is_empty():
		collision_layer = 1 | (64 if blocks_sight() else 0)
		for r: Rect2 in rects:
			var c := CollisionShape2D.new()
			var b := RectangleShape2D.new()
			b.size = r.size
			c.shape = b
			c.position = r.get_center()
			add_child(c, false, Node.INTERNAL_MODE_FRONT)
			_shapes.append(c)


func blocks_sight() -> bool:
	return PropLib.anchor(id).y > SIGHT_HEIGHT and PropLib.foot(id).size.x > 26.0


## Tapak lokal. Gapura hanya padat di kedua tiangnya; pintu masuk metro terbuka di depan.
func foot_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var d := PropLib.info(id)
	var f := PropLib.foot(id)
	if id == "gerbang_buka":
		out.append(Rect2(-66, -12, 10, 12))
		out.append(Rect2(56, -12, 10, 12))
	elif d.has("posts"):
		for p: Array in d.posts:
			out.append(Rect2(p[0] - p[1] / 2.0, f.position.y, p[1], f.size.y))
	elif d.has("openfront"):
		out.append(Rect2(f.position.x, f.position.y, 11, f.size.y))
		out.append(Rect2(f.end.x - 11, f.position.y, 11, f.size.y))
		out.append(Rect2(f.position.x, f.position.y, f.size.x, 20))
	elif f.has_area():
		out.append(f)
		if d.has("porch"):  # dua tiang serambi
			for s: float in [-27.0, 27.0]:
				out.append(Rect2(float(d.porch[0]) + s - 3.0, 22, 6, 5))
	return out


## Seluruh kotak gambar dalam koordinat dunia; dipakai untuk memudarkan benda di depan pemain.
func draw_rect_global() -> Rect2:
	return Rect2(global_position + sprite.offset, sprite.region_rect.size)
