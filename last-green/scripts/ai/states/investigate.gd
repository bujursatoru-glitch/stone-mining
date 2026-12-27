extends RobotState
## Curiga: mendatangi sumber suara atau tempat terakhir pemain terlihat, lalu menoleh ke sekitar.

var _goal := Vector2.ZERO
var _look := 0.0
var _turn := 0.0
var _pause := 0.0
var _reach := 0.0  ## sisa waktu berjalan sebelum menyerah mendatangi titik itu


func enter(arg := {}) -> void:
	_goal = arg.get("at", r.global_position)
	_look = 2.6
	_reach = 9.0
	_turn = 0.0
	_pause = 0.35
	r.face(_goal - r.global_position)
	r.show_emote("em_tanya")
	if arg.get("lost", false):
		_pause = 0.0


func tick(delta: float) -> void:
	if r.senses.awareness >= 1.0 and r.senses.sees:
		r.change("alert")
		return
	if _pause > 0.0:
		_pause -= delta
		r.stop_moving(delta)
		r.play("idle")
		return
	if _reach > 0.0 and not r.go_to(_goal, r.data.patrol_speed * 1.45, delta, 14.0):
		_reach -= delta
		r.play("move")
		return
	_reach = 0.0
	_look -= delta
	_turn -= delta
	if _turn <= 0.0:
		_turn = 0.65
		r.facing = posmod(r.facing + 2, 8)
	r.play("idle")
	if _look <= 0.0:
		r.change("return")
