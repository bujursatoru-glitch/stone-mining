extends RobotAttack
## Briar Matriarch: berakar di sarangnya. Kebal selama tiga sarang masih hidup; hancurkan sarang untuk membuka kelopaknya.

var nests: Array[Anchor] = []
var _spots: Array[Vector2] = []
var _n := 0
var _hatch := 6.0
var _sweep := false


func on_deploy() -> void:
	_clear()
	_hatch = 6.0
	for i in 3:
		var a := PI / 2.0 + TAU / 3.0 * (i + 0.5)
		var at := world().level.grid.path(r.global_position, r.global_position + Vector2(cos(a) * 104.0, sin(a) * 74.0))
		var nest := Anchor.put("sarang", at[at.size() - 1] if at.size() > 0 else r.global_position, 34.0)
		nest.broken.connect(_on_broken)
		nests.append(nest)


func _clear() -> void:
	for n in Anchor.living(nests):
		n.queue_free()
	nests.clear()


func alive() -> int:
	return Anchor.living(nests).size()


func _on_broken() -> void:
	r.senses.awareness = 1.0
	if alive() == 0 and not r.dead:
		Sound.play_at("mutan_sakit", r.global_position, 3.0)
		r.change("disabled", {"time": 2.6})


func hit_factor(_info: Dictionary) -> float:
	return 0.08 if alive() > 0 else 1.2


func chase(delta: float, _dist: float) -> bool:
	r.stop_moving(delta)
	r.play("idle")
	return true


func passive(delta: float) -> void:
	if not r.hunting() or alive() == 0:
		return
	_hatch -= delta
	if _hatch <= 0.0:
		_hatch = 11.0 - 1.5 * Game.difficulty
		var brood := 0
		for o: Robot in world().robots.active.values():
			brood += 1 if o.data.id == &"sporeling" and not o.dead else 0
		if brood < 2 + Game.difficulty:
			var from: Anchor = Anchor.living(nests).pick_random()
			world().robots.summon("sporeling", from.global_position + Vector2(0, 16), "bala:tetas:%d" % Time.get_ticks_msec())


func begin() -> void:
	committed = true
	_n = 0
	_spots.clear()
	_sweep = to_prey().length() < 62.0
	r.play("windup", 1.0, true)
	Sound.play_at("akar", r.global_position)
	if _sweep:
		r.telegraph.circle(r.global_position, 66.0, r.data.windup)


func tick(t: float, _delta: float) -> bool:
	if _sweep:
		if t >= r.data.windup and _n == 0:
			_n = 1
			r.play("attack", 1.0, true)
			blast(r.global_position, 66.0, 1.0, 260.0, true)
			Fx.spawn("shock", r.global_position, 0.0, true, Color(0.7, 1.0, 0.5), 0.6)
			Events.shake.emit(0.3)
		return t > r.data.windup + 0.5
	# Tiga duri akar beruntun mengikuti langkah pemain.
	var i := int(t / 0.5)
	if i > _n and _n < 3:
		var at := r.telegraph.global_position
		blast(at, 24.0, 0.8, 120.0)
		Fx.spawn("akar", at)
		Sound.play_at("akar", at, -5.0)
		_n = i
		r.play("attack", 1.0, true)
	if _spots.size() <= i and i < 3:
		_spots.append(r.prey().global_position)
		r.telegraph.circle(_spots[i], 24.0, 0.48)
	return i >= 3


func on_destroyed() -> void:
	_clear()
	SporeCloud.put(r.global_position, 60.0, 5.0)
