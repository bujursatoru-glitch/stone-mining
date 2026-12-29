extends RobotAttack
## Pulse Eater: memakan listrik. Lampu di sekitarnya padam, tenaga ABYSS dan baterai alat tersedot, dan ia pulih dari itu.
## Kelemahan: terlalu banyak sekaligus. EMP tidak melumpuhkannya biasa, melainkan membuatnya meluap dan terbuka lama.

const HUNGER := 150.0

var _bite := 0.0
var _dark: Array[Glow] = []
var _burst := false


func on_deploy() -> void:
	_bite = 0.4
	_dark.clear()


func passive(delta: float) -> void:
	_bite -= delta
	if _bite <= 0.0:
		_bite = 0.7
		for g: Glow in r.get_tree().get_nodes_in_group("cahaya"):
			if g.lit() and g.global_position.distance_to(r.global_position) < HUNGER:
				g.put_out(14.0)
				_dark.append(g)
				r.heal(4.0)
				if r.near_player(300.0):
					Sound.play_at("isap_daya", g.global_position, -4.0)
					Fx.spawn("zap", g.global_position)
				break
	if r.hunting() and r.near_player(96.0) and Game.has_abyss() and Game.energy > 0.0 and r.state_name() != "disabled":
		Game.energy = maxf(Game.energy - 5.5 * delta, 0.0)
		r.health = minf(r.health + 2.0 * delta, r.data.health)


func hit_factor(_info: Dictionary) -> float:
	return 2.0 if r.state_name() == "disabled" else 1.0


func keep_distance() -> float:
	return 52.0


func begin() -> void:
	committed = false
	_burst = false
	r.face(to_prey())
	r.play("windup", 1.0, true)
	r.telegraph.circle(r.global_position, 80.0, r.data.windup)
	Sound.play_at("isap_daya", r.global_position)


func tick(t: float, delta: float) -> bool:
	r.stop_moving(delta)
	if t < r.data.windup:
		return false
	if not _burst:
		_burst = true
		committed = true
		r.play("attack", 1.0, true)
		Fx.spawn("emp", r.global_position, 0.0, true, Color(1.0, 0.7, 0.75), 0.95)
		Sound.play_at("emp", r.global_position, -4.0)
		if blast(r.global_position, 80.0, 1.0, 170.0):
			Game.energy = maxf(Game.energy - 20.0, 0.0)
			Game.stamina = maxf(Game.stamina - 25.0, 0.0)
			Events.toast.emit(r.tr("ui.tersedot"), &"i_petir")
	return t > r.data.windup + r.data.active


func on_destroyed() -> void:
	for g in _dark:
		if is_instance_valid(g):
			g.relight()
	_dark.clear()
	Fx.spawn("emp", r.global_position, 0.0, true, Color.WHITE, 0.6)
