extends SceneTree
# Memeriksa semua layar antarmuka: tidak ada tombol tanpa fungsi, tidak ada unsur di luar layar, dan setiap tombol bisa ditekan tanpa galat.
# Pakai: godot --path . -s tests/menu.gd -- ukuran=1280x720 [sentuh=1] [tekan=1]
var u: Node
var arg := {}
var gagal := 0
var diperiksa := 0
var ditekan := 0
const LEWAT := ["Keluar", "Simpan dan Keluar", "Deteksi Otomatis", "Putar", "Mulai Mengabdi", "Hapus"]
func _initialize() -> void:
	for a in OS.get_cmdline_user_args(): if "=" in a: arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_jalan.call_deferred()

func salah(t: String) -> void:
	gagal += 1
	print("GAGAL ", t)

func bingkai(n := 2) -> void: for i in n: await process_frame

func semua(n: Node, r: Array) -> Array:
	for c in n.get_children(true):
		if c is Control and not c.visible: continue
		if c is Control: r.append(c)
		semua(c, r)
	return r

func dalam_gulir(c: Control) -> bool:
	var p := c.get_parent()
	while p is Control:
		if p is ScrollContainer: return true
		p = p.get_parent()
	return false

func bisa_tekan(c: Control) -> bool: return c is BaseButton and not (c as BaseButton).disabled and c.is_visible_in_tree()

func periksa(nama: String, akar: Control) -> void:
	var layar := Rect2(Vector2.ZERO, akar.get_viewport_rect().size).grow(1)
	for c: Control in semua(akar, []):
		if not (c is BaseButton or c is Label or c is LineEdit or c is Slider): continue
		if not c.is_visible_in_tree() or c.size.x < 1 or (c is Label and c.text == ""): continue
		diperiksa += 1
		var r := c.get_global_rect()
		var teks: String = c.get("text") if c.get("text") != null else c.get_class()
		if nama != "kredit":
			if dalam_gulir(c):
				if r.position.x < layar.position.x or r.end.x > layar.end.x: salah("%s: '%s' keluar ke samping %s" % [nama, teks, r])
			elif not layar.encloses(r): salah("%s: '%s' di luar layar %s" % [nama, teks, r])
		if c is BaseButton and c.get_signal_connection_list("pressed").is_empty() and c.get_signal_connection_list("toggled").is_empty(): salah("%s: tombol '%s' tanpa fungsi" % [nama, teks])
		if c is Label and c.autowrap_mode == TextServer.AUTOWRAP_OFF and not c.clip_text and c.get_minimum_size().x > c.size.x + 1: salah("%s: teks '%s' terpotong" % [nama, teks])

func _jalan() -> void:
	Engine.set_meta("uji", true)
	await process_frame
	var G = root.get_node("Game")
	var St = root.get_node("Setelan")
	G.dir = "user://uji_menu"
	DirAccess.make_dir_recursive_absolute(G.dir)
	if arg.has("sentuh"): St.v.sentuh = int(arg.sentuh)
	if arg.has("teks"): St.v.teks = float(arg.teks)
	var uk: PackedStringArray = arg.get("ukuran", "1280x720").split("x")
	root.size = Vector2i(int(uk[0]), int(uk[1]))
	St.atur_grafis(St.isi_preset(0))
	u = load("res://src/utama.tscn").instantiate()
	root.add_child(u)
	current_scene = u
	while u.mode == "muat": await process_frame
	root.disable_3d = true
	G.S = G.baru()
	G.S.nama = "Ratih"
	u.menu.sembunyi()
	u._masuk_dunia()
	G.misi_mulai("hari1")
	u._segarkan_kendali()
	u._tirai.visible = false
	for i in 3: G.simpan(i)
	G.pesan("syahrani", "Uji pesan panjang untuk memastikan teks membungkus dengan rapi di layar ponsel.") if G.has_method("pesan") else null
	var hal := {
		"judul": func(): u.menu.judul(), "jeda": func(): u.menu.jeda(), "simpan": func(): u.menu.asal = "jeda"; u.menu.slot(true), "muat": func(): u.menu.asal = "jeda"; u.menu.slot(false),
		"grafis": func(): u.menu.pengaturan(0), "kontrol": func(): u.menu.pengaturan(1), "audio": func(): u.menu.pengaturan(2), "akses": func(): u.menu.pengaturan(3),
		"galeri": func(): u.menu.galeri(), "kredit": func(): u.menu.kredit(), "peta": func(): u.menu.asal = "jeda"; u.menu.peta(), "tas": func(): u.menu.asal = "jeda"; u.menu.tas(),
		"yakin": func(): u.menu._yakin("Timpa simpanan?", "Simpanan lama akan diganti.", func(): u.menu.jeda(), func(): u.menu.jeda())}
	var urut: Array = hal.keys()
	if arg.has("hal"): urut = arg.hal.split("+")
	u.pegang()
	for n: String in urut:
		if not hal.has(n): continue
		hal[n].call()
		await bingkai(20)
		periksa(n, u.menu)
		if not arg.has("tekan"): continue
		var jml := semua(u.menu, []).filter(bisa_tekan).size()
		for i in jml:
			hal[n].call()
			await bingkai(3)
			var b: Array = semua(u.menu, []).filter(bisa_tekan)
			if i >= b.size(): break
			if str(b[i].text) in LEWAT: continue
			ditekan += 1
			if b[i].toggle_mode: b[i].button_pressed = not b[i].button_pressed
			else: b[i].pressed.emit()
			await bingkai(3)
			if not u.menu.visible: u.pegang(); u.menu.visible = true
	u.menu.sembunyi()
	u.sibuk = 0
	for t in range(-1, 6):
		if arg.has("hal") and not "ponsel" in urut: break
		u.sibuk = 0
		u.buka_ponsel(t)
		await bingkai(20)
		periksa("ponsel%d" % t, u.ponsel)
		u.ponsel.tutup_layar()
	u.sibuk = 0
	u._segarkan_kendali()
	await bingkai(20)
	periksa("hud", u.hud)
	print("SELESAI menu %s sentuh=%s: %d unsur diperiksa, %d tombol ditekan, %d gagal" % [arg.get("ukuran", "1280x720"), arg.get("sentuh", "-"), diperiksa, ditekan, gagal])
	quit(1 if gagal else 0)
