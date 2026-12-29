extends RobotState
## Memanggil kawan: berhenti dan berteriak. Pukulan apa pun memutusnya, jadi ini juga kesempatan bagi pemain.

const TIME := 1.05
const REACH := 430.0

var _t := 0.0


func enter(_arg := {}) -> void:
	_t = 0.0
	r.velocity *= 0.2
	r.face(r.senses.last_seen - r.global_position)
	r.show_emote("em_panggil", TIME)
	r.play("windup", 0.8, true)
	Sound.play_at("sirene" if r.data.family == "helix" else "lolong", r.global_position, -4.0)


func tick(delta: float) -> void:
	_t += delta
	r.stop_moving(delta)
	if _t < TIME:
		return
	Fx.spawn("ping", r.global_position, 0.0, true)
	Router.world.robots.rally(r, REACH)
	r.change("chase")
