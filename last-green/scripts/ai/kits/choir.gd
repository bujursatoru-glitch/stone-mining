extends RobotAttack
## CHOIR ENGINE: paduan suara mesin yang mengendalikan drone. Kebal selama relainya menyala; hancurkan ketiga relai (EMP juga bisa)
## dan koordinasinya putus.

var relays: Array[Anchor] = []
var _call := 3.0
var _ring := 0.0
var _hit := false


func on_deploy() -> void:
	_clear()
	_call = 3.0
	for i in 3:
		var a := PI / 6.0 + TAU / 3.0 * i
		var at := world().level.grid.path(r.global_position, r.global_position + Vector2(cos(a) * 118.0, sin(a) * 84.0))
		var n := Anchor.put("relai", at[at.size() - 1] if at.size() > 0 else r.global_position, 26.0)
		n.broken.connect(_on_broken)
		relays.append(n)


func _clear() -> void:
	for n in Anchor.living(relays):
		n.queue_free()
	relays.clear()


func alive() -> int:
	return Anchor.living(relays).size()


func _on_broken() -> void:
	if alive() == 0 and not r.dead:
		for o: Robot in world().robots.active.values():
			if o.data.id == &"drone" and not o.dead:
				o.emp(3.5)
		r.change("disabled", {"time": 3.2})


func hit_factor(_info: Dictionary) -> float:
	return 0.06 if alive() > 0 else 1.2


func keep_distance() -> float:
	return 96.0


func passive(delta: float) -> void:
	if not r.hunting() or alive() == 0:
		return
	_call -= delta
	if _call <= 0.0:
		_call = 9.0 - Game.difficulty
		var n := 0
		for o: Robot in world().robots.active.values():
			n += 1 if o.data.id == &"drone" and not o.dead else 0
		if n < 2 + mini(Game.difficulty, 2):
			var a := randf() * TAU
			var at := r.global_position + Vector2(cos(a), sin(a)) * 60.0
			if world().level.grid.is_free(at):
				world().robots.summon("drone", at, "bala:paduan:%d" % Time.get_ticks_msec())
				Fx.spawn("ping", at, 0.0, true)
		Sound.play_at("paduan", r.global_position)


func begin() -> void:
	committed = true
	_hit = false
	r.play("windup", 1.0, true)
	r.telegraph.circle(r.prey().global_position, 46.0, r.data.windup)
	Sound.play_at("paduan", r.global_position, 2.0)


func tick(t: float, delta: float) -> bool:
	r.stop_moving(delta)
	if t < r.data.windup:
		return false
	if not _hit:
		_hit = true
		r.play("attack", 1.0, true)
		var at := r.telegraph.global_position
		blast(at, 46.0, 1.0, 160.0, true)
		Fx.spawn("emp", at, 0.0, true, Color(1.0, 0.5, 0.6), 0.6)
		Sound.play_at("setrum", at)
		Events.shake.emit(0.3)
	return t > r.data.windup + 0.4


func on_destroyed() -> void:
	_clear()
