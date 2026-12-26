class_name Hurtbox
extends Area2D
## Kotak terluka. Pemiliknya menyediakan fungsi take_hit(info) -> bool.

var receiver: Node


static func create(side: String, node: Node, radius: float, offset: Vector2) -> Hurtbox:
	var h := Hurtbox.new()
	h.receiver = node
	h.collision_layer = 8 if side == "pemain" else 16
	h.collision_mask = 0
	h.monitoring = false
	var c := CollisionShape2D.new()
	var s := CircleShape2D.new()
	s.radius = radius
	c.shape = s
	c.position = offset
	h.add_child(c)
	return h


func take(info: Dictionary) -> bool:
	return receiver != null and receiver.take_hit(info)
