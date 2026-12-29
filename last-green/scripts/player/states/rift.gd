extends PlayerState
## Rift Step: melesat menembus musuh dengan jejak partikel hitam. Kebal sepanjang lesatan.

const SPEED := 620.0
const TIME := 0.19

var _t := 0.0
var _dir := Vector2.ZERO
var _puff := 0.0


func enter(_arg := {}) -> void:
	_t = 0.0
	_puff = 0.0
	var v := p.move_input()
	_dir = v.normalized() if v != Vector2.ZERO else p.dir_vector()
	p.face(_dir)
	p.play("dodge")
	p.invulnerable = TIME + 0.12
	Fx.spawn("abs_ubah", p.global_position + Vector2(0, -16), 0.0, false, Color.WHITE, 0.6)
	Sound.play("abs_rift")


func tick(delta: float) -> void:
	_t += delta
	_puff -= delta
	if _puff <= 0.0 and _t < TIME:
		_puff = 0.03
		Fx.spawn("abs_jejak", p.global_position + Vector2(0, -14))
	p.velocity = _dir * SPEED * (1.0 if _t < TIME else 0.18)
	if _t > TIME and p.take_press("attack"):
		p.change("rend")
		return
	if _t >= TIME + 0.08:
		p.change("move" if p.move_input() != Vector2.ZERO else "idle")
