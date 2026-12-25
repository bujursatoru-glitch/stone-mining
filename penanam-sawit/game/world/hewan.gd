class_name Hewan
extends Node2D
## Ternak pemain di dalam pagar kandang. Kebutuhannya dari Ternak: yang lapar ke palung, yang haus ke air, yang malam tidur,
## yang kehujanan berteduh kecuali bebek, yang senang mendekati pemain.

const LAJU := {"ayam": 30.0, "bebek": 24.0, "kambing": 26.0, "sapi": 17.0, "kucing": 40.0, "anjing": 48.0}
const DIAM := {"ayam": "patuk", "bebek": "patuk", "kambing": "makan", "sapi": "makan", "kucing": "duduk", "anjing": "duduk"}
const SUARA := {"ayam": "ayam", "sapi": "sapi", "kucing": "kucing"}

var w: World
var isi := {}                     ## no -> {sp, to, w, t, mau}
var area := Rect2()
var _tanda := {}                  ## no -> ikon hasil di atas kepala


func siapkan(w_: World) -> void:
	w = w_
	var r: Array = Db.map.area.kandang
	area = Rect2(r[0] + 14.0, r[1] + 26.0, r[2] - 28.0, r[3] - 36.0)
	w.sim.kabar.connect(func(k: String, _d: Dictionary): if k in ["ternak", "jam"]: segarkan())
	segarkan()


func segarkan() -> void:
	var ada := {}
	for h in Ternak.siap(w.sim.s).hewan:
		var no := int(h.no)
		ada[no] = true
		if not isi.has(no):
			var sp := Art.sprite("obj/%s/jalan/0" % h.rupa)
			sp.position = _titik()
			w.sorted.add_child(sp)
			isi[no] = {"sp": sp, "to": sp.position, "w": randf_range(0.5, 4.0), "t": randf() * 4.0, "mau": ""}
	for no in isi.keys():
		if not ada.has(no):
			isi[no].sp.queue_free()
			isi.erase(no)


func _titik() -> Vector2:
	return Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y))


func _palung() -> Vector2:
	return Vector2(area.position.x + randf_range(20.0, 60.0), area.end.y - randf_range(6.0, 18.0))


func _teduh() -> Vector2:
	return Vector2(Db.map.tempat.kandang[0] + randf_range(-60.0, 60.0), area.position.y + randf_range(0.0, 8.0))


## Apa yang diinginkan hewan ini sekarang.
func _mau(h: Dictionary) -> String:
	var s := w.sim.s
	if s.hour >= 20.0 or s.hour < 5.0:
		return "tidur"
	if WeatherLogic.is_wet(s.weather) and h.j != "bebek":
		return "teduh"
	if float(h.lapar) > 45.0 or float(h.haus) > 45.0:
		return "palung"
	if int(h.sakit) > 0:
		return "lesu"
	if h.j in ["kucing", "anjing"] and float(h.senang) > 60.0 and area.grow(90).has_point(w.player.pos):
		return "ikut"
	return "main"


func tick(delta: float, view: Rect2) -> void:
	if isi.is_empty():
		return
	var tampak := view.grow(60).intersects(area)
	for h in w.sim.s.ternak.hewan:
		var c: Dictionary = isi.get(int(h.no), {})
		if c.is_empty():
			continue
		var sp: Sprite2D = c.sp
		var mau := _mau(h)
		sp.visible = tampak and not (mau == "tidur" and h.j in ["ayam", "bebek"])
		if not sp.visible:
			continue
		sp.scale = Vector2(signf(sp.scale.x) if sp.scale.x != 0.0 else 1.0, 1.0) * (1.0 if Ternak.dewasa(h) else 0.72)
		if mau != c.mau:
			c.mau = mau
			c.w = 0.0
			c.to = _tujuan(mau)
		_gerak(h, c, sp, delta)


func _tujuan(mau: String) -> Vector2:
	match mau:
		"tidur", "teduh": return _teduh()
		"palung": return _palung()
		"ikut": return (w.player.pos + Vector2(randf_range(-26, 26), randf_range(-8, 18))).clamp(area.position, area.end)
	return _titik()


func _gerak(h: Dictionary, c: Dictionary, sp: Sprite2D, delta: float) -> void:
	c.t += delta
	var d: Vector2 = c.to - sp.position
	if c.w > 0.0 or c.mau == "tidur" and d.length() < 3.0:
		c.w -= delta
		var a: String = DIAM[h.j]
		var n := Art.frames("obj/%s/%s" % [h.rupa, a])
		var pakai: bool = n > 0 and (c.mau in ["palung", "main"] or h.j in ["kucing", "anjing"])
		Art.put(sp, "obj/%s/%s/%d" % [h.rupa, a, int(c.t * 1.8) % n] if pakai else "obj/%s/jalan/0" % h.rupa)
		if c.w <= 0.0 and c.mau != "tidur":
			c.to = _tujuan(c.mau)
		return
	if d.length() < 3.0:
		c.w = randf_range(1.5, 5.0) if c.mau != "ikut" else randf_range(0.6, 1.4)
		return
	var laju: float = LAJU[h.j] * (0.45 if int(h.sakit) > 0 else 1.0) * (1.7 if c.mau in ["teduh", "ikut"] else 1.0)
	sp.position += d.normalized() * minf(d.length(), laju * delta)
	if absf(d.x) > 2.0:
		sp.scale.x = absf(sp.scale.x) * (-1.0 if d.x < 0.0 else 1.0)
	Art.put(sp, "obj/%s/jalan/%d" % [h.rupa, int(c.t * laju * 0.22) % maxi(1, Art.frames("obj/%s/jalan" % h.rupa))])


## Hewan terdekat yang bisa disapa.
func sasaran() -> Array:
	var out := []
	if isi.is_empty() or w.player.pos.distance_to(area.get_center()) > 320.0:
		return out
	for h in w.sim.s.ternak.hewan:
		var c: Dictionary = isi.get(int(h.no), {})
		if not c.is_empty() and c.sp.visible:
			out.append({"jenis": "hewan", "id": str(int(h.no)), "pos": c.sp.position, "r": 34.0})
	return out


func sapa(no: int) -> Array:
	var h := Ternak.cari(w.sim.s, no)
	if h.is_empty():
		return ["", ""]
	if int(h.siap) > 0:
		var n := Ternak.ambil(w.sim, no)
		return [Db.t("+%d %s dari %s") % [n, (Db.items[Ternak.jenis(h.j).hasil.item].nama as String).to_lower(), h.nama], "ambil"]
	var why := Ternak.elus(w.sim, no)
	return [why if why != "" else Db.t("%s senang kamu elus") % h.nama, "hati" if why == "" else "klik"]


func bayangan() -> Array:
	return isi.values().filter(func(c): return c.sp.visible).map(func(c): return c.sp)
