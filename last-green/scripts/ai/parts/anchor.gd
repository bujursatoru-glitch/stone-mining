class_name Anchor
extends Node2D
## Benda arena yang bisa dihancurkan: sarang spora (melindungi Matriarch) dan relai sinyal (melindungi Choir Engine, HELIX).

signal broken

var kind := "sarang"
var health := 40.0
var dead := false
var veiled := false
var _box: Hurtbox
var _body: StaticBody2D
var _sprite: Sprite2D
var _shake := 0.0


static func put(kind_: String, at: Vector2, hp: float) -> Anchor:
	var n := Anchor.new()
	n.kind = kind_
	n.health = hp
	n.position = at.round()
	Router.world.level.objects.add_child(n)
	return n


## Yang masih utuh. Daftarnya boleh berisi benda yang sudah dihapus.
static func living(list: Array[Anchor]) -> Array[Anchor]:
	var out: Array[Anchor] = []
	for i in list.size():
		if is_instance_valid(list[i]) and not list[i].dead:
			out.append(list[i])
	return out


func _ready() -> void:
	_sprite = Sprite2D.new()
	PropLib.setup_sprite(_sprite, kind)
	add_child(_sprite)
	_box = Hurtbox.create("robot", self, 16.0, Vector2(0, -8))
	add_child(_box)
	_body = StaticBody2D.new()
	_body.collision_layer = 1
	var c := CollisionShape2D.new()
	var s := CircleShape2D.new()
	s.radius = 10.0
	c.shape = s
	c.position = Vector2(0, -3)
	_body.add_child(c)
	add_child(_body)
	add_to_group("robot")


func is_targetable() -> bool:
	return not dead


func aim_radius() -> float:
	return 12.0


func emp(_time: float) -> void:
	if kind == "relai":
		take_hit({"damage": 20.0, "from": global_position + Vector2(0, 10), "knockback": 0.0})


func burn(damage: float, _time: float) -> void:
	if kind == "sarang":
		take_hit({"damage": damage, "from": global_position + Vector2(0, 10), "knockback": 0.0})


func take_hit(info: Dictionary) -> bool:
	if dead:
		return false
	health -= float(info.damage)
	_shake = 0.18
	Fx.spawn("hit", global_position + Vector2(0, -14))
	if kind == "sarang":
		Fx.spawn("getah", global_position + Vector2(0, -12))
		Sound.play("kena_daging%d" % randi_range(1, 2))
	else:
		Fx.spawn("zap", global_position + Vector2(0, -22))
		Sound.play("kena%d" % randi_range(1, 2))
	if health <= 0.0:
		_break()
	return true


func _break() -> void:
	dead = true
	remove_from_group("robot")
	Fx.spawn("spora" if kind == "sarang" else "boom", global_position + Vector2(0, -12))
	Sound.play("mutan_mati" if kind == "sarang" else "meledak", -4.0)
	Events.shake.emit(0.35)
	broken.emit()
	_box.queue_free()
	_body.queue_free()
	var t := create_tween()
	t.tween_property(_sprite, "modulate", Color(0.35, 0.33, 0.4, 0.0), 0.7)
	t.tween_callback(queue_free)


func _process(delta: float) -> void:
	_shake = maxf(_shake - delta, 0.0)
	var t := Time.get_ticks_msec() * 0.001
	_sprite.position.x = sin(t * 70.0) * _shake * 14.0
	if not dead:
		_sprite.modulate = Color.WHITE.lerp(Color(1.9, 1.9, 1.7), _shake * 4.0)
		_sprite.scale = Vector2.ONE * (1.0 + (0.03 * sin(t * 3.0 + global_position.x) if kind == "sarang" else 0.0))
