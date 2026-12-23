class_name Pekerja
extends Orang
## Pekerja yang terlihat di kebun pada jam kerja. Hasil kerjanya sendiri dihitung di Business.workers_day.

var grid: WorldGrid
var pos := Vector2.ZERO
var path := PackedVector2Array()
var spots: Array = []
var role := "kebun"
var _busy := 0.0


func _init(w: Dictionary, g: WorldGrid, at: Vector2) -> void:
	super(Db.workers.peran[w.peran].sprite)
	grid = g
	role = w.peran
	pos = at
	position = pos.round()


func tick(delta: float, near: bool) -> void:
	if _busy > 0.0:
		_busy -= delta
		if near: advance(delta, 6.0)
	elif not path.is_empty():
		var step := 56.0 * delta
		var to := path[0] - pos
		if to.length() <= step:
			pos = path[0]
			path.remove_at(0)
			if path.is_empty():
				_busy = randf_range(1.6, 3.4)
				set_anim({"panen": "harvest", "kebun": ["plant", "water"][randi() % 2]}.get(role, "idle"))
		else:
			pos += to.normalized() * step
			if near: face(to)
			set_anim("carry" if role == "panen" else "walk")
		if near: advance(delta, 7.0)
	elif not spots.is_empty():
		path = grid.path(pos, spots[randi() % spots.size()] + Vector2(20, 12))
		if path.is_empty():
			_busy = 2.0
	position = pos.round()
