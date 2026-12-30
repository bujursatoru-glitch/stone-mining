extends Node
## Pengambilan gambar untuk video perkenalan. Semua yang terlihat adalah permainan sungguhan; hanya kameranya yang diatur.
## Dipanggil oleh tools/video/rekam.sh, satu adegan per jalan:
## godot --path . res://tests/film.tscn --write-movie gambar.png --fixed-fps 30 --resolution 1920x1080 -- <adegan> <detik>
## Baris "MULAI n" menyebut bingkai pertama yang dipakai; bingkai sebelumnya hanya persiapan.


## Dunia yang kameranya bisa dilepas dari pemain.
class Dunia extends World:
	var jalur := []                 ## [[detik, x, y], ...]; kosong = mengikuti pemain
	var jam := 0.0
	var geser := Vector2(0, -20)
	var lembut := true

	func _titik() -> Vector2:
		var a: Array = jalur[0]
		if jam <= a[0]:
			return Vector2(a[1], a[2])
		for i in range(1, jalur.size()):
			var b: Array = jalur[i]
			if jam <= b[0]:
				var t := inverse_lerp(a[0], b[0], jam)
				if lembut: t = t * t * (3.0 - 2.0 * t)
				return Vector2(a[1], a[2]).lerp(Vector2(b[1], b[2]), t)
			a = b
		return Vector2(a[1], a[2])

	func _camera(delta: float, snap: bool) -> void:
		var size := get_viewport_rect().size
		if jalur.is_empty():
			var look := player.pos + geser
			_cam_pos = look if snap else _cam_pos.lerp(look, 1.0 - exp(-delta * 4.0))
		else:
			_cam_pos = _titik()
		var tl := _cam_pos - size * 0.5
		var a := Vector2(Db.map.x0, Db.map.y0) * 32.0
		var b := a + Vector2(Db.map.w, Db.map.h) * 32.0 - size
		tl = tl.clamp(a, b)
		var k := get_viewport().get_screen_transform().get_scale().x
		tl = (tl * k).round() / k
		cam.position = tl
		view = Rect2(tl, size)

	## Yang terdengar mengikuti kamera, bukan pemain yang sedang tidak tampil.
	func _sound() -> void:
		var p := player.pos
		if not jalur.is_empty(): player.pos = _cam_pos
		super()
		player.pos = p

	func _process(delta: float) -> void:
		jam += minf(delta, LANGKAH)
		super(delta)
		_ring.visible = false


var w: World
var sim: Sim
var s: GameState
var lama := 6.0
var _awal := 0


func _ready() -> void:
	seed(7)
	get_tree().root.set_meta("tes", true)
	var a := OS.get_cmdline_user_args()
	lama = float(a[1])
	SaveStore.dir = "user://film"
	Db.set_language("id")
	Settings.values.mutu = "tinggi"
	Settings.values.musik = 0.0
	Settings.values.efek = 1.0
	Settings.values.suasana = 1.0
	Settings.values.sentuh = "mati"
	Settings.values.bayangan = "halus"
	sim = Sim.new_game("Sam", "Kebun Sam", 3)
	s = sim.s
	s.flags["jembatan"] = true
	s.weather = "cerah"
	s.energy = 100.0
	await call(a[0])
	get_tree().quit()


## Berapa pixel layar untuk satu pixel gambar, selalu bulat. 3 = sedekat permainan biasa pada 1080p.
func skala(k: int) -> void:
	var win := get_tree().root
	if win.size_changed.is_connected(Settings.apply_display): win.size_changed.disconnect(Settings.apply_display)
	Settings.pixel_scale = k
	win.content_scale_size = Vector2i((Vector2(win.size) / k).ceil())


func bangun(jam: float, at: Vector2, hidup := 25.0, hari := 3) -> Dunia:
	s.hour = jam
	s.day = hari
	s.player_pos = at
	Game.sim = sim
	Game.paused = true
	var d := Dunia.new()
	w = d
	add_child(d)
	d.setup(sim)
	d.light._wtint = Color(Cahaya.WEATHER[s.weather])
	d.sky.rain = {"hujan": 0.45, "deras": 1.0, "petir": 0.85}.get(s.weather, 0.0)
	d.sky.fog = 1.0 if s.weather == "kabut" else 0.0
	d._camera(0.0, true)
	d.set_meta("hidup", hidup)
	return d


## Biarkan dunia hidup dulu, lalu tandai bingkai pertama yang dipakai.
func mulai() -> void:
	Game.paused = false
	for i in int(w.get_meta("hidup", 0.0) * 20.0):
		sim.advance(0.05)
		w._process(0.05)
	(w as Dunia).jam = -0.4
	for i in 12: await get_tree().process_frame
	_awal = Engine.get_process_frames()
	print("MULAI ", _awal)


func tunggu(d: float) -> void:
	for i in int(d * 30.0): await get_tree().process_frame


## Sampai seluruh adegan selesai direkam.
func habis() -> void:
	while Engine.get_process_frames() - _awal < int(lama * 30.0): await get_tree().process_frame
	print("SELESAI ", Engine.get_process_frames())


func sembunyi() -> void:
	w.control = false
	w.player.visible = false


## Balon ucapan disembunyikan supaya tidak berebut perhatian dengan subtitle.
func bisu() -> void:
	w.penduduk.balon.visible = false


## Berjalan dengan analog menuju satu titik, seperti pemain sungguhan.
func jalan(ke: Vector2, lari := false, dekat := 5.0) -> void:
	Kendali.tombol_lari = lari
	for i in 900:
		var d := ke - w.player.pos
		if d.length() < dekat: break
		var mau := d.normalized()
		if absf(d.x) > 6.0 and absf(d.y) > 6.0: mau = Vector2(signf(d.x), signf(d.y)).normalized() if absf(absf(d.x) - absf(d.y)) > 12.0 else mau
		Kendali.stick = Kendali.stick.lerp(mau, 0.35)
		await get_tree().process_frame
	Kendali.stick = Vector2.ZERO
	Kendali.tombol_lari = false


func garap(k: String, aksi: String) -> void:
	w.use({"jenis": "titik", "id": k, "aksi": aksi, "pos": w.palms[k].position, "ikon": "", "r": 40.0, "teks": ""})
	while w.player.busy > 0.0: await get_tree().process_frame


func pohon(k: String, tahap: int, buah := 0.0, mutasi := []) -> Palm:
	var p: Palm = s.palms.get(k)
	if p == null:
		p = Palm.new()
		p.unique_id = s.next_palm_id
		s.next_palm_id += 1
		p.parcel = k.get_slice(":", 0)
		p.spot = int(k.get_slice(":", 1))
		s.palms[k] = p
		s.spots[k] = 2
	p.growth_stage = tahap
	p.fruit = buah
	p.mutation_ids = mutasi
	p.weeds = 0.0
	return p


# ---------------------------------------------------------------- adegan
## Fajar di atas desa: rumah, asap dapur, dan jalan tanah.
func fajar() -> void:
	skala(2)
	s.weather = "kabut"
	var d := bangun(6.0, Vector2(2300, 900), 24.0)
	sembunyi()
	bisu()
	d.jalur = [[0.0, 1690, 1250], [lama, 2060, 1400]]
	await mulai()
	await habis()


## Pemain berdiri di antara sawit warisannya. Baris depan masih muda supaya ia terlihat utuh.
func sam() -> void:
	skala(6)
	Bantu.matang(sim, "pemula")
	for i in 8: s.palms["pemula:%d" % i].weeds = 0.0
	for i in [8, 9, 10, 11]: pohon("pemula:%d" % i, Palm.KECAMBAH if i != 9 else Palm.BIBIT).water = 90.0
	s.palms["pemula:2"].mutation_ids = ["golden"]
	var d := bangun(16.7, Vector2(1101, 1208), 6.0)
	d.control = false
	bisu()
	d.jalur = [[0.0, 1101, 1172], [1.0, 1101, 1172]]
	d.player.face(Vector2.DOWN, true)
	await mulai()
	await habis()


## Hamparan kebun sore hari, untuk judul pertama.
func hamparan() -> void:
	skala(2)
	var d := bangun(17.1, Vector2(100, 1500), 10.0)
	sembunyi()
	bisu()
	d.jalur = [[0.0, -2560, 4430], [lama, -2430, 4400]]
	await mulai()
	await habis()


func desa() -> void:
	var d := bangun(8.4, Vector2(2300, 900), 40.0)
	sembunyi()
	d.jalur = [[0.0, 1560, 1480], [lama, 1800, 1500]]
	bisu()
	await mulai()
	await habis()


func panen_riski() -> void:
	var d := bangun(8.0, Vector2(2300, 900), 40.0)
	sembunyi()
	d.jalur = [[0.0, -1900, 3660], [lama, -1790, 3700]]
	bisu()
	await mulai()
	await habis()


func sawah() -> void:
	var d := bangun(7.0, Vector2(2300, 900), 40.0, 2)
	sembunyi()
	d.jalur = [[0.0, -2520, 2290], [lama, -2360, 2300]]
	bisu()
	await mulai()
	await habis()


## Pagi: dari rumah menuju kebun.
func berangkat() -> void:
	var d := bangun(6.9, Vector2(560, 1462), 10.0)
	d.geser = Vector2(40, -40)
	bisu()
	await mulai()
	Kendali.stick = Vector2(1, 0)
	await jalan(Vector2(1100, 1462))
	await habis()


func sabit() -> void:
	skala(4)
	Bantu.matang(sim, "pemula")
	for i in 12: s.palms["pemula:%d" % i].weeds = 0.0
	for i in [5, 6]: s.palms["pemula:%d" % i].weeds = 90.0
	var d := bangun(8.2, Vector2(1012, 1168), 4.0)
	d.jalur = [[0.0, 1050, 1128], [lama, 1070, 1128]]
	bisu()
	await mulai()
	await garap("pemula:5", "sabit")
	await garap("pemula:5", "sabit")
	await habis()


func tanam() -> void:
	skala(4)
	s.bag.add("bibit_rakyat", 6)
	for i in [0, 1, 4, 5, 8]: pohon("pemula:%d" % i, Palm.PRODUKTIF, 0.4)
	for k in ["pemula:2", "pemula:6"]:
		s.palms.erase(k)
		s.spots[k] = 1
	var d := bangun(8.8, Vector2(1118, 1166), 4.0)
	d.jalur = [[0.0, 1140, 1128], [lama, 1160, 1128]]
	bisu()
	await mulai()
	await garap("pemula:6", "tanam")
	await tunggu(0.2)
	await garap("pemula:6", "siram")
	await habis()


func siram() -> void:
	skala(4)
	for i in 12: pohon("pemula:%d" % i, [2, 3, 4, 2, 3, 4, 3, 2, 4, 3, 2, 3][i]).water = 30.0
	var d := bangun(9.2, Vector2(1012, 1166), 4.0)
	d.jalur = [[0.0, 1060, 1122], [lama, 1095, 1122]]
	bisu()
	await mulai()
	await garap("pemula:5", "siram")
	await jalan(Vector2(1122, 1166))
	await garap("pemula:6", "siram")
	await habis()


func panen() -> void:
	skala(4)
	Bantu.matang(sim, "pemula")
	for i in 12: s.palms["pemula:%d" % i].weeds = 0.0
	s.palms["pemula:6"].mutation_ids = ["golden"]
	var d := bangun(9.8, Vector2(1012, 1168), 4.0)
	d.jalur = [[0.0, 1062, 1112], [lama, 1105, 1112]]
	bisu()
	await mulai()
	await garap("pemula:5", "panen")
	await jalan(Vector2(1122, 1168))
	await garap("pemula:6", "panen")
	await habis()


## Memikul tandan ke lapak timbang.
func pikul() -> void:
	s.bag.add_lot({"m": [], "q": "A", "kg": 42.0, "n": 3})
	var d := bangun(10.3, Vector2(1000, 1830), 30.0)
	d.geser = Vector2(40, -50)
	bisu()
	await mulai()
	await jalan(Vector2(1150, 1830))
	await habis()


func angkut() -> void:
	s.level = 12
	s.vehicles["pickup"] = {"bbm": 30.0, "kondisi": 100.0, "mogok": false, "lots": [], "penuh": true}
	var d := bangun(10.6, Vector2(620, 1512), 20.0)
	d.player.mount("pickup")
	d.player.kemudi.sudut = 0.0
	d.geser = Vector2(90, -20)
	d._camera(0.0, true)
	bisu()
	await mulai()
	Kendali.stick = Vector2(1, 0)
	await habis()


func usaha() -> void:
	skala(2)
	s.level = 14
	for id in ["gudang", "timbang", "garasi", "kantor", "mess", "pabrik_mini"]:
		s.facilities[id] = {"lv": 2, "kondisi": 100.0, "mogok": false}
	var d := bangun(15.6, Vector2(400, 1790), 20.0)
	d.jalur = [[0.0, 380, 1775], [lama, 440, 1775]]
	bisu()
	await mulai()
	await jalan(Vector2(478, 1790))
	await habis()


func badai() -> void:
	Bantu.matang(sim, "pemula")
	s.weather = "petir"
	s.basah = 1.0
	var d := bangun(16.6, Vector2(900, 1462), 6.0)
	d.sky._next_bolt = 7.2
	d.geser = Vector2(30, -80)
	d._camera(0.0, true)
	bisu()
	await mulai()
	Kendali.tombol_lari = true
	Kendali.stick = Vector2(-1, 0)
	await tunggu(0.6)
	d.sky._next_bolt = minf(d.sky._next_bolt, 0.4)
	await habis()


func kemarau() -> void:
	s.weather = "kemarau"
	s.gersang = 0.95
	s.sungai = 0.1
	for i in 12:
		var p := pohon("pemula:%d" % i, Palm.PRODUKTIF, 0.1)
		p.water = 3.0
		p.weeds = 70.0
		p.health = 28.0
	var d := bangun(12.6, Vector2(1045, 1206), 8.0)
	d.jalur = [[0.0, 1000, 1150], [lama, 1090, 1150]]
	d.player.face(Vector2.DOWN, true)
	bisu()
	await mulai()
	await garap("pemula:5", "siram")
	await habis()


## Kios terbakar, warga dan regu pemadam datang.
func kebakaran() -> void:
	var d := bangun(9.2, Vector2(2300, 900), 1.0)
	sembunyi()
	bisu()
	d.jalur = [[0.0, -230, 1850], [lama, -180, 1845]]
	Kejadian.mulai(sim, "api", "api_pasar")
	Game.paused = false
	for i in 6000:
		sim.advance(0.05)
		w._process(0.05)
		if i % 100 == 0 and not s.kejadian.is_empty(): print(i, " ", s.kejadian[0].tahap, " jam ", s.hour, " selang ", d.gawat.bunyi("selang", Vector2(-173, 1829)), " api ", d.gawat.bunyi("api", Vector2(-173, 1829)))
		if d.gawat.bunyi("selang", Vector2(-173, 1829)) > 0.3 and d.gawat.bunyi("api", Vector2(-173, 1829)) > 0.3: break
	d.set_meta("hidup", 0.8)
	await mulai()
	await habis()


## Sore di jalan utama desa: orang pulang dan kendaraan melintas.
func senja() -> void:
	skala(2)
	var d := bangun(16.5, Vector2(1045, 1206), 30.0)
	sembunyi()
	bisu()
	d.jalur = [[0.0, -380, 1500], [lama, -180, 1500]]
	await mulai()
	await habis()


## Jembatan dan Sungai Sotek pagi hari.
func jembatan() -> void:
	skala(2)
	var d := bangun(7.1, Vector2(1045, 1206), 30.0)
	sembunyi()
	bisu()
	d.jalur = [[0.0, 3030, 1600], [lama, 3110, 1480]]
	await mulai()
	await habis()


func sekolah() -> void:
	var d := bangun(9.42, Vector2(2300, 900), 28.0)
	sembunyi()
	d.jalur = [[0.0, -1190, 1300], [lama, -1090, 1320]]
	await mulai()
	await habis()


func pasar() -> void:
	var d := bangun(8.1, Vector2(2300, 900), 40.0, 5)
	sembunyi()
	d.jalur = [[0.0, -520, 1810], [lama, -330, 1815]]
	await mulai()
	await habis()


func kota() -> void:
	var d := bangun(8.0, Vector2(2300, 900), 40.0)
	sembunyi()
	d.jalur = [[0.0, 6200, 1500], [lama, 6330, 1500]]
	bisu()
	await mulai()
	await habis()


func mancing() -> void:
	var d := bangun(15.6, Vector2(2300, 900), 30.0)
	sembunyi()
	d.jalur = [[0.0, 3440, 4470], [lama, 3560, 4450]]
	bisu()
	await mulai()
	await habis()


func lapangan() -> void:
	var d := bangun(16.2, Vector2(2300, 900), 35.0)
	sembunyi()
	d.jalur = [[0.0, -1640, 1720], [lama, -1540, 1730]]
	await mulai()
	await habis()


func festival() -> void:
	Acara.jadwalkan(s, "festival_panen", 3)
	s.day = 3
	Acara.hari_ini(s)
	s.acara.id = ["festival_panen"]
	var d := bangun(18.2, Vector2(2300, 900), 40.0)
	sembunyi()
	d.jalur = [[0.0, -1640, 1700], [lama, -1500, 1720]]
	bisu()
	await mulai()
	await habis()


func sungai() -> void:
	s.level = 12
	s.vehicles["perahu"] = {"bbm": 30.0, "kondisi": 100.0, "mogok": false, "lots": []}
	skala(2)
	var d := bangun(6.7, Vector2(2984, 1715), 10.0)
	d.player.mount("perahu")
	d.player.pos = Vector2(3130, 1180)
	d.player.kemudi.sudut = -PI / 2.0
	d.geser = Vector2(0, -60)
	d._camera(0.0, true)
	bisu()
	await mulai()
	while Engine.get_process_frames() - _awal < int(lama * 30.0):       # mengemudi mengikuti alur di tengah sungai
		var y := d.player.pos.y - 170.0
		Kendali.stick = (Vector2(Db.map.sungai[int(y / 64.0)][0], y) - d.player.pos).normalized()
		await get_tree().process_frame
	await habis()


func hutan() -> void:
	var d := bangun(7.2, Vector2(100, 1500), 20.0)
	sembunyi()
	d.jalur = [[0.0, 1500, 560], [lama, 1740, 480]]
	bisu()
	await mulai()
	await habis()


## Penutup: pemain menghadap kebunnya sendiri dari pinggir jalan.
func penutup() -> void:
	for petak in ["pemula", "barat", "selatan", "tua"]:
		if not s.parcels.has(petak): s.parcels.append(petak)
		Bantu.matang(sim, petak)
		for k in s.palms: s.palms[k].weeds = 0.0
	for k in ["selatan:3", "selatan:10", "selatan:20"]: s.palms[k].mutation_ids = ["golden"]
	skala(3)
	var d := bangun(17.35, Vector2(1703, 2838), 8.0)
	d.control = false
	d.jalur = [[0.0, 1703, 2620], [1.0, 1703, 2620]]
	d.player.face(Vector2.UP, true)
	bisu()
	await mulai()
	await habis()


# ---------------------------------------------------------------- dengan antarmuka
func _main(jam: float, at: Vector2) -> Main:
	s.hour = jam
	s.player_pos = at
	var m: Main = load("res://main.tscn").instantiate()
	add_child(m)
	await tunggu(0.2)
	Game.sim = sim
	m._enter()
	w = m.world
	Game.paused = false
	for i in 300:
		sim.advance(0.05)
		w._process(0.05)
	return m


func harga() -> void:
	Bot.new(sim).play(34)
	s.active_vehicle = ""
	s.weather = "cerah"
	var m := await _main(9.3, Vector2(1165, 1830))
	m.ui.menu("pasar")
	await tunggu(0.8)
	_awal = Engine.get_process_frames()
	print("MULAI ", _awal)
	await habis()


func vina() -> void:
	var m := await _main(9.5, Vector2(-416, 1870))
	var v: Warga = null
	for n in w.npcs:
		if n.id == "vina": v = n
	w.pindah(v.pos + Vector2(34, 4))
	await tunggu(0.6)
	m._talk("vina")
	await tunggu(0.1)
	_awal = Engine.get_process_frames()
	print("MULAI ", _awal)
	await habis()


## Logo dengan huruf, ikon, dan pita yang sama seperti layar judul, di atas latar tembus pandang.
func logo() -> void:
	skala(4)
	get_viewport().transparent_bg = true
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -12)
	add_child(v)
	var top := Kit.row(6)
	v.add_child(top)
	top.add_child(Kit.icon("tbs_normal", 1.0))
	top.add_child(Kit.outline(Kit.title("AKU SANG", 24, Color("fff3d6")), Color("1b1412"), 8))
	v.add_child(Kit.outline(Kit.title("PENANAM SAWIT", 44, Color("ffd76a")), Color("1b1412"), 12))
	await tunggu(0.2)
	v.reset_size()
	v.position = Vector2(60, 60)
	var pita := Motif.new()
	add_child(pita)
	pita.size = Vector2(floorf(v.size.x / 16.0) * 16.0, 8)
	pita.position = Vector2(v.position.x + 4, v.position.y + v.size.y - 13)
	await tunggu(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[2])
