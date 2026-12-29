extends PlayerState
## Hook Lash: sulur menyambar sasaran sejauh 180 piksel. Musuh ringan ditarik, musuh lumpuh dilempar ke kawannya,
## yang berat justru menarik Sam mendekat; barang ikut tersapu; titik kait membawa Sam menyeberang.
## Versi "sebagian" (wujud manusia) lebih pendek dan hanya memakai satu lengan.

const REACH := 180.0

var _partial := false
var _done := false
var _pull_to := Vector2.INF
var _time := 0.0


func enter(arg := {}) -> void:
	_partial = arg.get("partial", false)
	_done = false
	_pull_to = Vector2.INF
	_time = 0.0
	var hook := p.abyss.anchor()
	if hook == null:
		PlayerActions.aim_assist(p, REACH * (0.72 if _partial else 1.0))
	else:
		p.face(hook.global_position - p.global_position)
	p.velocity *= 0.2
	p.play("partial" if _partial else "lash")
	Sound.play("abs_cambuk")


func exit() -> void:
	p.set_collision_mask_value(1, true)


func tick(delta: float) -> void:
	_time += delta
	if _pull_to.is_finite():
		var to := _pull_to - p.global_position
		p.velocity = to.normalized() * 560.0
		if to.length() < 14.0 or _time > 0.75:
			if p.get_collision_mask_value(1) == false:
				p.global_position = _pull_to
			_pull_to = Vector2.INF
			p.velocity *= 0.25
			Fx.spawn("dust", p.global_position)
			p.change("idle")
		return
	p.accelerate(Vector2.ZERO, delta)
	if p.sprite.frame >= (1 if _partial else 2) and not _done:
		_done = true
		_strike()
	if not p.sprite.is_playing() or _time > 1.0:
		p.change("move" if p.move_input() != Vector2.ZERO else "idle")


func _strike() -> void:
	var d := p.dir_vector()
	var reach := REACH * (0.72 if _partial else 1.0)
	p.make_noise(p.global_position, 120.0, &"pukul")
	var hook := p.abyss.anchor()
	if hook:
		Tendril.shoot(p, hook.global_position + Vector2(0, -28), null, 0.5)
		_pull_to = hook.global_position + hook.landing
		_time = 0.0
		p.invulnerable = 0.5
		p.set_collision_mask_value(1, false)
		return
	var foe := _target(d, reach)
	if foe == null:
		Tendril.shoot(p, p.global_position + d * reach + Vector2(0, -10))
		_sweep_items(p.global_position + d * reach * 0.6, reach * 0.6)
		return
	Tendril.shoot(p, foe.global_position, foe, 0.45)
	Fx.spawn("abs_kena", foe.global_position + Vector2(0, -20))
	Sound.play("abs_kena")
	Fx.hit_stop(0.05)
	Events.shake.emit(0.2)
	var hit := {"damage": p.abyss.damage() * (0.5 if _partial else 0.7), "stun": 0.2, "knockback": 0.0, "from": p.global_position, "heavy": false, "source": p, "abyss": true}
	var r := foe as Robot
	if r and r.state_name() == "disabled" and not r.data.elite:
		_throw(r, d)
		return
	if r == null or r.data.elite or r.data.knockback_resist > 0.55:
		foe.take_hit(hit)
		_pull_to = foe.global_position - (foe.global_position - p.global_position).normalized() * (foe.aim_radius() + 24.0)
		_time = 0.0
		p.invulnerable = maxf(p.invulnerable, 0.3)
		return
	if r.take_hit(hit) and not r.dead:
		var gap := r.global_position.distance_to(p.global_position)
		r.knock = (p.global_position - r.global_position).normalized() * sqrt(maxf(gap - 34.0, 0.0) * 1000.0)  # berhenti tepat di depan Sam (rem 500 piksel/dtk2)
		r.change("disabled", {"time": 0.75 if _partial else 1.0})
	_sweep_items(r.global_position, 40.0)


## Musuh lumpuh dijadikan peluru: terlempar ke depan dan menghantam yang lain di jalurnya.
func _throw(r: Robot, d: Vector2) -> void:
	var at := r.global_position
	r.take_hit({"damage": p.abyss.damage(), "stun": 0.0, "knockback": 0.0, "from": p.global_position, "heavy": true, "source": p, "abyss": true})
	r.knock = d * 520.0
	Fx.spawn("abs_thrust", at + Vector2(0, -12), d.angle())
	Sound.play("abs_sabet2", 3.0)
	for o in AbyssActions.foes(p):
		if o == r:
			continue
		var v := o.global_position - at
		if v.dot(d) > -10.0 and v.dot(d) < 170.0 and absf(v.dot(d.orthogonal())) < 34.0:
			o.take_hit({"damage": p.abyss.damage() * 0.9, "stun": 0.6, "knockback": 220.0, "from": at, "heavy": true, "source": p, "abyss": true})


func _target(d: Vector2, reach: float) -> Node2D:
	var best: Node2D = null
	var best_d := reach
	for r in AbyssActions.foes(p):
		var to := r.global_position - p.global_position
		var gap: float = to.length() - r.aim_radius()
		if gap < best_d and to.normalized().dot(d) > 0.8:
			if Router.world.level.grid.clear_line(p.global_position, r.global_position) or gap < 60.0:
				best_d = gap
				best = r
	return best


func _sweep_items(at: Vector2, radius: float) -> void:
	for n in p.get_parent().get_children():
		if n is Pickup and n.global_position.distance_to(at) < radius:
			(n as Pickup).yank(p)
