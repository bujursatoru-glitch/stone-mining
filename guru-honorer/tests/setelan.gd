extends SceneTree
# Bukti bahwa setiap setelan grafis mengubah sesuatu yang nyata di mesin, menu menerapkannya, dan nilainya bertahan setelah gim ditutup.
# Pakai dua kali dengan XDG_DATA_HOME yang sama: tahap=1 lalu tahap=2.
var u: Node
var St: Node
var arg := {}
var gagal := 0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args(): if "=" in a: arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_jalan.call_deferred()

func cek(ok: bool, t: String) -> void:
	if not ok: gagal += 1
	print("  ok    " if ok else "  GAGAL ", t)

func bingkai(n := 3) -> void: for i in n: await process_frame
func berlaku() -> void: for i in 45: await process_frame   # setelan diterapkan bertahap

func potret() -> Dictionary:
	## Keadaan mesin yang sebenarnya, dibaca dari node dan server, bukan dari nilai setelan.
	var d := {"msaa": root.msaa_3d, "fxaa": root.screen_space_aa, "skala": snappedf(root.scaling_3d_scale, .01), "lod": root.mesh_lod_threshold, "fps": Engine.max_fps, "vsync": DisplayServer.window_get_vsync_mode(),
		"instans": 0, "jarak": 0.0, "partikel": 0, "tekstur": 0, "shader": 0}
	var antre: Array = [u]
	while antre:
		var n: Node = antre.pop_back()
		antre.append_array(n.get_children(true))
		if n is DirectionalLight3D: d["cahaya_" + n.name] = [n.shadow_enabled, n.directional_shadow_max_distance, n.directional_shadow_mode]
		if n is WorldEnvironment:
			var e: Environment = n.environment
			d.env = [e.ssao_enabled, e.glow_enabled, e.adjustment_enabled, e.reflected_light_source, e.sky.radiance_size if e.sky else -1]
		if n is MultiMeshInstance3D and n.multimesh and n.is_visible_in_tree(): d.instans += n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count
		if n is CPUParticles3D and n.visible and n.emitting: d.partikel += n.amount
		if n is GeometryInstance3D:
			d.jarak += n.visibility_range_end
			for m: Material in [n.material_override]:
				if m is ShaderMaterial and m.shader: d.shader = hash([d.shader, hash(m.shader.code)])
		if n is SubViewport: d["sub_" + n.name] = [n.render_target_update_mode, n.size]
	var Tk = load("res://src/core/tekstur.gd")
	var Mt = load("res://src/core/mutu.gd")
	d.mutu = [Mt.tingkat, Mt.pantulan, Mt.bake, Mt.surya]
	d.tekstur = "%.1f MB" % (Tk.ukuran() / 1048576.0)
	d.jarak = int(d.jarak)
	return d

func beda(a: Dictionary, b: Dictionary) -> Array:
	var o := []
	for k in a: if a[k] != b.get(k): o.append("%s %s->%s" % [k, a[k], b.get(k)] if not k in ["shader"] else "kode shader")
	return o

func _jalan() -> void:
	Engine.set_meta("uji", true)
	await process_frame
	St = root.get_node("Setelan")
	var G = root.get_node("Game")
	G.dir = "user://uji_setelan"
	DirAccess.make_dir_recursive_absolute(G.dir)
	var awal: Dictionary = St.g.duplicate()
	u = load("res://src/utama.tscn").instantiate()
	root.add_child(u)
	current_scene = u
	while u.mode == "muat": await process_frame
	await bingkai(10)
	if arg.get("tahap", "1") == "1": await _satu()
	else: await _dua(awal)
	print("SELESAI setelan tahap %s: %d gagal" % [arg.get("tahap", "1"), gagal])
	quit(1 if gagal else 0)

func tombol(t: String) -> bool:
	for b in u.menu.find_children("*", "Button", true, false):
		if b.text == t and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit()
			return true
	return false

func _satu() -> void:
	print("Setiap kunci mengubah keadaan mesin:")
	for k: String in St.G:
		if arg.has("kunci") and not k in arg.kunci.split("+"): continue
		var d: Dictionary = St.isi_preset(2)
		d.adaptif = 0.0
		var x: Array = [St.G[k].min(), St.G[k].max()]
		if k == "vsync": x = [0.0, 1.0]
		if k == "aa" and St.gl: x = [0.0, 3.0]
		if k == "ao": x = [0.0, 3.0]
		var hasil := []
		for w in x:
			d[k] = float(w)
			St.atur_grafis(d)
			await bingkai(4)
			hasil.append(potret())
		var b := beda(hasil[0], hasil[1])
		if k == "adaptif": cek(true, "adaptif: dihitung saat berjalan (uji terpisah di bawah)")
		elif k == "vsync" and b.is_empty(): print("  lewat vsync: layar uji ini tidak mendukungnya")
		else: cek(not b.is_empty(), "%s: %s" % [k, ", ".join(b).left(150)])
	if arg.has("kunci") and arg.kunci != "menu": return
	print("Menu:")
	St.atur_grafis(St.isi_preset(0))
	u.menu.judul()
	u.menu.pengaturan(0)
	await bingkai(4)
	var p = u.menu._isi
	p._preset.geser(1)
	p._preset.geser(1)
	await bingkai()
	cek(St.preset_dari(St.g) == 0 and St.preset_dari(p._d) == 2, "memilih preset belum mengubah apa pun sebelum Terapkan")
	cek(p._peringatan.visible == not St.berat(p._d).is_empty(), "peringatan muncul bila setelan berat: %s" % ", ".join(St.berat(p._d)))
	cek(tombol("Terapkan"), "tombol Terapkan bisa ditekan")
	await bingkai()
	if not St.berat(p._d).is_empty(): cek(tombol("Tetap Terapkan"), "konfirmasi setelan berat")
	await berlaku()
	cek(St.preset_dari(St.g) == 2, "preset Sedang berlaku")
	cek(not tombol("Kembalikan") and not tombol("Pertahankan"), "tidak ada hitungan mundur yang mengembalikan setelan")
	p._pilih_preset(0)
	tombol("Terapkan")
	await berlaku()
	cek(St.preset_dari(St.g) == 0, "bisa diturunkan lagi")
	p._lk.veg.geser(1)
	p._lk.skala.geser(1)
	await bingkai()
	cek(p._preset.nama[p._preset.i] == "Kustom", "mengubah satu nilai menjadikan preset Kustom")
	tombol("Terapkan")
	await berlaku()
	cek(is_equal_approx(St.g.veg, .4) and is_equal_approx(St.g.skala, .67), "nilai Kustom berlaku: vegetasi %s, skala %s" % [St.g.veg, St.g.skala])
	cek(is_equal_approx(root.scaling_3d_scale, .67 * St.faktor), "skala render mesin %s" % root.scaling_3d_scale)
	u.menu.pengaturan(2)
	St.atur("v_musik", .35)
	St.atur("teks", 1.1)
	print("Berkas: ", FileAccess.get_file_as_string("user://setelan.cfg").count("="), " nilai tersimpan")

func _dua(awal: Dictionary) -> void:
	print("Sesudah gim ditutup dan dibuka lagi:")
	cek(is_equal_approx(awal.veg, .4) and is_equal_approx(awal.skala, .67), "nilai Kustom terbaca kembali: vegetasi %s, skala %s" % [awal.veg, awal.skala])
	cek(St.preset_dari(St.g) == St.KUSTOM, "preset masih Kustom")
	cek(absf(St.v.v_musik - .35) < .001 and absf(St.v.teks - 1.1) < .001, "volume musik dan ukuran teks tersimpan")
	cek(absf(root.scaling_3d_scale - .67 * St.faktor) < .01, "skala render mesin sudah %s sejak awal" % root.scaling_3d_scale)
	u.menu.pengaturan(0)
	await bingkai()
	cek(u.menu._isi._preset.i == St.KUSTOM, "menu menampilkan Kustom")
	_adaptif()
	print("Resolusi adaptif:")
	var d: Dictionary = St.isi_preset(1)
	d.adaptif = 1.0
	d.fps = 120.0
	St.atur_grafis(d)
	u.menu.judul()
	await create_timer(5.0).timeout
	cek(St.faktor < 1.0, "turun sendiri saat FPS (%d) di bawah batas: faktor %.2f, skala %.2f" % [Engine.get_frames_per_second(), St.faktor, root.scaling_3d_scale])
	print("Deteksi otomatis dan Reset:")
	u.menu.pengaturan(0)
	await bingkai()
	await u.menu._isi._deteksi()
	cek(u.menu._isi._hasil.begins_with("Hasil:"), u.menu._isi._hasil)
	tombol("Reset")
	await berlaku()
	cek(St.preset_dari(St.g) == St.saran(), "Reset kembali ke saran: %s" % St.PRESET[St.saran()])

func _adaptif() -> void:
	# GPU tiruan: FPS = tenaga / jumlah piksel. Resolusi harus cepat tenang, bukan naik-turun terus.
	print("Resolusi adaptif, tiga menit di GPU tiruan:")
	var f0: float = St.faktor
	for tenaga: float in [14.0, 28.0, 38.0, 44.0, 50.0, 55.0, 58.0, 62.0, 90.0]:
		St.faktor = 1.0; St._atap = 1.0; St._naik_t = -1e6; St._ad_baik = 0
		var ganti := 0; var akhir := 0; var t := 0.0
		while t < 180.0:
			t += 1.5
			if St.sesuaikan(minf(60.0, tenaga / (St.faktor * St.faktor)) * randf_range(.985, 1.0), 60.0, t): ganti += 1; akhir += 1 if t > 60.0 else 0
		cek(ganti <= 8 and akhir <= 4, "tenaga %d FPS: berganti %d kali, %d di antaranya sesudah menit pertama, berhenti di %.2f" % [tenaga, ganti, akhir, St.faktor])
	St.faktor = f0; St._atap = 1.0; St._naik_t = -1e6
