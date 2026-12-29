class_name RobotSenses
extends Node2D
## Mata dan telinga robot. Menggambar kerucut pandang supaya pemain bisa membaca ke mana robot melihat.

const RAYS := 11

var r: Robot
var awareness := 0.0
var last_seen := Vector2.INF
var sees := false
var since_seen := 99.0
var last_vel := Vector2.ZERO
var _look := PI / 2.0
var _tick := 0.0
var _cone := PackedVector2Array()


func _ready() -> void:
	z_index = -7
	show_behind_parent = true


func reset() -> void:
	awareness = 0.0
	last_seen = Vector2.INF
	sees = false
	since_seen = 99.0
	last_vel = Vector2.ZERO
	_look = r.look_dir().angle()


## Dugaan letak pemain dari yang terakhir terlihat. Robot tidak pernah membaca posisi asli pemain yang tidak ia lihat.
func guess() -> Vector2:
	return last_seen + last_vel * minf(since_seen, 0.6)


func see_now() -> bool:
	var p := r.prey()
	if p == null or Game.health <= 0.0:
		return false
	var to := p.global_position - r.global_position
	var reach := r.data.sight_range * Game.enemy_sense_factor() * Weather.sight_factor()
	if Router.world.level.night > 0.5:  # gelap menyulitkan kamera mesin, tidak bagi mutan
		reach *= 0.85 if r.data.family == "helix" else 1.08
	if p.abyss.on:  # wujud ABYSS besar dan mencolok
		reach *= 1.15
	if r.hunting():
		reach *= 1.5
	var d := to.length()
	if d > reach:
		return false
	if not r.hunting() and d > 26.0 and absf(angle_difference(to.angle(), _look)) > deg_to_rad(r.data.sight_angle * 0.5):
		return false
	var q := PhysicsRayQueryParameters2D.create(r.global_position + Vector2(0, -6), p.global_position + Vector2(0, -6), 64)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func tick(delta: float) -> void:
	_look = rotate_toward(_look, r.look_dir().angle(), delta * 4.5)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.1
		sees = see_now()
		if Settings.effects() > Settings.Graphics.LOW or r.near_player(230.0):
			_scan()
		else:
			_cone.clear()
		queue_redraw()
	if sees:
		since_seen = 0.0
		var p := r.prey()
		last_seen = p.global_position
		last_vel = p.velocity
		var d := r.global_position.distance_to(last_seen)
		if r.veiled:
			awareness = 0.0
			return
		var speed := lerpf(2.6, 0.75, clampf(d / r.data.sight_range, 0.0, 1.0)) * Game.enemy_sense_factor()
		if p.velocity.length() < 90.0:
			speed *= 0.75
		awareness = minf(awareness + delta * speed / r.data.notice_time, 1.0)
	else:
		since_seen += delta
		if not r.hunting():
			awareness = maxf(awareness - delta * 0.28, 0.0)


func _scan() -> void:
	_cone.clear()
	if r.veiled or r.hunting() or r.state_name() == "disabled" or not r.near_player(330.0):
		return
	var reach := r.data.sight_range * Game.enemy_sense_factor() * Weather.sight_factor()
	var half := deg_to_rad(r.data.sight_angle * 0.5)
	var from := r.global_position
	var space := get_world_2d().direct_space_state
	_cone.append(Vector2.ZERO)
	var n := RAYS if Settings.effects() > Settings.Graphics.LOW else 6
	for i in n:
		var v := Vector2.from_angle(_look + lerpf(-half, half, float(i) / (n - 1))) * reach
		var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(from + Vector2(0, -6), from + v, 64))
		_cone.append(hit.position - from if not hit.is_empty() else v)


func _draw() -> void:
	if _cone.size() < 3:
		return
	var c := (Color(0.36, 0.88, 0.86) if r.data.family == "helix" else Color(0.72, 0.9, 0.42)).lerp(Color(1.0, 0.68, 0.22), clampf(awareness * 1.6, 0.0, 1.0))
	var colors := PackedColorArray()
	colors.append(Color(c, 0.34))
	for i in _cone.size() - 1:
		colors.append(Color(c, 0.05))
	# Kipas segitiga langsung, tanpa triangulasi: kerucut yang terjepit tembok bisa saling memotong.
	var idx := PackedInt32Array()
	for i in range(1, _cone.size() - 1):
		idx.append_array([0, i, i + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, _cone, colors)
	draw_line(_cone[0], _cone[1], Color(c, 0.28))
	draw_line(_cone[0], _cone[_cone.size() - 1], Color(c, 0.28))
