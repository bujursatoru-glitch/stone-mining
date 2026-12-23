class_name Warga
extends Orang
## NPC dengan jadwal. Bergerak lewat jalur; di luar layar posisinya tetap maju tetapi tidak digambar.

var def: Dictionary
var id := ""
var grid: WorldGrid
var pos := Vector2.ZERO
var place := ""
var path := PackedVector2Array()
var talking := 0.0
var home := Vector2.ZERO
var mark := Sprite2D.new()
var _wait := 0.0
var _slot := Vector2.ZERO
var _mark := ""


func _init(d: Dictionary, g: WorldGrid, index: int) -> void:
	super(d.id)
	def = d
	id = d.id
	grid = g
	_slot = Vector2((index % 5 - 2) * 26, 10 + (index / 5) * 24)
	mark.visible = false
	add_child(mark)


func spot_of(p: String) -> Vector2:
	var a: Array = Db.map.tempat[p]
	return grid.unstuck(Vector2(a[0], a[1]) + _slot * (1.0 if p in ["lapangan", "warung", "balai", "sungai", "kebun", "lapak"] else 0.45), Vector2(8, 6))


func reset(s: GameState) -> void:
	place = NpcLogic.place(s, def)
	home = spot_of(place)
	pos = home
	position = pos.round()
	path.clear()
	dir = "d"


func tick(delta: float, s: GameState, near: bool) -> void:
	var want := NpcLogic.place(s, def)
	if want != place:
		place = want
		home = spot_of(want)
		path = grid.path(pos, home)
		if path.is_empty():
			pos = home
	if talking > 0.0:
		talking -= delta
		set_anim("idle")
		if near: advance(delta, 1.6)
	elif not path.is_empty():
		var step := 62.0 * delta
		var to := path[0] - pos
		if to.length() <= step:
			pos = path[0]
			path.remove_at(0)
			_wait = randf_range(2.0, 6.0)
		else:
			pos += to.normalized() * step
			if near: face(to)
		if near:
			set_anim("walk")
			advance(delta, 7.0)
	else:
		_wait -= delta
		if near:
			set_anim("interact" if _wait > 1.0 and _wait < 1.8 and Art.has(id + "/interact/d/0") else "idle")
			advance(delta, 2.0 if anim == "idle" else 3.0)
			if _wait <= 0.0:
				_wait = randf_range(3.0, 9.0)
				var q := home + Vector2(randf_range(-26, 26), randf_range(-12, 16))
				if not grid.blocked(q, Vector2(8, 6)) and randf() < 0.6:
					path = PackedVector2Array([q])
				else:
					face([Vector2.DOWN, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][randi() % 4])
	position = pos.round()


func set_mark(m: String) -> void:
	if m == _mark:
		return
	_mark = m
	mark.visible = m != ""
	if m != "":
		Art.put(mark, "ikon/" + m)
		mark.offset = Vector2(-12, -24)


func bounce(t: float) -> void:
	if mark.visible:
		mark.position = Vector2(0, -50.0 - absf(sin(t * 3.2)) * 4.0)
