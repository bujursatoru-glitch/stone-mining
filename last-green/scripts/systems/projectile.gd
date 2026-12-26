class_name Projectile
extends Node2D
## Peluru energi robot. Selalu dipakai ulang dari kolam di GameWorld.

var live := false
var _vel := Vector2.ZERO
var _life := 0.0
var _sprite: AnimatedSprite2D
var _box: Hitbox


func _ready() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = Fx.FRAMES
	_sprite.position = Vector2(0, -14)
	add_child(_sprite)
	_box = Hitbox.create("robot")
	add_child(_box)
	_box.set_circle(6.0, Vector2(0, -12))
	_box.landed.connect(func(_h: Hurtbox) -> void: _end())
	_sleep()


func fire(from: Vector2, dir: Vector2, speed: float, damage: float, source: Node) -> void:
	global_position = from
	_vel = dir * speed
	_life = 1.5
	live = true
	visible = true
	_sprite.rotation = dir.angle()
	_sprite.play("bolt")
	_box.activate({"damage": damage, "knockback": 120.0, "from": from, "heavy": false, "source": source})
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	var next := global_position + _vel * delta
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -6), next + Vector2(0, -6), 64)
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		_end()
		return
	global_position = next
	_life -= delta
	if _life <= 0.0:
		_end()


func _end() -> void:
	if live:
		Fx.spawn("zap", global_position + Vector2(0, -13), 0.0, false, Color(1.0, 0.55, 0.5))
		_sleep()


func _sleep() -> void:
	live = false
	visible = false
	_box.deactivate()
	set_physics_process(false)
	global_position = Vector2(-4000, -4000)
