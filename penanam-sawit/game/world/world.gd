class_name World
extends Node2D
## Dunia permainan: menyusun medan, benda, orang, lalu meneruskan niat pemain ke Sim atau UI.

signal minta(kind: String, id: String)        ## perlu layar: warga, pintu, papan, lot, petunjuk, tidur
signal pesan(teks: String, ikon: String)
signal panen(hasil: Dictionary, at: Vector2)

const LABEL := {"bersihkan": "Bersihkan lahan", "tanam": "Tanam bibit", "sabit": "Sabit gulma", "siram": "Siram", "pupuk": "Beri pupuk", "semprot": "Kendalikan hama", "panen": "Panen", "remaja": "Remajakan", "periksa": "Periksa pohon"}
const ANIM := {"bersihkan": "plant", "tanam": "plant", "sabit": "plant", "siram": "water", "pupuk": "interact", "semprot": "water", "panen": "harvest", "remaja": "plant"}
const SUARA := {"bersihkan": "cangkul", "tanam": "tanam", "sabit": "sabit", "siram": "siram", "pupuk": "tabur", "semprot": "semprot", "panen": "panen", "remaja": "cangkul"}
const SERVIS := ["rumah", "toko", "balai", "lapak", "bengkel", "pembibitan", "penyuluh", "kantor_kab", "pabrik", "kios0", "kios1", "kios2", "gudang_pelabuhan"]

var sim: Sim
var grid := WorldGrid.new()
var player := Pemain.new()
var cam := Camera2D.new()
var flat := Node2D.new()
var sorted := Node2D.new()
var fx := Fx.new()
var props := PropStream.new()
var light := Cahaya.new()
var sky: Langit
var life := Hidup.new()
var plant_mat := ShaderMaterial.new()
var npcs: Array[Warga] = []
var crew: Array[Pekerja] = []
var palms := {}                       ## "lahan:titik" -> PalmView
var lots := {}                        ## id bangunan -> Sprite2D
var houses := {}
var target := {}                      ## {jenis, id, pos, teks, ikon}
var tool := "auto"
var control := true                   ## false saat ada layar terbuka
var view := Rect2(0, 0, 640, 360)
var _t := 0.0
var _pending := {}
var _targets: Array = []
var _scan := 0.0
var _trunk := {}
var _lot_solid := {}
var _ring := Sprite2D.new()
var _walk_mark := Vector2.INF
var _bridge := Node2D.new()
var _forage := {}
var _trash := {}
var _bank := {}
var _cam_pos := Vector2.ZERO
var _place := ""
var _shake := 0.0


func setup(a: Sim) -> void:
	sim = a
	plant_mat.shader = preload("res://world/goyang.gdshader")
	add_child(Terrain.new())
	flat.z_index = 2
	add_child(flat)
	flat.add_child(_bridge)
	Art.put(_ring, "ui/sorot")
	_ring.offset = Vector2(-24, -14)
	_ring.visible = false
	flat.add_child(_ring)
	sorted.y_sort_enabled = true
	sorted.z_index = 3
	add_child(sorted)
	fx.z_index = 6
	add_child(fx)
	life.z_index = 5
	add_child(life)
	life.setup(sorted)
	add_child(props)
	props.setup(sorted, flat, plant_mat)
	add_child(light)
	sky = Langit.new(light)
	add_child(sky)
	for b in Db.map.bangunan:
		var sp := Art.sprite("bgn/" + b.sprite)
		sp.position = Vector2(b.x, b.y)
		sorted.add_child(sp)
		houses[b.id] = sp
	for p in Db.map.petak:
		for i in p.titik.size():
			var v := PalmView.new()
			var k := "%s:%d" % [p.id, i]
			v.setup(k, Vector2(p.titik[i][0], p.titik[i][1]), plant_mat)
			sorted.add_child(v)
			palms[k] = v
			refresh_palm(k)
		var board := Art.sprite("bgn/papan_lot")
		board.position = Vector2(p.papan[0], p.papan[1])
		sorted.add_child(board)
	for l in Db.map.lot:
		var sp := Art.sprite("bgn/papan_lot")
		sp.position = Vector2(l.x, l.y)
		sorted.add_child(sp)
		lots[l.id] = sp
	refresh_lots()
	refresh_bridge()
	for i in Db.npcs.size():
		var n := Warga.new(Db.npcs[i], grid, i)
		n.reset(sim.s)
		sorted.add_child(n)
		npcs.append(n)
	player.setup(grid, sim)
	player.sampai.connect(_arrived)
	sorted.add_child(player)
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(cam)
	cam.make_current()
	_cam_pos = player.pos
	sync_world()
	refresh_crew()
	sim.kabar.connect(_on_kabar)
	_build_targets()
	_camera(0.0, true)


# ---------------------------------------------------------------- penyelarasan dengan keadaan
func _on_kabar(kind: String, data: Dictionary) -> void:
	match kind:
		"pohon":
			refresh_palm(data.key)
			if data.apa == "mutasi" and view.has_point(palms[data.key].position):
				var p: Palm = sim.s.palms[data.key]
				var c := Color(Db.get_def("mut", Mutation.top(p.mutation_ids)).warna)
				fx.burst("ui/kilau", palms[data.key].position + Vector2(0, -54), 14, c, 60.0, 1.1, 20.0)
				Sfx.play("mutasi", 0.6)
		"jam":
			for n in npcs:
				n.set_mark(Quests.marker(sim.s, n.id))


func refresh_palm(k: String) -> void:
	var v: PalmView = palms[k]
	v.refresh(sim.s, sim.can_reach_parcel(k))
	if v.tall != _trunk.has(k):
		var r := Rect2(v.position - Vector2(6, 7), Vector2(12, 9))
		if v.tall:
			grid.add_solid(r)
			_trunk[k] = r
		else:
			grid.remove_solid(r)
			_trunk.erase(k)
		grid.refresh_path(r.grow(18))
		if v.tall and player.grid != null and grid.blocked(player.pos, player.half):
			player.pos = grid.unstuck(player.pos, player.half)


func refresh_all_palms() -> void:
	for k in palms:
		refresh_palm(k)


func refresh_lots() -> void:
	for id in lots:
		var built := sim.s.has_fac(id)
		var img: String = "bgn/" + id if built else "bgn/papan_lot"
		Art.put(lots[id], img)
		if built and not _lot_solid.has(id):
			var w := Art.rect(img).size.x * 0.84
			var r := Rect2(lots[id].position - Vector2(w * 0.5, 34), Vector2(w, 34))
			grid.add_solid(r)
			_lot_solid[id] = r
			grid.refresh_path(r.grow(18))
			if player.grid != null:
				player.pos = grid.unstuck(player.pos, player.half)
	Art.put(houses.rumah, "bgn/rumah%d" % (1 + int(sim.s.fac("rumah").get("lv", 0))))


func refresh_bridge() -> void:
	for c in _bridge.get_children():
		c.queue_free()
	for sp in sorted.get_children():
		if sp.has_meta("jembatan"):
			sp.queue_free()
	var b: Dictionary = Db.map.jembatan
	var ok: bool = sim.s.flags.get("jembatan", false)
	for x in range(int(b.x0), int(b.x1) + 1):
		for y in range(int(b.y0), int(b.y1) + 1):
			var gone := not ok and (x - int(b.x0) in [3, 4, 5] or (x * 7 + y * 3) % 4 == 0)
			if gone:
				continue
			var sp := Art.sprite("obj/papan_jembatan" if ok else "obj/papan_rusak")
			sp.position = Vector2(x, y) * 32
			_bridge.add_child(sp)
		if ok:
			for e in [[float(b.y0) * 32 + 6, 0], [float(b.y1) * 32 + 34, 1]]:
				var rail := Art.sprite("obj/rel_jembatan")
				rail.position = Vector2(x * 32 + 16, e[0])
				rail.set_meta("jembatan", true)
				sorted.add_child(rail)
	if ok:
		if not grid.is_bridge(WorldGrid.bridge_rect().get_center()):
			grid.open_bridge()
	else:
		for x in [int(b.x0) * 32 - 10, (int(b.x1) + 1) * 32 + 12]:
			for y in range(int(b.y0), int(b.y1) + 1):
				var sp := Art.sprite("obj/palang")
				sp.position = Vector2(x, y * 32 + 22)
				sp.set_meta("jembatan", true)
				sorted.add_child(sp)


## Barang hutan, sampah, dan pohon sempadan mengikuti keadaan simpanan.
func sync_world() -> void:
	var s := sim.s
	_sync(_forage, s.forage.map(func(f): return [int(f.i), "obj/" + f.id, Db.map.hutan[int(f.i)]]))
	_sync(_trash, s.trash.map(func(i): return [int(i), "obj/sampah", Db.map.sampah[int(i)]]))
	_sync(_bank, s.bank.keys().map(func(i): return [int(i), "obj/bibit_pohon" if s.day - int(s.bank[i]) < 6 else "obj/pohon%d" % (int(i) % 3), Db.map.sempadan[int(i)]]))


func _sync(have: Dictionary, want: Array) -> void:
	var keep := {}
	for w in want:
		keep[w[0]] = true
		if have.has(w[0]) and have[w[0]].get_meta("img") == w[1]:
			continue
		if have.has(w[0]):
			have[w[0]].queue_free()
		var sp := Art.sprite(w[1])
		sp.position = Vector2(w[2][0], w[2][1])
		sp.set_meta("img", w[1])
		sorted.add_child(sp)
		have[w[0]] = sp
	for k in have.keys():
		if not keep.has(k):
			have[k].queue_free()
			have.erase(k)


func refresh_crew() -> void:
	for c in crew:
		c.queue_free()
	crew.clear()
	var field := sim.s.workers.filter(func(w): return w.peran in ["kebun", "panen", "angkut", "mekanik"] and not w.libur)
	for i in mini(6, field.size()):
		var pid: String = sim.s.parcels[i % sim.s.parcels.size()]
		var def := Db.get_def("petak", pid)
		var c := Pekerja.new(field[i], grid, grid.unstuck(Vector2(def.papan[0], def.papan[1]) + Vector2(20 * i, 26), Vector2(7, 5)))
		c.spots = def.titik.map(func(t): return Vector2(t[0], t[1]))
		sorted.add_child(c)
		crew.append(c)


## Setelah tidur, memuat, atau perubahan besar.
func refresh_everything() -> void:
	refresh_all_palms()
	refresh_lots()
	refresh_bridge()
	sync_world()
	refresh_crew()
	for n in npcs:
		n.set_mark(Quests.marker(sim.s, n.id))
	_build_targets()


# ---------------------------------------------------------------- sasaran interaksi
func _build_targets() -> void:
	_targets = []
	for k in palms:
		_targets.append({"jenis": "titik", "id": k, "pos": palms[k].position, "r": 46.0})
	for b in Db.map.bangunan:
		if b.id in SERVIS or b.id.begins_with("rumah"):
			_targets.append({"jenis": "pintu", "id": b.id, "pos": Vector2(b.pintu[0], b.pintu[1]), "r": 38.0, "nama": b.nama})
	for l in Db.map.lot:
		_targets.append({"jenis": "lot", "id": l.id, "pos": Vector2(l.x, l.y + 4), "r": 46.0})
	for p in Db.map.petak:
		if not sim.s.parcels.has(p.id):
			_targets.append({"jenis": "papan", "id": p.id, "pos": Vector2(p.papan[0], p.papan[1]), "r": 40.0, "nama": p.nama})
	for b in Db.map.benda:
		if b[0] in ["petunjuk", "papan_info", "papan_hutan"]:
			_targets.append({"jenis": "petunjuk", "id": b[0], "pos": Vector2(b[1], b[2]), "r": 36.0})
	for i in Db.map.sempadan.size():
		_targets.append({"jenis": "sempadan", "id": str(i), "pos": Vector2(Db.map.sempadan[i][0], Db.map.sempadan[i][1]), "r": 38.0})
	for i in Db.map.hutan.size():
		_targets.append({"jenis": "hutan", "id": str(i), "pos": Vector2(Db.map.hutan[i][0], Db.map.hutan[i][1]), "r": 38.0})
	for i in Db.map.sampah.size():
		_targets.append({"jenis": "sampah", "id": str(i), "pos": Vector2(Db.map.sampah[i][0], Db.map.sampah[i][1]), "r": 38.0})
	if not sim.s.flags.get("jembatan", false):
		_targets.append({"jenis": "petunjuk", "id": "jembatan", "pos": Vector2(Db.map.tempat.jembatan[0], Db.map.tempat.jembatan[1]), "r": 44.0})


## Lengkapi sasaran dengan teks dan ikon. Kembali {} kalau tidak bisa dipakai sekarang.
func describe(t: Dictionary) -> Dictionary:
	var s := sim.s
	match t.jenis:
		"titik":
			if not sim.can_reach_parcel(t.id):
				return {}
			var a := sim.suggest(t.id, tool)
			if a == "":
				return {}
			var ic: String = {"panen": "egrek", "sabit": "sabit", "siram": "gembor", "pupuk": "pupuk", "semprot": "semprot", "periksa": "periksa"}.get(a, "cangkul")
			if a == "tanam":
				ic = "bibit_" + (sim.seed_in_bag() if sim.seed_in_bag() != "" else "rakyat")
			return t.merged({"aksi": a, "teks": Db.t(LABEL[a]), "ikon": ic}, true)
		"warga":
			return t.merged({"teks": Db.t("Bicara dengan ") + t.nama, "ikon": "bicara"}, true)
		"pintu":
			if t.id == "rumah":
				return t.merged({"teks": Db.t("Masuk rumah"), "ikon": "tidur"}, true)
			if t.id in SERVIS:
				return t.merged({"teks": t.nama, "ikon": "rumah"}, true)
			return t.merged({"teks": Db.t("Ketuk pintu"), "ikon": "rumah"}, true)
		"lot":
			var f := Db.get_def("fac", t.id)
			return t.merged({"teks": f.nama if s.has_fac(t.id) else Db.t("Lahan kosong: ") + f.nama, "ikon": "usaha"}, true)
		"papan":
			return t.merged({"teks": Db.t("Baca papan ") + t.nama, "ikon": "kebun"}, true)
		"petunjuk":
			return t.merged({"teks": Db.t("Baca papan"), "ikon": "tanya"}, true)
		"hutan":
			return t.merged({"teks": Db.t("Ambil ") + Db.items[_forage_id(int(t.id))].nama, "ikon": _forage_id(int(t.id))}, true) if _forage.has(int(t.id)) else {}
		"sampah":
			return t.merged({"teks": Db.t("Pungut sampah"), "ikon": "daun"}, true) if _trash.has(int(t.id)) else {}
		"sempadan":
			return t.merged({"teks": Db.t("Tanam pohon sempadan"), "ikon": "bibit_pohon"}, true) if not s.bank.has(t.id) and (s.level >= 2 or s.bag.count("bibit_pohon") > 0) else {}
	return {}


func _forage_id(i: int) -> String:
	for f in sim.s.forage:
		if int(f.i) == i:
			return f.id
	return "rotan"


func _npc_targets() -> Array:
	return npcs.map(func(n): return {"jenis": "warga", "id": n.id, "pos": n.pos, "r": 44.0, "nama": n.def.nama})


func _find_target() -> Dictionary:
	var best := {}
	var top := INF
	var f := player.facing()
	for t in _targets + _npc_targets():
		var to: Vector2 = t.pos - player.pos
		var d := to.length()
		var reach: float = t.r + (player.half.x - 7.0)
		if d > reach:
			continue
		var score := d - 16.0 * f.dot(to.normalized()) - (8.0 if t.jenis == "warga" else 0.0)
		if score < top:
			var full := describe(t)
			if not full.is_empty():
				top = score
				best = full
	return best


## Sasaran di bawah jari atau kursor.
func _target_at(p: Vector2) -> Dictionary:
	var best := {}
	var top := INF
	for t in _targets + _npc_targets():
		var tall: float = {"warga": 48.0, "pintu": 54.0, "lot": 50.0, "papan": 34.0}.get(t.jenis, 20.0)
		if t.jenis == "titik" and palms[t.id].tall:
			tall = 62.0
		var box := Rect2(t.pos - Vector2(22, tall), Vector2(44, tall + 14))
		if not box.has_point(p):
			continue
		var d := absf(p.x - t.pos.x) + absf(p.y - t.pos.y + tall * 0.4) * 0.6
		if d < top:
			var full := describe(t)
			if not full.is_empty():
				top = d
				best = full
	return best


# ---------------------------------------------------------------- tindakan
func interact() -> void:
	if not control or player.busy > 0.0:
		return
	target = _find_target()
	if not target.is_empty():
		use(target)


func use(t: Dictionary) -> void:
	player.stop()
	player.face(t.pos - player.pos)
	match t.jenis:
		"titik":
			_work(t)
		"warga":
			for n in npcs:
				if n.id == t.id:
					n.talking = 1.0
					n.path.clear()
					n.home = n.pos
					n.face(player.pos - n.pos)
			minta.emit("warga", t.id)
		"hutan":
			var r := sim.pick_forage(int(t.id))
			if r.ok:
				_hand("ambil")
				fx.say("+1 " + Db.items[r.item].nama, player.pos - Vector2(0, 50))
				sync_world()
			elif r.pesan != "":
				pesan.emit(r.pesan, "energi")
		"sampah":
			var r := sim.pick_trash(int(t.id))
			if r.ok:
				_hand("ambil")
				fx.say(Db.t("Lestari +%s") % Fmt.dec(Db.bal.lestari.per_sampah), player.pos - Vector2(0, 50), Color("b7e07a"))
				sync_world()
			elif r.pesan != "":
				pesan.emit(r.pesan, "energi")
		"sempadan":
			var r := sim.plant_bank(int(t.id))
			if r.ok:
				_hand("tanam", "plant")
				fx.say(Db.t("Lestari +%d") % int(Db.bal.lestari.per_sempadan), player.pos - Vector2(0, 50), Color("b7e07a"))
				sync_world()
			elif r.pesan != "":
				pesan.emit(r.pesan, "bibit_pohon")
		_:
			minta.emit(t.jenis, t.id)


func _hand(sound: String, anim := "interact") -> void:
	Sfx.play(sound)
	Settings.vibrate(18)
	if player.vehicle == "":
		player.play_action(anim, 0.42)


func _work(t: Dictionary) -> void:
	var a: String = t.aksi
	if a == "periksa":
		minta.emit("titik", t.id)
		return
	var why := sim.blocked(t.id, a)
	if why != "":
		pesan.emit(why, "energi" if why.begins_with(Db.t("Energi")) else ("tas" if why.begins_with(Db.t("Muatan")) else t.ikon))
		Sfx.play("tolak", 0.6)
		return
	if player.vehicle != "":
		player.mount("")
	if player.vehicle == "":
		player.face(t.pos - player.pos)
		player.play_action(ANIM[a], 0.52)
	var r := sim.act(t.id, a)
	var v: PalmView = palms[t.id]
	Sfx.play(SUARA[a])
	Settings.vibrate(24 if a == "panen" else 14)
	var at := v.position
	match a:
		"panen":
			_harvest_fx(v, r)
		"siram":
			for i in 10:
				fx.add("ui/titik", at + Vector2(randf_range(-14, 14), -10 - randf() * 8), Vector2(randf_range(-14, 14), 20), 0.45, Color("8fd3ee"), 90.0)
		"sabit", "bersihkan":
			fx.burst("ui/daun_kecil", at + Vector2(0, -4), 12, Color("8cc152"), 70.0, 0.7, 130.0)
		"pupuk", "tanam", "remaja":
			fx.burst("ui/debu", at, 7, Color("a06f42"), 40.0, 0.55, 40.0, 0.7)
		"semprot":
			for i in 8:
				fx.add("ui/debu", at + Vector2(randf_range(-20, 20), -36), Vector2(randf_range(-10, 10), -6), 0.8, Color(0.85, 1.0, 0.9, 0.6))
	refresh_palm(t.id)
	v.shake(1.0 if a in ["panen", "sabit"] else 0.4)
	for k in r.juga:
		refresh_palm(k)
		palms[k].shake(0.4)
	if a == "siram": fx.say(Db.t("Air %d%%") % int(sim.s.palms[t.id].water), at - Vector2(0, 30), Color("a9e2f5"))
	elif a == "pupuk": fx.say(Db.t("Subur %d%%") % int(sim.s.palms[t.id].fertility), at - Vector2(0, 30), Color("b7e07a"))
	elif a == "tanam": fx.say(Db.t("Tertanam"), at - Vector2(0, 24), Color("b7e07a"))


func _harvest_fx(v: PalmView, r: Dictionary) -> void:
	var lot: Dictionary = r.lot
	var top := Mutation.top(lot.m)
	for i in lot.n:
		fx.add("ikon/tbs_" + top, v.position + Vector2(randf_range(-14, 14), -56), Vector2(randf_range(-36, 36), -46), 1.05 + i * 0.12, Color.WHITE, 330.0, 1.0, v.position.y + randf_range(2, 10))
	fx.burst("ui/daun_kecil", v.position + Vector2(0, -52), 8, Color("a3bf4d"), 46.0, 0.9, 90.0)
	var c := Color("fff3d6")
	if not lot.m.is_empty():
		c = Color(Db.get_def("mut", top).warna).lightened(0.25)
		fx.burst("ui/kilau", v.position + Vector2(0, -44), 22, c, 90.0, 1.2, 40.0)
		_shake = 1.0
		Sfx.play("mutasi")
	fx.say("+%s kg" % Fmt.dec(lot.kg), v.position - Vector2(0, 66), c)
	panen.emit(r, v.position)


func toggle_vehicle() -> void:
	if not control or player.busy > 0.0:
		return
	var s := sim.s
	if s.vehicles.is_empty():
		pesan.emit(Db.t("Belum punya kendaraan. Andi menjualnya di bengkel."), "kendaraan")
		return
	var id := ""
	if player.vehicle == "":
		id = s.flags.get("kendaraan_terakhir", "")
		if not s.vehicles.has(id):
			id = s.vehicles.keys()[-1]
	else:
		s.flags["kendaraan_terakhir"] = player.vehicle
	var why := player.mount(id)
	if why != "":
		pesan.emit(why, "kendaraan")
		return
	Sfx.play("mesin" if id != "" and id != "sepeda" else "naik")
	for i in 5: fx.dust(player.pos)


func _arrived() -> void:
	_walk_mark = Vector2.INF
	if _pending.is_empty():
		return
	var t := _pending
	_pending = {}
	if t.jenis == "warga":
		for n in npcs:
			if n.id == t.id:
				t.pos = n.pos
	if player.pos.distance_to(t.pos) < t.r + 16.0:
		var full := describe(t)
		if not full.is_empty():
			use(full)


func _unhandled_input(e: InputEvent) -> void:
	if not control or not (e is InputEventMouseButton) or not e.pressed or e.button_index != MOUSE_BUTTON_LEFT:
		return
	tap(get_canvas_transform().affine_inverse() * e.position)


## Ketuk dunia: berjalan ke sana, dan berinteraksi kalau yang diketuk sebuah sasaran.
func tap(p: Vector2) -> void:
	if player.busy > 0.0:
		return
	var t := _target_at(p)
	_pending = {}
	if not t.is_empty():
		if player.pos.distance_to(t.pos) <= t.r:
			use(t)
			return
		_pending = t
		var side := Vector2(0, 14)
		if t.jenis == "titik":
			side = (player.pos - t.pos).normalized() * 20.0
		p = t.pos + side
	if player.go_to(p):
		_walk_mark = p
	else:
		_pending = {}


# ---------------------------------------------------------------- tiap frame
func _process(delta: float) -> void:
	if sim == null:
		return
	delta = minf(delta, 0.05)
	_t += delta
	var wish := Kendali.move() if control else Vector2.ZERO
	if wish.length() > 0.12:
		_pending = {}
		_walk_mark = Vector2.INF
	if control:
		player.tick(delta, wish, Kendali.run())
	else:
		player.tick(delta, Vector2.ZERO, false) if player.busy > 0.0 else player.advance(delta, 1.6)
	player.position = player.pos.round()
	_camera(delta, false)
	props.update_view(view)
	props.fade_over(player.pos, delta)
	var near := view.grow(70)
	for n in npcs:
		var vis := near.has_point(n.pos)
		n.visible = vis
		if not Game.paused or n.talking > 0.0:
			n.tick(delta, sim.s, vis)
		if vis: n.bounce(_t)
	var shift := sim.s.hour >= 7.0 and sim.s.hour < 17.0
	for c in crew:
		c.visible = shift and near.has_point(c.pos)
		if shift and not Game.paused:
			c.tick(delta, c.visible)
	var big := view.grow_individual(60, 20, 60, 100)
	for k in palms:
		var v: PalmView = palms[k]
		v.visible = big.has_point(v.position)
		if v.visible:
			v.tick(delta)
			v.fade(player.pos, delta)
			if v.glow.a > 0.0 and randf() < delta * 2.2:
				fx.add("ui/kilau", v.position + Vector2(randf_range(-26, 26), randf_range(-70, -34)), Vector2(0, -7), 1.0, v.glow.lightened(0.3))
	for id in houses:
		_fade_house(houses[id], delta)
	for id in lots:
		if sim.s.has_fac(id): _fade_house(lots[id], delta)
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.08
		target = _find_target() if control else {}
	_ring.visible = not target.is_empty() or _walk_mark != Vector2.INF
	if _ring.visible:
		_ring.position = (target.pos if _walk_mark == Vector2.INF else _walk_mark) + Vector2(0, 2)
		_ring.modulate.a = 0.65 + 0.3 * sin(_t * 5.0)
	life.tick(delta, view, light.night, grid, WeatherLogic.is_wet(sim.s.weather))
	life.modulate = Color(0.2, 0.2, 0.2) if light.night > 0.5 else Color.WHITE
	_lights()
	light.camera_pos = view.position
	light.tick(delta, sim.s, view.size)
	sky.tick(delta, sim.s, view.size, view.position, fx, view)
	var wind: float = {"angin": 3.2, "petir": 2.4, "deras": 1.8}.get(sim.s.weather, 1.0)
	plant_mat.set_shader_parameter("angin", wind if Settings.values.goyang else 0.0)
	if player.vehicle != "" and player.speed_now > 60.0 and randf() < delta * 14.0:
		fx.dust(player.pos)
	_sound()


func _fade_house(sp: Sprite2D, delta: float) -> void:
	var p := player.pos
	var hide := sp.position.y > p.y + 2.0 and Rect2(sp.position + sp.offset, sp.region_rect.size).grow(-4).has_point(p - Vector2(0, 16))
	var goal := 0.45 if hide else 1.0
	if sp.modulate.a != goal:
		sp.modulate.a = move_toward(sp.modulate.a, goal, delta * 4.0)


func _camera(delta: float, snap: bool) -> void:
	var size := get_viewport_rect().size
	var look := player.pos + Vector2(0, -20)
	if player.vehicle != "":
		look += player.facing() * minf(60.0, player.speed_now * 0.22)
	_cam_pos = look if snap else _cam_pos.lerp(look, 1.0 - exp(-delta * 7.0))
	var tl := _cam_pos - size * 0.5
	var lim := Vector2(Db.map.w, Db.map.h) * 32.0 - size
	tl.x = clampf(tl.x, 0.0, lim.x) if lim.x > 0.0 else lim.x * 0.5
	tl.y = clampf(tl.y, 0.0, lim.y) if lim.y > 0.0 else lim.y * 0.5
	_shake = maxf(0.0, _shake - delta * 3.0)
	if _shake > 0.0 and Settings.values.goyang:
		tl += Vector2(sin(_t * 61.0), cos(_t * 47.0)) * 2.4 * _shake
	var k := float(Settings.pixel_scale)
	tl = (tl * k).round() / k
	cam.position = tl
	view = Rect2(tl, size)


func _lights() -> void:
	var n := light.night
	light.lights = []
	var o := view.position
	if n > 0.12:
		for l in Db.map.lampu:
			var p := Vector2(l[0], l[1] - 40)
			if view.grow(120).has_point(p):
				light.lights.append([p - o, 172.0, _dim(Color(1.0, 0.74, 0.40), n)])
		for id in houses:
			var p: Vector2 = houses[id].position + Vector2(0, -20)
			if view.grow(100).has_point(p) and (sim.s.hour < 22.5 and sim.s.hour > 5.0):
				light.lights.append([p - o, 116.0, _dim(Color(0.92, 0.60, 0.28), n * 0.7)])
		light.lights.append([player.pos - Vector2(0, 16) - o, 112.0, _dim(Color(0.52, 0.42, 0.30), n)])
		if player.vehicle not in ["", "sepeda"]:
			light.lights.append([player.pos + player.facing() * 78.0 - Vector2(0, 10) - o, 104.0, _dim(Color(0.85, 0.8, 0.6), n)])
		if not WeatherLogic.is_wet(sim.s.weather):
			for g in life.glow_points():
				light.lights.append([g[0] - o, 15.0, _dim(Color(0.6, 0.75, 0.2), n * g[1])])
	for k in palms:
		var v: PalmView = palms[k]
		if v.visible and v.glow.a > 0.0:
			light.lights.append([v.position + Vector2(0, -46) - o, 80.0, _dim(v.glow, (0.10 + 0.75 * n) * (0.85 + 0.15 * sin(_t * 2.6 + v.position.x)))])


static func _dim(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, 1.0)


func _sound() -> void:
	var s := sim.s
	Sfx.ambience("hujan", sky.rain * 0.9)
	var river := clampf(1.0 - (absf(player.pos.x - 2320.0) - 120.0) / 260.0, 0.0, 1.0)
	Sfx.ambience("sungai", river * 0.8)
	Sfx.ambience("burung", (0.55 if player.pos.y > 620.0 else 1.0) * (1.0 - light.night) * (0.0 if sky.rain > 0.1 else 1.0))
	Sfx.ambience("jangkrik", light.night * (0.0 if sky.rain > 0.1 else 0.7))
	Sfx.ambience("mesin", clampf(player.speed_now / 200.0, 0.25, 1.0) * 0.5 if player.vehicle not in ["", "sepeda"] else 0.0)
	var where := area()
	var tune := "desa"
	if light.night > 0.75: tune = "malam"
	elif s.events.any(func(e): return e.id == "festival") and where == Db.t("Desa Sotek"): tune = "event"
	elif where in [Db.t("Kota Kabupaten"), Db.t("Pelabuhan"), Db.t("Pabrik")]: tune = "pasar"
	elif where in [Db.t("Kebun Pemula"), Db.t("Perkebunan Rakyat"), Db.t("Pekarangan Usaha"), Db.t("Lahan Timur"), Db.t("Hutan Lindung")]: tune = "perkebunan"
	Sfx.music(tune)


func area() -> String:
	for w in Db.map.wilayah:
		var r: Array = w.rect
		if Rect2(r[0], r[1], r[2], r[3]).has_point(player.pos):
			_place = w.nama
			return w.nama
	return _place
