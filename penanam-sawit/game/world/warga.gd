class_name Warga
extends Orang
## Warga dengan jadwal dan kegiatan: berjalan ke tempat kerja, bekerja dengan alatnya, berteduh saat hujan deras,
## pulang dan masuk rumah saat malam. Di luar layar posisinya tetap maju tetapi tidak digambar.

var def: Dictionary
var id := ""
var tokoh := true                 ## tokoh cerita (punya percakapan) atau warga biasa
var grid: WorldGrid
var pos := Vector2.ZERO
var place := ""
var path := PackedVector2Array()
var talking := 0.0
var home := Vector2.ZERO
var mark := Sprite2D.new()
var inside := false               ## sedang di dalam rumah, tidak terlihat dan tidak bisa disapa
var di := ""                      ## id bangunan yang sedang ditempati saat `inside`
var rumah := ""                   ## id rumahnya
var _work := ""
var _wait := 0.0
var _slot := Vector2.ZERO
var _mark := ""
var _on := 0.0
var _hop: Array = []


func _init(d: Dictionary, g: WorldGrid, index: int, tokoh_ := true) -> void:
	super(d.id if tokoh_ else d.sprite)
	def = d
	id = d.id
	tokoh = tokoh_
	grid = g
	rumah = Db.folk.rumah.get(id, "") if tokoh else d.rumah
	_slot = Vector2((index % 5 - 2) * 27, 10 + (index / 5) % 3 * 21)
	mark.visible = false
	add_child(mark)


func spot_of(p: String) -> Vector2:
	if p.begins_with("@"):
		return grid.unstuck(Vector2(float(p.get_slice(",", 0).substr(1)), float(p.get_slice(",", 1))), Vector2(8, 6))
	if p.begins_with("pulang:"):
		var b := Db.get_def("bangunan", p.substr(7))
		return grid.unstuck(Vector2(b.pintu[0], b.pintu[1] + 6), Vector2(8, 5))
	var a: Array = Db.map.tempat[p] if Db.map.tempat.has(p) else Db.get_def("bangunan", p).pintu
	return grid.unstuck(Vector2(a[0], a[1]) + _slot * (1.0 if p in ["lapangan", "warung", "balai", "sungai", "kebun", "lapak", "peron", "kebun_inti", "surau", "barak"] else 0.45), Vector2(8, 6))


func reset(s: GameState) -> void:
	var p := NpcLogic.plan(s, def, tokoh)
	place = p[0]
	_work = p[1]
	home = spot_of(place)
	pos = home
	position = pos.round()
	path.clear()
	_masuk(place.begins_with("pulang:"))
	tuju = 0
	hadap = 0
	set_anim("diam")


func _masuk(ya: bool) -> void:
	inside = ya
	di = place.trim_prefix("pulang:") if ya else ""


## Nama tempat yang sedang dituju atau ditempati, untuk ditanyakan ke tetangga.
func nama_tempat() -> String:
	var p := place.trim_prefix("pulang:")
	return Tempat.nama(p) if not Db.get_def("bangunan", p).is_empty() or Db.shops.has(p) else Db.t("sekitar desa")


## Kegiatan yang gambarnya memang ada untuk orang ini.
func _can(a: String) -> bool:
	return a != "" and Art.has("%s/%s/d/0" % [who, a])


func tick(delta: float, s: GameState, near: bool) -> void:
	var want := NpcLogic.plan(s, def, tokoh)
	if want[0] != place:
		place = want[0]
		_work = want[1]
		_masuk(false)
		home = spot_of(place)
		path = grid.path(pos, home)
		if path.is_empty():
			pos = home
			_masuk(place.begins_with("pulang:"))
	elif want[1] != _work:
		_work = want[1]
	if inside:
		return
	if talking > 0.0:
		talking -= delta
		set_anim("bicara" if Art.has(who + "/bicara/d/0") and tuju in [0, 1, 2, 6, 7] else "diam")
		if near: advance(delta)
	elif not path.is_empty():
		var hurry := s.weather in ["deras", "petir"]
		var run := _hop.size() > 0 or (hurry and _can("lari"))
		var step := (118.0 if run else (70.0 if hurry else 52.0)) * delta
		var to := path[0] - pos
		if to.length() <= step:
			pos = path[0]
			path.remove_at(0)
			if path.is_empty():
				_hop = []
				_wait = randf_range(0.4, 1.4)
				if place.begins_with("pulang:"):
					_masuk(true)
					return
		else:
			pos += to.normalized() * step
			if near: face(to)
		if near:
			set_anim("lari" if run and _can("lari") else (_work if _work in ["bawa", "dorong"] and _can(_work) else "jalan"))
			advance_walk(delta, step)
	else:
		_wait -= delta
		_on -= delta
		if near:
			_busy(delta, s)
	position = pos.round()


## Sampai di tempat: kerjakan kegiatannya, selingi dengan berpindah sedikit dan beristirahat.
func _busy(delta: float, s: GameState) -> void:
	if _on > 0.0:
		advance(delta)
		return
	if _wait > 0.0:
		set_anim("putar" if hadap != tuju and _can("putar") else "diam")
		advance(delta)
		return
	if _work == "duduk":
		tuju = 0
		set_anim("duduk")
		_on = randf_range(5.0, 11.0)
		_wait = randf_range(0.3, 1.0)
		return
	var work := _can(_work) and _work not in ["bawa", "dorong", "lari"]
	if work and randf() < 0.72:
		tuju = [0, 2, 6][randi() % 3] if _work in ["catat", "lambai"] else [2, 6][randi() % 2]
		hadap = tuju
		set_anim(_work)
		_on = _count(_work) / float(LAJU.get(_work, 6.0)) * (randi_range(2, 5) if _work != "lambai" else 1)
		_wait = randf_range(0.6, 2.4)
		return
	var far := 96.0 if _work in ["lari", "bawa", "dorong"] else 34.0
	var q := home + Vector2(randf_range(-far, far), randf_range(-far * 0.35, far * 0.5))
	if not grid.blocked(q, Vector2(8, 6)) and not s.weather in ["deras", "petir"]:
		path = PackedVector2Array([q]) if far < 50.0 else grid.path(pos, q)
		_hop = [1] if _work == "lari" else []
	else:
		face([Vector2.DOWN, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][randi() % 4])
	_wait = randf_range(0.8, 3.0)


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
		mark.position = Vector2(0, -54.0 - absf(sin(t * 3.2)) * 4.0)
