class_name Pemain
extends Orang
## Gerak pemain: jalan, lari, membawa tandan, bekerja, duduk, dan berkendara.

signal sampai
signal benturan(kuat: float)
signal mogok
signal ganti_skin

const HALF := Vector2(7, 4)
const BAJU := ["5b8a78", "b0553f", "4f7fae", "d0a13c", "d8d2c0", "8a6242", "7c5a8c", "45464e"]      ## urutannya sama dengan Layanan.WARNA
const IKON_BAJU := ["1f4a3b", "2b6550", "3a8064", "56a07c", "8cc9a0"]                                ## hijau pada gambar ikon

var grid: WorldGrid
var sim: Sim
var lalin: Lalin                  ## untuk bersentuhan dengan kendaraan warga
var pos := Vector2.ZERO
var path := PackedVector2Array()
var busy := 0.0                   ## detik tersisa animasi kerja
var half := HALF
var speed_now := 0.0
var bob := 0.0
var vehicle := ""                 ## id kendaraan yang dinaiki
var kemudi := Kemudi.new()
var duduk := false
var bicara := false
var muka := "r"
const TETAP_MAU := 0.6            ## selama ini pemain tetap mendorong, berarti ia memang mau lewat, bukan mau berhenti di depan sasarannya
var melipir := true               ## boleh langsung menyamping di benda tipis. Dunia mematikannya kalau di depan ada yang bisa dipakai
var _tahan := 0.0                 ## sudah berapa lama jalannya terhalang benda padat
var _hias := {}                    ## letak -> Sprite2D aksesori
var _step := 0.0
var _stuck := 0.0
var _long := 1.0
var _ulang := 1
var _idle := 0.0


func _init() -> void:
	super("petani")


func setup(g: WorldGrid, a: Sim) -> void:
	grid = g
	sim = a
	vehicle = a.s.active_vehicle
	half = _half()
	pos = g.unstuck(a.s.player_pos, half, afloat())
	if vehicle != "":
		kemudi.sudut = Kemudi.dari16(int(a.s.vehicles[vehicle].get("arah", 4)))
	pakai_skin()
	position = pos.round()


## Lima tingkat warna kain dari satu warna, sama dengan `kain()` di tools/art/pahat.py.
static func tingkat(c: Color) -> Array:
	var out := []
	for e in [[Color8(22, 20, 44), 0.66], [Color8(30, 28, 58), 0.40], [Color8(40, 34, 58), 0.14], [Color8(255, 236, 190), 0.16], [Color8(255, 244, 212), 0.38]]:
		out.append(c.lerp(e[0], e[1]))
	return out


## Pakai setelan yang tercatat di simpanan: lembarnya dimuat, yang lama dilepas, dan aksesorinya dipasang.
func pakai_skin() -> void:
	var id := Setelan.kini(sim.s)
	if id != "petani" and not Art.muat(id): id = "petani"
	who = id
	_shown = ""
	Art.sisakan(id)
	for l in _hias: _hias[l].queue_free()
	_hias.clear()
	var a: Dictionary = Setelan.isi(sim.s).aks
	if not a.is_empty(): Art.muat("aksesori", "aks/")
	for l in a:
		_hias[l] = Sprite2D.new()
		body.add_child(_hias[l])
	_dress()
	pakai_baju()
	show_frame()
	ganti_skin.emit()


func show_frame() -> void:
	super()
	if _hias.is_empty():
		return
	var k: Array = [] if varian != "" else Art.kepala(_shown)
	for l in _hias:
		var sp: Sprite2D = _hias[l]
		var n := "aks/%s/%s" % [sim.s.skin.aks.get(l, ""), _shown.get_slice("/", 2)]
		sp.visible = not k.is_empty() and int(k[2]) == 0 and Art.has(n)
		if sp.visible:
			Art.put(sp, n)
			sp.position = Vector2(k[0], k[1])


## Nama gambar kendaraan dengan pengendara yang memakai setelan ini, kalau ada.
func _bergaya(v: String) -> String:
	return "%s@%s" % [v, who] if who != "petani" and Art.has("k/%s@%s/0/0" % [v, who]) else v


## Bahan yang mengganti warna baju. null berarti warna aslinya.
static func kain(i: int, ikon := false, seragam := "") -> ShaderMaterial:
	if i == 0 and not ikon and seragam == "":
		return null
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/kain.gdshader")
	var a: Array = IKON_BAJU.map(func(h): return Color(h)) if ikon else tingkat(Color(BAJU[0]))
	m.set_shader_parameter("asal", PackedColorArray(a))
	m.set_shader_parameter("jadi", PackedColorArray(tingkat(Color(seragam if seragam != "" else BAJU[clampi(i, 0, BAJU.size() - 1)]))))
	return m


func pakai_baju() -> void:
	var m := kain(sim.s.warna, false, sim.s.tugas.get("warna", ""))
	var n := Badan.noda(sim.s) if vehicle == "" else 0.0
	if n >= 0.1:
		if m == null:
			m = ShaderMaterial.new()
			m.shader = preload("res://world/kain.gdshader")
			m.set_shader_parameter("asal", PackedColorArray([Color(9, 9, 9), Color(9, 9, 9), Color(9, 9, 9), Color(9, 9, 9), Color(9, 9, 9)]))
		m.set_shader_parameter("noda", n)
	body.material = m


func afloat() -> bool:
	return vehicle != "" and Db.get_def("vehicle", vehicle).get("air", false)


func _half() -> Vector2:
	if vehicle == "":
		return HALF
	var b: Array = Db.get_def("vehicle", vehicle).badan
	return Vector2(b[0], b[1])


## Pilih gambar kendaraan menurut muatan.
static func varian_of(id: String, kg: float, rider: bool) -> String:
	var loaded := kg > 4.0
	var def := Db.get_def("vehicle", id)
	if def.has("gambar"):                    # kendaraan dinas memakai gambar kendaraan warga
		return def.isi if loaded and def.has("isi") else def.gambar
	if not rider:
		if id in ["pickup", "mobil", "truk"]:
			return id + "_i" if loaded else id
		return id + ("_pi" if loaded and Art.has("k/%s_pi/0/0" % id) else "_p")
	return id + "_i" if loaded and Art.has("k/%s_i/0/0" % id) else id


func _dress() -> void:
	varian = "" if vehicle == "" else _bergaya(varian_of(vehicle, 999.0 if sim.s.vehicles[vehicle].get("penuh", false) else sim.s.bag.total_kg(), true))
	arah16 = kemudi.arah16()


## Naik ("id") atau turun (""). Kembali pesan kalau tidak bisa.
func mount(id: String) -> String:
	var was := vehicle
	var why := sim.set_vehicle(id)
	if why != "":
		return why
	duduk = false
	if id == "" and was == "":
		return ""
	if sim.s.vehicles.has(was):
		sim.s.vehicles[was].x = pos.x
		sim.s.vehicles[was].y = pos.y
		sim.s.vehicles[was].arah = kemudi.arah16()
	if id == "":
		vehicle = ""
		varian = ""
		half = HALF
		var side: Vector2 = Vector2.from_angle(kemudi.sudut + PI * 0.5) * (Db.get_def("vehicle", was).badan[1] + 14.0)
		if side.y < 0.0:
			side = -side
		face(-side, true)
		pos = grid.unstuck(pos + side, half)
		kemudi.stop()
	else:
		vehicle = id
		half = _half()
		kemudi.stop()
		var v: Dictionary = sim.s.vehicles[id]
		if v.has("x") and Vector2(v.x, v.y).distance_to(pos) < 110.0:
			pos = Vector2(v.x, v.y)
			kemudi.sudut = Kemudi.dari16(int(v.get("arah", 4)))
		else:
			kemudi.sudut = (Vector2.RIGHT if facing().x >= 0.0 else Vector2.LEFT).angle()
		pos = grid.unstuck(pos, half, afloat())
		_dress()
	path.clear()
	pakai_baju()
	sim.s.player_pos = pos
	return ""


## Berjalan sendiri ke satu titik. Hanya untuk adegan cerita dan bot uji; pemain bergerak dengan WASD atau analog.
func go_to(p: Vector2) -> bool:
	duduk = false
	path = PackedVector2Array([p]) if afloat() else grid.path(pos, p)
	_stuck = 0.0
	return not path.is_empty()


func stop() -> void:
	path.clear()


## Satu gerak selama `secs` detik, diulang `putaran` kali.
func play_action(a: String, secs: float, putaran := 1) -> void:
	duduk = false
	hadap = tuju
	set_anim(a)
	busy = secs
	_long = secs
	_ulang = maxi(1, putaran)
	path.clear()


func sit(at: Vector2) -> void:
	path.clear()
	duduk = true
	pos = at
	tuju = 0
	set_anim("duduk")


func carrying() -> bool:
	return beban() != ""


## Yang sedang dibawa: "" tidak ada, "bawa" tandan di bahu, "kotak" barang tugas di kedua tangan.
func beban() -> String:
	if Tugas.kini(sim.s).get("pegang", false):
		return "kotak"
	return "bawa" if sim.s.bag.total_kg() >= 8.0 else ""


func tick(delta: float, wish: Vector2, run: bool) -> void:
	muka = grid.surface(pos)
	if busy > 0.0:
		busy -= delta
		advance(delta, _count(anim) * _ulang / maxf(0.1, _long) * 0.98)
		speed_now = 0.0
		if busy <= 0.0:
			set_anim("diam")
		_store()
		return
	var auto := false
	if wish.length() > 0.12:
		path.clear()
		duduk = false
	elif not path.is_empty():
		var to := path[0] - pos
		if to.length() < maxf(5.0 if vehicle == "" else 20.0, speed_now * delta * 1.2):
			path.remove_at(0)
			if path.is_empty():
				sampai.emit()
			else:
				to = path[0] - pos
		wish = to.normalized() if not path.is_empty() else Vector2.ZERO
		if vehicle != "" and path.size() == 1:
			wish *= clampf(to.length() / 90.0, 0.3, 1.0)
		run = true
		auto = true
	var before := pos
	if vehicle != "":
		_drive(delta, wish)
	elif duduk:
		speed_now = 0.0
		advance(delta)
		_store()
		return
	else:
		_walk(delta, wish, run)
	var moved := pos.distance_to(before)
	if auto:
		_stuck = _stuck + delta if moved < maxf(speed_now, 40.0) * delta * 0.25 else 0.0
		if _stuck > 0.6:
			path.clear()
			_stuck = 0.0
			sampai.emit()
	_store()


## Benda padat baru saja muncul di sini, misalnya tenda acara atau kendaraan yang parkir: geser ke titik bebas terdekat, juga kalau sedang berkendara.
func lepaskan() -> void:
	if grid == null or not grid.blocked(pos, half, afloat()): return
	pos = grid.unstuck(pos, half, afloat())
	path.clear()
	_store()


func _store() -> void:
	sim.s.player_pos = pos


func _walk(delta: float, wish: Vector2, run: bool) -> void:
	var beban_ := beban()
	var angkat := beban_ != ""
	var b: Dictionary = Db.bal.pemain
	var top: float = b.kecepatan_lari if run else b.kecepatan
	if angkat:
		top = b.kecepatan_bawa * (1.18 if run else 1.0)
	top *= sim.foot_speed(muka) * Istirahat.laju(sim.s)
	var goal := top * minf(1.0, wish.length())
	speed_now = move_toward(speed_now, goal, delta * (620.0 if goal > speed_now else 900.0))
	body.position.y = 0.0
	if wish.length() > 0.12:
		_idle = 0.0
		face(wish)
		var want := wish.normalized() * speed_now * delta
		var before := pos
		pos = lalin.halangi(pos, grid.slide(pos, half, want), half)
		var moved := pos.distance_to(before)
		_tahan = _tahan + delta if moved < want.length() * 0.12 else 0.0
		if _tahan > 0.0 and (melipir or _tahan > TETAP_MAU):
			pos = lalin.halangi(before, _samping(before, want), half)
			moved = pos.distance_to(before)
		set_anim(beban_ if angkat else ("lari" if speed_now > b.kecepatan * 1.22 else "jalan"))
		if moved < want.length() * 0.12 and want.length() > 0.2:
			set_anim(beban_ + "_diam" if angkat else "diam")         # mendorong tembok: berdiri, bukan berjalan di tempat
			advance(delta)
			return
		_step += moved
		if _step > JARAK[anim] * 0.5:
			_step = 0.0
			Sfx.step(muka, sim.s.basah)
		advance_walk(delta, moved)
	else:
		_tahan = 0.0
		_idle += delta
		if hadap != tuju and not angkat:
			set_anim("putar")
		elif bicara:
			set_anim("bicara")
		elif anim == "seka":
			if advance(delta):
				set_anim("diam")
				_idle = 0.0
			return
		elif sim.s.energy < sim.s.max_energy() * 0.1 and _idle > 1.2 and not angkat and punya("lelah"):
			set_anim("lelah")
		elif _idle > 9.0 and not angkat and (sim.s.energy < 35.0 or sim.s.weather == "kemarau"):
			tuju = 0
			hadap = 0
			set_anim("seka")
		else:
			set_anim(beban_ + "_diam" if angkat else "diam")
		advance(delta)


## Menabrak tiang, batang pohon, atau ujung bangku: melangkah ke sisi terdekat yang lapang, seperti orang berjalan biasa.
## Dinding yang lebar tidak punya sisi lapang sedekat itu, jadi pemain tetap berhenti di sana.
func _samping(p: Vector2, mau: Vector2) -> Vector2:
	var maju := Vector2(signf(mau.x), 0.0) if absf(mau.x) > absf(mau.y) else Vector2(0.0, signf(mau.y))
	var tepi := Vector2(maju.y, maju.x)
	for j in range(3, 20, 2):
		for sisi: float in [1.0, -1.0]:
			var q := p + tepi * j * sisi
			if not grid.blocked(q, half) and not grid.blocked(q + maju * 6.0, half):
				return grid.slide(p, half, tepi * sisi * minf(mau.length() * 0.75, j))
	return p


func _drive(delta: float, wish: Vector2) -> void:
	var def := Db.get_def("vehicle", vehicle)
	var v: Dictionary = sim.s.vehicles[vehicle]
	var top := sim.vehicle_speed(muka)
	if v.get("mogok", false):
		wish = Vector2.ZERO
	var want := kemudi.tick(delta, wish, top, def, sim.grip(muka))
	var before := pos
	pos = lalin.halangi(pos, grid.slide(pos, half, want, def.get("air", false)), half) if want.length() > 0.001 else pos
	var moved := pos - before
	var hit := kemudi.benturan(want, moved)
	if hit > 0.22:
		benturan.emit(hit)
	speed_now = moved.length() / maxf(delta, 0.0001)
	if sim.drive(moved.length(), muka):
		mogok.emit()
	arah16 = kemudi.arah16()
	_roda = fposmod(_roda + moved.length() / (4.5 if vehicle != "sepeda" else 11.0) * signf(kemudi.laju + 0.001), 64.0)
	bob += delta * (speed_now * 0.11 + (0.0 if vehicle == "sepeda" or v.get("mogok", false) else 9.0))
	var rough: float = sim.rough(muka)
	body.position.y = -roundf(absf(sin(bob)) * (rough * 2.2 if speed_now > 12.0 else (0.6 if def.get("suara", "") != "" and not v.get("mogok", false) else 0.0)))
	show_frame()
