extends RobotAttack
## Glassback: seluruh tubuhnya berlapis lempeng kaca. Selalu ada satu sisi yang retak dan berpendar, dan sisinya berpindah.
## Pukul di sisi yang berpendar: tiga pukulan ke sana memecahkan lempengnya dan ia terbuka beberapa detik.

const SHIFT := 4.2
const NEED := 3

var _side := 0  ## 0 depan, 1 kanan, 2 belakang, 3 kiri, menurut arah hadapnya
var _clock := SHIFT
var _cracks := 0
var _open := 0.0
var _told := false
var _done := false
var _dir := Vector2.DOWN
var _mark: Crack


func on_deploy() -> void:
	_side = 2
	_clock = SHIFT
	_cracks = 0
	_open = 0.0
	if _mark == null:
		_mark = Crack.new()
		r.add_child(_mark)
	_mark.visible = true


func passive(delta: float) -> void:
	_open = maxf(_open - delta, 0.0)
	_clock -= delta
	if _clock <= 0.0 and r.state_name() != "attack" and _open <= 0.0:
		_clock = SHIFT
		_side = (_side + (1 if randf() < 0.6 else 2)) % 4
		if r.near_player(260.0):
			Sound.play_at("kaca_geser", r.global_position, -6.0)
	_mark.position = weak_dir() * (r.data.body_radius + 5.0) + Vector2(0, -20)
	_mark.open = _open > 0.0


func weak_dir() -> Vector2:
	return r.look_dir().rotated(_side * PI / 2.0)


func hit_factor(info: Dictionary) -> float:
	if _open > 0.0 or r.state_name() == "disabled":
		return 1.8
	var v: Vector2 = info.from - r.global_position
	if absf(angle_difference(v.angle(), weak_dir().angle())) < deg_to_rad(62.0):
		return 1.5
	return 0.24 if info.get("heavy", false) else 0.14


func on_hit(info: Dictionary) -> void:
	var v: Vector2 = info.from - r.global_position
	if _open > 0.0 or r.dead:
		return
	if absf(angle_difference(v.angle(), weak_dir().angle())) < deg_to_rad(62.0):
		_cracks += 2 if info.get("heavy", false) else 1
		Sound.play_at("kaca_retak", r.global_position)
		if _cracks >= NEED:
			_cracks = 0
			_open = 5.0
			Fx.spawn("hit_big", r.global_position + Vector2(0, -24))
			Events.shake.emit(0.35)
			if r.health > 0.0:
				r.change("disabled", {"time": 1.8})
	elif not _told:
		_told = true
		Events.toast.emit(r.tr("ui.sisi_retak"), &"i_perisai")


func begin() -> void:
	committed = false
	_done = false
	_dir = to_prey().normalized()
	r.face(_dir)
	r.play("windup", 1.0, true)
	r.telegraph.cone(r.global_position, 78.0, deg_to_rad(50.0), _dir.angle(), r.data.windup)
	Sound.play_at("mutan_geram", r.global_position)


func tick(t: float, delta: float) -> bool:
	r.stop_moving(delta)
	if t < r.data.windup:
		return false
	if not _done:
		_done = true
		committed = true
		r.play("attack", 1.0, true)
		strike(30.0, _dir * 34.0, 240.0, 1.0, true)
		Fx.spawn("slam", r.global_position + _dir * 36.0, 0.0, true, Color.WHITE, 0.85)
		Sound.play_at("kaca_retak", r.global_position, 2.0)
		Events.shake.emit(0.3)
		for i in 5:  # pecahan yang terlontar; celahnya di antara serpihan
			var d := _dir.rotated(deg_to_rad(-60.0 + 30.0 * i))
			world().shoot(r.global_position + d * 26.0, d, 150.0, r.data.damage * 0.45, r)
	return t > r.data.windup + r.data.active


func on_destroyed() -> void:
	_mark.visible = false
	Sound.play_at("kaca_retak", r.global_position, 3.0)


class Crack extends Node2D:
	## Pendar jingga di sisi yang retak.
	var open := false

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var k := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.009)
		var c := Color(1.0, 0.78, 0.3) if not open else Color(1.0, 0.35, 0.3)
		var s := 5.0 if not open else 8.0
		draw_colored_polygon(PackedVector2Array([Vector2(0, -s - 1), Vector2(s + 1, 0), Vector2(0, s + 1), Vector2(-s - 1, 0)]), Color(0.08, 0.05, 0.08, 0.9))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -s), Vector2(s, 0), Vector2(0, s), Vector2(-s, 0)]), Color(c, k))
