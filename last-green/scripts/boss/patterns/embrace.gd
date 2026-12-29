extends BossPattern
## Pelukan: ia menarik segalanya ke arahnya lalu menutup lengan. Lari menjauh, melesat dengan Rift Step, atau menghindar tepat saat lengannya menutup.

const PULL := 1.5

var _hit := false


func enter() -> void:
	_hit = false
	b.play("windup", 0.6, true)
	b.telegraph.circle(b.global_position, 92.0, PULL)
	Sound.play("inang_raung", -2.0)


func tick(t: float, delta: float) -> bool:
	var p := b.prey()
	var to := b.global_position - p.global_position
	if t < PULL:
		if p.state_name() not in ["dodge", "rift"] and to.length() > 60.0:
			p.move_and_collide(to.normalized() * 78.0 * delta)
		return false
	if not _hit:
		_hit = true
		b.play("attack", 1.0, true)
		b.blast(b.global_position, 92.0, 24.0, 330.0, true)
		Fx.spawn("abs_ledak", b.global_position, 0.0, true)
		Sound.play("bos_hentak")
		Events.shake.emit(0.8)
	return t > PULL + 1.1
