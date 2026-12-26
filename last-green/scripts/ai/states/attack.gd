extends RobotState
## Menjalankan RobotAttack milik jenis ini sampai selesai.

var _t := 0.0


func enter(_arg := {}) -> void:
	_t = 0.0
	r.attack_kit.begin()


func exit() -> void:
	r.attack_kit.cancel()


func tick(delta: float) -> void:
	_t += delta
	if r.attack_kit.tick(_t, delta):
		r.change("recover")
