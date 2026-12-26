extends RobotState
## Pemulihan setelah menyerang. Ini celah bagi pemain.

var _t := 0.0


func enter(arg := {}) -> void:
	_t = arg.get("time", r.data.recover)
	r.play("idle", 0.6)


func tick(delta: float) -> void:
	r.stop_moving(delta)
	_t -= delta
	if _t <= 0.0:
		r.change("chase")
