extends RobotState
## Yakin melihat pemain: berhenti sejenak dengan tanda "!" sebelum mengejar, supaya pemain sempat bereaksi.

var _t := 0.0


func enter(arg := {}) -> void:
	_t = 0.22 if arg.get("quick", false) else 0.5
	r.senses.awareness = 1.0
	r.face(r.senses.last_seen - r.global_position)
	r.show_emote("em_alert", 0.7)
	r.play("idle")
	Sound.play_at("waspada" if r.data.family == "helix" else "mutan_geram", r.global_position)
	Events.robot_alerted.emit(r)
	if r.near_player(260.0):
		Game.know(String(r.data.id))


func tick(delta: float) -> void:
	r.stop_moving(delta)
	_t -= delta
	if _t <= 0.0:
		r.change("chase")
