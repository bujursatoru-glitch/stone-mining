extends SceneTree
## Uji gerak tokoh: godot -s tests/gerak.gd -- [cid=guru_l] [foto=folder]
## Mengukur geseran telapak yang sedang menapak, lompatan pose antarbingkai, dan telapak yang menembus lantai.
var arg := {}
var t: Node3D
var cam: Camera3D
var lama := {}
var _gb: Array = []
var bola := [Vector3.ZERO, Vector3.ZERO]
var bola_l := [9.0, 9.0]
var data := {}
var babak := ""
var ada := false
var waktu := 0.0
var foto: Array[Image] = []
var jeda := 0.0
func _initialize():
	for a in OS.get_cmdline_user_args(): arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_go.call_deferred()
func _catat() -> void:
	var s: Skeleton3D = t.skel; var g := s.global_transform; var d := root.get_process_delta_time(); var r: Dictionary = data.get_or_add(babak, {"geser": [], "lompat": 0.0, "di": "", "rendah": 9.0, "layang": 0.0})
	for i in 2:
		var k = t.raga._k[i]; var b := g * s.get_bone_global_pose(k.ujung).origin; var m := g * s.get_bone_global_pose(k.telapak).origin; var h: float = b.y - t.raga._y_bola; r.rendah = minf(r.rendah, minf(h, m.y - t.raga._y_mata))
		if ada and h < .012 and bola[i].y < t.raga._y_bola + .012 and absf(b.y - bola[i].y) / d < .12 and (babak[0] in '16789' or b.y <= bola_l[1 - i] + .001): r.geser.append(Vector2(b.x - bola[i].x, b.z - bola[i].z).length() / d)
		bola[i] = b
		bola_l[i] = b.y
	r.layang = maxf(r.layang, minf(bola[0].y, bola[1].y) - t.raga._y_bola)
	for i in s.get_bone_count():
		var q := g.basis.get_rotation_quaternion() * s.get_bone_global_pose(i).basis.get_rotation_quaternion()
		if ada and _gb.size() > i:
			var x := rad_to_deg(q.angle_to(_gb[i])) / d
			if x > r.lompat and not s.get_bone_name(i).begins_with("eye") and not s.get_bone_name(i).begins_with("toe"): r.lompat = x; r.di = "%s @%.2f" % [s.get_bone_name(i), waktu]
		if _gb.size() <= i: _gb.append(q)
		else: _gb[i] = q
	ada = true
func _jalankan(nama: String, dur: float, f: Callable) -> void:
	babak = nama; waktu = 0.0; jeda = 0.0; var n := 0; foto = []
	while waktu < dur:
		var d := 1.0 / 60.0; f.call(waktu, d); await process_frame; waktu += d; jeda -= d
		cam.global_position = t.global_position + (Vector3(2.9, 1.15, 1.4) if arg.has("foto") else Vector3(1.5, 1, 1)); cam.look_at(t.global_position + Vector3(0, .85, 0))
		if arg.has("foto") and jeda <= 0: jeda = dur / 9.0; await RenderingServer.frame_post_draw; foto.append(root.get_texture().get_image()); n += 1
	if arg.has("foto"):
		var w := foto[0].get_width(); var h := foto[0].get_height(); var L := Image.create(w * foto.size(), h, false, foto[0].get_format())
		for i in foto.size(): L.blit_rect(foto[i], Rect2i(0, 0, w, h), Vector2i(w * i, 0))
		L.save_png("%s/%s.png" % [arg.foto, nama])
func _go():
	await process_frame
	var T: GDScript = load("res://src/char/tokoh.gd"); var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.45, .48, .46); e.tonemap_mode = Environment.TONE_MAPPER_AGX; env.environment = e; root.add_child(env)
	RenderingServer.global_shader_parameter_set("g_sky", Vector3(.62, .68, .74)); RenderingServer.global_shader_parameter_set("g_gnd", Vector3(.34, .30, .24)); RenderingServer.global_shader_parameter_set("g_hor", Vector3(.6, .62, .6))
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-42, 35, 0); l.light_energy = 1.5; l.shadow_enabled = true; root.add_child(l)
	var lt := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); lt.mesh = pm; var im := Image.create(64, 64, false, Image.FORMAT_RGB8); for x in 64: for y in 64: im.set_pixel(x, y, Color(.40, .41, .39) if (x / 32 + y / 32) % 2 else Color(.33, .34, .32))
	var mt := StandardMaterial3D.new(); mt.albedo_texture = ImageTexture.create_from_image(im); mt.uv1_scale = Vector3(60, 60, 1); lt.material_override = mt; root.add_child(lt)
	cam = Camera3D.new(); cam.fov = 42; root.add_child(cam); cam.position = Vector3(3, 1.2, 1.5); cam.look_at(Vector3(0, .8, 0))
	t = T.new(); root.add_child(t); var cid: String = arg.get("cid", "guru_l"); t.siapkan(cid); t.variasi = false; if cid.begins_with("guru_"): t.rupa_pemain({"tone": 1, "rambut": 0, "kepala": cid == "guru_p", "kacamata": false, "baju": "keki"}, cid.right(1))
	var p: Callable = t.raga.pasca; t.raga.pasca = func(): p.call(); _catat()
	var v := [0.0]; var maju := func(ke: float, d: float, acc := 3.0): v[0] = move_toward(v[0], ke, d * acc); var f := Vector3(sin(t.rotation.y), 0, cos(t.rotation.y)); t.global_position += f * v[0] * d; if v[0] > .16: t.jalan(v[0]) else: t.diam()
	var h: float = t.hips
	await _jalankan("1_diam", 2.0, func(_w, _d): pass)
	await _jalankan("2_mulai_jalan", 1.6, func(_w, d): maju.call(h * 1.3, d))
	await _jalankan("3_jalan_belok", 2.2, func(_w, d): t.rotation.y += 1.4 * d; maju.call(h * 1.3, d))
	await _jalankan("4_lari", 1.8, func(_w, d): maju.call(h * 3.2, d, 6.0))
	await _jalankan("5_berhenti", 1.8, func(_w, d): maju.call(0.0, d, 8.0))
	await _jalankan("6_putar_di_tempat", 2.0, func(w, _d): if w < .02: t.putar_ke(t.rotation.y + 2.4))
	await _jalankan("7_bicara", 3.0, func(w, _d): if w < .02: t.main("talk2"); t.ucap("Selamat pagi anak-anak, apa kabar hari ini?"))
	await _jalankan("8_duduk", 1.9, func(w, _d): if w < .02: t.duduk("sit_santai", .45))
	await _jalankan("9_bangkit", 2.2, func(w, _d): if w < .02: t.main("idle"))
	print("%-20s %9s %9s %10s %8s  %s" % ["babak", "geser~", "geser95", "lompat/s", "rendah", "tulang"])
	for k in data:
		var r: Dictionary = data[k]; var a: Array = r.geser; a.sort(); var n := a.size(); var j := 0.0; for x in a: j += x
		print("%-20s %7.1fcm %7.1fcm %8.0f° %6.1fcm  %s  layang %.1fcm" % [k, 100 * j / maxi(n, 1), 100 * (a[int(n * .95)] if n else 0.0), r.lompat, r.rendah * 100, r.di, r.layang * 100])
	quit()
