extends PlayerState
## ABYSS memegang badan Sam. Singkat (Override gagal) atau sampai tumbang (Blackout): menyerang apa pun yang terdekat, teman sekalipun.

const BLACKOUT_TIME := 6.0

var _left := 0.0
var _blackout := false
var _swing := 0.0
var _n := 0
var _hurt_friend := false
var _path := PackedVector2Array()
var _again := 0.0


func enter(arg := {}) -> void:
	_blackout = arg.get("blackout", false)
	_left = BLACKOUT_TIME if _blackout else float(arg.get("time", 1.4))
	_swing = 0.2
	_hurt_friend = false
	_path.clear()
	_again = 0.0
	p.abyss.put(true)
	p.play("roar", 1.4)
	Fx.spawn("abs_ubah", p.global_position + Vector2(0, -20), 0.0, false, Color.WHITE, 1.3)
	Sound.play("abs_ledak", -3.0)
	Events.shake.emit(0.5)
	Events.flash.emit(Color(0.6, 0.0, 0.05, 0.5))
	if _blackout:
		Events.darken.emit(0.55, BLACKOUT_TIME)
		Events.toast.emit(tr("ui.blackout"), &"i_abyss")
		p.make_noise(p.global_position, 300.0, &"pukul")


func exit() -> void:
	p.hitbox.deactivate()


func tick(delta: float) -> void:
	_left -= delta
	_swing -= delta
	_again -= delta
	if _blackout:
		p.invulnerable = maxf(p.invulnerable, 0.1)
	if _left <= 0.0:
		if _blackout:
			_collapse()
		else:
			p.change("idle")
		return
	if _swing > 0.0:
		p.accelerate(Vector2.ZERO, delta)
		if p.hitbox.active and p.sprite.frame >= 5:
			p.hitbox.deactivate()
		return
	p.hitbox.deactivate()
	var prey := _prey()
	if prey == null:
		p.accelerate(Vector2.from_angle(_left * 2.4) * 60.0, delta)
		p.face(p.velocity)
		p.play("walk", 1.2, false)
		return
	var to := prey.global_position - p.global_position
	if to.length() < 52.0:
		_claw(prey, to)
		return
	if _again <= 0.0:
		_again = 0.3
		_path = PackedVector2Array([prey.global_position]) if Router.world.level.grid.clear_line(p.global_position, prey.global_position) else Router.world.level.grid.path(p.global_position, prey.global_position)
	while _path.size() > 1 and p.global_position.distance_to(_path[0]) < 9.0:
		_path.remove_at(0)
	var aim := _path[0] if not _path.is_empty() else prey.global_position
	p.accelerate((aim - p.global_position).normalized() * Player.RUN * 1.45, delta)
	p.face(p.velocity)
	p.play("run", 1.2, false)


func _claw(prey: Node2D, to: Vector2) -> void:
	p.face(to)
	_n = (_n + 1) % 3
	_swing = 0.42
	p.play("attack%d" % (_n + 1), 1.15)
	var d := p.dir_vector()
	p.velocity = d * 120.0
	Fx.spawn("abs_slash%d" % (1 + _n % 2), p.global_position + Vector2(0, -16) + d * 6.0, d.angle())
	Sound.play("abs_sabet%d" % (1 + _n % 2))
	p.hitbox.set_circle(36.0, d * 28.0 + Vector2(0, -13))
	p.hitbox.activate({"damage": p.abyss.damage() * 1.25, "stun": 0.25, "knockback": 180.0, "from": p.global_position, "heavy": true, "source": p, "abyss": true})
	if prey is Companion:
		(prey as Companion).struck(p.global_position)
		_hurt_friend = true


## Musuh lebih dulu; bila tidak ada, siapa pun yang berdiri di dekatnya.
func _prey() -> Node2D:
	var best: Node2D = null
	var best_d := 330.0 if _blackout else 150.0
	for r in AbyssActions.foes(p):
		if r.global_position.distance_to(p.global_position) < best_d:
			best_d = r.global_position.distance_to(p.global_position)
			best = r
	if best == null and _blackout and not _hurt_friend and is_instance_valid(Router.world.companion):
		var c := Router.world.companion
		if c.global_position.distance_to(p.global_position) < 260.0:
			best = c
	return best


## Tumbang setelah Blackout: Sam sadar dengan tubuh kosong. Akibatnya nyata tetapi permainan berjalan terus.
func _collapse() -> void:
	p.abyss.put(false)
	p.invulnerable = 2.5
	Game.stats.blackout += 1
	Game.set_flag(&"pernah_blackout")
	if _hurt_friend:
		Game.set_flag(&"melukai_teman")
	Game.energy = 0.0
	Game.health = clampf(Game.health * 0.45, 12.0, 45.0)
	Game.hunger = maxf(Game.hunger - 14.0, 8.0)
	Game.thirst = maxf(Game.thirst - 14.0, 8.0)
	Game.effects["mual"] = 50.0
	Game.instability = 34.0
	Events.abyss_stage.emit(Game.stage(), 4)
	Events.stats_changed.emit()
	Events.darken.emit(1.0, 1.1)
	if Router.world.boss == null:  # yang tersisa kehilangan jejak supaya pemain sempat bangun
		for id: String in Router.world.robots.active:
			var r: Robot = Router.world.robots.active[id]
			if not r.dead and r.hunting():
				r.senses.reset()
				r.change("return")
	Events.toast.emit(tr("ui.blackout_sadar"), &"i_abyss")
	p.change("shift", {"beast": false, "forced": true})
	p.play("exhaust")
