extends RobotAttack
## THE GRAFTED: tiga modul cangkokan (bilah, meriam, spora) yang bergantian aktif. Warna matanya memberi tahu modul mana.
## Saat modul berganti ia berhenti dan rapuh.

enum Mod { BLADE, CANNON, SPORE }
const TINT := [Color(1.0, 0.3, 0.3), Color(1.0, 0.75, 0.2), Color(0.6, 1.0, 0.35)]

var mod := Mod.BLADE
var _clock := 0.0
var _swap := 0.0
var _n := 0
var _dir := Vector2.DOWN


func on_deploy() -> void:
	mod = Mod.BLADE
	_clock = 0.0
	_swap = 0.0


func passive(delta: float) -> void:
	if not r.hunting():
		return
	r._shader("eye", TINT[mod])
	_swap = maxf(_swap - delta, 0.0)
	_clock += delta
	if _clock > 6.5 and r.state_name() == "chase":
		_clock = 0.0
		mod = ((mod + 1) % 3) as Mod
		_swap = 1.3
		Sound.play_at("kelopak", r.global_position, 2.0)
		Fx.spawn("stun", r.global_position + Vector2(0, -30))
		r.change("recover", {"time": 1.3})


func hit_factor(_info: Dictionary) -> float:
	return 1.6 if _swap > 0.0 else 1.0


func keep_distance() -> float:
	return [30.0, 120.0, 70.0][mod]


func ready_to_attack(dist: float) -> bool:
	return r.senses.sees and dist < [62.0, 185.0, 105.0][mod]


func begin() -> void:
	committed = false
	_n = 0
	_dir = to_prey().normalized()
	r.face(_dir)
	r.play("windup", 1.0, true)
	match mod:
		Mod.BLADE:
			r.telegraph.cone(r.global_position, 62.0, deg_to_rad(60.0), _dir.angle(), 0.45)
			Sound.play_at("ayun_kuat", r.global_position, -3.0)
		Mod.CANNON:
			r.telegraph.line(r.global_position, 200.0, 10.0, _dir.angle(), 0.75)
			Sound.play_at("isi_tembak", r.global_position)
		Mod.SPORE:
			r.telegraph.circle(r.prey().global_position, 40.0, 0.8)
			Sound.play_at("desis", r.global_position)


func tick(t: float, delta: float) -> bool:
	r.stop_moving(delta)
	match mod:
		Mod.BLADE:
			# Dua tebasan; yang kedua mengikuti arah baru.
			if t > 0.45 and _n == 0:
				_n = 1
				_slash()
			if t > 0.8 and _n == 1:
				_n = 2
				_dir = to_prey().normalized()
				r.face(_dir)
				r.hitbox.deactivate()
				r.play("windup", 1.6, true)
				r.telegraph.cone(r.global_position, 62.0, deg_to_rad(60.0), _dir.angle(), 0.36)
			if t > 1.18 and _n == 2:
				_n = 3
				_slash()
			return t > 1.42
		Mod.CANNON:
			var i := int((t - 0.75) / 0.2)
			if t > 0.75 and i >= _n and _n < 3:
				_n += 1
				r.play("attack", 1.2, true)
				var d := _dir.rotated([0.0, 0.16, -0.16][_n - 1])
				world().shoot(r.global_position + d * 16.0, d, 250.0, r.data.damage * 0.7, r)
				Sound.play_at("tembak", r.global_position)
			return t > 1.6
		_:
			if t > 0.8 and _n == 0:
				_n = 1
				r.play("attack", 1.0, true)
				var at := r.telegraph.global_position
				blast(at, 40.0, 0.6, 90.0)
				SporeCloud.put(at, 42.0, 5.0)
			return t > 1.2


func _slash() -> void:
	r.play("attack", 1.3, true)
	r.velocity = _dir * 190.0
	strike(24.0, _dir * 28.0, 180.0)
	Fx.spawn("slash1", r.global_position + Vector2(0, -16) + _dir * 10.0, _dir.angle())
	Sound.play_at("ayun1", r.global_position)
