extends PlayerState
## Terpental sebentar setelah kena serangan.

var _t := 0.0


func enter(arg := {}) -> void:
	_t = 0.30
	var from: Vector2 = arg.get("from", p.global_position + p.dir_vector())
	var away := (p.global_position - from).normalized()
	p.face(-away)
	p.velocity = away * float(arg.get("knockback", 140.0))
	p.play("hurt")
	p.invulnerable = 0.95


func tick(delta: float) -> void:
	_t -= delta
	p.accelerate(Vector2.ZERO, delta * 0.6)
	if _t < 0.12 and p.take_press("dodge") and (AbyssActions.rift(p) if p.abyss.on else PlayerActions.dodge(p)):
		return
	if _t <= 0.0:
		p.change("idle")
