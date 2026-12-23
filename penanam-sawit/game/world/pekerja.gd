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
	super(sprite_of(w))
	grid = g
	role = w.peran
	pos = at
	position = pos.round()


## Setiap pekerja punya wajah tetap menurut namanya, dibatasi sprite yang bisa melakukan tugasnya.
static func sprite_of(w: Dictionary) -> String:
	var n := absi(str(w.nama).hash())
	match w.peran:
		"kebun": return "pekerja_c"
		"panen", "angkut": return ["pekerja_a", "pekerja_b"][n % 2]
		"mekanik": return "pekerja_a"
		"admin": return "warga_a"
	return "pekerja_b"


func tick(delta: float, near: bool) -> void:
	if _busy > 0.0:
		_busy -= delta
		if near: advance(delta)
	elif not path.is_empty():
		var step := 50.0 * delta
		var to := path[0] - pos
		if to.length() <= step:
			pos = path[0]
			path.remove_at(0)
			if path.is_empty():
				_busy = randf_range(2.4, 5.0)
				var a: String = {"panen": "panen", "kebun": ["sabit", "pupuk", "semprot"][randi() % 3], "angkut": "ambil", "mekanik": "diam"}.get(role, "diam")
				set_anim(a if Art.has("%s/%s/d/0" % [who, a]) else "diam")
				tuju = [2, 6][randi() % 2]
				hadap = tuju
		else:
			pos += to.normalized() * step
			if near: face(to)
			var w := "bawa" if role in ["panen", "angkut"] and Art.has(who + "/bawa/d/0") else ("dorong" if role == "angkut" and Art.has(who + "/dorong/d/0") else "jalan")
			set_anim(w)
		if near and _busy <= 0.0: advance_walk(delta, step)
	elif not spots.is_empty():
		path = grid.path(pos, spots[randi() % spots.size()] + Vector2(24, 12))
		if path.is_empty():
			_busy = 2.0
	position = pos.round()
