class_name RootWall
extends StaticBody2D
## Dinding akar yang tumbuh dari lantai lalu layu. Menghalangi jalan dan garis pandang, untuk pemain maupun peluru.

var _t := 0.0
var _life := 7.0
var _solid := false
var _sprite: Sprite2D
var _shape: CollisionShape2D


## Tanda dulu (0,7 detik), baru menjadi padat, supaya tidak pernah mengurung pemain tanpa peringatan.
static func put(at: Vector2, life := 7.0) -> void:
	if not Router.world.level.grid.is_free(at):
		return
	var n := RootWall.new()
	n._life = life
	n.position = at.round()
	Router.world.level.objects.add_child(n)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	_sprite = Sprite2D.new()
	PropLib.setup_sprite(_sprite, "dinding_akar")
	_sprite.scale = Vector2(1.0, 0.05)
	add_child(_sprite)
	_shape = CollisionShape2D.new()
	var s := CircleShape2D.new()
	s.radius = 13.0
	_shape.shape = s
	add_child(_shape)


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t < 0.7:
		_sprite.scale.y = 0.05 + 0.15 * (_t / 0.7)
		return
	if not _solid:
		_solid = true
		collision_layer = 1 | 64
		Fx.spawn("dust", global_position)
		Sound.play_at("akar", global_position, -4.0)
		var p := Router.world.player
		if p and Telegraph.inside(p.global_position - global_position, 16.0):
			p.take_hit({"damage": 9.0, "knockback": 210.0, "from": global_position, "heavy": false, "source": self})
	_sprite.scale.y = move_toward(_sprite.scale.y, 1.0 if _t < _life else 0.0, delta * 6.0)
	if _t > _life:
		collision_layer = 0
		if _sprite.scale.y <= 0.02:
			queue_free()


func _draw() -> void:
	if _t < 0.7:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, Telegraph.SQUASH))
		draw_circle(Vector2.ZERO, 17.0, Color(Telegraph.FILL, 0.3))
		draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 20, Telegraph.EDGE, 1.5)
