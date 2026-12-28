extends SceneTree
# Pemain uji: memainkan gim HANYA lewat sentuhan pada titik tombol yang tampak di layar, seperti orang memegang ponsel.
# Setiap layar yang muncul diperiksa: tombol bisa disentuh, teks terbaca (kontras), tidak terpotong, tidak bertumpuk, tidak di luar layar.
# godot --path . -s tests/pemain.gd -- gaya=baik|acak|malas|nakal mapel=0 ukuran=1600x720 [teks=1.0] [foto=dir] [sampai=4] [benih=1] [batas=detik]
var u: Node
var G: Node
var St: Node
var arg := {}
var gaya := "baik"
var r := RandomNumberGenerator.new()
var temuan := {}          # teks temuan -> jumlah
var dilihat := {}         # tanda layar -> true
var foto := ""
var nfoto := 0
var gambar := false       # true bila ada penggambar sungguhan
var sentuhan := 0
var layar_n := 0
var t_mulai := 0
var macet := ""
var jejak: Array = []

func _initialize() -> void:
	for a in OS.get_cmdline_user_args(): if "=" in a: arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_jalan.call_deferred()

func catat(t: String) -> void:
	if temuan.has(t): temuan[t] += 1; return
	temuan[t] = 1
	print("TEMUAN ", t)

func butir(c: Node) -> bool: return c.get("ket") != null and c is Button
func akt(c: Node) -> bool: return c.get("solusi") != null and c.get("babak") != null

func bingkai(n := 1) -> void: for i in n: await process_frame

# ---------- jari ----------
var pc := false            # pc=1: bermain dengan tetikus dan papan tik, bukan sentuhan
func _kunci(kode: int, tekan: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = kode; e.physical_keycode = kode; e.pressed = tekan
	Input.parse_input_event(e)

func pencet(aksi: String) -> void:
	sentuhan += 1; jejak.append("<" + St.nama_kunci(aksi) + ">")
	_kunci(St.kunci[aksi], true); await bingkai(2); _kunci(St.kunci[aksi], false); await bingkai(2)

func _tikus(p: Vector2, tekan: Variant = null) -> void:
	var x := root.get_final_transform() * p
	var g := InputEventMouseMotion.new()
	g.position = x; g.global_position = x; g.relative = Vector2(1, 0)
	Input.parse_input_event(g)
	if tekan == null: return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT; e.pressed = tekan; e.position = x; e.global_position = x
	Input.parse_input_event(e)

func _jari(p: Vector2, tekan: bool, i := 0) -> void:
	if pc: _tikus(p, tekan); return
	var e := InputEventScreenTouch.new()
	e.index = i; e.pressed = tekan; e.position = root.get_final_transform() * p
	Input.parse_input_event(e)

func _seret(dari: Vector2, ke: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i; e.position = root.get_final_transform() * ke; e.relative = (ke - dari) * root.get_final_transform().get_scale()
	Input.parse_input_event(e)

func sentuh(p: Vector2) -> void:
	sentuhan += 1
	_jari(p, true); await bingkai(2); _jari(p, false); await bingkai(2)

func tekan(b: Control, nama := "") -> bool:
	## sentuh tengah tombol; lapor bila tombolnya tidak menanggapi
	if not is_instance_valid(b) or not b.is_visible_in_tree(): return false
	var teks := nama if nama else str(b.get("text")).replace("\n", " / ").left(40)
	await gulir_ke(b)
	if not is_instance_valid(b): return false
	var kena := [false]
	if b is BaseButton:
		b.pressed.connect(func(): kena[0] = true, CONNECT_ONE_SHOT)
	var p := b.get_global_rect().get_center()
	if pc and b is Button and b.focus_mode == Control.FOCUS_ALL and r.randf() < .35:
		# pemain papan tik: tombol yang berfokus ditekan dengan Enter
		jejak.append("<Enter> " + teks); sentuhan += 1
		b.grab_focus(); await bingkai(1)
		if is_instance_valid(b) and b.has_focus():
			_kunci(KEY_ENTER, true); await bingkai(2); _kunci(KEY_ENTER, false); await bingkai(2)
			if is_instance_valid(b) and not kena[0]: catat("[%s] tombol '%s' tidak menanggapi Enter" % [layar()[0], teks])
			return true
	if arg.has("jejak"): print("   sentuh '%s' di %s" % [teks, p])
	jejak.append(teks)
	if jejak.size() > 14: jejak.pop_front()
	await sentuh(p)
	if not is_instance_valid(b): return true     # layarnya sudah berganti
	if b is BaseButton and not kena[0]:
		var h: Control = root.gui_get_hovered_control()
		catat("[%s] tombol '%s' tidak menanggapi sentuhan di %s (di atasnya: %s)" % [layar()[0], teks, p, h.get_class() + " " + str(h.name) if h else "-"])
		return false
	return true

func gulir_ke(c: Control) -> void:
	var p := c.get_parent()
	while p is Control:
		if p is ScrollContainer:
			if not p.get_global_rect().encloses(c.get_global_rect()): p.ensure_control_visible(c); await bingkai(2)
			return
		p = p.get_parent()

# ---------- pengamatan ----------
func semua(n: Node, o: Array = []) -> Array:
	for c in n.get_children(true):
		if c is Control and not c.visible: continue
		if c is Control: o.append(c)
		semua(c, o)
	return o

func alfa(c: Node) -> float:
	var a := 1.0
	var p := c
	while p is CanvasItem: a *= p.modulate.a * (p.self_modulate.a if p == c else 1.0); p = p.get_parent()
	return a

func tombol(akar: Node) -> Array:
	return semua(akar).filter(func(c): return c is BaseButton and not c.disabled and c.is_visible_in_tree() and alfa(c) > .4 and c.size.x > 4 and c.mouse_filter != Control.MOUSE_FILTER_IGNORE)

func layar() -> Array:
	if u == null or u.menu == null: return ["muat", null]
	if u._tirai.visible and u._tirai.modulate.a > .5 and u.meja.get_index() < u._tirai.get_index(): return ["tirai", null]
	if u.menu.visible: return ["menu", u.menu]
	if u.sinema.jalan: return ["sinema", u.sinema]
	if u.percakapan.jalan: return ["percakapan", u.percakapan]
	if u.meja.visible: return ["meja", u.meja]
	if u.sesi.visible: return ["sesi", u.sesi]
	if u.ponsel.visible: return ["ponsel", u.ponsel]
	if u.mode == "main" and u.sibuk == 0: return ["main", u.hud]
	return ["-", null]

func klip(c: Control) -> Rect2:
	## bagian unsur yang benar-benar terlihat
	var q := c.get_global_rect()
	var p := c.get_parent()
	while p is Control:
		if p is ScrollContainer or p.clip_contents: q = q.intersection(p.get_global_rect())
		p = p.get_parent()
	return q

func kotak_teks(c: Control) -> Rect2:
	## kotak yang benar-benar ditempati huruf
	var q := c.get_global_rect()
	if c is Label:
		var h: float = 0.0
		for i in c.get_visible_line_count(): h += c.get_line_height(i)
		h = minf(maxf(h, 4), q.size.y)
		var f: Font = c.get_theme_font("font"); var s: int = c.get_theme_font_size("font_size")
		var w: float = q.size.x
		if c.get_line_count() == 1: w = minf(w, f.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x)
		var x := 0.0 if c.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT else (q.size.x - w) * (.5 if c.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
		var y := 0.0 if c.vertical_alignment == VERTICAL_ALIGNMENT_TOP else (q.size.y - h) * (.5 if c.vertical_alignment == VERTICAL_ALIGNMENT_CENTER else 1.0)
		return Rect2(q.position + Vector2(x, y), Vector2(w, h))
	return q

func terang(c: Color) -> float:
	var l := c.srgb_to_linear()
	return .2126 * l.r + .7152 * l.g + .0722 * l.b

func periksa(nama: String, akar: Control) -> void:
	layar_n += 1
	var L := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var isi: Array = []
	var asal: Array = semua(akar)
	if akar != u.menu: asal += semua(u.hud._notif)
	for c: Control in asal:
		if not (c is BaseButton or c is Label or c is LineEdit or c is Slider): continue
		if c is Label and c.text.strip_edges() == "": continue
		if alfa(c) < .25 or c.size.x < 1: continue
		var q := klip(c)
		if q.size.x < 2 or q.size.y < 2: continue
		isi.append(c)
		var t := str(c.get("text")).replace("\n", " / ").left(44)
		var g := c.get_global_rect()
		if not L.grow(1).encloses(q): catat("[%s] '%s' keluar layar: %s" % [nama, t, q])
		if c is Label and c.autowrap_mode == TextServer.AUTOWRAP_OFF and c.get_minimum_size().x > c.size.x + 1: catat("[%s] teks '%s' terpotong" % [nama, t])
		if c is Button and c.autowrap_mode == TextServer.AUTOWRAP_OFF and c.text != "" and not butir(c):
			var w: float = c.get_theme_font("font").get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x
			if w > c.size.x - 6 and not "\n" in c.text: catat("[%s] teks tombol '%s' lebih lebar dari tombolnya (%d > %d)" % [nama, t, w, c.size.x])
		if c is Label and c.autowrap_mode != TextServer.AUTOWRAP_OFF and c.size.x < 60 and c.text.length() > 12: catat("[%s] teks '%s' terjepit selebar %d" % [nama, t, c.size.x])
		if c is BaseButton and minf(g.size.x, g.size.y) < 40 and not c is Slider: catat("[%s] tombol '%s' terlalu kecil untuk jari: %s" % [nama, t, g.size])
	for i in isi.size():
		for j in range(i + 1, isi.size()):
			var a: Control = isi[i]; var b: Control = isi[j]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a): continue
			var p := kotak_teks(a).intersection(klip(a)); var q := kotak_teks(b).intersection(klip(b)); var s := p.intersection(q)
			if s.size.x < 3 or s.size.y < 5: continue
			if s.get_area() > .06 * minf(p.get_area(), q.get_area()): catat("[%s] bertumpuk: '%s' dengan '%s'" % [nama, str(a.get("text")).left(30).replace("\n", " "), str(b.get("text")).left(30).replace("\n", " ")])
	if gambar: await _kontras(nama, isi)

func _kontras(nama: String, isi: Array) -> void:
	root.disable_3d = false
	RenderingServer.render_loop_enabled = true
	await bingkai(2)
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	root.disable_3d = true
	if foto != "": im.save_jpg("%s/%03d_%s.jpg" % [foto, nfoto, nama.validate_filename()], .86); nfoto += 1
	var k := root.get_final_transform()
	for c_ in isi:
		if not is_instance_valid(c_): continue
		var c: Control = c_
		if not is_instance_valid(c) or not c.is_visible_in_tree(): continue
		var t := str(c.get("text")).strip_edges()
		if t == "" or t == "<null>" or c is Slider: continue
		if (u.hud._notif.is_ancestor_of(c) or c == u.hud._area) and alfa(c) < .97: continue      # sedang memudar
		var warna: Color = c.get_theme_color("font_color")
		var mati: bool = c is BaseButton and c.disabled
		if mati: warna = c.get_theme_color("font_disabled_color")
		if butir(c): warna = Color("f5f0e4")
		var q := kotak_teks(c).intersection(klip(c))
		if c is Button: q = q.grow_individual(-q.size.x * .2, -q.size.y * .25, -q.size.x * .2, -q.size.y * .25)
		q = Rect2(k * q.position, q.size * k.get_scale()).intersection(Rect2(Vector2.ZERO, im.get_size()))
		if q.size.x < 6 or q.size.y < 6: continue
		var cr: Array = []; var cg: Array = []; var cb: Array = []
		for y in 12:
			for x in 24:
				var px := im.get_pixel(clampi(int(q.position.x + q.size.x * (x + .5) / 24), 0, im.get_width() - 1), clampi(int(q.position.y + q.size.y * (y + .5) / 12), 0, im.get_height() - 1))
				cr.append(px.r); cg.append(px.g); cb.append(px.b)
		cr.sort(); cg.sort(); cb.sort()
		var latar := Color(cr[144], cg[144], cb[144])
		if c is Label and c.get_theme_constant("outline_size") >= 6: latar = latar.lerp(Color.BLACK, .8)      # bergaris tepi gelap
		var a := warna.a * alfa(c)
		var depan := latar.lerp(Color(warna.r, warna.g, warna.b), a)
		var l1 := terang(depan) + .05; var l2 := terang(latar) + .05
		var kt := maxf(l1, l2) / minf(l1, l2)
		if kt < (1.5 if mati else 3.0): catat("[%s] sulit dibaca (kontras %.1f): '%s'" % [nama, kt, t.replace("\n", " / ").left(50)])

func tanda(nama: String, akar: Node) -> String:
	var s := nama
	for c in semua(akar): if c is Label or c is Button: s += "|" + str(c.text)
	var o := ""
	for i in s.length(): if not s[i] in "0123456789.%": o += s[i]
	return str(o.hash())

func lihat(nama: String, akar: Control) -> void:
	## periksa sekali untuk tiap susunan layar yang berbeda
	var k := tanda(nama, akar)
	if dilihat.has(k): return
	dilihat[k] = true
	await periksa(nama, akar)

func tunggu(syarat: Callable, detik: float, apa: String) -> bool:
	var t := 0.0
	while not syarat.call():
		await process_frame
		t += root.get_process_delta_time()
		if t > detik: macet = apa; catat("MACET: %s. Layar %s, sibuk=%d, jam %s. Sentuhan terakhir: %s" % [apa, layar()[0], u.sibuk, G.jam_teks(), " > ".join(jejak)]); return false
	return true

# ---------- permainan ----------
func _jalan() -> void:
	t_mulai = Time.get_ticks_msec()
	gaya = arg.get("gaya", "baik")
	r.seed = int(arg.get("benih", "1"))
	gambar = DisplayServer.get_name() != "headless"
	foto = arg.get("foto", "")
	if foto != "": DirAccess.make_dir_recursive_absolute(foto)
	await process_frame
	G = root.get_node("Game"); St = root.get_node("Setelan")
	G.dir = "user://pemain_%s_%s_%s" % [gaya, arg.get("mapel", "0"), arg.get("benih", "1")]
	DirAccess.make_dir_recursive_absolute(G.dir)
	for i in 4: G.hapus(i)
	pc = arg.get("pc", "0") == "1"
	St.v.sentuh = 0 if pc else 1; St.v.teks = float(arg.get("teks", "1.0")); St.v.subtitle = float(arg.get("subtitle", "1.0"))
	Engine.set_meta("uji", true)
	var uk: PackedStringArray = arg.get("ukuran", "1600x720").split("x")
	root.size = Vector2i(int(uk[0]), int(uk[1]))
	St.atur_grafis(St.isi_preset(0))
	u = load("res://src/utama.tscn").instantiate()
	root.add_child(u); current_scene = u
	while u.mode == "muat": await process_frame
	root.disable_3d = true
	await tunggu(func(): return u.menu.visible and not u._tirai.visible, 20, "layar judul")
	await bingkai(20)
	await lihat("judul", u.menu)
	await tekan(cari("Permainan Baru"))
	await tunggu(func(): return u.mode == "cipta", 5, "pembuat karakter")
	await _pencipta()
	var batas := float(arg.get("batas", "3000"))
	var t := 0.0
	var diam := 0.0
	var lalu := ""
	while t < batas and macet == "":
		var la: Array = layar()
		if u.mode == "judul": break
		if int(G.S.hari) >= int(arg.get("sampai", "4")) and la[0] == "main": break
		var kini := "%s|%d|%d|%s|%.2f" % [la[0], sentuhan, u.sibuk, str(la[1] != null), G.S.jam]
		diam = 0.0 if kini != lalu else diam + root.get_process_delta_time()
		lalu = kini
		if diam > 40: await tunggu(func(): return false, .1, "tidak ada yang bisa dilakukan"); break
		RenderingServer.render_loop_enabled = la[0] in ["main", "menu", "ponsel"]   # menggambar hanya saat perlu, supaya uji cepat
		await _langkah(la)
		t += root.get_process_delta_time()
	RenderingServer.render_loop_enabled = true
	if u.mode == "judul" and u.akhir_terakhir == "akhir_pamit":
		# sesudah akhir pamit pemain harus bisa kembali ke pagi hari ketiga
		await bingkai(20)
		var lj := cari("Lanjutkan", u.menu)
		if lj == null: catat("[judul] tidak ada tombol Lanjutkan sesudah akhir pamit")
		else:
			await tekan(lj); await tunggu(func(): return u.mode == "main" and u.sibuk == 0 and not u._tirai.visible, 40, "melanjutkan sesudah akhir pamit")
			if int(G.S.hari) < 1 or G.S.nama == "": catat("[judul] simpanan sesudah akhir pamit rusak")
	var S: Dictionary = G.S
	if gaya == "lengkap":
		for q: String in ["kardus", "atap", "rangga"]: if not S.misi.get(q, {}).get("selesai", false): print("  tugas %s belum selesai: %s" % [q, S.misi.get(q, {})])
	print("HASIL gaya=%s mapel=%s ukuran=%s teks=%s: hari=%d mode=%s akhir=%s layar=%d sentuhan=%d temuan=%d %s (%d dtk)" % [gaya, arg.get("mapel", "0"), arg.get("ukuran", "1600x720"), arg.get("teks", "1.0"), int(S.hari), u.mode, u.akhir_terakhir if u.akhir_terakhir else "-", layar_n, sentuhan, temuan.size(), "MACET" if macet else "", (Time.get_ticks_msec() - t_mulai) / 1000])
	quit(1 if temuan.size() else 0)

func cari(teks: String, akar: Node = null) -> Control:
	for b in tombol(akar if akar else u._ui): if str(b.text) == teks: return b
	return null

func _pencipta() -> void:
	await bingkai(12)
	await lihat("pencipta", u.menu)
	var laki := int(arg.get("mapel", "0")) % 2 == 1
	if laki: await tekan(cari("Laki-laki")); await bingkai(4); await lihat("pencipta laki", u.menu)
	else: await tekan(cari("Bob")); await bingkai(4)
	await tekan(cari("Batik")); await bingkai(4)
	await tekan(cari(G.MAPEL[int(arg.get("mapel", "0"))])); await bingkai(4)
	if G.S.mapel != int(arg.get("mapel", "0")): catat("[pencipta] pilihan mapel tidak tersimpan")
	await lihat("pencipta mapel", u.menu)
	await tekan(cari("Mulai Mengabdi"))
	await tunggu(func(): return u.mode == "main", 10, "mulai permainan")

var _teman := 0.0
func _langkah(la: Array) -> void:
	match la[0]:
		"sinema": await _sinema()
		"percakapan": await _percakapan()
		"meja": await _meja()
		"sesi": await _sesi()
		"ponsel": await _ponsel()
		"menu": await _menu()
		"main": await _main()
		_: await process_frame

var _sin := 0
func _sinema() -> void:
	_sin += 1
	if _sin % 60 == 30: await lihat("sinema", u.sinema)
	if _sin > (400 if gaya in ["baik", "lengkap"] else 90): _sin = 0; await tekan(u.sinema._lewati); await bingkai(4)
	else: await process_frame

func _percakapan() -> void:
	var p = u.percakapan
	if p._ops.get_child_count() > 0:
		await bingkai(8)
		if p._ops.get_child_count() == 0: return
		await lihat("percakapan pilihan", p)
		var b: Array = tombol(p._ops)
		if b.is_empty(): await process_frame; return
		if pc and gaya == "acak" and r.randf() < .4:
			var nomor := r.randi() % b.size()                 # tombol angka memilih jawaban
			jejak.append("<%d>" % (nomor + 1)); _kunci(KEY_1 + nomor, true); await bingkai(2); _kunci(KEY_1 + nomor, false); await bingkai(2); return
		await tekan(b[0] if gaya in ["baik", "lengkap"] else (b[-1] if gaya == "malas" else b[r.randi() % b.size()]))
	else:
		if p._teks.text.length() > 90 or r.randf() < .15:
			await tunggu(func(): return p._penuh or not p.jalan, 20, "teks percakapan selesai mengetik")
			await lihat("percakapan", p)
		if pc and r.randf() < .6: await pencet(["aksi", "lompat"][r.randi() % 2])
		else: await sentuh(Vector2(root.get_visible_rect().size.x * .5, 300))

func pilih_salah_satu(b: Array) -> Control:
	return b[r.randi() % b.size()]

var _meja_n := 0
func _meja() -> void:
	await bingkai(5)
	var m = u.meja
	if not m.visible: return
	var ak: Array = m.get_children().filter(func(c): return akt(c))
	if ak: await _aktivitas(ak[0]); return
	await lihat("meja", m)
	var b: Array = tombol(m)
	if b.is_empty(): await process_frame; return
	_meja_n += 1
	if cari("Tanda tangan", m): await _jurnal(m); return
	if cari("Selesai belanja", m):
		if _meja_n % 4 != 0 and G.S.uang > 60000:
			var bl: Array = b.filter(func(x): return str(x.text).begins_with("Rp"))
			var uang: int = G.S.uang; var teks: String = bl[1].text
			await tekan(bl[1]); await bingkai(4)
			if G.S.uang >= uang: catat("[warung] membeli %s tidak mengurangi uang" % teks)
			await lihat("warung", m)
			if gaya != "acak" or r.randf() < .5: _meja_n = 3
			return
		await tekan(cari("Selesai belanja", m)); await bingkai(3); return
	if gaya in ["baik", "lengkap", "malas"]:
		for t: String in ["Siapkan (25 menit)", "Kerjakan", "Lanjut"]:
			if cari(t, m):
				if t == "Kerjakan" and _meja_n % 3 != 2:
					var pil: Array = b.filter(func(x): return x.text.contains("tunda"))
					if pil: await tekan(pil[0]); await bingkai(4); await lihat("meja", m); return
				await tekan(cari(t, m)); await bingkai(3); return
		await tekan(b[0]); await bingkai(3); return
	await tekan(pilih_salah_satu(b)); await bingkai(3)

func _jurnal(m: Control) -> void:
	var h: Dictionary = G.S.hasil[str(int(G.S.hari))]
	for i in 3:
		for k in int([h.hadir, h.izin, h.alpa][i]):
			var plus: Array = tombol(m).filter(func(x): return x.text == "+")
			if plus.size() != 3: catat("[jurnal] tombol tambah hilang"); return
			await tekan(plus[i], "+ jurnal"); await bingkai(2)
	await bingkai(6)
	await lihat("jurnal terisi", m)
	var c: Array = tombol(m).filter(func(x): return x.text.length() > 24)
	await tekan(c[r.randi() % 3]); await bingkai(6)
	await lihat("jurnal catatan", m)
	var n0: int = G.S.jurnal.size()
	await tekan(cari("Tanda tangan", m)); await bingkai(6)
	await tunggu(func(): return G.S.jurnal.size() > n0, 6, "jurnal tidak tertandatangani")

var _jeda_kelas := false
func _sesi() -> void:
	var s = u.sesi
	if not _jeda_kelas and s._atas.get_child_count() > 6:
		_jeda_kelas = true
		await kembali(); await bingkai(5)
		if not u.menu.visible: catat("[sesi] tombol kembali tidak membuka jeda pelajaran")
		else:
			await lihat("jeda pelajaran", u.menu)
			var pg := cari("Pengaturan", u.menu)
			if pg == null: catat("[sesi] tidak ada Pengaturan di jeda pelajaran")
			else: await tekan(pg); await bingkai(5); await kembali(); await bingkai(5)
			var lp := cari("Lanjutkan pelajaran", u.menu)
			if lp == null: catat("[sesi] kembali dari Pengaturan tidak ke jeda pelajaran")
			else: await tekan(lp); await bingkai(5)
			if u.menu.visible or u.sesi_aktif == false: catat("[sesi] pelajaran tidak berlanjut sesudah dijeda")
		return
	var ak: Array = s._isi.get_children().filter(func(c): return akt(c))
	if ak: await _aktivitas(ak[0]); return
	# gelembung murid
	for id: String in s._gel.keys():
		if id == "menu" or not s._gel.has(id): continue
		var g: Control = s._gel[id].b
		if s._gel.has("menu") or s._gel[id].t < 1.2: continue
		await lihat("sesi gelembung", s)
		if not is_instance_valid(g) or not s._gel.has(id) or s._gel.has("menu"): return
		if not Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(g.get_global_rect()): catat("[sesi] gelembung %s keluar layar: %s" % [id, g.get_global_rect()])
		if r.randf() < .75: await tekan(g, "gelembung " + id); await bingkai(3)
		return
	var b: Array = tombol(s._isi)
	if b.is_empty():
		if semua(s._isi).any(func(c): return c is BaseButton): await process_frame; return      # pilihan baru saja muncul
		if s._sub.visible and r.randf() < .02: await lihat("sesi subtitle", s)
		await process_frame
		return
	await bingkai(10)
	b = tombol(s._isi)
	if b.is_empty(): return
	var nama := "sesi " + str(s._atas.get_children().filter(func(l): return l is Label and l.get_theme_color("font_color") == Color("ecb044"))[0].text)
	await lihat(nama, s)
	b = tombol(s._isi)
	if b.is_empty(): return
	await tekan(b[0] if gaya in ["baik", "lengkap"] else pilih_salah_satu(b))
	await bingkai(2)

func _aktivitas(a: Control) -> void:
	var babak := -1
	var t := 0.0
	while is_instance_valid(a) and a.is_inside_tree() and t < 120:
		if a.babak != babak and not a.sibuk:
			babak = a.babak
			await bingkai(8)
			await lihat("aktivitas %s %d" % [a.jenis, babak + 1], a)
			# sentuh setiap tombol sekali, urut, termasuk yang salah
			if gaya != "malas":
				var jml: int = tombol(a).size()
				for i in jml:
					if not is_instance_valid(a) or a.sibuk or a.babak != babak: break
					var b: Array = tombol(a)
					if i >= b.size(): break
					await tekan(b[i]); await bingkai(2)
				if is_instance_valid(a) and not a.sibuk and a.babak == babak: await lihat("aktivitas %s %d dicoba" % [a.jenis, babak + 1], a)
		elif not a.sibuk and a.solusi.is_valid():
			a.solusi.call()
			await bingkai(2)
			if is_instance_valid(a) and a.sibuk: await bingkai(3); await lihat("aktivitas %s hasil" % a.jenis, a)
		else: await process_frame
		t += root.get_process_delta_time()
	if t >= 120: catat("MACET: aktivitas %s tidak selesai" % a.jenis); macet = "aktivitas"

func _menu() -> void:
	await bingkai(4)
	await lihat("menu", u.menu)
	if gaya == "nakal":
		var b: Array = tombol(u.menu).filter(func(x): return not str(x.text) in ["Keluar", "Simpan dan Keluar", "Deteksi Otomatis", "Terapkan", "Putar", "Mulai Mengabdi", "Hapus"])
		if r.randf() < .25 or b.is_empty(): await kembali()
		else: await tekan(pilih_salah_satu(b))
	else: await kembali()
	await bingkai(4)

func kembali() -> void:
	## tombol kembali Android, atau Esc di PC
	if pc: await pencet("jeda"); return
	jejak.append("<kembali>")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await bingkai(3)

var _tunggu_jam := 0.0
func _ponsel() -> void:
	await bingkai(8)
	var p = u.ponsel
	await lihat("ponsel %d" % p.tab, p)
	if _tunggu_jam > 0:
		if p.tab != 1:
			var ap: Array = tombol(p).filter(func(x): return x.text == "" and x.custom_minimum_size == Vector2(66, 66))
			if ap.size() > 1: await tekan(ap[1], "aplikasi Jadwal")
			else: await kembali()
			return
		var j: Control = cari(G.jam_teks(_tunggu_jam), p)
		if j: await tekan(j); _tunggu_jam = 0
		else: _tunggu_jam = 0; await kembali(); await kembali()
		return
	if p.tab < 5: p._ke(p.tab + 1); await bingkai(6)
	else: await kembali(); await kembali()
	if gaya == "nakal" and r.randf() < .4: await kembali()

func ketuk_aksi() -> void:
	if pc:
		if layar()[0] != "main": await process_frame; return
		if not u.hud._aksi.visible and absf(u.pemain.laju) < 2.9: catat("[main] petunjuk tombol aksi tidak tampil: naik motor %s, membawa '%s'" % [u.pemain.naik_motor, u.bawaan.dibawa])
		await pencet("aksi"); await bingkai(3); return
	var b: Control = u.hud._tb.aksi
	if not b.visible:
		if layar()[0] == "main": catat("[main] tombol aksi tidak muncul: membawa '%s', naik motor %s, jam %s, di %s" % [u.bawaan.dibawa, u.pemain.naik_motor, G.jam_teks(), u.pemain.global_position])
		await process_frame; return
	jejak.append("aksi " + (u.pemain.fokus.label if u.pemain.fokus else "turun"))
	await sentuh(b.get_global_rect().get_center())
	await bingkai(3)

func tempatkan(p: Vector3) -> void:
	u.pemain.taruh(p + Vector3(.75, .15, .55), PI); await bingkai(8)

func ke(p: Vector3, kunci: String) -> bool:
	## dipindahkan ke dekat tujuan (berjalan diuji oleh qa.gd), lalu tombol aksi disentuh
	for geser: Vector3 in [Vector3(.75, .15, .55), Vector3(-.8, .15, .5), Vector3(.2, .15, -.9), Vector3(.1, .15, 1.0), Vector3(0, .15, 0)]:
		if layar()[0] != "main": return false
		u.pemain.taruh(p + geser, PI)
		for i in 14:
			await process_frame
			if u.pemain.fokus and kunci in u.pemain.fokus.label: await ketuk_aksi(); return true
	return false

var _kali := {}
func _main() -> void:
	await bingkai(3)
	if layar()[0] != "main": return
	if _teman < 1: _teman = 2; await _uji_kendali()
	await lihat("hud", u.hud)
	if layar()[0] != "main": return
	if gaya == "nakal": await _nakal(); return
	var j: float = G.S.jam
	if gaya == "malas":
		# tidak pernah ke sekolah: menunggu lewat ponsel sampai larut
		for x: float in [7.25, 9.5, 12.0, 15.0, 17.3, 19.5]:
			if j < x - .03: _tunggu_jam = x; await _buka_ponsel(); return
		G.S.jam = minf(G.S.jam + .25, 23.3); await bingkai(12); return
	var kunci := "%d %s" % [int(G.S.hari), str(G.tujuan().get("di", "")) + str(G.tahap(G.tujuan().get("id", "")))]
	_kali[kunci] = _kali.get(kunci, 0) + 1
	if _kali[kunci] > 26: macet = "tujuan"; catat("MACET: tujuan '%s' tidak maju sesudah 26 kali dicoba, jam %s" % [G.tujuan().get("teks", "-"), G.jam_teks()]); return
	if gaya == "acak" and r.randf() < .3: await _sampingan(); return
	var tj: Dictionary = G.tujuan()
	var di: String = tj.get("di", "rumah.ranjang")
	if gaya == "lengkap" and di != "kelas.mulai" and j > 9.0 and j < 17.6 and _samping.get(int(G.S.hari), 0) < 24:
		_samping[int(G.S.hari)] = _samping.get(int(G.S.hari), 0) + 1; _kali[kunci] -= 1
		await _tugas_sampingan(); return
	if gaya == "acak" and di == "rumah.meja" and int(G.S.hari) == 1 and G.tahap("hari1") == 0: di = "npc.syahrani"   # berangkat tanpa menyiapkan bahan ajar
	if _kali[kunci] % 7 == 6: _tunggu_jam = [7.25, 9.5, 12.0, 15.0, 17.3, 19.5].filter(func(x): return x > j + .03).front() if j < 19.4 else 0.0; await _buka_ponsel(); return
	var ok := false
	if di.begins_with("npc."):
		var n = u.npc[di.substr(4)]
		if n.visible: ok = await ke(n.global_position if di != "npc.imah" else u.dunia.node_pos("wr1"), n.label)
		if not ok and layar()[0] == "main": G.S.jam = minf(G.S.jam + .1, 23.5); await bingkai(10)
		return
	match di:
		"rumah.meja": ok = await ke(u.dunia.tag.meja_kerja.origin, "bahan ajar" if "bahan" in tj.teks else "atur uang")
		"rumah.ranjang": ok = await ke(u.dunia.tag.ranjang.origin, "tidur")
		"kelas.mulai": ok = await ke(u.dunia.node_pos("teach"), "mengajar")
		"guru.meja": ok = await ke(u.dunia.tag.meja0.origin, "jurnal")
		"ikan.meja": ok = await ke(u.dunia.tag.meja_ikan.origin, "Pilah ikan")
		"perpus.rak": G.S.aktif = "hari%d" % int(G.S.hari)
	if not ok and layar()[0] == "main": catat("[main] interaksi untuk '%s' tidak muncul, jam %s" % [tj.get("teks", di), G.jam_teks()]); G.S.jam = minf(G.S.jam + .2, 23.5); await bingkai(12)

var _samping := {}
func _tugas_sampingan() -> void:
	## menuntaskan tugas Rangga, plafon, dan kardus lewat sentuhan
	for q: String in ["kardus", "atap", "rangga"]:
		if G.misi_selesai(q): continue
		if q == "kardus":
			if u.bawaan.dibawa == "": await ke(u.bawaan.benda.kardus.global_position, "Angkat kardus"); await bingkai(50)
			if u.bawaan.dibawa == "kardus":
				await lihat("hud membawa", u.hud)
				await tempatkan(u.dunia.mark("perpus.room_PERPUS")); await ketuk_aksi(); await bingkai(50)
				if not G.misi_selesai("kardus") and _samping[int(G.S.hari)] > 6: catat("[tugas] kardus diletakkan di perpustakaan tetapi tugas tidak selesai")
			return
		var th: Dictionary = G.misi_def[q].tahap[G.tahap(q) if G.S.misi.has(q) else 0]
		var d: String = th.di
		if d == "ikan.meja": await ke(u.dunia.tag.meja_ikan.origin, "Pilah ikan"); return
		var n = u.npc[d.substr(4)]
		if not n.visible: continue
		if await ke(n.global_position if d != "npc.imah" else u.dunia.node_pos("wr1"), n.label): return
	G.S.jam = minf(G.S.jam + .15, 23.5); await bingkai(10)

func _buka_ponsel() -> void:
	if pc:
		await pencet("hp"); await bingkai(4)
		if layar()[0] == "main": catat("[main] tombol ponsel di papan tik tidak membuka ponsel")
		return
	var b: Array = tombol(u.hud._uang.get_parent().get_node("Tombol"))
	await tekan(b[0], "ponsel"); await bingkai(4)
	if layar()[0] == "main": catat("[main] ponsel tidak terbuka")

func _sampingan() -> void:
	var t: Array = [[u.dunia.tag.kompor.origin, "Masak"], [u.dunia.mark("kantin.counter"), "Kantin"], [u.dunia.mark("perpus.room_PERPUS"), "Baca"], [u.dunia.node_pos("jetty"), "sungai"], [u.dunia.node_pos("ms"), "musholla"], [u.motor.global_position, "motor"]]
	for id: String in u.npc: if u.npc[id].visible: t.append([u.npc[id].global_position if id != "imah" else u.dunia.node_pos("wr1"), u.npc[id].label])
	var x: Array = t[r.randi() % t.size()]
	await ke(x[0], x[1])
	if u.pemain.naik_motor: await _naik_motor()

func _naik_motor() -> void:
	await bingkai(4)
	await lihat("hud motor", u.hud)
	if pc:
		var m0: Vector3 = u.pemain.global_position
		_kunci(St.kunci.maju, true); await bingkai(30); _kunci(St.kunci.maju, false); await bingkai(40)
		if u.pemain.global_position.distance_to(m0) < .05: catat("[kendali] motor tidak maju dengan papan tik")
		await ketuk_aksi(); await bingkai(10)
		if u.pemain.naik_motor: await bingkai(60); await ketuk_aksi()
		return
	var gx := root.get_visible_rect().size.x - 200 if St.v.kidal else 200.0
	_jari(Vector2(gx, 540), true); await bingkai(2); _seret(Vector2(gx, 540), Vector2(gx, 460)); await bingkai(30)
	_jari(Vector2(gx, 460), false); await bingkai(40)
	if gaya == "nakal" and r.randf() < .5:
		await _muat_sambil("naik motor"); return
	await ketuk_aksi(); await bingkai(10)
	if u.pemain.naik_motor: await bingkai(60); await ketuk_aksi()

func _uji_kendali() -> void:
	## joystick, kamera, dan tombol dengan dua jari sekaligus
	if pc: await _uji_papan(); return
	var p0: Vector3 = u.pemain.global_position; var y0: float = u.pemain.yaw
	var L := root.get_visible_rect().size; var kd: bool = St.v.kidal
	var a := Vector2(L.x - 210 if kd else 210.0, 540)
	_jari(a, true, 0); await bingkai(2); _seret(a, a + Vector2(0, 70), 0); await bingkai(20)
	var c := Vector2(L.x * (.3 if kd else .7), 330)
	_jari(c, true, 1); await bingkai(1); _seret(c, c + Vector2(80, 0), 1); await bingkai(2); _jari(c + Vector2(80, 0), false, 1); await bingkai(2)
	if u.pemain.global_position.distance_to(p0) < .05 and u.pemain.stik.length() < .3: catat("[kendali] joystick tidak menggerakkan pemain")
	if absf(u.pemain.yaw - y0) < .05: catat("[kendali] jari kedua tidak memutar kamera")
	var tb: Control = u.hud._uang.get_parent().get_node("Tombol").get_child(0)
	var q := tb.get_global_rect().get_center()
	# ibu jari di joystick tidak pernah benar-benar diam selagi jari lain mengetuk
	_jari(q, true, 1); await bingkai(1); _seret(a + Vector2(0, 70), a + Vector2(6, 66), 0); await bingkai(1); _jari(q, false, 1); await bingkai(5)
	if not u.ponsel.visible: catat("[kendali] tombol ponsel tidak menanggapi saat ibu jari kiri masih di joystick")
	_jari(a + Vector2(0, 70), false, 0); await bingkai(3)
	if u.ponsel.visible: await kembali(); await bingkai(3)
	if u.ponsel.visible: catat("[kendali] tombol kembali tidak menutup ponsel")
	if u.hud.stik.nilai != Vector2.ZERO: catat("[kendali] joystick menempel sesudah dilepas")
	await bingkai(3)
	await kembali(); await bingkai(6)
	if not u.menu.visible: catat("[kendali] tombol kembali Android tidak membuka jeda")
	else: await lihat("jeda", u.menu); await kembali(); await bingkai(4)
	if quit_on_go_back: catat("[android] tombol kembali langsung menutup gim (quit_on_go_back masih aktif)")

func _uji_papan() -> void:
	## WASD, tetikus, dan setiap pintasan papan tik
	for a: String in ["maju", "mundur", "kiri", "kanan"]:
		var q0: Vector3 = u.pemain.global_position
		_kunci(St.kunci[a], true); await bingkai(16); _kunci(St.kunci[a], false); await bingkai(6)
		if a in ["maju", "mundur"] and u.pemain.global_position.distance_to(q0) < .05 and u.pemain.arah_input().length() < .1 and a == "mundur": catat("[kendali] %s tidak menggerakkan pemain" % a)
	if gambar:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: catat("[kendali] penunjuk tetikus tidak terkunci saat bermain")
		var y0: float = u.pemain.yaw
		var g := InputEventMouseMotion.new(); g.relative = Vector2(120, 0); g.position = root.size * .5
		Input.parse_input_event(g); await bingkai(3)
		if absf(u.pemain.yaw - y0) < .05: catat("[kendali] tetikus tidak memutar kamera")
	for x: Array in [["hp", "ponsel"], ["jurnal", "ponsel"], ["peta", "menu"], ["tas", "menu"], ["jeda", "menu"]]:
		await pencet(x[0]); await bingkai(8)
		if layar()[0] != x[1]: catat("[kendali] tombol %s tidak membuka %s (layar %s)" % [x[0], x[1], layar()[0]]); continue
		if gambar and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE: catat("[kendali] penunjuk tetikus hilang di " + x[1])
		await lihat("papan " + x[0], layar()[1])
		for i in 3: if layar()[0] != "main": await pencet("jeda"); await bingkai(8)
		if layar()[0] != "main": catat("[kendali] Esc tidak kembali ke permainan dari " + x[0])

func _muat_sambil(ket: String) -> void:
	## simpan ke slot 1 lalu muat lagi dari menu jeda
	await kembali(); await bingkai(6)
	if not u.menu.visible: return
	G.simpan(1)
	u.menu.slot(false); await bingkai(6)
	var b: Array = tombol(u.menu).filter(func(x): return x.text == "Muat")
	if b.is_empty(): return
	await tekan(b[-1]); await tunggu(func(): return u.mode == "main" and u.sibuk == 0 and not u._tirai.visible, 15, "memuat simpanan sambil " + ket)
	await bingkai(10)
	if not is_instance_valid(u.motor): catat("[muat] motor hilang sesudah memuat simpanan sambil " + ket); macet = "motor hilang"
	elif u.pemain.naik_motor: catat("[muat] pemain masih dianggap naik motor sesudah memuat")

var _nk := 0
func _nakal() -> void:
	## sentuhan sembarangan: tombol acak, layar acak, tombol kembali, menu, muat, motor
	_nk += 1
	if _nk % 9 == 0: G.S.jam = minf(G.S.jam + .4, 23.4)
	var L := root.get_visible_rect().size
	match r.randi() % 9:
		0, 1: await _sampingan()
		2: await _buka_ponsel()
		3: await kembali()
		4: for i in 5: await sentuh(Vector2(r.randf() * L.x, r.randf() * L.y))
		5: await _muat_sambil("berjalan")
		6: await ke(u.dunia.tag.ranjang.origin, "tidur" if G.S.jam > 17.5 else "Rebahan")
		7: await ke(u.dunia.node_pos("teach"), "mengajar")
		8:
			var b: Array = u.bawaan.benda.values()
			await ke(b[r.randi() % b.size()].global_position, "Angkat")
			await tunggu(func(): return u.sibuk == 0, 8, "mengangkat benda"); await bingkai(5)
			if u.bawaan.dibawa != "" and r.randf() < .4: await _muat_sambil("membawa benda")
			elif u.bawaan.dibawa != "": await ketuk_aksi(); await bingkai(50)
