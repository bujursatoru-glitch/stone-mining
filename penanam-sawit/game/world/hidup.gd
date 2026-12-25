class_name Hidup
extends Node2D
## Satwa dan serangga: ayam dan sapi di desa, kucing di teras, bangau di tepi sungai, enggang dan bekantan di hutan,
## kupu-kupu siang dan kunang-kunang malam. Hanya hiasan, tidak disimpan.

const HERD := [
	["ayam0", 1890, 1150], ["ayam1", 1934, 1168], ["ayam2", 1880, 1190], ["ayam0", 470, 1448], ["ayam1", 500, 1470], ["ayam2", 2290, 1436], ["ayam0", 2170, 1812],
	["ayam1", 4240, 1822], ["ayam2", 4450, 1816], ["sapi", 2700, 1930], ["sapi", 2790, 1960], ["sapi", 4860, 2010], ["kucing", 1450, 1450], ["kucing", 2380, 1812], ["kucing", 4960, 1462],
	["kambing0", 2240, 1960], ["kambing1", 2290, 1990], ["kambing2", 2200, 2000], ["bebek0", 1960, 2040], ["bebek1", 1985, 2060], ["bebek0", 2010, 2048], ["anjing0", 2520, 1500], ["anjing1", 5200, 1500], ["anjing0", 7700, 3900],
	["kucing1", 9330, 1640], ["kucing2", 9300, 2050], ["ayam1", 7640, 4080], ["ayam2", 7700, 4110], ["bebek1", -560, 2010], ["bebek0", -600, 2030]]
## Satwa liar: menjauh dari orang dan kendaraan, dan tidak keluar dari tempat hidupnya.
const LIAR := [["rusa", 1560, 470, 110.0], ["rusa", 1625, 505, 110.0], ["rusa", 2010, 380, 110.0], ["rusa", 8480, 300, 120.0], ["rusa", 8540, 330, 120.0], ["biawak", 9120, 4180, 60.0], ["biawak", 9010, 4360, 60.0], ["biawak", 3000, 2560, 60.0]]
const PIPIT := [[2061, 1880], [-1088, 2700], [8800, 520], [7021, 1720], [9700, 1500], [1890, 4010], [4400, 3300]]

var beasts: Array = []
var egrets: Array = []
var pipit: Array = []
var _pompa: Array = []
var monkeys: Array = []
var fish := {}
var hornbill := {"sp": null, "v": Vector2.ZERO, "w": 9.0}
var flies: Array = []             ## kupu-kupu siang, kunang-kunang malam
var sorted: Node2D
var _t := 0.0


func setup(sorted_: Node2D) -> void:
	sorted = sorted_
	for h in HERD:
		var at := Vector2(h[1], h[2])
		beasts.append({"sp": _add("%s/jalan/0" % h[0], at), "img": h[0], "home": at, "to": at, "w": randf_range(1.0, 5.0), "t": randf() * 4.0, "v": 34.0 if h[0].begins_with("ayam") else (20.0 if h[0] == "sapi" else 40.0), "act": false})
	for h in LIAR:
		var at := Vector2(h[1], h[2])
		beasts.append({"sp": _add("%s/jalan/0" % h[0], at), "img": h[0], "home": at, "to": at, "w": randf_range(1.0, 5.0), "t": randf() * 4.0, "v": 36.0 if h[0] == "rusa" else 22.0, "act": false, "takut": h[3]})
	for h in PIPIT:
		for i in 5:
			var at := Vector2(h[0], h[1]) + Vector2(randf_range(-46, 46), randf_range(-22, 22))
			pipit.append({"sp": _add("pipit/diam/0", at), "home": at, "t": randf() * 5.0, "fly": 0.0, "v": Vector2.ZERO})
	for p in Db.map.get("pompa", []):
		_pompa.append(_add("pompa/0", Vector2(p[0], p[1])))
	for i in [6, 16, 33, 42, 50]:
		var r: Array = Db.map.sungai[i]
		var side := -1.0 if i % 4 == 0 else 1.0
		var at := Vector2(r[0] + side * (r[1] - 10.0), i * 64.0 + 20.0)
		egrets.append({"sp": _add("bangau/diam/0", at), "home": at, "p": at, "fly": 0.0, "v": Vector2.ZERO, "t": randf() * 4.0, "side": side})
	for at in [Vector2(2740, 330), Vector2(2820, 700)]:
		monkeys.append({"sp": _add("bekantan/diam/0", at), "t": randf() * 4.0})
	hornbill.sp = Art.sprite("obj/enggang/terbang/0")
	hornbill.sp.visible = false
	add_child(hornbill.sp)
	fish = {"sp": _add("ikan/0", Vector2(3100, 1700)), "w": 5.0, "t": 9.0, "at": Vector2(3100, 1700)}
	fish.sp.visible = false
	for i in 14:
		flies.append({"p": Vector2.ZERO, "a": randf() * TAU, "s": randf_range(0.7, 1.3), "c": Color(["e8c65a", "f0ead6", "e08a52", "8fc3dc"][i % 4])})


func _add(img: String, at: Vector2) -> Sprite2D:
	var sp := Art.sprite("obj/" + img)
	sp.position = at
	sorted.add_child(sp)
	return sp


## Semua satwa yang terlihat, untuk bayangan.
func casters() -> Array:
	var out := []
	for c in beasts + egrets + monkeys:
		if c.sp.visible and c.get("fly", 0.0) <= 0.0:
			out.append(c.sp)
	return out


func tick(delta: float, view: Rect2, night: float, grid: WorldGrid, wet: bool, player: Vector2, fx: Fx) -> void:
	_t += delta
	var near := view.grow(70)
	for c in beasts:
		var sp: Sprite2D = c.sp
		sp.visible = near.has_point(sp.position) and not (night > 0.6 and c.img.begins_with("ayam"))
		if sp.visible:
			_graze(c, sp, delta, grid, player)
	for e in egrets:
		_egret(e, delta, near, player)
	for b in pipit:
		_burung(b, delta, near, player, night, wet)
	for m in monkeys:
		m.sp.visible = near.has_point(m.sp.position)
		m.t += delta * 1.5
		if m.sp.visible: Art.put(m.sp, "obj/bekantan/diam/%d" % (int(m.t) % 4))
	_hornbill(delta, view, night, wet)
	_fish(delta, view, fx)
	for f in flies:
		if not view.grow(40).has_point(f.p):
			f.p = Vector2(randf_range(view.position.x, view.end.x), randf_range(view.position.y, view.end.y))
		f.a += delta * randf_range(-3.0, 3.0)
		f.p += Vector2(cos(f.a), sin(f.a) * 0.7) * (22.0 if night < 0.5 else 9.0) * f.s * delta
	if not wet and night < 0.5:
		queue_redraw()
	_dark = night >= 0.5 or wet


var _dark := false


func _graze(c: Dictionary, sp: Sprite2D, delta: float, grid: WorldGrid, player: Vector2) -> void:
	c.t += delta * 7.0
	var cat: bool = c.img.begins_with("kucing")
	if c.img.begins_with("ayam") and sp.position.distance_to(player) < 34.0:
		c.to = sp.position + (sp.position - player).normalized() * 60.0          # ayam kabur dari kaki
		c.w = 0.0
	if c.has("takut") and sp.position.distance_to(player) < c.takut:
		c.to = sp.position + (sp.position - player).normalized() * 90.0
		c.w = 0.0
	if c.w > 0.0:
		c.w -= delta
		var idle: String = "duduk" if cat or c.img.begins_with("anjing") else ("makan" if c.img in ["sapi", "rusa"] or c.img.begins_with("kambing") else "patuk")
		var n := Art.frames("obj/%s/%s" % [c.img, idle])
		var still: String = "obj/%s/jalan/0" % c.img
		Art.put(sp, "obj/%s/%s/%d" % [c.img, idle, int(c.t * (0.16 if c.img == "sapi" else 0.5)) % maxi(1, n)] if n > 0 and (cat or c.act) else still)
		if c.w <= 0.0:
			var q: Vector2 = c.home + Vector2(randf_range(-52, 52), randf_range(-22, 26))
			if not grid.blocked(q, Vector2(8, 5)):
				c.to = q
		return
	var d: Vector2 = c.to - sp.position
	if d.length() < 2.0:
		c.w = randf_range(1.2, 5.0)
		c.act = randf() < 0.75
		return
	var fast: bool = d.length() > 56.0
	var q2: Vector2 = sp.position + d.normalized() * c.v * (2.2 if fast else 1.0) * delta
	if grid.blocked(q2, Vector2(6, 4)):
		c.to = sp.position
		return
	sp.position = q2
	sp.scale.x = -1.0 if d.x < 0.0 else 1.0
	Art.put(sp, "obj/%s/jalan/%d" % [c.img, int(c.t * (0.7 if c.img == "sapi" else 1.4)) % 4])


## Kawanan pipit mematuk di tanah, terbang serempak saat didekati, lalu kembali. Malam dan hujan mereka tidak kelihatan.
func _burung(b: Dictionary, delta: float, near: Rect2, player: Vector2, night: float, wet: bool) -> void:
	var sp: Sprite2D = b.sp
	b.t += delta
	if b.fly > 0.0:
		b.fly -= delta
		sp.position += b.v * delta
		Art.put(sp, "obj/pipit/terbang/%d" % (int(b.t * 14.0) % 4))
		if b.fly <= 0.0:
			sp.position = b.home
		sp.visible = near.has_point(sp.position)
		return
	sp.visible = night < 0.4 and not wet and near.has_point(sp.position)
	if not sp.visible:
		return
	Art.put(sp, "obj/pipit/diam/%d" % (int(b.t * 2.6) % 2))
	if sp.position.distance_to(player) < 58.0:
		b.fly = randf_range(7.0, 11.0)
		b.v = Vector2((sp.position - player).normalized().x * 90.0 + randf_range(-26, 26), randf_range(-86, -54))
		sp.scale.x = -1.0 if b.v.x < 0.0 else 1.0
		if randf() < 0.3: Sfx.play("kepak", 0.3)


## Pompa angguk di ladang minyak. Berhenti saat petir, seperti kata Bayu.
func pompa(t: float, view: Rect2, s: GameState) -> void:
	var mati: bool = s.weather == "petir" or s.event_effect("minyak") < 1.0
	for i in _pompa.size():
		var sp: Sprite2D = _pompa[i]
		sp.visible = view.grow(120).has_point(sp.position)
		if sp.visible and not mati:
			Art.put(sp, "obj/pompa/%d" % (int(t * 5.0 + i * 3) % 8))


func _egret(e: Dictionary, delta: float, near: Rect2, player: Vector2) -> void:
	var sp: Sprite2D = e.sp
	e.t += delta
	if e.fly > 0.0:
		e.fly -= delta
		e.p += e.v * delta
		sp.position = e.p
		sp.offset.y = Art.offset("obj/bangau/terbang/0").y - minf(70.0, (6.0 - e.fly) * 60.0)
		var o := sp.offset.y
		Art.put(sp, "obj/bangau/terbang/%d" % (int(e.t * 7.0) % 4))
		sp.offset.y = o
		if e.fly <= 0.0:
			e.p = e.home
			sp.position = e.home
		sp.visible = near.has_point(sp.position)
		return
	sp.visible = near.has_point(sp.position)
	if not sp.visible:
		return
	Art.put(sp, "obj/bangau/diam/%d" % (int(e.t * 1.2) % 4))
	sp.scale.x = -1.0 if e.side > 0.0 else 1.0
	if sp.position.distance_to(player) < 84.0:
		e.fly = 6.0
		e.v = Vector2(-e.side * 74.0, -46.0)
		Sfx.play("kepak", 0.5)


func _hornbill(delta: float, view: Rect2, night: float, wet: bool) -> void:
	var sp: Sprite2D = hornbill.sp
	if sp.visible:
		sp.position += hornbill.v * delta
		Art.put(sp, "obj/enggang/terbang/%d" % (int(_t * 6.0) % 4))
		sp.scale.x = -1.0 if hornbill.v.x < 0.0 else 1.0
		sp.visible = view.grow(120).has_point(sp.position)
		return
	hornbill.w -= delta
	if hornbill.w <= 0.0:
		hornbill.w = randf_range(16.0, 34.0)
		if night < 0.3 and not wet and view.get_center().y < 1000.0:
			var left := randf() < 0.5
			sp.position = Vector2(view.position.x - 60 if left else view.end.x + 60, randf_range(view.position.y + 30, view.get_center().y))
			hornbill.v = Vector2(86 if left else -86, randf_range(-8, 8))
			sp.visible = true
			Sfx.play("enggang", 0.45)


func _fish(delta: float, view: Rect2, fx: Fx) -> void:
	fish.t += delta
	var sp: Sprite2D = fish.sp
	if fish.t < 0.7:
		var k: float = fish.t / 0.7
		sp.position = fish.at + Vector2((k - 0.5) * 30.0, 0)
		Art.put(sp, "obj/ikan/%d" % (0 if k < 0.5 else 1))
		sp.offset.y -= sin(k * PI) * 20.0
		return
	if sp.visible:
		sp.visible = false
		fx.burst("ui/titik", fish.at + Vector2(15, 0), 6, Color("cfe6e2"), 34.0, 0.4, 130.0)
	fish.w -= delta
	if fish.w <= 0.0:
		fish.w = randf_range(5.0, 12.0)
		var i := clampi(int(view.get_center().y / 64.0) + randi_range(-2, 2), 0, Db.map.sungai.size() - 1)
		var r: Array = Db.map.sungai[i]
		var at := Vector2(r[0] + randf_range(-0.5, 0.5) * r[1], i * 64.0)
		if view.has_point(at) and not Rect2(WorldGrid.bridge_rect()).grow(20).has_point(at):
			fish.at = at
			fish.t = 0.0
			sp.visible = true
			fx.burst("ui/titik", at - Vector2(15, 0), 6, Color("cfe6e2"), 34.0, 0.4, 130.0)
			Sfx.play("cipak", 0.4)


func _draw() -> void:
	if _dark:
		return
	for i in flies.size():
		var f: Dictionary = flies[i]
		if i % 5 == 0:
			var nm := "obj/kupu%d/%d" % [i % 3, int(_t * 9.0 + i) % 4] if i % 2 == 0 else "obj/capung/%d" % (int(_t * 18.0) % 2)
			draw_texture(Art.tex(nm), (f.p + Art.offset(nm)).round())
		elif i % 2 == 0:
			var open := 2.0 if sin(_t * 16.0 * f.s + i) > 0.0 else 1.0
			draw_rect(Rect2((f.p - Vector2(open, 1)).round(), Vector2(open, 2)), f.c)
			draw_rect(Rect2((f.p + Vector2(1, -1)).round(), Vector2(open, 2)), f.c)
			draw_rect(Rect2(f.p.round(), Vector2(1, 2)), Color("3a2d28"))


## Titik cahaya kunang-kunang untuk peta cahaya.
func glow_points() -> Array:
	var out := []
	for i in flies.size():
		var k := maxf(0.0, sin(_t * 1.7 * flies[i].s + i * 1.9))
		if k > 0.2:
			out.append([flies[i].p, k])
	return out
