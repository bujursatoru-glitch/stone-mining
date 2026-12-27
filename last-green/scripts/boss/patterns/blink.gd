extends BossPattern
## Bayangan tiruan: tiga wujud, hanya satu yang punya bayangan di lantai. Memukul yang asli meruntuhkan semuanya.

var _fakes: Array[Fake] = []
var _hp := 0.0
var _shots := 0.0


func enter() -> void:
	_shots = 1.1
	_hp = b.health
	Sound.play("hindar", 2.0)
	Events.flash.emit(Color(0.5, 1.0, 1.0, 0.3))
	var spots: Array[Vector2] = []
	for i in 3:
		var a := PI / 2.0 + TAU * i / 3.0 + randf() * 0.4
		spots.append(b.in_arena(b.arena.get_center() + Vector2(cos(a) * b.arena.size.x * 0.28, sin(a) * b.arena.size.y * 0.26), 46.0))
	spots.shuffle()
	Fx.spawn("emp", b.global_position, 0.0, true, Color.WHITE, 0.5)
	b.global_position = spots.pop_back()
	b.play("idle")
	for s in spots:
		var f := Fake.new()
		f.setup(b, s)
		Router.world.level.objects.add_child(f)
		_fakes.append(f)


func exit() -> void:
	super()
	for f in _fakes:
		if is_instance_valid(f):
			f.fade()
	_fakes.clear()


func tick(t: float, delta: float) -> bool:
	if _hp - b.health > b.max_health * 0.03:
		b.run("stun", {"time": 2.8})
		return false
	_shots -= delta
	if _shots <= 0.0:
		_shots = 1.5
		b.play("attack", 1.0, true)
		Sound.play("tembak", -4.0)
		var from: Array[Vector2] = [b.global_position]
		for f in _fakes:
			if is_instance_valid(f):
				from.append(f.global_position)
		for at in from:
			var d := (b.prey().global_position - at).normalized()
			Router.world.shoot(at + d * 30.0, d, 150.0, 10.0, b)
	return t > 6.5


class Fake extends Node2D:
	## Tiruan: dipukul sekali langsung pecah menjadi kejutan listrik kecil.
	var hidden_owner: Boss
	var _sprite: AnimatedSprite2D
	var _t := 0.0
	var _gone := false

	func setup(boss: Boss, at: Vector2) -> void:
		hidden_owner = boss
		position = at
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = boss.frames
		_sprite.centered = false
		_sprite.offset = boss.sprite.offset
		_sprite.play("idle_s")
		_sprite.modulate = Color(0.75, 1.0, 1.1, 0.82)
		add_child(_sprite)
		add_child(Hurtbox.create("robot", self, boss.body, Vector2(0, -20)))
		add_to_group("robot")

	func _process(delta: float) -> void:
		_t += delta
		if not _gone:
			_sprite.modulate.a = 0.74 + 0.12 * sin(_t * 18.0)

	func is_targetable() -> bool:
		return not _gone

	func aim_radius() -> float:
		return 20.0

	func threat() -> float:
		return 0.0

	func emp(_time: float) -> void:
		fade()

	func take_hit(_info: Dictionary) -> bool:
		if _gone:
			return false
		Fx.spawn("stun", global_position + Vector2(0, -30))
		Sound.play("setrum", -4.0)
		fade()
		return true

	func fade() -> void:
		if _gone:
			return
		_gone = true
		remove_from_group("robot")
		var t := create_tween()
		t.tween_property(_sprite, "modulate:a", 0.0, 0.35)
		t.tween_callback(queue_free)
