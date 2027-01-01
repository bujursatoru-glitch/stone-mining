class_name World
extends Node2D
## Dunia permainan: menyusun medan, benda, orang, lalu meneruskan niat pemain ke Sim atau UI.

signal minta(kind: String, id: String)        ## perlu layar: warga, pintu, papan, lot, petunjuk, tidur
signal pesan(teks: String, ikon: String)
signal panen(hasil: Dictionary, at: Vector2)
signal takarir_baru(nama: String, teks: String, lama: float)      ## kalimat adegan di dekat pemain

const LABEL := {"bersihkan": "Bersihkan lahan", "tanam": "Tanam bibit", "sabit": "Sabit gulma", "siram": "Siram", "pupuk": "Beri pupuk", "semprot": "Kendalikan hama", "panen": "Panen", "remaja": "Remajakan", "periksa": "Periksa pohon"}
## Tindakan -> [animasi, lama detik, saat alat mengenai sasaran 0..1]
const GERAK := {"bersihkan": ["cangkul", 0.92, 0.55], "tanam": ["tanam", 0.95, 0.55], "sabit": ["sabit", 0.72, 0.5], "siram": ["siram", 0.95, 0.35], "pupuk": ["pupuk", 0.9, 0.45], "semprot": ["semprot", 0.9, 0.3], "panen": ["panen", 1.05, 0.6], "remaja": ["cangkul", 1.0, 0.55]}
const SUARA := {"bersihkan": "cangkul", "tanam": "tanam", "sabit": "sabit", "siram": "siram", "pupuk": "tabur", "semprot": "semprot", "panen": "panen", "remaja": "cangkul"}
const GARAPAN := ["titik", "hutan", "sampah", "sempadan", "bedeng", "kejadian"]
const LANGKAH := 0.05                ## langkah waktu terbesar per bingkai, sama untuk jam dan seluruh isi dunia
const EMBER := 128.0                 ## sasaran dan bangunan dikelompokkan per kotak ini supaya yang jauh tidak pernah diperiksa
const DUDUKAN := ["bangku", "sumur", "wastafel"]
const PAPAN := {"papan_griya": "proyek"}      ## papan yang membuka halaman tempat tanpa pintu
const RAMAI := ["pasar_kab", "pasar_baru", "alun_alun", "swalayan", "terminal", "pelelangan"]
const MESIN := ["pabrik", "tambang"]
## Suara khas satu jenis tempat: [nama suara, titiknya, jarak terdengar, kuat]. Hanya terdengar selama tempatnya buka.
const KHAS := [["kafe", ["kafe"], 240.0, 0.75], ["cuci", ["laundry"], 210.0, 0.6], ["dapur", ["dapur_mbg"], 300.0, 0.7], ["bengkel", ["bengkel"], 280.0, 0.65]]
const SEKOLAH := ["sd_lapangan", "smp_lapangan", "sma_lapangan"]
const PANTAI := ["pantai", "pantai2", "dermaga_pantai"]
const BERPINTU := ["kopdes", "dapur_mbg", "kafe", "laundry"]        ## punya gambar buka dan tutup

var sim: Sim
var grid := WorldGrid.new()
var player := Pemain.new()
var cam := Camera2D.new()
var flat := Node2D.new()
var sorted := Node2D.new()
var fx := Fx.new()
var dust := Fx.new()               ## debu dan cipratan roda, di bawah semua benda berdiri
var props := PropStream.new()
var light := Cahaya.new()
var sky: Langit
var life := Hidup.new()
var hewan := Hewan.new()
var _ukur := Node2D.new()               ## batang kemajuan di atas pohon yang sedang didekati
var ground := Terrain.new()
var shade := Bayangan.new()
var traffic := Lalin.new()
var penduduk := Penduduk.new()
var lapangan := Lapangan.new()
var tumpang := Tumpangan.new(self)
var dekor := Dekor.new()
var ramai := Keramaian.new()
var gawat := Gawat.new()
var pengikut := Pengikut.new(self) ## kucing yang ikut kalau setelannya punya teman
var duo := Duo.new()               ## Reza Auditore dan Ladesh Gimank
var drama := Drama.new()           ## kejadian kecil antarwarga di dekat pemain
var kampung := Kampung.new()       ## dramok semua warga: salah paham, warung, jalan desa, perkebunan, rumah
var meme := Meme.new()             ## Semesta Meme: Spadermen Kampung, monyet dan bonekanya, geng buah, kucing tepuk tangan
var _lirik := Vector2.ZERO         ## geseran kamera ke arah adegan yang sedang ditonton
var raga := Raga.new()
var folk: Array[Warga] = []           ## warga biasa
var parked := {}                      ## id kendaraan -> Kendaraan
var plant_mat := ShaderMaterial.new()
var npcs: Array[Warga] = []
var bertanda: Array[Warga] = []       ## yang punya urusan dengan pemain, tokoh maupun warga biasa
var crew: Array[Pekerja] = []
var palms := {}                       ## "lahan:titik" -> PalmView
var lots := {}                        ## id bangunan -> Sprite2D
var houses := {}
var target := {}                      ## sasaran tombol interaksi: {jenis, id, pos, teks, ikon}
var garapan := {}                     ## sasaran tombol aksi: pohon, barang hutan, sampah, atau sempadan
var dekat_kendaraan := false
var tool := "auto"
var control := true                   ## false saat ada layar terbuka
var view := Rect2(0, 0, 640, 360)
var _t := 0.0
var _mau := ""                        ## tombol yang ditekan saat pemain masih sibuk: dijalankan begitu selesai
var _mau_sisa := 0.0
var _targets := {}                    ## Vector2i(ember) -> Array sasaran diam
var _rumah := {}                      ## Vector2i(ember 512 px) -> Array id bangunan
var _rumah_view := Rect2i()
var _rumah_dekat := []
var _scan := 0.0
var _trunk := {}
var _lot_solid := {}
var _ring := Sprite2D.new()
var _bridge := Node2D.new()
var _lit := {}                        ## id bangunan -> jendela menyala
var _later: Array = []                ## [detik tersisa, Callable]
var _menyala := true                   ## masih ada jendela yang mungkin perlu dipadamkan
var tanda_sawit: TandaSawit
var sinema: Sinema
var _sawit: Array[PalmView] = []       ## pohon sawit yang terlihat pada bingkai ini
var _segar: Array = []                ## pohon yang gambarnya menunggu disegarkan sesudah pergantian jam
var _mark_n := 0
var _basah := 0.0
var _gersang := 0.35
var _sungai := 0.5
var _smoke := 0.0
var _griya := {}                      ## id -> rumah yang sedang dibangun
var _forage := {}
var _trash := {}
var _bank := {}
var _cam_pos := Vector2.ZERO
var _daerah := {}                     ## {nama, kotak, suasana} daerah tempat pemain berada
var _daerah_t := 0.0
var _shake := 0.0


func setup(a: Sim) -> void:
	sim = a
	_basah = sim.s.basah
	_gersang = sim.s.gersang
	_sungai = sim.s.sungai
	plant_mat.shader = preload("res://world/goyang.gdshader")
	add_child(ground)
	flat.z_index = 2
	add_child(flat)
	flat.add_child(_bridge)
	Art.put(_ring, "ui/sorot")
	_ring.offset = Vector2(-24, -14)
	_ring.visible = false
	flat.add_child(_ring)
	shade.z_index = 3
	shade.casters = _still_shadows
	shade.movers = _live_shadows
	shade.kaki = _kaki
	add_child(shade)
	sorted.y_sort_enabled = true
	sorted.z_index = 4
	add_child(dust)
	add_child(sorted)
	life.z_index = 6
	add_child(life)
	life.setup(sorted)
	_ukur.z_index = 7
	_ukur.draw.connect(_gambar_ukur)
	add_child(_ukur)
	fx.z_index = 7
	add_child(fx)
	add_child(props)
	props.setup(sorted, flat, plant_mat)
	add_child(light)
	sky = Langit.new(light)
	add_child(sky)
	sky.guntur.connect(func(): penduduk.reaksi.bising(player.pos, 1.3))
	var kabel := Kabel.new()
	kabel.z_index = 6
	kabel.w = self
	add_child(kabel)
	for d in Db.map.dermaga:
		var plank := Art.sprite("obj/papan_dermaga")
		plank.position = Vector2(d[0], d[1]) * 32.0
		flat.add_child(plank)
	for b in Db.map.bangunan:
		houses[b.id] = _building(b.sprite, Vector2(b.x, b.y), b.id)
		var eb := Vector2i(floori(b.x / 512.0), floori(b.y / 512.0))
		if not _rumah.has(eb):
			_rumah[eb] = []
		_rumah[eb].append(b.id)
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
		lots[l.id] = _building("papan_lot", Vector2(l.x, l.y), l.id)
	for i in Db.map.proyek.size():
		var g: Array = Db.map.proyek[i]
		_griya["griya%d" % i] = _building(Griya.gambar(sim.s, i), Vector2(g[0], g[1]), "griya%d" % i)
	refresh_lots()
	refresh_bridge()
	add_child(penduduk)
	penduduk.siapkan(self)
	add_child(traffic)
	traffic.siapkan(self)
	player.setup(grid, sim)
	player.lalin = traffic
	player.benturan.connect(_bump)
	player.mogok.connect(_broke)
	player.ganti_skin.connect(func(): pengikut.atur())
	sorted.add_child(player)
	add_child(dekor)
	dekor.siapkan(self)
	add_child(lapangan)
	lapangan.siapkan(self)
	refresh_parked()
	add_child(hewan)
	hewan.siapkan(self)
	add_child(raga)                                    # sebelum penduduk: warga menanyakan kursi yang dipakai pemain
	raga.siapkan(self)
	penduduk.atur_ulang()
	add_child(ramai)
	ramai.siapkan(self)
	add_child(gawat)
	gawat.siapkan(self)
	drama.siapkan(self)
	duo.siapkan(self)
	Art.atur_sosial(Settings.tier() > 0)
	Settings.berubah.connect(_atur_mutu)
	kampung.siapkan(self)
	meme.siapkan(self)
	pengikut.atur()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(cam)
	cam.make_current()
	_cam_pos = player.pos
	sync_world()
	refresh_crew()
	tanda_sawit = TandaSawit.new(self)
	add_child(tanda_sawit)
	sinema = Sinema.new(self)
	add_child(sinema)
	sim.kabar.connect(_on_kabar)
	_build_targets()
	_camera(0.0, true)
	ground.update_view(view, true)


## Bangunan yang mungkin terlihat atau bercahaya di sekitar layar. Daftarnya hanya dihitung ulang kalau kamera berpindah ember.
func _dekat_rumah() -> Array:
	var r := view.grow_individual(200, 60, 200, 260)
	var a := Vector2i((r.position / 512.0).floor())
	var b := Vector2i((r.end / 512.0).floor())
	var k := Rect2i(a, b - a)
	if k == _rumah_view and not _rumah_dekat.is_empty():
		return _rumah_dekat
	_rumah_view = k
	_rumah_dekat = []
	_mark_n += 1                         # bayangan bangunan yang baru masuk layar perlu digambar
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			_rumah_dekat.append_array(_rumah.get(Vector2i(x, y), []))
	return _rumah_dekat


## Bangunan beserta jendela menyala yang baru terlihat malam hari.
func _building(img: String, at: Vector2, id: String) -> Sprite2D:
	var sp := Art.sprite("bgn/" + img)
	sp.position = at
	sorted.add_child(sp)
	var lamp := Sprite2D.new()
	lamp.visible = false
	sp.add_child(lamp)
	_lit[id] = lamp
	_dress_house(id, sp, img)
	return sp


func _dress_house(id: String, sp: Sprite2D, img: String) -> void:
	Art.put(sp, "bgn/" + img)
	sp.set_meta("sprite", img)
	var has := Art.has("malam/" + img)
	_lit[id].set_meta("ada", has)
	if has:
		Art.put(_lit[id], "malam/" + img)
	else:
		_lit[id].visible = false


# ---------------------------------------------------------------- bayangan
func _still_shadows(pen: Bayangan) -> void:
	for k in props.active:
		for sp: Sprite2D in props.active[k]:
			if sp.get_parent() == sorted and sp.region_rect.size.y > 9.0:
				pen.cast_sprite(sp, sp.position)
	for k in palms:
		var v: PalmView = palms[k]
		if v.shown != "obj/lubang":
			pen.cast_sprite(v.body, v.position)
	for h in [[houses, _dekat_rumah()], [lots, lots.keys()], [_griya, _griya.keys()]]:
		for id in h[1]:
			var sp: Sprite2D = h[0][id]
			var img: String = sp.get_meta("sprite")
			var d: Dictionary = Art.houses.get(img, {})
			if d.is_empty() or d.tapak[2] < 20:
				pen.cast_sprite(sp, sp.position)
			else:
				pen.cast_block(sp.position, d.tapak[0], d.tapak[1], d.tapak[2], clampf(sp.region_rect.size.y - d.tapak[2] * 1.1, 26.0, 74.0))
	for h in [_forage, _trash, _bank]:
		for i in h:
			pen.cast_sprite(h[i], h[i].position)
	dekor.bayangan(pen)


func _live_shadows(pen: Bayangan) -> void:
	for n in penduduk.tampak:
		if n.alas <= 0.0: pen.cast_sprite(n.body, n.position)
	for n: Tokoh in meme.tampak():
		if n.alas <= 0.0 and n.body.rotation == 0.0: pen.cast_sprite(n.body, n.position)
	for n in crew:
		if n.visible:
			pen.cast_sprite(n.body, n.position)
	for k in penduduk.bola:
		pen.cast_sprite(penduduk.bola[k].body, penduduk.bola[k].position)
	for sp in life.casters() + hewan.bayangan():
		pen.cast_sprite(sp, sp.position)
	for id in parked:
		if parked[id].visible: pen.cast_sprite(parked[id].body, parked[id].position)
	for m in traffic.tampak:
		if m.node.visible: pen.cast_sprite(m.node.body, m.node.position)
	if player.visible:
		pen.cast_sprite(player.body, player.position)


## Kaki dan roda yang menapak: [letak, setengah lebar noda].
func _kaki() -> Array:
	var l := []
	for n in penduduk.tampak:
		if n.alas <= 0.0: l.append([n.position, 11.0])
	for n: Tokoh in meme.tampak(): l.append([n.position, 11.0 if n.tinggi_badan > 40.0 else 8.0])
	for n in crew:
		if n.visible: l.append([n.position, 11.0])
	for m in traffic.tampak:
		if m.node.visible: l.append([m.node.position, minf(46.0, m.node.body.region_rect.size.x * 0.46)])
	if player.visible and not player.afloat():
		l.append([player.position, 11.0 if player.vehicle == "" else minf(46.0, player.body.region_rect.size.x * 0.46)])
	return l


# ---------------------------------------------------------------- kendaraan yang diparkir
func refresh_parked() -> void:
	for id in parked.keys():
		grid.remove_solid(parked[id].solid)
		grid.refresh_path(parked[id].solid.grow(10))
		parked[id].queue_free()
	parked.clear()
	for id in sim.s.vehicles:
		if id == player.vehicle or Properti.disewa(sim.s, id):
			continue
		var v: Dictionary = sim.s.vehicles[id]
		if not v.has("x"):
			Business.park(sim.s, id)
		var def := Db.get_def("vehicle", id)
		var air: bool = def.get("air", false)
		var half := Vector2(def.badan[0], def.badan[1])
		var at := grid.unstuck(Vector2(v.x, v.y), half, air)
		v.x = at.x
		v.y = at.y
		var cargo := 0.0
		for l in v.get("lots", []): cargo += l.kg
		var k := Kendaraan.new(Pemain.varian_of(id, cargo, false), at, int(v.get("arah", 4)))
		k.solid = Rect2(at - half * 0.8, half * 1.6)
		if not air:
			grid.add_solid(k.solid)
			grid.refresh_path(k.solid.grow(10))
		if air:
			k.z_index = -1
		sorted.add_child(k)
		parked[id] = k


# ---------------------------------------------------------------- penyelarasan dengan keadaan
func _on_kabar(kind: String, data: Dictionary) -> void:
	match kind:
		"pohon":
			refresh_palm(data.key)
			if data.apa == "mutasi" and view.has_point(palms[data.key].position):
				var p: Palm = sim.s.palms[data.key]
				var c := Color(Db.get_def("mut", Mutation.top(p.mutation_ids)).warna)
				fx.burst("ui/kilau", palms[data.key].position + Vector2(0, -66), 14, c, 60.0, 1.1, 20.0)
				Sfx.play("mutasi", 0.6)
		"jam":
			Kisah.tandai(self)
			refresh_pintu()
			if int(sim.s.hour) % 6 == 0:
				_segar = palms.keys()                    # dicicil di _process
				refresh_griya()
		"langit":
			pesan.emit(Db.t("Rintik pertama turun. Warga mencari tempat berteduh.") if data.apa == "turun" else Db.t("Hujan reda. Jalan masih licin, tapi udaranya enak."), WeatherLogic.ikon(sim.s))
			penduduk.reaksi.langit(data.apa)
		"bedeng", "dekor", "kasus":
			dekor.segarkan()
		"cerita":                                       # benda langkahnya datang, bekas penutupnya tertinggal
			dekor.segarkan()
			if data.apa == "usai":
				refresh_griya()


func refresh_palm(k: String) -> void:
	var v: PalmView = palms[k]
	var was := v.shown
	v.refresh(sim.s, sim.can_reach_parcel(k))
	if v.shown != was:
		_mark_n += 1
	if v.tall != _trunk.has(k):
		var r := Rect2(v.position - Vector2(6, 7), Vector2(12, 9))
		if v.tall:
			grid.add_solid(r)
			_trunk[k] = r
		else:
			grid.remove_solid(r)
			_trunk.erase(k)
		grid.refresh_path(r.grow(18))
		_mark_n += 1
		if v.tall and player.grid != null and grid.blocked(player.pos, player.half):
			player.pos = grid.unstuck(player.pos, player.half)


func refresh_all_palms() -> void:
	for k in palms:
		refresh_palm(k)


func refresh_lots() -> void:
	for id in lots:
		var built := sim.s.has_fac(id)
		_dress_house(id, lots[id], id if built else "papan_lot")
		_mark_n += 1
		if built and not _lot_solid.has(id):
			var d: Array = Art.houses[id].tapak
			var r := Rect2(lots[id].position + Vector2(d[0], -d[2]), Vector2(d[1] - d[0], d[2]))
			grid.add_solid(r)
			_lot_solid[id] = r
			grid.refresh_path(r.grow(18))
			if player.grid != null:
				player.pos = grid.unstuck(player.pos, player.half)
	_dress_house("rumah", houses.rumah, "rumah%d" % (1 + int(sim.s.fac("rumah").get("lv", 0))))
	refresh_pintu()


## Pintu gulung dan jendela tempat usaha mengikuti jam bukanya.
func refresh_pintu() -> void:
	for id in BERPINTU:
		var g: String = id if Tempat.buka(sim.s, id) else id + "_tutup"
		if houses[id].get_meta("sprite") != g:
			_dress_house(id, houses[id], g)
			_mark_n += 1


## Rumah Griya Etam mengikuti kemajuan proyeknya.
func refresh_griya() -> void:
	for i in _griya.size():
		var id := "griya%d" % i
		var g := Griya.gambar(sim.s, i)
		if _griya[id].get_meta("sprite") != g:
			_dress_house(id, _griya[id], g)
			_mark_n += 1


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
			var rail := Art.sprite("obj/rel_besi")
			rail.position = Vector2(x * 32 + 16, float(b.y1) * 32 + 34)
			rail.set_meta("jembatan", true)
			sorted.add_child(rail)
			if (x - int(b.x0)) % 2 == 0:
				var truss := Art.sprite("obj/rangka_jembatan")
				truss.position = Vector2(x * 32 + 32, float(b.y0) * 32 + 5)
				truss.set_meta("jembatan", true)
				sorted.add_child(truss)
	if ok:
		if not grid.is_bridge(WorldGrid.bridge_rect().get_center()):
			grid.open_bridge()
			penduduk.buka_jembatan()
			traffic.buka_jembatan()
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
	_sync(_bank, s.bank.keys().map(func(i): return [int(i), "obj/bibit_pohon" if s.day - int(s.bank[i]) < 6 else "obj/" + ["pohon_rambutan0", "pohon_jengkol0", "pohon_karet0"][int(i) % 3], Db.map.sempadan[int(i)]]))


func _sync(have: Dictionary, want: Array) -> void:
	_mark_n += 1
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


## Semua warga, kendaraan, dan rombongan langsung berada di tempat yang semestinya: sesudah tidur atau melompati waktu.
func atur_ulang() -> void:
	Acara.naik = {}
	for e: Drama in panggung(): e.batal()
	penduduk.atur_ulang()
	ramai.atur_ulang()


## Pindah jauh sekaligus: naik ojek, angkutan, atau bangun di tempat lain.
func pindah(p: Vector2) -> void:
	raga.batal()
	for e: Drama in panggung(): e.batal()
	tumpang.lepas()
	player.pos = grid.unstuck(p, player.half, player.afloat())
	sim.s.player_pos = player.pos
	player.stop()
	_camera(0.0, true)
	ground.update_view(view, true)


## Orang yang tinggal di rumah ini.
func penghuni(id: String) -> Array:
	return penduduk.semua.filter(func(n): return n.rumah == id)


## Orang yang sedang berada di dalam bangunan ini.
func di_dalam(id: String) -> Array:
	return penduduk.semua.filter(func(n): return n.inside and n.di == id and n.gaya != "tamu")


## Menyapa seseorang tanpa harus mencarinya di jalan, misalnya saat bertamu.
func sapa(n: Warga) -> void:
	minta.emit("warga" if n.tokoh else "orang", n.id)


## Setelah tidur, memuat, atau perubahan besar.
func refresh_everything() -> void:
	refresh_all_palms()
	refresh_lots()
	refresh_griya()
	refresh_bridge()
	sync_world()
	dekor.segarkan()
	refresh_crew()
	refresh_parked()
	Kisah.tandai(self)
	_build_targets()


# ---------------------------------------------------------------- sasaran interaksi
func _sasaran(t: Dictionary) -> void:
	var k := Vector2i((t.pos / EMBER).floor())
	if not _targets.has(k):
		_targets[k] = []
	_targets[k].append(t)


## Sasaran diam di sekitar titik ini.
func _sekitar(p: Vector2) -> Array:
	var out := []
	var c := Vector2i((p / EMBER).floor())
	for y in range(c.y - 1, c.y + 2):
		for x in range(c.x - 1, c.x + 2):
			out.append_array(_targets.get(Vector2i(x, y), []))
	return out


func _build_targets() -> void:
	_targets = {}
	for k in palms:
		_sasaran({"jenis": "titik", "id": k, "pos": palms[k].position, "r": 46.0})
	for b in Db.map.bangunan:
		for k in b.get("toko", []):
			_sasaran({"jenis": "pintu", "id": k[0], "pos": Vector2(k[2], k[3]), "r": 36.0, "nama": k[1]})
		if not b.has("toko") and b.nama != "":
			_sasaran({"jenis": "pintu", "id": b.id, "pos": Vector2(b.pintu[0], b.pintu[1]), "r": 38.0, "nama": b.nama})
	for l in Db.map.lot:
		_sasaran({"jenis": "lot", "id": l.id, "pos": Vector2(l.x, l.y + 4), "r": 46.0})
	for p in Db.map.petak:
		if not sim.s.parcels.has(p.id):
			_sasaran({"jenis": "papan", "id": p.id, "pos": Vector2(p.papan[0], p.papan[1]), "r": 40.0, "nama": p.nama})
	for b in Db.map.benda:
		if b[0] in ["petunjuk", "papan_info", "papan_hutan"]:
			_sasaran({"jenis": "petunjuk", "id": b[0], "pos": Vector2(b[1], b[2]), "r": 36.0})
		elif PAPAN.has(b[0]):
			_sasaran({"jenis": "pintu", "id": PAPAN[b[0]], "pos": Vector2(b[1], b[2]), "r": 40.0, "nama": Db.t("Papan Griya Etam")})
		elif b[0] in DUDUKAN:
			_sasaran({"jenis": b[0], "id": b[0], "pos": Vector2(b[1], b[2]), "r": 34.0})
	for b in Dekor.dibaca(sim.s):                      # papan kabar yang dipasang warga
		_sasaran({"jenis": "petunjuk", "id": b.gbr, "pos": b.at, "r": 36.0})
	for e in [["sempadan", Db.map.sempadan], ["hutan", Db.map.hutan], ["sampah", Db.map.sampah]]:
		for i in e[1].size():
			_sasaran({"jenis": e[0], "id": str(i), "pos": Vector2(e[1][i][0], e[1][i][1]), "r": 38.0})
	var pintu := {}
	for b in Db.map.bangunan:
		if b.has("pintu"): pintu[b.id] = Vector2(b.pintu[0], b.pintu[1])
	for d in Db.jobs:                    # tempat kerja tanpa pintu (sawah, dermaga, panggung) atau yang pintunya jauh di samping garasi
		if (not Db.shops.has(d.tempat) and not Db.has_def("bangunan", d.tempat)) or (pintu.has(d.tempat) and Tempat.titik(d.tempat).distance_to(pintu[d.tempat]) > 80.0):
			_sasaran({"jenis": "kerja", "id": d.id, "pos": Tempat.titik(d.tempat), "r": 40.0})
	_sasaran({"jenis": "mandi", "id": "mandi", "pos": Tempat.titik("mandi"), "r": 34.0})
	for k in Raga.KURSI:
		_sasaran({"jenis": "kursi", "id": k, "pos": Tempat.titik(k), "r": 30.0})
	for b in Db.map.bedeng:
		_sasaran({"jenis": "bedeng", "id": b[0], "pos": Vector2(b[1], b[2]), "r": 36.0})
	for id in Mancing.TEMPAT:
		_sasaran({"jenis": "mancing", "id": id, "pos": Mancing.titik(id), "r": 34.0})
	if not sim.s.flags.get("jembatan", false):
		_sasaran({"jenis": "petunjuk", "id": "jembatan", "pos": Vector2(Db.map.tempat.jembatan[0], Db.map.tempat.jembatan[1]), "r": 44.0})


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
		"tugas", "acara", "kejadian", "peristiwa", "drama", "duo", "kampung", "meme", "sopir":
			return t
		"perkara":
			return t if player.vehicle == "" else {}
		"bedeng":
			return t.merged({"aksi": Bedeng.aksi(s, t.id), "teks": Bedeng.teks(s, t.id), "ikon": Bedeng.ikon(s, t.id)}, true) if player.vehicle == "" else {}
		"hewan":
			var h := Ternak.cari(s, int(t.id))
			if h.is_empty() or player.vehicle != "":
				return {}
			return t.merged({"teks": Db.t("Ambil %s") % (Db.items[Ternak.jenis(h.j).hasil.item].nama as String).to_lower() if int(h.siap) > 0 else Db.t("Elus %s") % h.nama, "ikon": Ternak.jenis(h.j).ikon}, true)
		"mancing":
			return t.merged({"teks": Db.t("Memancing: %s") % Mancing.teks(s, t.id).to_lower(), "ikon": "pancing"}, true) if player.vehicle == "" and not Tugas.ada(s) else {}
		"umum":
			return t if player.vehicle == "" else {}
		"kerja":
			var j := Kerja.def(t.id)
			return t.merged({"teks": Db.t("Kerja: %s") % j.nama, "ikon": j.ikon}, true) if not Tugas.ada(s) else {}
		"warga", "orang":
			return t.merged({"teks": Db.t("Bicara dengan ") + t.nama, "ikon": "bicara"}, true)
		"kendaraan":
			return t.merged({"teks": (Db.t("Perbaiki ") if s.vehicles[t.id].get("mogok", false) else Db.t("Naik ")) + Db.get_def("vehicle", t.id).nama, "ikon": "kendaraan"}, true) if player.vehicle == "" else {}
		"bangku":
			return t.merged({"teks": Db.t("Duduk sebentar"), "ikon": "tidur"}, true) if player.vehicle == "" and not player.duduk else {}
		"mandi":
			return t.merged({"teks": Db.t("Mandi"), "ikon": "mandi"}, true) if player.vehicle == "" else {}
		"wastafel":
			return t.merged({"teks": Db.t("Cuci tangan"), "ikon": "air"}, true) if player.vehicle == "" else {}
		"kursi":
			return t.merged({"teks": Db.t("Duduk di sini"), "ikon": "kafe"}, true) if player.vehicle == "" and not player.duduk and Tempat.buka(s, "kafe") and not raga.terisi(t.id) else {}
		"sumur":
			return t.merged({"teks": Db.t("Cuci muka dan minum"), "ikon": "air"}, true) if player.vehicle == "" else {}
		"pintu":
			if Kejadian.terlarang(s, t.id):                # sedang terbakar atau tergenang: jangan didekati
				return {}
			if t.id == "rumah":
				return t.merged({"teks": Db.t("Masuk rumah"), "ikon": "tidur"}, true)
			if Tempat.hunian(t.id):
				return t.merged({"teks": Db.t("Ketuk pintu"), "ikon": "rumah"}, true)
			return t.merged({"teks": t.nama, "ikon": Tempat.ikon(t.id)}, true)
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
	var out := []
	for n in penduduk.tampak:
		out.append({"jenis": "warga" if n.tokoh else "orang", "id": n.id, "pos": n.pos, "r": 44.0 if n.tokoh else 38.0, "nama": n.def.nama})
	for id in parked:
		out.append({"jenis": "kendaraan", "id": id, "pos": parked[id].pos, "r": 40.0 + Db.get_def("vehicle", id).badan[0]})
	out.append_array(lapangan.sasaran())
	out.append_array(tumpang.sasaran())
	out.append_array(ramai.sasaran)
	out.append_array(gawat.sasaran())
	for e: Drama in panggung(): out.append_array(e.sasaran())
	out.append_array(traffic.sopir.sasaran())
	out.append_array(hewan.sasaran())
	out.append_array(Kasus.sasaran(sim.s) + Siaga.sasaran(sim.s) + Dunia.sasaran(sim.s))
	return out


## Sasaran terbaik di depan pemain. `lahan` hanya melihat yang bisa digarap; `lebih` melonggarkan jangkauan.
func _find_target(lahan := false, lebih := 0.0) -> Dictionary:
	if tumpang.m != null:
		return tumpang.pilihan(lahan)
	if player.duduk and not lahan and Senja.bisa(sim.s):      # sekali sehari, dari bangku mana saja
		return {"jenis": "senja", "id": "senja", "pos": player.pos, "r": 0.0, "teks": Db.t("Nikmati senja"), "ikon": "matahari_senja"}
	var best := {}
	var top := INF
	var f := player.facing()
	for t in _sekitar(player.pos) + (gawat.sasaran_aksi() if lahan else _npc_targets()):
		if lahan and not t.jenis in GARAPAN:
			continue
		var to: Vector2 = t.pos - player.pos
		var d := to.length()
		var reach: float = t.r + (player.half.x - 7.0) + lebih
		if d > reach:
			continue
		var depan := f.dot(to.normalized())
		var utama := _utama(t)
		if t.jenis == "umum" and depan < -0.2 and not t.get("minta", false):
			utama = minf(utama, 20.0)                      # angkutan di belakang pemain: pintu atau orang di depannya didahulukan
		var score: float = d - 16.0 * depan - utama + (50.0 if t.jenis in ["bangku", "sumur", "wastafel", "kursi"] or (t.id as String).begins_with("halte") else 0.0)
		if score < top:
			var full := describe(t)
			if not full.is_empty() and not (lahan and full.get("aksi", "") == "lihat"):
				top = score
				best = full
	return best


## Didahulukan bila beberapa sasaran berdekatan: titik kerja, lalu angkutan yang sebentar lagi berangkat, lalu orang.
static func _utama(t: Dictionary) -> float:
	match t.jenis:
		"tugas": return t.r + 6.0
		"umum": return 0.0 if t.get("setop", false) else (70.0 if t.get("minta", false) else 42.0)      # yang baru disetop pemain paling utama
		"warga", "acara", "sopir": return 8.0
		"drama", "duo", "kampung": return 34.0
		"meme": return t.get("utama", 6.0)
		"peristiwa": return 10.0
		"kejadian": return t.utama
		"perkara": return 30.0
		"kendaraan": return -24.0                          # punya tombol sendiri, jadi pintu dan orang yang terjangkau didahulukan
	return 0.0


## Sasaran di bawah jari atau kursor.
func _target_at(p: Vector2) -> Dictionary:
	var best := {}
	var top := INF
	for t in _sekitar(p) + _sekitar(p + Vector2(0, 90)).filter(func(e): return e.pos.y > p.y + EMBER) + _npc_targets():
		var tall: float = {"warga": 54.0, "orang": 54.0, "kendaraan": 44.0, "pintu": 54.0, "lot": 50.0, "papan": 34.0, "tugas": 56.0, "acara": 44.0, "peristiwa": 50.0, "kejadian": 50.0, "bedeng": 26.0}.get(t.jenis, 20.0)
		if t.jenis == "titik" and palms[t.id].tall:
			tall = 92.0
		var box := Rect2(t.pos - Vector2(22, tall), Vector2(44, tall + (26 if t.jenis == "pintu" else 14)))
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
## Tombol interaksi (E): bicara, buka pintu, baca papan, naik kendaraan, atau garap yang ada di depan.
func interact() -> void:
	if not control:
		return
	if player.busy > 0.0:
		_ingat("interaksi")
		return
	target = _find_target()
	if target.is_empty():
		target = _find_target(false, 12.0)          # baru saja lewat selangkah: tetap dianggap kena
	if not target.is_empty():
		use(target)
	else:
		_ingat("interaksi")


## Tombol aksi (Spasi): pakai alat pada pohon atau barang di dekat pemain. Di kendaraan menjadi klakson.
func act() -> void:
	if not control:
		return
	if player.vehicle != "":
		if player.vehicle != "sepeda" and not player.afloat():
			Sfx.play("klakson", 0.7)
			traffic.klakson(player.pos)
			penduduk.reaksi.bising(player.pos)
		return
	if player.busy > 0.0:
		_ingat("aksi")
		return
	garapan = _find_target(true)
	if not garapan.is_empty():
		use(garapan)
	else:
		interact()


func _ingat(apa: String) -> void:
	_mau = apa
	_mau_sisa = 0.45


func use(t: Dictionary) -> void:
	player.stop()
	player.face(t.pos - player.pos)
	match t.jenis:
		"titik":
			_work(t)
		"warga", "orang":
			var n: Warga = penduduk.per_id[t.id]
			penduduk.obrolan.putus(n)
			penduduk.balon.diam(n)
			n.talking = 1.0
			if not n.terpaku():
				n.face(player.pos - n.pos)
			player.bicara = true
			minta.emit(t.jenis, t.id)
		"kendaraan":
			if sim.s.vehicles[t.id].get("mogok", false):
				minta.emit("mogok", t.id)
			else:
				_mount(t.id)
		"tugas":
			lapangan.pakai(t)
		"kejadian":
			gawat.pakai(t)
		"tumpang":
			tumpang.minta_berhenti()
		"umum":
			if t.get("setop", false):
				player.play_action("lambai", 0.9)
				traffic.setop(traffic.per_id[t.id])
			else:
				minta.emit("umum", t.id)
		"perkara":
			_perkara(t)
		"bedeng":
			_bedeng(t)
		"mancing":
			_mancing(t)
		"hewan":
			_hand("ambil", "ambil", 0.7)
			var r := hewan.sapa(int(t.id))
			fx.say(r[0], player.pos - Vector2(0, 58), Color("ffd9a0"))
			Sfx.play(r[1], 0.6)
		"bangku":
			player.sit(t.pos + Vector2(0, 1))
			Sfx.play("naik", 0.4)
		"drama":
			drama.pakai()
		"duo":
			duo.pakai()
		"kampung":
			kampung.pakai()
		"meme":
			meme.pakai_pada(t.id)
		"senja":
			player.duduk = true
			minta.emit("senja", "")
		"mandi":
			raga.mandi()
		"wastafel":
			raga.cuci_tangan()
		"kursi":
			raga.duduk(t.id)
			Sfx.play("naik", 0.4)
		"sumur":
			_hand("siram", "cuci_tangan", 1.4)
			Badan.cuci_tangan(sim.s)
			Badan.ubah(sim.s, "a", 24.0)
			if int(sim.s.flags.get("sumur", 0)) != sim.s.day:
				sim.s.flags["sumur"] = sim.s.day
				sim.s.energy = minf(sim.s.max_energy(), sim.s.energy + 6.0)
				fx.say(Db.t("Segar! Energi +6"), player.pos - Vector2(0, 58), Color("a9e2f5"))
		"hutan":
			var r := sim.pick_forage(int(t.id))
			if r.ok:
				_hand("ambil")
				fx.say("+1 " + Db.items[r.item].nama, player.pos - Vector2(0, 58))
				sync_world()
			elif r.pesan != "":
				pesan.emit(r.pesan, "energi")
		"sampah":
			var r := sim.pick_trash(int(t.id))
			if r.ok:
				_hand("ambil")
				fx.say(Db.t("Lestari +%s") % Fmt.dec(Db.bal.lestari.per_sampah), player.pos - Vector2(0, 58), Color("b7e07a"))
				sync_world()
			elif r.pesan != "":
				pesan.emit(r.pesan, "energi")
		"sempadan":
			var r := sim.plant_bank(int(t.id))
			if r.ok:
				_hand("tanam", "tanam", 0.95)
				fx.say(Db.t("Lestari +%d") % int(Db.bal.lestari.per_sempadan), player.pos - Vector2(0, 58), Color("b7e07a"))
				sync_world()
			elif r.pesan != "":
				pesan.emit(r.pesan, "bibit_pohon")
		_:
			minta.emit(t.jenis, t.id)


## Bekas pencurian di kebun atau barang yang tercecer.
func _perkara(t: Dictionary) -> void:
	_hand("ambil" if t.ikon != "periksa" else "ketik", "ambil", 0.8)
	_after(0.76, func():
		var teks := Siaga.ambil(sim) if t.id == "temuan" else Kasus.periksa(sim, int(t.id.get_slice(":", 1)))
		if teks != "":
			fx.burst("ui/kilau", t.pos - Vector2(0, 8), 8, Color("ffd84d"), 42.0, 0.7, 30.0)
			Sfx.play("temuan", 0.7)
			pesan.emit(teks, t.ikon)
			dekor.segarkan())


## Bedengan sayur: siram dan panen langsung dikerjakan, menanam memilih benihnya dulu.
func _bedeng(t: Dictionary) -> void:
	match Bedeng.aksi(sim.s, t.id):
		"tanam": minta.emit("bedeng", t.id)
		"lihat": pesan.emit(Bedeng.teks(sim.s, t.id), Bedeng.ikon(sim.s, t.id))
		"siram":
			var why := Bedeng.siram(sim, t.id)
			if why != "":
				pesan.emit(why, "energi")
				return
			_hand("siram", "siram", 0.95)
			for i in 8:
				fx.add("ui/titik", t.pos + Vector2(randf_range(-18, 18), -12 - randf() * 8), Vector2(randf_range(-12, 12), 20), 0.45, Color("8fd3ee"), 90.0)
		"panen":
			var r := Bedeng.panen(sim, t.id)
			_hand("ambil", "ambil", 0.8)
			fx.burst("ui/daun_kecil", t.pos - Vector2(0, 8), 8, Color("8cc152"), 50.0, 0.7, 110.0)
			fx.say("+%d %s" % [r.n, Db.items[r.item].nama], player.pos - Vector2(0, 58), Color("b7e07a"))
			if r.sekolah:
				pesan.emit(Db.t("Panen kebun sekolah diteruskan ke Dapur MBG. Kamu membawa pulang seikat."), "mbg")


## Lempar kail, tunggu sebentar, lalu tarik lewat permainan keterampilan.
func _mancing(t: Dictionary) -> void:
	var why := Mancing.bisa(sim.s, t.id)
	if why != "":
		Sfx.play("tolak", 0.6)
		pesan.emit(why, "pancing")
		return
	player.face(Mancing.arah(t.id), true)
	_hand("pancing", "pancing", 1.7)
	_after(1.55, minta.emit.bind("kail", t.id))


func _hand(sound: String, anim := "ambil", secs := 0.7) -> void:
	Settings.vibrate(18)
	if player.vehicle == "":
		player.play_action(anim, secs)
		_after(secs * 0.4, Sfx.play.bind(sound))
	else:
		Sfx.play(sound)


## Jalankan sebentar lagi, misalnya saat mata cangkul menyentuh tanah.
func _after(secs: float, cb: Callable) -> void:
	_later.append([secs, cb])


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
		dismount()
	var g: Array = GERAK[a]
	var wait := 0.0
	if player.vehicle == "":
		player.face(t.pos - player.pos, true)
		player.play_action(g[0], g[1])
		wait = g[1] * g[2]
	var r := sim.act(t.id, a)
	_after(wait, _work_fx.bind(t.id, a, r))


## Yang terlihat dan terdengar saat alat benar-benar mengenai sasaran.
func _work_fx(id: String, a: String, r: Dictionary) -> void:
	var v: PalmView = palms[id]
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
	refresh_palm(id)
	v.shake(1.0 if a in ["panen", "sabit"] else 0.4)
	for k in r.juga:
		refresh_palm(k)
		palms[k].shake(0.4)
	if a == "siram": fx.say(Db.t("Air %d%%") % int(sim.s.palms[id].water), at - Vector2(0, 30), Color("a9e2f5"))
	elif a == "pupuk": fx.say(Db.t("Subur %d%%") % int(sim.s.palms[id].fertility), at - Vector2(0, 30), Color("b7e07a"))
	elif a == "tanam": fx.say(Db.t("Tertanam"), at - Vector2(0, 24), Color("b7e07a"))


func _harvest_fx(v: PalmView, r: Dictionary) -> void:
	var lot: Dictionary = r.lot
	var top := Mutation.top(lot.m)
	for i in lot.n:
		fx.add("ikon/tbs_" + top, v.position + Vector2(randf_range(-14, 14), -60), Vector2(randf_range(-36, 36), -46), 1.15 + i * 0.12, Color.WHITE, 330.0, 1.0, v.position.y + randf_range(2, 10))
	fx.burst("ui/daun_kecil", v.position + Vector2(0, -60), 8, Color("a3bf4d"), 46.0, 0.9, 90.0)
	var c := Color("fff3d6")
	if not lot.m.is_empty():
		c = Color(Db.get_def("mut", top).warna).lightened(0.25)
		fx.burst("ui/kilau", v.position + Vector2(0, -56), 22, c, 90.0, 1.2, 40.0)
		_shake = 1.0
		Sfx.play("mutasi")
	fx.say("+%s kg" % Fmt.dec(lot.kg), v.position - Vector2(0, 74), c)
	panen.emit(r, v.position)


func _nearest_parked(reach := 78.0) -> String:
	var best := ""
	var top := reach
	for id in parked:
		var d: float = parked[id].pos.distance_to(player.pos) - Db.get_def("vehicle", id).badan[0]
		if d < top:
			top = d
			best = id
	return best


func toggle_vehicle() -> void:
	if not control or player.busy > 0.0:
		return
	if tumpang.m != null:
		tumpang.minta_berhenti()
		return
	if player.vehicle != "":
		dismount()
		return
	if sim.s.vehicles.is_empty():
		pesan.emit(Db.t("Belum punya kendaraan. Andi menjualnya di bengkel."), "kendaraan")
		return
	var id := _nearest_parked()
	if id == "":
		minta.emit("kendaraan", "")
	elif sim.s.vehicles[id].get("mogok", false):
		minta.emit("mogok", id)
	else:
		_mount(id)


func _mount(id: String) -> void:
	var why := player.mount(id)
	if why != "":
		pesan.emit(why, "kendaraan")
		return
	refresh_parked()
	var kind: String = Db.get_def("vehicle", id).get("suara", "")
	Sfx.play("naik" if kind == "" else "hidup_" + kind)
	if not player.afloat():
		for i in 5: fx.dust(player.pos)


func dismount() -> bool:
	var id := player.vehicle
	if player.afloat() and not _shore():
		pesan.emit(Db.t("Merapat dulu ke dermaga atau tepian sungai."), "kendaraan")
		return false
	var why := player.mount("")
	if why != "":
		pesan.emit(why, "tas")
		return false
	refresh_parked()
	player.pos = grid.unstuck(player.pos, player.half)
	player.play_action("naik", 0.4)
	Sfx.play("pintu" if id in ["pickup", "mobil", "truk"] else "naik", 0.7)
	return true


## Ada daratan yang bisa dipijak di dekat perahu.
func _shore() -> bool:
	for i in 16:
		if not grid.blocked(player.pos + Vector2.from_angle(TAU * i / 16.0) * 42.0, Pemain.HALF):
			return true
	return false


## Bunyi di satu titik dunia: makin jauh makin pelan.
func suara_di(n: String, at: Vector2, kuat := 1.0) -> void:
	var d := at.distance_to(player.pos)
	if d < 620.0:
		Sfx.play(n, kuat * (1.0 - d / 620.0))


func _bump(k: float) -> void:
	_shake = clampf(k * 1.4, 0.2, 1.0)
	Sfx.play("bentur", clampf(k, 0.3, 1.0))
	Settings.vibrate(int(30 * k) + 10)
	sim.hurt_vehicle(k * 4.0)
	Tugas.bentur(sim.s, k)
	penduduk.reaksi.bising(player.pos, 0.6 + k * 0.6)
	for i in 4: fx.dust(player.pos)


func _broke() -> void:
	Sfx.play("mogok")
	fx.burst("ui/debu", player.pos - Vector2(0, 26), 12, Color(0.35, 0.36, 0.38, 0.8), 24.0, 1.4, -26.0, 1.3)
	minta.emit("mogok", player.vehicle)


## Klik atau ketuk langsung pada orang, pintu, atau pohon. Hanya berlaku bila sudah terjangkau: klik tidak pernah menggerakkan pemain.
func _unhandled_input(e: InputEvent) -> void:
	if not control or not (e is InputEventMouseButton) or not e.pressed or e.button_index != MOUSE_BUTTON_LEFT:
		return
	klik(get_canvas_transform().affine_inverse() * e.position)


func klik(p: Vector2) -> bool:
	if player.busy > 0.0:
		return false
	var t := _target_at(p)
	if t.is_empty() or player.pos.distance_to(t.pos) > t.r + 14.0 + (player.half.x - 7.0):
		return false
	use(t)
	return true


# ---------------------------------------------------------------- tiap frame
## Kemajuan tumbuh atau buah, air, dan kesuburan pohon yang sedang didekati, tanpa membuka catatannya.
func _gambar_ukur() -> void:
	var p: Palm = sim.s.palms.get(target.get("id", ""))
	if p == null:
		return
	var y := 12.0
	var maju := p.fruit if p.bears() else Growth.stage_progress(p)
	for e in [[maju, Color("f2b33d") if maju < 1.0 else Color("7ec850")], [p.water / 100.0, Color("58b4e0")], [p.fertility / 100.0, Color("b98a4a")]]:
		_ukur.draw_rect(Rect2(-17, y, 34, 5), Color("1c2a26"))
		_ukur.draw_rect(Rect2(-16, y + 1, 32, 3), Color("4a5a50"))
		_ukur.draw_rect(Rect2(-16, y + 1, roundf(32.0 * clampf(e[0], 0.0, 1.0)), 3), e[1])
		y += 6.0


func _process(delta: float) -> void:
	if sim == null:
		return
	delta = minf(delta, LANGKAH)
	_t += delta
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] -= delta
		if _later[i][0] <= 0.0:
			var cb: Callable = _later[i][1]
			_later.remove_at(i)
			cb.call()
	for i in mini(8, _segar.size()):
		refresh_palm(_segar.pop_back())
	var wish := Kendali.move() if control else Vector2.ZERO
	if _mau != "":
		_mau_sisa -= delta
		if player.busy <= 0.0 and control:
			var apa := _mau
			_mau = ""
			if not _find_target(apa == "aksi", 12.0).is_empty():
				act() if apa == "aksi" else interact()
			elif _mau_sisa > 0.0:
				_mau = apa
		elif _mau_sisa <= -1.2 or not control:
			_mau = ""
	var ikut := tumpang.m != null
	if ikut:                                           # kendaraannya bergerak dulu, supaya kamera dan penumpang tidak tertinggal
		if not Game.paused:
			traffic.tick(delta, view)
			tumpang.tick(delta)
	elif control:
		player.bicara = false
		player.melipir = target.is_empty() or wish.normalized().dot(player.pos.direction_to(target.pos)) < 0.7
		player.tick(delta, wish, Kendali.run())
		if player.duduk and not Game.paused:
			sim.s.energy = minf(sim.s.max_energy(), sim.s.energy + delta * 0.35)
	elif player.busy > 0.0:
		player.tick(delta, Vector2.ZERO, false)
	elif player.vehicle == "" and not player.duduk:
		player.set_anim("bicara" if player.bicara else (player.beban() + "_diam" if player.carrying() else "diam"))
		player.advance(delta)
	raga.tick(delta, not Game.paused)
	pengikut.tick(delta)
	player.position = player.pos.round()
	# perahu lewat di bawah lantai jembatan
	player.z_index = -3 if player.afloat() and Rect2(WorldGrid.bridge_rect()).grow_individual(0, 10, 0, 40).has_point(player.pos) else 0
	sinema.tick(delta)
	_camera(delta, false)
	ground.update_view(view)
	props.update_view(view)
	props.fade_over(player.pos, delta)
	for sp in props.flags:
		Art.put(sp, "obj/bendera/%d" % (int(_t * (9.0 if sim.s.weather == "angin" else 5.0)) % 4))
	for sp in props.putar:
		if sim.s.hour >= 9.0 and sim.s.hour < 23.0: Art.put(sp, "obj/bianglala/%d" % (int(_t * 1.6) % 4))
	for sp in props.lampu:
		Art.put(sp, "obj/lampu_merah/%d" % Lalin.lampu(_t, sp.get_meta("tegak")))
	var near := view.grow_individual(40, 20, 40, 70)
	var live := not Game.paused
	penduduk.tick(delta, view, live)
	for n in penduduk.tampak:
		n.bounce(_t)
	var shift := sim.s.hour >= 7.0 and sim.s.hour < 17.0 and not sim.s.weather in ["deras", "petir"]
	for c in crew:
		c.visible = shift and near.has_point(c.pos)
		if shift and live:
			c.tick(delta, c.visible)
	for id in parked:
		parked[id].visible = view.grow(110).has_point(parked[id].pos)
	if live:
		if not ikut: traffic.tick(delta, view)
		lapangan.tick(delta)
		ramai.tick(delta)
		gawat.tick(delta)
		for e: Drama in panggung(): e.tick(delta)
	dekor.tick(_t)
	var big := view.grow_individual(70, 24, 70, 130)
	_sawit.clear()
	for k in palms:
		var v: PalmView = palms[k]
		v.visible = big.has_point(v.position)
		if v.visible:
			_sawit.append(v)
			v.tick(delta)
			v.fade(player.pos, delta)
			if v.glow.a > 0.0 and randf() < delta * 2.2:
				fx.add("ui/kilau", v.position + Vector2(randf_range(-30, 30), randf_range(-84, -44)), Vector2(0, -7), 1.0, v.glow.lightened(0.3))
	for id in _dekat_rumah():
		_fade_house(houses[id], delta)
	for id in lots:
		if sim.s.has_fac(id): _fade_house(lots[id], delta)
	for id in _griya:
		_fade_house(_griya[id], delta)
	tanda_sawit.tick(delta)
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.08
		target = _find_target() if control else {}
		garapan = _find_target(true) if control and player.vehicle == "" else {}
		dekat_kendaraan = control and player.vehicle == "" and _nearest_parked() != ""
	_ring.visible = not target.is_empty() and tumpang.m == null
	if _ring.visible:
		_ring.position = target.pos + Vector2(0, 2)
		_ring.modulate.a = 0.65 + 0.3 * sin(_t * 5.0)
	hewan.tick(delta if live else 0.0, view)
	_ukur.visible = target.get("jenis", "") == "titik" and sim.s.palms.has(target.id)
	if _ukur.visible:
		_ukur.position = target.pos.round()
		_ukur.queue_redraw()
	life.pompa(_t, view, sim.s)
	life.tick(delta, view, light.night, grid, WeatherLogic.is_wet(sim.s.weather), player.pos, fx)
	_lights()
	_smokes(delta)
	light.camera_pos = view.position
	light.tick(delta, sim.s, view.size)
	sky.tick(delta, sim.s, view.size, view.position, fx, view)
	_basah = move_toward(_basah, sim.s.basah, delta * 0.12)
	_gersang = move_toward(_gersang, sim.s.gersang, delta * 0.05)
	_sungai = move_toward(_sungai, sim.s.sungai, delta * 0.05)
	ground.weather(_basah, sky.rain, clampf(1.0 - light.night, 0.12, 1.0), _gersang, _sungai, sim.s.hour)
	plant_mat.set_shader_parameter("gersang", _gersang)
	if _gersang > 0.6 and sky.rain <= 0.0 and randf() < delta * 2.4 * _gersang:       # debu jalan tanah saat kemarau
		var at := view.position + Vector2(randf(), randf()) * view.size
		if grid.surface(at) in ["t", "u", "l", "y"]:
			dust.add("ui/debu", at, Vector2(randf_range(8, 26), randf_range(-8, -3)), 1.6, Color(0.82, 0.62, 0.44, 0.34), 0.0, 1.6)
	shade.tick(view, sim.s, light.night, sky.rain, props.mark * 1000 + _mark_n)
	var wind: float = {"angin": 3.2, "petir": 2.4, "deras": 1.8}.get(sim.s.weather, 1.0)
	plant_mat.set_shader_parameter("angin", wind if Settings.values.goyang else 0.0)
	_wheels(delta)
	_sound()


## Jejak roda: debu di tanah kering, cipratan di genangan dan lumpur, buih di belakang perahu.
func _wheels(delta: float) -> void:
	if player.vehicle == "" or player.speed_now < 55.0 or randf() > delta * minf(24.0, player.speed_now * 0.09):
		return
	var back: Vector2 = player.pos - player.facing() * (Db.get_def("vehicle", player.vehicle).badan[0] * 0.9)
	if player.afloat():
		dust.add("ui/debu", back + Vector2(randf_range(-6, 6), randf_range(-3, 3)), Vector2(randf_range(-10, 10), 6), 0.8, Color(0.86, 0.93, 0.88, 0.55), 0.0, 0.8)
	elif player.muka in ["a", "b"]:
		return
	elif _basah > 0.4 or player.muka in ["l", "p"]:
		dust.add("ui/titik", back + Vector2(randf_range(-6, 6), -2), Vector2(randf_range(-34, 34), randf_range(-46, -22)), 0.5, Color("7a5238"), 170.0, 1.0, back.y + 4.0)
	else:
		dust.add("ui/debu", back + Vector2(randf_range(-5, 5), 0), Vector2(randf_range(-8, 8), -9), 0.75, Color(0.80, 0.56, 0.38, 0.5), 0.0, 1.1)


## Asap dapur pagi dan sore, asap cerobong pabrik selama jam kerja.
func _smokes(delta: float) -> void:
	_smoke -= delta
	if _smoke > 0.0:
		return
	_smoke = 0.32
	var h := sim.s.hour
	for e in Db.map.asap:
		if h >= 6.0 and h < 18.0 and view.grow(60).has_point(Vector2(e[0], e[1])):
			fx.add("ui/debu", Vector2(e[0] + randf_range(-3, 3), e[1]), Vector2(randf_range(8, 18), randf_range(-24, -16)), 3.2, Color(0.80, 0.80, 0.78, 0.55), 0.0, 1.9)
	if sim.s.has_fac("pabrik_mini") and h >= 6.0 and h < 18.0:
		var p: Vector2 = lots.pabrik_mini.position + Vector2(-56, -150)
		if view.grow(60).has_point(p):
			fx.add("ui/debu", p, Vector2(randf_range(6, 14), -20), 2.6, Color(0.80, 0.80, 0.78, 0.5), 0.0, 1.5)
	if (h > 5.0 and h < 7.5 or h > 16.5 and h < 19.5) and sky.rain <= 0.05:
		for id in _dekat_rumah():
			if Tempat.hunian(id) and id != "rumah_tani" or id in ["rumah", "warung", "kantin", "rumah_makan"]:
				var p: Vector2 = houses[id].position + Vector2(38, -70)
				if randf() < 0.6 and view.grow(40).has_point(p):
					fx.add("ui/debu", p, Vector2(randf_range(4, 10), -13), 2.4, Color(0.86, 0.86, 0.84, 0.34), 0.0, 1.1)


func _fade_house(sp: Sprite2D, delta: float) -> void:
	var p := player.pos
	if absf(sp.position.x - p.x) > 260.0 or absf(sp.position.y - p.y) > 260.0:
		return
	var hide := sp.position.y > p.y + 2.0 and Rect2(sp.position + sp.offset, sp.region_rect.size).grow(-4).has_point(p - Vector2(0, 20))
	var goal := 0.45 if hide else 1.0
	if sp.modulate.a != goal:
		sp.modulate.a = move_toward(sp.modulate.a, goal, delta * 4.0)


## Semua mesin adegan. Yang dekat pemain hanya boleh satu yang bermain.
func panggung() -> Array[Drama]:
	return [drama, duo, kampung, meme]


## Ada adegan lain yang sedang dimainkan.
func beradegan(kecuali: Drama = null) -> bool:
	return panggung().any(func(e: Drama) -> bool: return e != kecuali and e.sibuk())


## Mutu gambar diganti di tengah permainan: lembar gerak pergaulan dimuat atau dilepas sekarang juga, dan yang sedang memakainya berganti
## ke gerak pengganti supaya tidak ada gambar yang hilang.
func _atur_mutu() -> void:
	Art.atur_sosial(Settings.tier() > 0)
	for n: Warga in penduduk.semua:
		if not n.punya(n.anim):
			var a := n.bisa(n.anim)
			n.set_anim(a if a != "" else "diam")


## Kalimat adegan untuk takarir di bawah layar, selama pemain cukup dekat untuk mendengarnya.
func takarir(n: Node2D, teks: String, lama: float) -> void:
	if player.visible and n.position.distance_to(player.pos) < 330.0:
		takarir_baru.emit((n as Warga).def.nama if n is Warga else str(n.get_meta("nama", "")), teks, lama)


## Kamera melirik adegan yang ditonton pemain sambil berdiri. Begitu ia berjalan, kamera kembali kepadanya.
func _melirik(delta: float) -> void:
	var ke := Vector2.ZERO
	if Settings.values.sinema and control and not Game.paused:
		for e: Drama in panggung():
			var q: Vector2 = e.sorot() if e is Panggung else Vector2.INF
			if q != Vector2.INF: ke = (q - player.pos) * 0.5
	_lirik = _lirik.lerp(ke, 1.0 - exp(-delta * (1.8 if ke != Vector2.ZERO else 4.0)))


func _camera(delta: float, snap: bool) -> void:
	var size := get_viewport_rect().size
	if snap: _lirik = Vector2.ZERO
	else: _melirik(delta)
	var look := player.pos + Vector2(0, -20) + _lirik
	if player.vehicle != "":
		look += player.facing() * minf(70.0, player.speed_now * 0.24)
	elif tumpang.m != null:
		look += tumpang.m.depan() * minf(70.0, tumpang.m.v * 0.24)
	if not snap and sinema != null and sinema.aktif:
		_cam_pos = sinema.letak(look)
	else:
		_cam_pos = look if snap else _cam_pos.lerp(look, 1.0 - exp(-delta * 7.0))
	var tl := _cam_pos - size * 0.5
	var a := Vector2(Db.map.x0, Db.map.y0) * 32.0
	var b := a + Vector2(Db.map.w, Db.map.h) * 32.0 - size
	tl.x = clampf(tl.x, a.x, b.x) if b.x > a.x else (a.x + b.x) * 0.5
	tl.y = clampf(tl.y, a.y, b.y) if b.y > a.y else (a.y + b.y) * 0.5
	_shake = maxf(0.0, _shake - delta * 3.0)
	if _shake > 0.0 and Settings.values.goyang:
		tl += Vector2(sin(_t * 61.0), cos(_t * 47.0)) * 2.4 * _shake
	var k := float(Settings.titik())
	tl = (tl * k).round() / k
	cam.position = tl
	view = Rect2(tl, size)


func _lights() -> void:
	var n := light.night
	light.lights = []
	light.halos = []
	var o := view.position
	var h := sim.s.hour
	var awake := h < 22.5 and h > 5.0
	if n <= 0.2 and _menyala:                # fajar: padamkan semua jendela satu kali, termasuk yang jauh, lalu tidak perlu diperiksa lagi
		for id in _lit: _lit[id].visible = false
	for set_ in ([[houses, _dekat_rumah()], [lots, lots.keys()], [_griya, _griya.keys()]] if n > 0.2 else []):
		for id in set_[1]:
			var sp: Sprite2D = set_[0][id]
			var lamp: Sprite2D = _lit[id]
			var on: bool = lamp.get_meta("ada", false) and (awake or Tempat.malam(id)) and not gawat.padam.has_point(sp.position)
			lamp.visible = on
			if on:
				lamp.modulate.a = clampf(n * 1.6, 0.0, 1.0)
				var c := sp.position + lamp.offset + lamp.region_rect.size * 0.5
				if view.grow(130).has_point(c):
					light.lights.append([c - o, maxf(74.0, lamp.region_rect.size.x * 0.62), _dim(Color(1.0, 0.72, 0.36), n * 0.95)])
					light.lights.append([sp.position + Vector2(0, 14) - o, lamp.region_rect.size.x * 0.75, _dim(Color(0.62, 0.42, 0.20), n * 0.6)])
	_menyala = n > 0.2
	dekor.cahaya(o, n)
	if n > 0.12:
		var lebar := view.grow(130)
		for l in Db.map.lampu:
			if absf(l[0] - player.pos.x) > 900.0:
				continue
			var p := Vector2(l[0], l[1] + 7)        # data sudah menyimpan letak bohlam, bukan kaki tiang
			if lebar.has_point(p) and not gawat.padam.has_point(p):
				light.lights.append([p - o, 46.0, _dim(Color(1.0, 0.86, 0.58), n)])
				light.halos.append([p - o, 26.0, _dim(Color(1.0, 0.78, 0.42), n * 0.75)])
				light.lights.append([p + Vector2(0, 50) - o, 150.0, _dim(Color(0.92, 0.66, 0.36), n * 0.9)])
		light.lights.append([player.pos - Vector2(0, 16) - o, 112.0, _dim(Color(0.50, 0.42, 0.32), n)])
		if sim.s.stat("senter") > 0 and player.vehicle == "" and not player.duduk:
			for i in 3:
				light.lights.append([player.pos + player.facing() * (44.0 + 52.0 * i) - Vector2(0, 12) - o, 40.0 + 26.0 * i, _dim(Color(0.95, 0.93, 0.78), n * (0.8 - 0.18 * i))])
		if player.vehicle not in ["", "sepeda"]:
			_headlamp(player.pos, player.facing(), n, Pemain.varian_of(player.vehicle, 0.0, false))
		for m in traffic.tampak:
			if m.bergerak() and m.suara != "":
				_headlamp(m.pos, m.depan(), n, m.varian)
		if not WeatherLogic.is_wet(sim.s.weather):
			for g in life.glow_points():
				light.lights.append([g[0] - o, 15.0, _dim(Color(0.6, 0.75, 0.2), n * g[1])])
	for v in _sawit:
		if v.glow.a > 0.0:
			light.lights.append([v.position + Vector2(0, -60) - o, 84.0, _dim(v.glow, (0.10 + 0.75 * n) * (0.85 + 0.15 * sin(_t * 2.6 + v.position.x)))])


## Sorot lampu depan: beberapa lingkaran yang membesar ke arah moncong.
func _headlamp(at: Vector2, dir: Vector2, n: float, varian: String) -> void:
	var nose := Art.rect("k/%s/4/0" % varian).size.x * 0.47          # moncong sejauh setengah panjang badan
	at += Vector2(dir.x, dir.y * 0.62) * maxf(0.0, nose - 24.0)
	for i in 3:
		if i == 0 and dir.y > -0.5:          # dari belakang, bohlamnya tertutup badan
			light.halos.append([at + dir * 24.0 - Vector2(0, 16) - view.position, 13.0, _dim(Color(1.0, 0.92, 0.7), n * 0.8)])
		light.lights.append([at + dir * (38.0 + 46.0 * i) - Vector2(0, 8) - view.position, 34.0 + 24.0 * i, _dim(Color(0.95, 0.88, 0.66), n * (0.85 - 0.2 * i))])


static func _dim(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, 1.0)


func _sound() -> void:
	var s := sim.s
	var p := player.pos
	var calm := 0.0 if sky.rain > 0.1 else 1.0
	var row: Array = Db.map.sungai[clampi(int(p.y / 64.0), 0, Db.map.sungai.size() - 1)]
	var alam := _suasana()
	Sfx.ambience("hujan", sky.rain * 0.9)
	Sfx.ambience("sungai", clampf(1.0 - (absf(p.x - row[0]) - row[1]) / 260.0, 0.0, 1.0) * 0.8)
	Sfx.ambience("burung", (1.0 if alam == "hutan" else 0.5) * (1.0 - light.night) * calm)
	Sfx.ambience("jangkrik", light.night * 0.7 * calm)
	Sfx.ambience("angin", {"angin": 0.9, "petir": 0.7, "deras": 0.35}.get(s.weather, 0.0))
	var day := s.hour >= 6.0 and s.hour < 18.0
	Sfx.ambience("pasar", maxf(_dengar(p, RAMAI, 460.0) * (0.8 if day else 0.0), ramai.bunyi("pasar", p) * 0.8))
	Sfx.ambience("massa", ramai.bunyi("massa", p) * 0.8)
	for e in KHAS: Sfx.ambience(e[0], _dengar(p, e[1], e[2]) * (e[3] if Tempat.buka(s, e[1][0]) else 0.0))
	var main_ := s.weekday() < 5 and (absf(s.hour - 6.8) < 0.5 or absf(s.hour - 9.6) < 0.5 or absf(s.hour - 12.6) < 0.8)       # sebelum masuk, istirahat, dan pulang
	Sfx.ambience("sekolah", _dengar(p, SEKOLAH, 420.0) * (0.75 if main_ else 0.0) * calm)
	Sfx.ambience("ombak", _dengar(p, PANTAI, 700.0) * 0.85)
	Sfx.ambience("pabrik", _dengar(p, MESIN, 620.0) * (0.75 if day else 0.25))
	# satu suara mesin per jenis: milik pemain didahulukan, lalu lintas hanya mengisi jenis lain
	var mine: String = Db.get_def("vehicle", player.vehicle).get("suara", "") if player.vehicle != "" else ""
	if mine != "" and s.vehicles[player.vehicle].get("mogok", false):
		mine = ""
	Sfx.ambience("api", gawat.bunyi("api", p) * 0.9)
	Sfx.ambience("selang", gawat.bunyi("selang", p) * 0.7)
	for k in ["polisi", "ambulans", "damkar"]:
		Sfx.ambience("sirene_" + k, traffic.bunyi(k, p) * 0.6)
	var other := traffic.loudest(p)
	for k in ["motor", "mobil", "diesel", "perahu"]:
		if k == mine:
			Sfx.engine(k, 0.34 + 0.3 * clampf(player.speed_now / 260.0, 0.0, 1.0), 0.72 + 0.75 * clampf(absf(player.kemudi.laju) / 280.0, 0.0, 1.0))
		elif not other.is_empty() and other.suara == k:
			Sfx.engine(k, other.kuat * other.kuat * 0.5, 0.75 + 0.45 * clampf(other.laju, 0.0, 1.0))
		else:
			Sfx.engine(k, 0.0, 1.0)
	area()
	var tune: String = {"kota": "pasar", "hutan": "hutan", "kebun": "perkebunan"}.get(alam, "desa")
	if light.night > 0.75: tune = "malam"
	elif Cahaya.senja(s.hour) > 0.45 and sky.rain < 0.1: tune = "senja"
	elif s.events.any(func(e): return e.id == "festival") and _daerah.get("suasana", "desa") == "desa": tune = "event"
	elif player.afloat(): tune = "sungai"
	if _dengar(p, ["kafe"], 150.0) > 0.0 and Tempat.buka(s, "kafe"): tune = "kafe"
	if ramai.musik(p) != "": tune = ramai.musik(p)
	Sfx.music(tune)


## Kuat suara satu golongan tempat dari titik ini, 0..1.
func _dengar(p: Vector2, tempat: Array, jauh: float) -> float:
	var k := 0.0
	for id in tempat:
		k = maxf(k, 1.0 - p.distance_to(Tempat.titik(id)) / jauh)
	return clampf(k, 0.0, 1.0)


func _suasana() -> String:
	return _daerah.get("suasana", "desa")


## Nama daerah tempat pemain berada. Di sela-sela daerah, nama terakhir dipertahankan.
func area() -> String:
	if _daerah.is_empty() or not (_daerah.kotak as Rect2).has_point(player.pos) or _t - _daerah_t > 0.5:
		_daerah_t = _t
		for w in Db.map.wilayah:
			var r: Array = w.rect
			if Rect2(r[0], r[1], r[2], r[3]).has_point(player.pos):
				_daerah = {"nama": w.nama, "kotak": Rect2(r[0], r[1], r[2], r[3]), "suasana": w.get("suasana", "desa")}
				break
	return _daerah.get("nama", "")


## Kabel listrik antar tiang, melengkung karena beratnya sendiri. Hanya yang terlihat yang digambar.
class Kabel extends Node2D:
	const EMBER_K := 768.0
	var w: World
	var _per := {}
	var _lihat := Rect2i()

	func _init() -> void:
		for k in Db.map.kabel:
			var a := Vector2(k[0], k[1])
			var b := Vector2(k[2], k[3])
			var e := Vector2i(((a + b) * 0.5 / EMBER_K).floor())
			if not _per.has(e):
				_per[e] = []
			_per[e].append([a, b])

	func _process(_d: float) -> void:
		var r := w.view.grow(420.0)
		var a := Vector2i((r.position / EMBER_K).floor())
		var v := Rect2i(a, Vector2i((r.end / EMBER_K).floor()) - a)
		if v != _lihat:
			_lihat = v
			queue_redraw()

	func _draw() -> void:
		for y in range(_lihat.position.y, _lihat.end.y + 1):
			for x in range(_lihat.position.x, _lihat.end.x + 1):
				for e in _per.get(Vector2i(x, y), []):
					var turun := clampf(e[0].distance_to(e[1]) * 0.05, 4.0, 18.0)
					var pts := PackedVector2Array()
					for i in 13:
						var t := i / 12.0
						pts.append((e[0].lerp(e[1], t) + Vector2(0, 4.0 * turun * t * (1.0 - t))).round())
					draw_polyline(pts, Color(0.10, 0.11, 0.13, 0.62), 1.0)
