class_name Pengikut
extends RefCounted
## Hewan kecil yang ikut ke mana pemain pergi selama setelannya memang punya teman, misalnya kucing. Ia tertinggal sebentar, mengejar,
## lalu duduk begitu pemain berhenti. Di dalam kendaraan ia tidak terlihat.

const LAJU := 92.0

var w: World
var rupa := ""
var sp: Sprite2D
var _t := 0.0
var _diam := 0.0
var _meong := 14.0


func _init(world: World) -> void:
	w = world


func atur() -> void:
	var r: String = Setelan.def(Setelan.kini(w.sim.s)).get("teman", "")
	if r == rupa and (r == "" or is_instance_valid(sp)):
		return
	if is_instance_valid(sp): sp.queue_free()
	sp = null
	rupa = r
	if r != "":
		sp = Art.sprite("obj/%s/duduk/0" % r)
		w.sorted.add_child(sp)
		sp.position = w.player.pos + Vector2(-26, 6)


func tick(delta: float) -> void:
	if sp == null:
		return
	var p := w.player
	sp.visible = p.vehicle == "" and p.visible
	if not sp.visible or sp.position.distance_to(p.pos) > 420.0:
		sp.position = w.grid.unstuck(p.pos - p.facing() * 30.0, Vector2(6, 4))
		return
	_t += delta
	var d := p.pos - sp.position
	var jauh := 30.0 if _diam <= 0.0 else 58.0
	if d.length() > jauh:
		_diam = 0.0
		var v := LAJU * (1.0 if d.length() < 90.0 else 2.2)
		var q := w.grid.slide(sp.position, Vector2(5, 3), d.normalized() * v * delta)
		if q.distance_to(sp.position) < v * delta * 0.2 and d.length() > 130.0: q = w.grid.unstuck(p.pos - p.facing() * 30.0, Vector2(6, 4))
		sp.position = q
		if absf(d.x) > 2.0: sp.scale.x = -1.0 if d.x < 0.0 else 1.0
		Art.put(sp, "obj/%s/jalan/%d" % [rupa, int(_t * 9.0) % 4])
		return
	_diam += delta
	Art.put(sp, "obj/%s/duduk/0" % rupa)
	_meong -= delta
	if _meong <= 0.0:
		_meong = randf_range(22.0, 46.0)
		w.suara_di("kucing", sp.position, 0.5)
		w.penduduk.balon.ucap(sp, Db.t("Meong."), 1.6)


## Ikut meloncat kecil saat pemain bergaya.
func senang() -> void:
	if sp != null and sp.visible: w.penduduk.balon.emot(sp, "hati")
