extends PlayerState
## Berguling: kebal di bagian awal, bisa disambung ke serangan di ujungnya.

const SPEED := 262.0
const TIME := 0.42
const SAFE := 0.30

var _t := 0.0
var _dir := Vector2.ZERO


func enter(_arg := {}) -> void:
	_t = 0.0
	var v := p.move_input()
	_dir = v.normalized() if v != Vector2.ZERO else p.dir_vector()
	p.face(_dir)
	p.play("dodge")
	p.invulnerable = SAFE
	Sound.play("guling")
	Fx.spawn("dust", p.global_position)


func tick(delta: float) -> void:
	_t += delta
	var k := clampf(_t / TIME, 0.0, 1.0)
	p.velocity = _dir * SPEED * (1.0 - k * k * 0.75)
	if _t > TIME * 0.82 and p.take_press("attack"):
		p.change("attack")
		return
	if _t >= TIME + 0.05:
		p.change("move" if p.move_input() != Vector2.ZERO else "idle")
