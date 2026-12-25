extends SceneTree
# strip film klip animasi: -- out=x.png klip=walk,run cid=guru_l n=10 yaw=90
var arg := {}
func _initialize():
	for a in OS.get_cmdline_user_args(): arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_go.call_deferred()
func _go():
	await process_frame
	var T: GDScript = load("res://src/char/tokoh.gd"); var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.45, .48, .46); e.tonemap_mode = Environment.TONE_MAPPER_AGX; env.environment = e; root.add_child(env)
	RenderingServer.global_shader_parameter_set("g_sky", Vector3(.62, .68, .74)); RenderingServer.global_shader_parameter_set("g_gnd", Vector3(.34, .30, .24)); RenderingServer.global_shader_parameter_set("g_hor", Vector3(.6, .62, .6))
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-42, 35, 0); l.light_energy = 1.5; l.shadow_enabled = true; root.add_child(l)
	var lantai := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); lantai.mesh = pm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.36, .37, .35); lantai.material_override = mt; root.add_child(lantai)
	var ks: PackedStringArray = arg.get("klip", "walk").split(","); var n := int(arg.get("n", "10")); var yaw := float(arg.get("yaw", "90")); var jx := float(arg.get("jx", ".95")); var mulai := float(arg.get("a", "0")); var akhir := float(arg.get("b", "1")); var cid: String = arg.get("cid", "guru_l"); var c := Camera3D.new(); root.add_child(c); c.current = true; c.fov = 10
	var tk: Array = []
	for i in n:
		var t: Node3D = T.new(); root.add_child(t); t.siapkan(cid, arg.get("baju", "")); t.position.x = (i - (n - 1) * .5) * jx; t.rotation_degrees.y = yaw; t.set_process(false); tk.append(t)
		if cid.begins_with("guru_"): t.rupa_pemain({"tone": 1, "rambut": 0, "kepala": cid == "guru_p", "kacamata": false, "baju": "keki"}, cid.right(1))
	root.msaa_3d = Viewport.MSAA_4X; c.look_at_from_position(Vector3(0, 1.1, n * jx / 10.0 / tan(deg_to_rad(5)) * 1.02), Vector3(0, .86, 0))
	if arg.has("cy"): var z := float(arg.get("z", "3")); c.fov = float(arg.get("fov", "30")); var cx := float(arg.get("cx", "0")); c.look_at_from_position(Vector3(cx, float(arg.cy) + .05, z), Vector3(cx, float(arg.cy), 0))
	for k in ks:
		for i in n:
			var t = tk[i]; t.gerak.active = false; t.raga.active = false
			if not t.has_meta("ap"): var ap := AnimationPlayer.new(); t.skel.get_parent().add_child(ap); ap.add_animation_library("", t._lib); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; t.set_meta("ap", ap)
			var ap: AnimationPlayer = t.get_meta("ap"); t._surat(k in ["read", "sit_read"]); ap.play(k, 0); ap.seek((mulai + (akhir - mulai) * i / float(n)) * ap.current_animation_length, true)
		for i in 6: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(str(arg.out).replace("%", k))
	quit()
