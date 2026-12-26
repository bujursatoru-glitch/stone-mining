class_name Hitbox
extends Area2D
## Kotak serang. activate() membuatnya melukai setiap Hurtbox lawan satu kali per ayunan.

signal landed(target: Hurtbox)

var info: Dictionary = {}
var active := false
var _hit: Array[Hurtbox] = []
var _shape: CollisionShape2D


## side: "pemain" menyerang robot, "robot" menyerang pemain.
static func create(side: String) -> Hitbox:
	var h := Hitbox.new()
	h.collision_layer = 0
	h.collision_mask = 16 if side == "pemain" else 8
	h.monitorable = false
	h._shape = CollisionShape2D.new()
	h.add_child(h._shape)
	return h


func set_circle(radius: float, offset: Vector2) -> void:
	var c := _shape.shape as CircleShape2D
	if c == null:
		c = CircleShape2D.new()
		_shape.shape = c
	c.radius = radius
	_shape.position = offset
	_shape.rotation = 0.0


func set_box(size: Vector2, offset: Vector2, angle: float) -> void:
	var b := _shape.shape as RectangleShape2D
	if b == null:
		b = RectangleShape2D.new()
		_shape.shape = b
	b.size = size
	_shape.position = offset
	_shape.rotation = angle


## info: damage, stun, knockback, from (Vector2), heavy (bool), source (Node)
func activate(i: Dictionary) -> void:
	info = i
	_hit.clear()
	active = true


func deactivate() -> void:
	active = false


func _physics_process(_delta: float) -> void:
	if not active:
		return
	for a in get_overlapping_areas():
		var h := a as Hurtbox
		if h and not _hit.has(h):
			_hit.append(h)
			if h.take(info):
				landed.emit(h)
