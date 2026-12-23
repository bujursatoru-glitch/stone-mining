class_name Pemain
extends Orang
## Gerak pemain: jalan, lari, kendaraan, dan ketuk untuk berjalan.

signal sampai

const HALF := Vector2(7, 4)

var grid: WorldGrid
var sim: Sim
var pos := Vector2.ZERO
var path := PackedVector2Array()
var busy := 0.0                   ## detik tersisa animasi kerja
var half := HALF
var speed_now := 0.0
var bob := 0.0
var _step := 0.0
var _stuck := 0.0


func _init() -> void:
	super("petani")


func setup(g: WorldGrid, a: Sim) -> void:
	grid = g
	sim = a
	vehicle = a.s.active_vehicle
	half = _half()
	pos = g.unstuck(a.s.player_pos, half)
	position = pos.round()


func _half() -> Vector2:
	if vehicle == "":
		return HALF
	var b: Array = Db.get_def("vehicle", vehicle).badan
	return Vector2(b[0], b[1]) * 0.62


## Kembali pesan kalau tidak bisa.
func mount(id: String) -> String:
	var why := sim.set_vehicle(id)
	if why == "":
		vehicle = id
		half = _half()
		pos = grid.unstuck(pos, half)
		path.clear()
	return why


func go_to(p: Vector2) -> bool:
	path = grid.path(pos, p)
	_stuck = 0.0
	return not path.is_empty()


func stop() -> void:
	path.clear()


func play_action(a: String, secs: float) -> void:
	set_anim(a)
	busy = secs
	path.clear()


func tick(delta: float, wish: Vector2, run: bool) -> void:
	if busy > 0.0:
		busy -= delta
		advance(delta, Art.frames("petani/%s/%s" % [anim, dir]) / 0.5)
		if busy <= 0.0:
			set_anim("idle")
		speed_now = 0.0
		return
	var auto := false
	if wish.length() > 0.12:
		path.clear()
	elif not path.is_empty():
		var to := path[0] - pos
		if to.length() < maxf(5.0, speed_now * delta * 1.2):
			path.remove_at(0)
			if path.is_empty():
				sampai.emit()
			else:
				to = path[0] - pos
		wish = to.normalized() if not path.is_empty() else Vector2.ZERO
		run = true
		auto = true
	var road := grid.on_road(pos)
	var top: float
	if vehicle != "":
		top = sim.vehicle_speed(road)
	else:
		top = Db.bal.pemain.kecepatan_lari if run else Db.bal.pemain.kecepatan
		top *= 1.06 if road else 1.0
	var goal := top * minf(1.0, wish.length())
	speed_now = move_toward(speed_now, goal, delta * (900.0 if vehicle == "" else 420.0))
	if wish.length() > 0.12:
		face(wish)
		var before := pos
		pos = grid.slide(pos, half, wish.normalized() * speed_now * delta)
		var moved := pos.distance_to(before)
		if vehicle != "":
			sim.drive(moved)
		if auto:
			_stuck = _stuck + delta if moved < speed_now * delta * 0.25 else 0.0
			if _stuck > 0.5:
				path.clear()
				_stuck = 0.0
				sampai.emit()
		_step += moved
		if vehicle == "" and _step > 26.0:
			_step = 0.0
			Sfx.play("langkah", 0.35, 0.15)
		set_anim("run" if speed_now > Db.bal.pemain.kecepatan * 1.15 and vehicle == "" else "walk")
		advance(delta, clampf(speed_now / 13.0, 6.0, 14.0))
	else:
		speed_now = 0.0
		set_anim("idle")
		advance(delta, 1.6)
	if vehicle != "":
		bob += delta * (speed_now * 0.12 + 6.0)
		body.position.y = -absf(sin(bob)) * (1.0 if speed_now > 10.0 else 0.35)
	else:
		body.position.y = 0.0
	sim.s.player_pos = pos
