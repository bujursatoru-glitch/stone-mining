extends SceneTree
# Cari kedipan: naikkan setelan saat bermain, lalu baca kecerahan setiap bingkai yang benar-benar tampil.
# -- dari=0 ke=1,2,3,4 detik=6 [cara=menu]
var u
var St
var catat: Array = []       # [ms, kecerahan, ket]
var ket := ""
var foto := ""
func _initialize(): _go.call_deferred()

func _terang() -> float:
	var im := root.get_texture().get_image()
	im.resize(32, 18, Image.INTERPOLATE_BILINEAR); var s := 0.0
	for y in 18: for x in 32: s += im.get_pixel(x, y).get_luminance()
	return s / 576.0

func bingkai() -> void:
	await RenderingServer.frame_post_draw
	catat.append([Time.get_ticks_msec(), _terang(), ket, St.faktor, root.scaling_3d_scale])

func lapor(judul: String) -> void:
	var n := 0; var gelap := 0; var med: Array = catat.map(func(c): return c[1]); med.sort(); var m: float = med[med.size() / 2]
	var lama := false; var skala := 0; var s0: float = catat[0][4]
	for c in catat:
		var g: bool = c[1] < m * .7
		if g: gelap += 1
		if g != lama: n += 1
		lama = g
		if c[4] != s0: skala += 1; s0 = c[4]
	print("%-34s bingkai=%d  nyala-mati=%d  gelap=%d  ganti skala=%d  median=%.3f  terendah=%.3f" % [judul, catat.size(), n, gelap, skala, m, med[0]])
	if n > 0:
		var t0: int = catat[0][0]; var ur := ""; lama = false
		for c in catat:
			var g: bool = c[1] < m * .7
			if g != lama: ur += " %.1fs:%s" % [(c[0] - t0) / 1000.0, "gelap" if g else "terang"]
			lama = g
		print("    ", ur)
	if foto != "": root.get_texture().get_image().save_png(foto + judul.replace(" ", "_") + ".png")
	print("preset: msaa=%d efek akhir=%s langsung=%s" % [root.msaa_3d, St.pasca_mesin(), St.langsung()])
	catat.clear()

func _go():
	var arg := {}
	for a in OS.get_cmdline_user_args(): arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	await process_frame
	var G = root.get_node("Game"); St = root.get_node("Setelan"); St.PATH; G.dir = "user://kedip"; DirAccess.make_dir_recursive_absolute(G.dir)
	St.atur_grafis(St.isi_preset(int(arg.get("dari", "0"))))
	u = load("res://src/utama.tscn").instantiate(); root.add_child(u); current_scene = u
	while u.mode == "muat": await process_frame
	u._cipta(); await process_frame; G.S.nama = "Uji"; G.S.mapel = 0; u.bot = true; u.sinema.bot = true; u.permainan_baru()
	while u.mode != "main" or u.sibuk > 0: await process_frame
	G.S.jam = 9.0; u.pemain.global_position = Vector3(5, .1, 8); u.pemain.yaw = deg_to_rad(200)
	for i in 20: await process_frame
	foto = arg.get("foto", "")
	if arg.get("hp", "") == "1": St.hp = true; print("preset: jalur HP")
	var lama_ := float(arg.get("detik", "6"))
	if arg.get("cara", "") == "menu": await _menu(int(arg.get("ke", "2")), lama_, arg.get("jawab", "")); quit(); return
	for q in (arg.get("ke", "1,2,3,4") as String).split(","):
		var selesai := [false]
		var jalan := func(): await St.terapkan_grafis(St.isi_preset(int(q))); selesai[0] = true
		jalan.call()
		while not selesai[0]: await bingkai()
		lapor("menerapkan preset %s" % q)
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < lama_ * 1000: await bingkai()
		lapor("sesudah preset %s" % q)
	quit()

func tombol(teks: String) -> bool:
	for b in root.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and not b.disabled and (b.get("text") == teks or b.name == teks or b.find_children("*", "Label", true, false).any(func(l): return l.text == teks)): b.pressed.emit(); return true
	return false

func _menu(ke: int, lama_: float, jawab: String) -> void:
	# persis seperti pemain: Pengaturan, geser preset, Terapkan, lalu diam (atau menjawab)
	u.buka_jeda(); await process_frame; u.menu.pengaturan(0)
	for i in 5: await process_frame
	var p = u.menu._isi
	while p._preset.i < ke: p._preset.geser(1); await process_frame
	for i in 6: await bingkai()
	print("tekan Terapkan: ", tombol("Terapkan")); await process_frame
	if tombol("Tetap Terapkan"): print("tekan Tetap Terapkan")
	var t := Time.get_ticks_msec(); var dijawab := false
	while Time.get_ticks_msec() - t < lama_ * 1000:
		await bingkai()
		if _usai == 0 and catat.size() > 8 and not St.menerapkan: _usai = Time.get_ticks_msec() - t
		if jawab != "" and not dijawab and tombol(jawab): dijawab = true; print("tekan ", jawab)
		if foto != "" and catat.size() in [9, 16, 30]: root.get_texture().get_image().save_png("%s_%d.png" % [foto, catat.size()])
	var n := 0; var ur := ""; var kini := -1
	print("layar: tertahan paling lama %d ms, selesai menerapkan sesudah %d ms" % [_lama(), _usai])
	for c in catat:
		var k := 0 if c[1] < .056 else 1      # layar penuh warna tirai
		if k != kini: ur += " %.1fs:%s" % [(c[0] - catat[0][0]) / 1000.0, ["HITAM", "gambar"][k]]; n += 1; kini = k
	print("layar: paling gelap %.3f, sebelum ditekan %.3f" % [catat.map(func(c): return c[1]).min(), catat[0][1]])
	print("layar: ", ur); print("pergantian hitam/gambar: ", n - 1, "   preset akhir: ", St.PRESET[St.preset_dari(St.g)] if St.preset_dari(St.g) < 5 else "Kustom", "   terang ", catat.map(func(c): return snappedf(c[1], .01)).slice(0, 8))

var _usai := 0
func _lama() -> int:
	var m := 0
	for i in range(1, catat.size()): if catat[i][0] - catat[0][0] <= _usai: m = maxi(m, catat[i][0] - catat[i - 1][0])
	return m
