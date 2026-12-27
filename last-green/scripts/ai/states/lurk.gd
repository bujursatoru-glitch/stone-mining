extends RobotState
## Mengintai: diam menyamar atau menunggu di langit-langit. Isyaratnya (suara, daun bergerak, bayangan) diatur kit masing-masing.


func enter(_arg := {}) -> void:
	r.veiled = true
	r.velocity = Vector2.ZERO
	r.senses.awareness = 0.0
	r.play("hide")


func exit() -> void:
	r.veiled = false


func tick(delta: float) -> void:
	r.stop_moving(delta)
