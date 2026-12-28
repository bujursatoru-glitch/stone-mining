class_name Utama
extends Node3D
## Perakit permainan: memuat dunia, mengalirkan hari, menghubungkan pemain, NPC, misi, dan semua layar.

const MENIT_PER_DETIK := .5          # 1 detik nyata = 30 detik di dunia permainan
const MULAI_KELAS := 7.5
const BATAS_KELAS := 9.4
const CUACA := {1: [.18, 0.0], 2: [.95, .75], 3: [.35, 0.0]}

var dunia: Dunia
var pemain: Pemain
var motor: Node3D
var npc := {}
var kursi := {}
var mapel_semua := {}
var hud: Hud
var percakapan: Percakapan
var sesi: Sesi
var meja: Meja
var ponsel: Ponsel
var sinema: Sinema
var menu: Menu
var bawaan := Bawaan.new()
var mode := "muat"                   # muat, judul, cipta, main
var sibuk := 0                       # >0 = layar/adegan sedang memegang kendali
var jam_beku := false
var sesi_aktif := false
var bot := false
var bot_gaya := "baik"
var bot_ulang := 0
var akhir_terakhir := ""
var _ui := CanvasLayer.new()
var _tirai := ColorRect.new()
var _tirai_l: Label
var _t1 := 0.0
var _t2 := 0.0
var _jam_lalu := 0.0
var _cam_t := 0.0

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(.06, .09, .08))
	add_child(_ui)
	_tirai.color = Color(.035, .055, .048, 1)
	_tirai.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tirai.theme = Ui.tema()
	_tirai_l = Ui.label("", 27, Ui.KERTAS, "Lora-Italic", true)
	_tirai_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tirai_l.anchor_left = .15
	_tirai_l.anchor_right = .85
	_tirai_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tirai_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tirai.add_child(_tirai_l)
	_ui.add_child(_tirai)
	Setelan.mulai_muat()
	await _muat()
	ke_judul()
	await _periksa_gambar()
	Setelan.selesai_muat()

func _muat() -> void:
	var t0 := Time.get_ticks_msec()
	var bar := LayarMuat.new()
	_tirai.add_child(bar)
	get_viewport().disable_3d = true   # dunia tertutup tirai; jangan digambar selama memuat
	await get_tree().process_frame
	dunia = Dunia.new()
	add_child(dunia)
	dunia.progress.connect(func(p: float, t: String): bar.nilai = p * 45; bar.ket = t)
	await dunia.build()
	mapel_semua = Game.baca_json("res://data/mapel.json")
	Dialog.muat()
	pemain = Pemain.new()
	pemain.dunia = dunia
	add_child(pemain)
	pemain.bentuk()
	motor = MeshInstance3D.new()
	(motor as MeshInstance3D).mesh = EnvMat.mesh_of("motor")
	dunia.add_child(motor)
	pemain.pasang_motor(motor)
	add_child(bawaan)
	bawaan.siapkan(self)
	var d := Game.baca_json("res://data/npc.json")
	kursi = d.kursi
	var i := 0
	for id: String in d.jadwal:
		var n := Npc.new()
		dunia.add_child(n)
		n.pasang(dunia, id, d.jadwal[id])
		npc[id] = n
		i += 1
		bar.nilai = 45 + 20.0 * i / d.jadwal.size()
		await get_tree().process_frame
	_bangun_ui()
	_kualitas()
	Setelan.grafis_berubah.connect(_kualitas)
	Setelan.penerap = _terapkan_grafis
	var t1 := Time.get_ticks_msec()
	await _siapkan_gambar(bar)
	_tirai.remove_child(bar)
	bar.queue_free()
	print("[muat] %d ms (gambar pertama %d ms), %d NPC, renderer %s" % [Time.get_ticks_msec() - t0, Time.get_ticks_msec() - t1, npc.size(), RenderingServer.get_current_rendering_method()])

func _siapkan_gambar(bar: LayarMuat) -> void:
	## Tampilkan dunia sedikit demi sedikit di balik tirai. Shader dikompilasi bertahap,
	## jadi bilah kemajuan tetap bergerak dan tidak ada satu bingkai yang tertahan lama.
	bar.ket = "Menyiapkan gambar. Pertama kali agak lama."
	dunia.langit.hour = 6.72
	dunia.langit.set_weather(.22, 0, true)
	for n: Npc in npc.values():
		n.segarkan(6.72, true)
	pemain.cam_bebas = true
	_cam_judul(0)
	await _panaskan(24, func(x: float): bar.nilai = 65 + 35.0 * x)

func _panaskan(bagian: int, kemajuan: Callable) -> void:
	## Tampilkan benda bertahap supaya shader tidak dikompilasi sekaligus dalam satu bingkai: satu wakil tiap jenis bahan
	## per bingkai lebih dulu, lalu sisanya beberapa bagian sekali.
	var benda: Array[Node] = dunia.find_children("*", "GeometryInstance3D", true, false)
	benda.append_array(pemain.find_children("*", "GeometryInstance3D", true, false))
	benda = benda.filter(func(g): return g.visible)
	var wakil := {}
	for g: GeometryInstance3D in benda:
		g.visible = false
		var k := _jenis_bahan(g)
		if not wakil.has(k): wakil[k] = g
	get_viewport().disable_3d = false
	get_viewport().scaling_3d_scale = .25   # yang penting shadernya terkompilasi; dunia masih tertutup
	var isi := maxi(1, ceili(benda.size() / (4.0 if Engine.has_meta("uji") else float(bagian))))
	var total := wakil.size() * 3.0 + ceili(float(benda.size()) / isi)
	var n := 0.0
	for g: GeometryInstance3D in wakil.values():
		if not is_instance_valid(g): continue
		var semula := [g.extra_cull_margin, g.visibility_range_begin, g.visibility_range_end]
		g.extra_cull_margin = 10000.0   # tetap digambar walau di luar pandangan
		g.visibility_range_begin = 0.0
		g.visibility_range_end = 0.0
		g.visible = true
		await get_tree().process_frame
		if not is_instance_valid(g): continue
		g.visible = false
		g.extra_cull_margin = semula[0]
		g.visibility_range_begin = semula[1]
		g.visibility_range_end = semula[2]
		n += 3.0
		kemajuan.call(n / total)
	for i in range(0, benda.size(), isi):
		for g: GeometryInstance3D in benda.slice(i, i + isi):
			if is_instance_valid(g): g.visible = true
		await get_tree().process_frame
		n += 1.0
		kemajuan.call(n / total)
	Setelan._skala()
	for i in 2: await get_tree().process_frame

func _jenis_bahan(g: GeometryInstance3D) -> String:
	## Benda dengan kunci yang sama memakai varian shader yang sama.
	var mesh: Mesh = null
	var bahan: Array[Material] = []
	if g is MeshInstance3D: mesh = g.mesh
	elif g is MultiMeshInstance3D and g.multimesh: mesh = g.multimesh.mesh
	if g.material_override: bahan.append(g.material_override)
	elif mesh:
		for i in mesh.get_surface_count():
			bahan.append(g.get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i))
	var kode := {}
	for m in bahan:
		kode[m.shader.get_instance_id() if m is ShaderMaterial and m.shader else (m.get_class() if m else "")] = true
	return "%s|%s|%s|%s" % [g.get_class(), g is MeshInstance3D and g.skin != null, g.cast_shadow, kode.keys()]

const BERAT := ["tekstur", "bayang", "shader", "ao", "pantul", "aa", "pasca"]   # setelan yang membuat shader atau tekstur disusun ulang
func _terapkan_grafis(d: Dictionary, manual: bool) -> void:
	## Dipanggil Pengaturan lewat Setelan.terapkan_grafis(). Bila shader harus disusun ulang, bekukan gambar terakhir dan tunjukkan kemajuannya.
	if not BERAT.any(func(k: String): return not is_equal_approx(float(d[k]), float(Setelan.g[k]))):
		Setelan.atur_grafis(d, manual)
		return
	var t := await tutup_beku("Menerapkan setelan")
	Setelan.tandai(true)   # bila gim tertutup paksa di sini, peluncuran berikutnya memakai mode aman
	Setelan.atur_grafis(d, manual)
	await _panaskan(10, func(x: float): t.nilai = x * 100)
	await t.buka()
	get_tree().create_timer(4.0).timeout.connect(Setelan.tandai.bind(false))

func tutup_beku(judul: String) -> TutupBeku:
	## Bekukan gambar terakhir sebagai penutup, supaya layar tidak menjadi hitam selama gambar 3D disusun ulang.
	var t := TutupBeku.new(judul)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		t.gambar(get_viewport().get_texture().get_image())
	_ui.add_child(t)
	for i in 2: await get_tree().process_frame
	return t

func _periksa_gambar() -> void:
	## Pastikan dunia 3D benar-benar tergambar di balik menu judul. Bila polos, turunkan ke mode aman.
	if DisplayServer.get_name() == "headless": return
	for k in 2:
		await get_tree().create_timer(1.6).timeout
		# hanya layar judul yang bisa dinilai: tirai atau halaman menu yang gelap bukan tanda gambar rusak
		for i in 3:
			if not _di_judul(): return
			if _ada_gambar(): return
			await get_tree().create_timer(.4).timeout
		push_warning("[render] gambar 3D polos: " + Setelan.perangkat())
		Setelan.aman = true
		Setelan._pasang()
		dunia.langit.env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		dunia.langit.env.fog_enabled = false
		_kualitas()

func _di_judul() -> bool:
	return mode == "judul" and menu.visible and menu.asal == "judul" and not menu.bertumpuk() and not _tirai.visible

func _ada_gambar() -> bool:
	var im := get_viewport().get_texture().get_image()
	if im == null or im.is_empty(): return false
	var lo := 9.0
	var hi := -1.0
	for i in 24:
		for j in 8:
			var c := im.get_pixel(int(im.get_width() * (.52 + .46 * i / 24.0)), int(im.get_height() * (.05 + .8 * j / 8.0))).get_luminance()
			lo = minf(lo, c)
			hi = maxf(hi, c)
	return hi - lo > .06

func _bangun_ui() -> void:
	hud = Hud.new(); sesi = Sesi.new(); percakapan = Percakapan.new(); meja = Meja.new(); ponsel = Ponsel.new(); sinema = Sinema.new(); menu = Menu.new()
	for c: Control in [hud, sesi, percakapan, meja, ponsel, sinema, menu]:
		_ui.add_child(c)
		c.siapkan(self)
	hud.visible = false
	_area_aman()
	get_viewport().size_changed.connect(_area_aman)
	var kotak := hud._notif
	kotak.reparent(_ui, false)
	kotak.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	kotak.offset_top = 22
	kotak.offset_left = -240
	kotak.offset_right = 240
	kotak.theme = Ui.tema()
	_ui.move_child(_tirai, -1)
	hud.aksi.connect(_interaksi)
	hud.hp.connect(buka_ponsel)
	hud.jeda.connect(buka_jeda)
	hud.buka_peta.connect(buka_halaman.bind("peta"))
	ponsel.tutup.connect(func(): lepas())
	ponsel.tunggu.connect(func(j: float): tunggu_sampai(j))
	menu.mulai_baru.connect(_cipta)
	menu.muat_slot.connect(_muat_slot)
	menu.tutup.connect(func(): menu.sembunyi(); lepas())
	menu.ke_judul.connect(ke_judul)
	menu.putar_galeri.connect(_galeri)

func _area_aman() -> void:
	## geser HUD, sesi, dan ponsel dari poni atau lubang kamera
	var jendela := Vector2(DisplayServer.window_get_size())
	var aman := DisplayServer.get_display_safe_area()
	var kiri := 0.0
	var kanan := 0.0
	if Setelan.sentuh() and aman.size.x > 0 and jendela.x > 0:
		var k := get_viewport().get_visible_rect().size.x / jendela.x
		kiri = clampf(aman.position.x * k, 0, 90)
		kanan = clampf((jendela.x - aman.end.x) * k, 0, 90)
	for c: Control in [hud, sesi, ponsel]:
		c.offset_left = kiri
		c.offset_right = -kanan

func _kualitas() -> void:
	dunia.atur_mutu()

# ---------- kendali ----------
func pegang() -> void:
	sibuk += 1
	_segarkan_kendali()

func lepas() -> void:
	sibuk = maxi(0, sibuk - 1)
	_segarkan_kendali()

func _segarkan_kendali() -> void:
	var on := mode == "main" and sibuk == 0
	pemain.aktif = on
	hud.visible = on
	if not on:
		pemain.velocity = Vector3.ZERO
	if not bot:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on and not Setelan.sentuh() else Input.MOUSE_MODE_VISIBLE

var _jari_tikus := -1        # jari pertama; hanya jari ini yang dijadikan ketukan oleh mesin
var _jari_lain := -1
func _input(e: InputEvent) -> void:
	## Jari kedua juga harus bisa menekan tombol, misalnya membuka ponsel selagi ibu jari kiri masih di joystick.
	if not e is InputEventScreenTouch: return
	if e.pressed:
		if _jari_tikus < 0: _jari_tikus = e.index
		elif e.index != _jari_tikus and _jari_lain < 0:
			_jari_lain = e.index
			_ketuk.call_deferred(e.position, true)
	elif e.index == _jari_tikus: _jari_tikus = -1
	elif e.index == _jari_lain:
		_jari_lain = -1
		_ketuk.call_deferred(e.position, false)

func _ketuk(p: Vector2, tekan: bool) -> void:
	if not tekan:
		# geseran ibu jari di joystick ikut terbaca sebagai gerak penunjuk; kembalikan dulu ke titik ketukan
		var g := InputEventMouseMotion.new()
		g.position = p
		g.global_position = p
		g.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(g, true)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = tekan
	m.position = p
	m.global_position = p
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if tekan else 0
	get_viewport().push_input(m, true)

func _unhandled_input(e: InputEvent) -> void:
	if mode != "main" or sibuk > 0:
		if e.is_action_pressed("jeda") and _mundur(): get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		pemain.input_kamera(e.relative)
	elif e is InputEventMouseButton and e.pressed and not Setelan.sentuh() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e.is_action_pressed("aksi"):
		get_viewport().set_input_as_handled()
		_interaksi()
	elif e.is_action_pressed("hp"):
		get_viewport().set_input_as_handled()
		buka_ponsel()
	elif e.is_action_pressed("jurnal"):
		get_viewport().set_input_as_handled()
		buka_ponsel(3)
	elif e.is_action_pressed("peta"):
		get_viewport().set_input_as_handled()
		buka_halaman("peta")
	elif e.is_action_pressed("tas"):
		get_viewport().set_input_as_handled()
		buka_halaman("tas")
	elif e.is_action_pressed("jeda"):
		get_viewport().set_input_as_handled()
		buka_jeda()

func buka_ponsel(tab := -1) -> void:
	if mode != "main" or sibuk > 0 or pemain.naik_motor and absf(pemain.laju) > 1:
		return
	pegang()
	ponsel.buka(tab)

func buka_jeda() -> void:
	if mode != "main" or sibuk > 0:
		return
	_catat_posisi()
	pegang()
	await _potret()
	menu.visible = true
	menu.jeda()

func buka_halaman(n: String) -> void:
	## peta atau tas langsung dari permainan; menutupnya kembali ke permainan
	if mode != "main" or sibuk > 0:
		return
	pegang()
	menu.asal = "main"
	menu.call(n)

func _potret() -> void:
	## gambar kecil tanpa HUD untuk kartu simpanan
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	if im == null or im.is_empty(): return
	im.convert(Image.FORMAT_RGB8)
	im.resize(384, 216, Image.INTERPOLATE_BILINEAR)
	Game.potret = im

func _mundur() -> bool:
	## tombol kembali Android atau Esc di PC: mundur satu layar
	if menu == null or mode == "muat": return false
	if mode == "main" and sibuk == 0: buka_jeda()
	elif menu.kembali_android(): pass
	elif ponsel.visible: ponsel.kembali()
	elif meja.visible: meja.kembali()
	elif sesi.visible and not percakapan.jalan: menu.jeda_kelas()
	else: return false
	return true

func _pindah_jendela() -> void:
	## Alt+Tab di PC: gim dijeda. Ditunggu sebentar karena berganti ke layar penuh juga melepas fokus sesaat.
	await get_tree().create_timer(.4).timeout
	if not DisplayServer.window_is_focused(): buka_jeda()

func _notification(w: int) -> void:
	# Android: tombol kembali mundur satu layar; dari permainan ia membuka jeda. Gim tidak pernah tertutup tanpa ditanya.
	if w == NOTIFICATION_WM_GO_BACK_REQUEST:
		_mundur()
	elif w == NOTIFICATION_WM_CLOSE_REQUEST:
		if mode == "main" and sibuk == 0: simpan_auto()          # tombol X jendela atau Alt+F4
	elif w == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_jari_tikus = -1          # jari yang terangkat di luar aplikasi tidak pernah dilaporkan
		_jari_lain = -1
		if Setelan.pc() and not bot and not Engine.has_meta("uji") and is_inside_tree(): _pindah_jendela()
	elif w == NOTIFICATION_APPLICATION_PAUSED and mode == "main" and sibuk == 0:
		simpan_auto()

# ---------- judul & pencipta karakter ----------
func ke_judul() -> void:
	mode = "judul"
	sibuk = 0
	if pemain.naik_motor:
		pemain.turun()
	Game.S = Game.baru()
	Game.S.jam = 6.72
	_segarkan_kendali()
	pemain.cam_bebas = true
	pemain.tokoh.visible = false
	dunia.langit.hour = 6.72
	dunia.langit.set_weather(.22, 0, true)
	dunia.langit.indoor = 0
	dunia.update_lamps(6.72, .2)
	motor.global_position = Vector3(-150, 0, 14)
	for n: Npc in npc.values():
		n.tahan = 0
		n.segarkan(6.72, true)
	npc.syahrani.global_position = Vector3(-1.8, 0, 9.5)
	_cam_t = 0
	Sfx.musik("judul")
	Sfx.suasana({"siang": .6})
	menu.judul()
	await _buka_tirai(1.2)

func _cam_judul(d: float) -> void:
	_cam_t += d
	var x := sin(_cam_t * .05) * 1.5
	pemain.cam.global_position = Vector3(5.6 + x, 1.75, 8.2)
	pemain.cam.look_at(Vector3(-7.5 + x * .3, 2.3, -22))
	pemain.cam.fov = 48

func _cipta() -> void:
	mode = "cipta"
	menu.pencipta(func(): permainan_baru(), func(): ke_judul())

func pratinjau() -> void:
	var p := Vector3(-3.0, 0, 1.0)
	pemain.cam_bebas = true
	pemain.global_position = p
	pemain.tokoh.rotation = Vector3.ZERO
	pemain.tokoh.rotation.y = .28
	pemain.tokoh.visible = true
	pemain.tokoh.main("idle")
	pemain.cam.global_position = p + Vector3(.92, 1.28, 3.15)
	pemain.cam.look_at(p + Vector3(.92, 1.0, 0))
	pemain.cam.fov = 40
	pemain.tokoh.lihat = pemain.cam.global_position

func permainan_baru() -> void:
	await _tutup_tirai("", .5)
	menu.sembunyi()
	_masuk_dunia()
	Game.simpan(0)
	await _cinematic("prolog")
	_mulai_hari()

func _muat_slot(i: int) -> void:
	await _tutup_tirai("", .4)
	if pemain.naik_motor:
		pemain.turun()          # sebelum keadaan lama diganti; motor menempel pada tokoh yang akan dibuat ulang
	if not Game.muat(i):
		Game.notif.emit("Slot ini tidak bisa dimuat.", "buruk")
		await _buka_tirai(.4)
		return
	menu.sembunyi()
	_masuk_dunia()
	if Game.S.get("pos") is Array and Game.S.pos.size() == 4:
		pemain.taruh(Vector3(Game.S.pos[0], Game.S.pos[1] + .05, Game.S.pos[2]), Game.S.pos[3])
	sibuk = 0
	_segarkan_kendali()
	await _buka_tirai(.8)

func _masuk_dunia() -> void:
	mode = "main"
	sibuk = 0
	jam_beku = false
	pemain.bentuk()
	pemain.cam_bebas = false
	_taruh_motor()
	bawaan.muat()
	for p in dunia.pintu: p.langsung(Game.S.get("pintu", {}).get(p.nama, true))
	_terapkan_cuaca(true)
	pemain.taruh(_kamar(), PI)
	_jam_lalu = Game.S.jam
	_segarkan_npc(true)
	Sfx.musik("")
	hud.segarkan()

func _kamar() -> Vector3: return Vector3(-149.5, .6, 7.4)

func _taruh_motor() -> void:
	var m: Array = Game.S.motor
	motor.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(m[3]))), Vector3(m[0], m[1], m[2]))

func _terapkan_cuaca(langsung := false) -> void:
	var c: Array = CUACA.get(int(Game.S.hari), [[.25, 0.0], [.6, 0.0], [.9, .6], [.1, 0.0]][int(Game.S.hari) % 4])
	Game.S.cuaca = c
	dunia.langit.hour = Game.S.jam
	dunia.langit.set_weather(c[0], c[1], langsung)
	dunia.update_lamps(Game.S.jam, c[0])

# ---------- tirai, waktu ----------
func _tutup_tirai(t := "", d := .5) -> void:
	_tirai.visible = true
	_tirai.mouse_filter = Control.MOUSE_FILTER_STOP
	_tirai_l.text = Game.isi(t)
	if _tw_tirai: _tw_tirai.kill()
	var tw := create_tween()
	_tw_tirai = tw
	tw.tween_property(_tirai, "modulate:a", 1.0, d * (.05 if bot else 1.0))
	while tw.is_running(): await get_tree().process_frame

var _tw_tirai: Tween
func _buka_tirai(d := .6) -> void:
	_tirai.mouse_filter = Control.MOUSE_FILTER_IGNORE      # begitu dunia mulai terlihat, sentuhan sudah berlaku
	if _tw_tirai: _tw_tirai.kill()
	var tw := create_tween()
	_tw_tirai = tw
	tw.tween_property(_tirai, "modulate:a", 0.0, d * (.05 if bot else 1.0))
	while tw.is_running(): await get_tree().process_frame
	if tw != _tw_tirai: return          # sudah ditutup lagi oleh kejadian lain
	_tirai.visible = false
	_tirai_l.text = ""

func jeda_detik(d: float) -> void:
	await get_tree().create_timer(d * (.03 if bot else 1.0)).timeout

func lewat_waktu(menit: float, teks := "", _anim := "") -> void:
	## waktu melompat dengan layar redup, NPC langsung berada di kegiatan berikutnya
	await _tutup_tirai(teks, .35)
	Game.waktu(menit)
	_jam_lalu = Game.S.jam
	dunia.langit.hour = Game.S.jam
	dunia.langit.overcast = Game.S.cuaca[0]
	_segarkan_npc(true)
	await jeda_detik(1.7 if teks else .5)
	await _buka_tirai(.45)

func tunggu_sampai(j: float) -> void:
	if Game.S.jam >= j:
		return
	pegang()
	var m: float = (j - Game.S.jam) * 60.0
	Game.ubah("energi", m * .03)
	Game.ubah("stres", -m * .015)
	await lewat_waktu(m, "Pukul %s." % Game.jam_teks(j))
	lepas()

func _segarkan_npc(lompat := false) -> void:
	for n: Npc in npc.values():
		n.segarkan(Game.S.jam, lompat)

# ---------- putaran utama ----------
func _process(d: float) -> void:
	if mode == "judul":
		_cam_judul(d)
	if mode != "main":
		return
	if pemain.aktif and not jam_beku:
		Game.S.jam = minf(Game.S.jam + d * MENIT_PER_DETIK / 60.0, 23.95)
		dunia.langit.hour = Game.S.jam
	_t1 -= d
	if _t1 <= 0:
		_t1 = .1
		_ruang()
		if pemain.aktif:
			pemain.cari_fokus(_titik())
	_t2 -= d
	if _t2 <= 0:
		_t2 = .5
		if pemain.aktif and not jam_beku:
			_segarkan_npc()
			dunia.update_lamps(Game.S.jam, dunia.langit.overcast)
			_lonceng()
			_pengaman()
			hud.segarkan()
			hud.area(dunia.area_at(pemain.global_position))
		_suasana()

func _ruang() -> void:
	var a: float = dunia.zone_at(pemain.cam.global_position).get("amb", 1.0)
	if not sinema.jalan:
		dunia.langit.indoor = 1.0 if a < .6 else (.35 if a < .9 else 0.0)
	pemain.tokoh.amb(dunia.zone_at(pemain.global_position + Vector3(0, .4, 0)).get("amb", 1.0))
	for n: Npc in npc.values():
		if n.visible:
			n.amb(dunia.zone_at(n.global_position + Vector3(0, .4, 0)).get("amb", 1.0))

func _suasana() -> void:
	if sesi_aktif or sinema.jalan:
		return
	var j: float = Game.S.jam
	var malam := clampf((j - 17.8) / .8, 0, 1) if j > 12 else clampf((5.9 - j) / .5, 0, 1)
	var dl: float = dunia.langit.indoor
	var p := pemain.global_position
	var h: float = dunia.langit.rain_amt
	var sg := clampf(1.0 - (Vector2(p.x - 82, p.z + 45).length() - 12) / 45.0, 0, 1)
	Sfx.suasana({"siang": (1 - malam) * (1 - h) * lerpf(.75, .4, dl), "malam": malam * lerpf(.8, .45, dl), "hujan": h * lerpf(.9, .75, dl), "sungai": sg * .7, "kelas": .22 if j > 7.5 and j < 12.6 and p.distance_to(Vector3(0, 0, -30)) < 24 else 0.0})

func _lonceng() -> void:
	for b: float in [7.5, 9.3, 10.0, 12.67]:
		if _jam_lalu < b and Game.S.jam >= b and pemain.global_position.distance_to(dunia.mark("flag")) < 70:
			Sfx.main("bel", -8)
	_jam_lalu = Game.S.jam

func posisi_tujuan() -> Variant:
	var di: String = Game.tujuan().get("di", "")
	if di.begins_with("npc."):
		var n: Npc = npc[di.substr(4)]
		return n.global_position if n.visible else null
	match di:
		"rumah.meja": return dunia.tag.meja_kerja.origin
		"rumah.ranjang": return dunia.tag.ranjang.origin
		"kelas.mulai": return dunia.node_pos("k_in")
		"guru.meja": return dunia.tag.meja0.origin
		"perpus.rak": return dunia.mark("perpus.room_PERPUS")
		"ikan.meja": return dunia.tag.meja_ikan.origin
	return null

func _pengaman() -> void:
	## menjaga alur harian tetap bisa diselesaikan walau pemain melewatkan jam atau orang tertentu
	var j: float = Game.S.jam
	var h := int(Game.S.hari)
	var id: String = "hari%d" % h if h <= 3 else "harian"
	var t := Game.tahap(id)
	if j > BATAS_KELAS and not Game.flag("ajar_%d" % h) and not Game.flag("bolos_%d" % h):
		Game.set_flag("bolos_%d" % h)
		Game.ubah("reputasi", -8, false)
		Game.ubah("stres", 6)
		for m: String in Game.MURID:
			Game.S.murid[m].minat = maxf(0, Game.S.murid[m].minat - 3)
		Game.pesan("syahrani", "Kelas VIII-B tadi kosong. Anak-anak menunggu sampai bel. Besok jangan terulang ya, %s." % Game.sapaan())
	if id == "hari1" and t == 0 and (j > BATAS_KELAS or pemain.global_position.x > -120):
		Game.misi_ke(id, 1)          # berangkat tanpa menyiapkan bahan ajar: boleh, tujuan berikutnya tetap terbuka
	if Game.flag("bolos_%d" % h):
		if id == "hari1" and t >= 2 and t < 4: Game.misi_ke(id, 4)
		elif id in ["hari2", "hari3", "harian"] and t < 2: Game.misi_ke(id, 2)
	t = Game.tahap(id)
	if id == "hari1":
		if j > 14.55 and t < 5:
			if t < 2: Game.pesan("syahrani", "Saya tunggu sampai siang. Besok pagi kita bicara, ya.")
			else: Game.pesan("lestari", "Honor bulan ini belum cair. Maaf saya sampaikan lewat pesan.")
			Game.misi_ke(id, 5)
		if j > 20.7 and t == 5:
			Game.misi_ke(id, 6)
			Game.notif.emit("Warung sudah tutup.", "info")
	elif id == "hari2":
		if j > 14.35 and t < 3:
			Game.pesan("ratna", "Berkasnya sudah saya rapikan sendiri.")
			Game.ubah_rel("ratna", -4)
			Game.misi_ke(id, 3)
		if j > 14.4 and Game.tahap(id) == 3:
			Game.jalankan("honor:200000:Honor (sebagian)")
			Game.pesan("lestari", "Honornya baru cair sebagian, saya kirim lewat rekening.")
			Game.misi_ke(id, 4)
	elif id == "hari3":
		if j > 17.15 and t < 3:
			Game.pesan("bayu", "Ada lowongan admin gudang di kota. Gajinya tetap. Pikirkan baik-baik.")
			Game.set_flag("tahu_tawaran")
			Game.misi_ke(id, 3)
		if Game.tahap(id) == 3 and not npc.syahrani.visible:
			_telepon("syahrani.telepon")
	if j > 23.2:
		_pulang_paksa()

func _pulang_paksa() -> void:
	pegang()
	bawaan.lepas_paksa()
	if pemain.naik_motor:
		pemain.turun()
	await _tutup_tirai("Sudah larut. Kamu pulang dengan mata setengah terpejam.", .6)
	Game.ubah("energi", -10)
	pemain.taruh(_kamar(), PI)
	await jeda_detik(2)
	await _buka_tirai(.4)          # telepon dan ringkasan sesudah ini harus terlihat
	lepas()
	await tidur()

func _telepon(id: String) -> void:
	pegang()
	if _tirai.visible: await _buka_tirai(.3)
	Sfx.main("dering", -6)
	pemain.tokoh.main("phone")
	await jeda_detik(1.2)
	await percakapan.mulai(id)
	pemain.tokoh.main("idle")
	lepas()

# ---------- titik interaksi ----------
func _titik() -> Array:
	var o: Array = []
	if pemain.naik_motor:
		return o
	var pp := pemain.global_position
	o = bawaan.titik(pp)
	if bawaan.dibawa != "":
		return o
	for p in dunia.pintu:
		if p.tengah().distance_squared_to(pp) < 3:
			o.append({"pos": p.tengah(), "r": 1.25, "label": "Tutup pintu" if p.terbuka else "Buka pintu", "fn": p.pakai.bind(pemain), "urut": .6})
	var j: float = Game.S.jam
	var h := int(Game.S.hari)
	for id: String in npc:
		var n: Npc = npc[id]
		if n.visible and n.tahan == 0 and n.global_position.distance_squared_to(pp) < 12:
			o.append({"pos": n.global_position, "r": 2.7 if id in ["imah"] else 2.0, "label": "Belanja / bicara dengan Acil Imah" if id == "imah" else "Bicara dengan " + n.label, "fn": bicara.bind(id), "urut": -.2})
	if pp.distance_squared_to(motor.global_position) < 6:
		o.append({"pos": motor.global_position, "r": 1.9, "label": "Naik motor", "fn": _naik})
	if pp.x < -140:
		var tg := dunia.tag
		var siap: bool = Game.S.siap.get("hari", 0) == h
		var tj: String = Game.tujuan().get("di", "")
		var bobo: bool = j >= 17.5 or tj == "rumah.ranjang"
		if j < 12 and not siap and not Game.flag("ajar_%d" % h):
			o.append({"pos": tg.meja_kerja.origin, "r": 1.7, "label": "Siapkan bahan ajar", "fn": meja.bahan_ajar})
		elif not Game.flag("malam_%d" % h) and (j >= 15 or tj == "rumah.meja"):
			o.append({"pos": tg.meja_kerja.origin, "r": 1.7, "label": "Periksa latihan dan atur uang" if j >= 17.5 else "Tunggu petang, lalu periksa latihan dan atur uang", "fn": _meja_malam})
		o.append({"pos": tg.kompor.origin, "r": 1.5, "label": "Masak", "fn": meja.masak})
		o.append({"pos": tg.ranjang.origin, "r": 2.1, "label": "Akhiri hari dan tidur" if bobo else "Rebahan satu jam", "fn": tidur if bobo else _rebahan, "urut": .3})
	elif pp.x > -40 and pp.x < 40 and pp.z < 16:
		if not Game.flag("ajar_%d" % h) and j < BATAS_KELAS:
			o.append({"pos": dunia.node_pos("teach"), "r": 3.4, "label": "Mulai mengajar" if j >= MULAI_KELAS - .1 else "Tunggu bel lalu mengajar", "fn": mengajar})
		if Game.flag("ajar_%d" % h) and not Game.flag("jurnal_%d" % h):
			o.append({"pos": dunia.tag.meja0.origin, "r": 1.9, "label": "Isi jurnal mengajar", "fn": _isi_jurnal})
		if not Game.flag("baca_%d" % h):
			o.append({"pos": dunia.mark("perpus.room_PERPUS"), "r": 2.4, "label": "Baca buku metode mengajar (30 menit)", "fn": _baca})
		o.append({"pos": dunia.mark("kantin.counter"), "r": 1.9, "label": "Kantin kejujuran: pisang goreng Rp2.000", "fn": _pisang})
	elif pp.x > 60:
		if Game.tahap("rangga") == 3:
			o.append({"pos": dunia.tag.meja_ikan.origin, "r": 2.0, "label": "Pilah ikan", "fn": _pilah_ikan, "urut": -.5})
		if not Game.flag("sungai_%d" % h):
			o.append({"pos": dunia.node_pos("jetty"), "r": 2.2, "label": "Duduk memandang sungai", "fn": _sungai})
	elif pp.distance_squared_to(dunia.node_pos("ms")) < 40 and not Game.flag("teras_%d" % h):
		o.append({"pos": dunia.node_pos("ms"), "r": 2.2, "label": "Duduk sejenak di teras musholla", "fn": _teras})
	return o

func _interaksi() -> void:
	if mode != "main" or sibuk > 0:
		return
	if pemain.naik_motor:
		if absf(pemain.laju) < 3:
			pemain.turun()
			_catat_posisi()
		else:
			Game.notif.emit("Pelankan motor dulu.", "info")
		return
	if pemain.fokus == null:
		return
	var f: Dictionary = pemain.fokus
	pemain.fokus = null
	pegang()
	await (f.fn as Callable).call()
	lepas()

func _naik() -> void:
	if Game.S.bensin <= 0:
		Game.notif.emit("Tangkinya kosong. Acil Imah menjual bensin botolan.", "info")
	Sfx.main("starter", -6)
	pemain.naik()

func bicara(id: String) -> void:
	await percakapan.mulai("npc." + id, id)
	if Game.flag("buka_warung"):
		Game.S.flag.erase("buka_warung")
		await meja.warung()
	if Game.flag("mulai_berkas"):
		Game.S.flag.erase("mulai_berkas")
		var s: float = await meja.pilah(Meja.BERKAS)
		Game.set_flag("berkas_rapi", s >= .6)
		Game.ubah_rel("ratna", 4 if s >= .6 else 1)
		await percakapan.mulai("ratna.berkas_selesai", "ratna")

# ---------- kegiatan ----------
func mapel_data() -> Dictionary: return mapel_semua.mapel[int(Game.S.mapel)]

func mengajar() -> void:
	var h := int(Game.S.hari)
	if h == 1 and Game.tahap("hari1") < 2:
		Game.notif.emit("Temui Pak Syahrani dulu di ruang guru.", "info")
		return
	if Game.S.jam < MULAI_KELAS - .1:
		await lewat_waktu((MULAI_KELAS - Game.S.jam) * 60, "Kamu menata kursi baris belakang sambil menunggu bel.")
	await _tutup_tirai("", .4)
	await get_tree().process_frame
	_tirai_l.text = "VIII-B"
	_buka_tirai(.9)
	await sesi.jalankan()
	Game.set_flag("ajar_%d" % h)
	_jam_lalu = Game.S.jam
	Game.misi_ke("hari%d" % h if h <= 3 else "harian", 3 if h == 1 else 1)
	simpan_auto()

func _isi_jurnal() -> void:
	var h := int(Game.S.hari)
	await meja.jurnal()
	if Game.flag("jurnal_%d" % h):
		Game.misi_ke("hari%d" % h if h <= 3 else "harian", 4 if h == 1 else 2)
		simpan_auto()

func _petang(teks: String) -> void:
	## pekerjaan malam dimulai sesudah magrib; sisa siang dilewati lebih dulu
	if Game.S.jam < 18.4:
		await lewat_waktu((18.5 - Game.S.jam) * 60.0, teks)

func _meja_malam() -> void:
	await _petang("Kamu membereskan rumah dan mandi. Lampu meja menyala selepas magrib.")
	await meja.malam()
	var h := int(Game.S.hari)
	if Game.flag("malam_%d" % h):
		if h == 1: Game.misi_ke("hari1", 7)
		elif h == 2: Game.misi_ke("hari2", 5)
		if Game.S.jam >= 17.5:
			await _telepon_ibu()

func _telepon_ibu() -> void:
	var h := int(Game.S.hari)
	if h > 2 or Game.flag("telp_%d" % h):
		return
	Game.set_flag("telp_%d" % h)
	await _telepon("ibu.telepon%d" % h)
	Game.waktu(8)

func _rebahan() -> void:
	Game.ubah("energi", 12)
	Game.ubah("stres", -3)
	await lewat_waktu(60, "Kipas angin berputar pelan.")

func _baca() -> void:
	Game.set_flag("baca_%d" % Game.S.hari)
	await lewat_waktu(30, "Halaman 41 dilipat pembaca sebelumnya. Kamu berhenti di sana juga.")
	Game.ubah("mengajar", 2, false)
	Game.ubah("stres", -4)

func _pisang() -> void:
	if Game.uang(-2000, "Pisang goreng"):
		Game.ubah("energi", 6, false)
		Game.waktu(3)

func _sungai() -> void:
	Game.set_flag("sungai_%d" % Game.S.hari)
	await lewat_waktu(15, "Air cokelat itu mengalir pelan, membawa ranting dan tutup botol.")
	Game.ubah("stres", -8, false)

func _teras() -> void:
	Game.set_flag("teras_%d" % Game.S.hari)
	await lewat_waktu(10, "Angin lewat di antara tiang teras. Sebentar saja sudah cukup.")
	Game.ubah("stres", -5, false)

func _pilah_ikan() -> void:
	var s: float = await meja.pilah(Meja.IKAN)
	Game.waktu(25)
	Game.ubah("energi", -5)
	Game.set_flag("ikan_rapi", s >= .6)
	Game.ubah_rel("karim", 6 if s >= .6 else 2)
	Game.misi_ke("rangga", 4)

# ---------- hari ----------
func _catat_posisi() -> void:
	var p := pemain.global_position
	Game.S.pos = [p.x, p.y, p.z, pemain.tokoh.rotation.y]
	pemain.simpan_motor()

func simpan_auto() -> void:
	_catat_posisi()
	Game.simpan(0)

func _mulai_hari() -> void:
	var h := int(Game.S.hari)
	pemain.taruh(_kamar(), PI)
	_segarkan_npc(true)
	Game.misi_mulai("hari%d" % h if h <= 3 else "harian")
	sibuk = 0
	_segarkan_kendali()
	_tirai_l.text = ""
	await _buka_tirai(1.0)
	hud.area("%s, hari ke-%d" % [Game.nama_hari(), h])
	Sfx.musik("hari")
	simpan_auto()
	if h == 1 and not Game.flag("tips"):
		Game.set_flag("tips")
		if Setelan.sentuh():
			Game.notif.emit("Kiri layar: berjalan. Geser kanan: melihat sekitar. Tombol tangan: berinteraksi.", "info")
		else:
			Game.notif.emit("%s%s%s%s berjalan, tetikus melihat, %s berinteraksi, %s ponsel." % [Setelan.nama_kunci("maju"), Setelan.nama_kunci("kiri"), Setelan.nama_kunci("mundur"), Setelan.nama_kunci("kanan"), Setelan.nama_kunci("aksi"), Setelan.nama_kunci("hp")], "info")

func tidur() -> void:
	var h := int(Game.S.hari)
	await _petang("Siang lewat begitu saja. Malamnya kamu merebahkan badan.")
	await _telepon_ibu()
	pegang()
	var id := "hari%d" % h if h <= 3 else "harian"
	if h == 3 and not Game.flag("bertahan") and not Game.flag("mundur"):
		await _telepon("syahrani.telepon")
	Game.misi_ke(id, Game.misi_def[id].tahap.size())
	if h == 1:
		await _cinematic("malam1")
	else:
		await _tutup_tirai("", .5)
	_tirai_l.text = ""
	_ui.move_child(meja, -1)
	await meja.ringkasan()
	_ui.move_child(meja, sinema.get_index())
	if h == 3:
		await tamat()
	else:
		await _hari_baru()
	lepas()

func _hari_baru() -> void:
	Game.S.hari = int(Game.S.hari) + 1
	Game.S.jam = 5.6
	if Game.nama_hari() == "Minggu":
		Game.S.hari += 1
		Game.uang(-8000, "Sabun cuci dan pulsa", true)
		Game.ubah("stres", -12)
	var h := int(Game.S.hari)
	var makan: bool = Game.flag("makan_malam") or Game.flag("makan_%d_malam" % (h - 1))
	Game.S.flag.erase("makan_malam")
	Game.S.flag.erase("saran_hari")
	Game.S.energi = clampf(64.0 + (18 if makan else -10) - Game.S.stres * .16, 15, 100)
	Game.ubah("stres", -5)
	if not makan:
		Game.notif.emit("Perutmu kosong sejak semalam.", "buruk")
	if h >= 2 and not Game.S.tagihan.get("listrik", false):
		Game.ubah("stres", 6)
		Game.notif.emit("Token listrik habis. Kamu mandi dalam gelap.", "buruk")
	if h > 3:
		Game.S.misi.erase("harian")
		if h % 6 == 0:
			Game.jalankan("honor:250000:Honor mengajar")
		for m: String in Game.MURID:
			Game.S.murid[m].paham = maxf(20, Game.S.murid[m].paham - .8)
	_jam_lalu = Game.S.jam
	_terapkan_cuaca(true)
	_segarkan_npc(true)
	if h == 2:
		await _cinematic("hujan")
	elif h == 3:
		await _cinematic("subuh3")
	else:
		await _tutup_tirai("", .2)
	_mulai_hari()

func pilih_akhir() -> String:
	if Game.flag("mundur"):
		return "akhir_pamit"
	if Game.misi_selesai("rangga") and Game.flag("atap_beres") and meja.rata("paham") >= 60:
		return "akhir_harapan"
	return "akhir_sunyi"

func tamat() -> void:
	var a := pilih_akhir()
	Game.S["tamat"] = a
	akhir_terakhir = a
	await _cinematic(a)
	await _cinematic("kredit")
	if a == "akhir_pamit":
		# simpanan pagi hari ketiga dibiarkan, supaya pemain bisa kembali dan memilih lain
		ke_judul()
		return
	Game.notif.emit("Bab 1 sampai 3 selesai. Kamu bisa melanjutkan hari-hari biasa.", "baik")
	await _hari_baru()

func _cinematic(id: String) -> void:
	_tirai.modulate.a = 1.0
	_tirai.visible = true
	_tirai_l.text = ""
	pegang()
	_ui.move_child(sinema, _tirai.get_index() - 1)
	_tirai.visible = false
	await sinema.putar(id)
	_tirai.visible = true
	_tirai.modulate.a = 1.0
	dunia.langit.hour = Game.S.jam
	lepas()

func _galeri(id: String) -> void:
	menu.visible = false
	mode = "main"
	sibuk = 1
	Sfx.musik("")
	await _cinematic(id)
	ke_judul()
	menu.galeri()

# ---------- bot uji ----------
func bot_pilih(ops: Array) -> int:
	if bot_gaya == "buruk":
		return maxi(0, ops.size() - 1 - bot_ulang)   # saat mengulang, coba jawaban lain
	return 0

func bot_opsi(o: Array) -> int:
	## pilih jawaban dengan nilai tertinggi bila datanya tersedia
	if bot_gaya == "buruk":
		return o.size() - 1
	return 0

func bot_aktivitas(a: Aktivitas) -> void:
	await get_tree().process_frame
	while is_instance_valid(a) and a.is_inside_tree():
		if not a.sibuk and a.solusi.is_valid():
			a.solusi.call()
		await get_tree().create_timer(.05).timeout
