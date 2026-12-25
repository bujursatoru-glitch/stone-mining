extends SceneTree
# Menjalankan game asli dan mengambil gambar. langkah dipisah koma: judul, cipta, menu:<nama>, cine:<id>[:n], main, jam:x, taruh:x:y:z:yaw, sesi, foto:nama, tunggu:detik
var u: Node
var arg := {}
func _initialize():
	for a in OS.get_cmdline_user_args(): if "=" in a: arg[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_jalan.call_deferred()
func t(d: float): await create_timer(d).timeout
func foto(n: String): await process_frame; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(arg.out + "/" + n + ".png"); print("foto ", n)
func _jalan():
	Engine.set_meta("uji", true)
	await process_frame
	var G = root.get_node("Game"); var St = root.get_node("Setelan"); G.dir = "user://uji"; DirAccess.make_dir_recursive_absolute(G.dir); if arg.has("sentuh"): St.v.sentuh = 1
	if arg.has("q"): St.atur_grafis(St.isi_preset(int(arg.q)))
	u = load("res://src/utama.tscn").instantiate(); root.add_child(u); current_scene = u
	var fr := 0
	while u.mode == "muat":
		await process_frame
		fr += 1
		if arg.has("muat") and fr == int(arg.muat): await foto("muat")
	await t(1.3)
	for s in arg.get("do", "foto:judul").split(","):
		var p: PackedStringArray = s.split(":")
		match p[0]:
			"foto": await foto(p[1])
			"tunggu": await t(float(p[1]))
			"menu": u.menu.callv(p[1], [int(p[2]) != 0] if p.size() > 2 else [])
			"cipta": u._cipta()
			"main":
				G.S = G.baru(); G.S.nama = "Ratih"; G.S.mapel = int(arg.get("mapel", 0)); G.S.gender = arg.get("g", "p"); if arg.get("g", "p") == "l": G.S.nama = "Arif"
				if arg.has("hari"): G.S.hari = int(arg.hari)
				if arg.has("flag"): for f in arg.flag.split("+"): G.S.flag[f] = true
				u.menu.sembunyi(); u._masuk_dunia(); G.misi_mulai("hari%d" % G.S.hari); u._segarkan_kendali(); u._tirai.visible = false
			"jam": G.S.jam = float(p[1]); u.dunia.langit.hour = G.S.jam; u._segarkan_npc(true)
			"taruh": u.pemain.taruh(Vector3(float(p[1]), float(p[2]), float(p[3])), deg_to_rad(float(p[4])))
			"hp": u.buka_ponsel(int(p[1]))
			"motor": u.pemain.motor.global_position = u.pemain.global_position; u.pemain.motor.rotation.y = deg_to_rad(float(p[1])); u.pemain.naik(); u.pemain.yaw = deg_to_rad(float(p[1])); u.pemain.laju = 6.0
			"aksi": u._interaksi()
			"coba":
				var ada := false
				for x in u._titik():
					if p[1] in x.label and not ada: ada = true; print("-> ", x.label); u.pegang(); _coba(x)
				if not ada: print("TIDAK ADA: ", p[1], " dari ", u._titik().map(func(x): return x.label))
			"yaw": u.pemain.yaw = deg_to_rad(float(p[1])); u.pemain.pitch = float(p[2]) if p.size() > 2 else -.12
			"kam":
				var k := Array(p.slice(1)).map(func(x): return float(x))
				u.hud.visible = false; u.pemain.cam_bebas = true; u.pemain.aktif = false; u.pemain.tokoh.visible = true
				u.pemain.cam.look_at_from_position(Vector3(k[0], k[1], k[2]), Vector3(k[3], k[4], k[5])); u.pemain.cam.fov = k[6]
			"atur": var dd: Dictionary = St.g.duplicate(); dd[p[1]] = float(p[2]); St.atur_grafis(dd)
			"saklar": St.atur(p[1], p[2] == "1")
			"env": u.dunia.langit.env.set(p[1], float(p[2]))
			"pose": u.pemain.tokoh.main(p[1])
			"sembunyi_hud": u._ui.visible = false
			"maju_": u.pemain.stik = Vector2(0, -float(p[1]))
			"misi": G.misi_ke(p[1], int(p[2]))
			"bicara": u.pegang(); u.bicara(p[1])
			"maju": u.percakapan._maju()
			"panggil": u.call(p[1])
			"meja": u.pegang(); u.meja.call(p[1])
			"sesi": u.pegang(); u.sesi.jalankan()
			"akt":
				u.pegang(); u.sesi_aktif = true; u.sesi.visible = true
				for i in range(int(p[1]), int(p[2]) + 1):
					G.S.mapel = i; var se = u.sesi; se.m = u.mapel_data(); se.hadir = {}
					for id in G.MURID: se.hadir[id] = "H"; se.paham[id] = 0.0
					se._bangun(); se._tempat(); se._latihan(); await t(1.4); await foto("akt%d" % i)
					var a = null
					for c in se._isi.get_children(): if c.has_method("_lanjut"): a = c
					for k in int(arg.get("maju", "2")): if a and a.solusi.is_valid(): a.solusi.call(); await t(.12)
					await t(.4); await foto("akt%db" % i)
			"tekan": u.sesi._p.emit(int(p[1]))
			"tulis":      # adegan menulis di papan, difoto dari samping
				u.pegang(); u.sesi_aktif = true; u.sesi.visible = true; var se = u.sesi; se.m = u.mapel_data(); se.hadir = {}
				for id in G.MURID: se.hadir[id] = "H"; se.paham[id] = 0.0
				se._bangun(); se._tempat(); await t(.5)
				var tk = u.pemain.tokoh; tk.global_position = Vector3(-3.45, .42, -36.9); tk.rotation.y = -PI / 2; tk.main("write"); se._kam(Vector3(-1.7, 1.75, -38.4), Vector3(-3.7, 1.55, -36.8), 50); await t(.6)
				se._tulis("Persamaan linear satu variabel")
				for i in 3: await t(.8); await foto("tulis%d" % i)
			"cine":
				u.menu.sembunyi(); u.mode = "main"; if G.S.nama == "": G.S.nama = "Ratih"
				var d = u.sinema._data[p[1]]; var simpan = d.adegan; var k := 0; u.sinema.visible = true
				for ad in simpan:
					if p.size() > 2 and str(k) != p[2]: k += 1; continue
					d.adegan = [ad]; u.sinema.putar(p[1]); await t(float(arg.get("ct", "1.6"))); await foto("%s_%d" % [p[1], k]); u.sinema._batal = true
					while u.sinema.jalan: await process_frame
					k += 1
				d.adegan = simpan
	quit()
func _coba(x): await x.fn.call(); u.lepas(); print("   selesai, pos ", u.pemain.global_position)
