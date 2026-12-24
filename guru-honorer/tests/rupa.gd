extends SceneTree
# deretan varian pemain, depan dan belakang: -- out=x.png anim=idle yaw=0 g=p
var arg := {}
func _initialize():
	for a in OS.get_cmdline_user_args(): arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_go.call_deferred()
func _go():
	await process_frame
	var T: GDScript = load("res://src/char/tokoh.gd"); var g: String = arg.get("g", "p"); var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.45, .48, .46); e.tonemap_mode = Environment.TONE_MAPPER_AGX; env.environment = e; root.add_child(env)
	RenderingServer.global_shader_parameter_set("g_sky", Vector3(.62, .68, .74)); RenderingServer.global_shader_parameter_set("g_gnd", Vector3(.34, .30, .24)); RenderingServer.global_shader_parameter_set("g_hor", Vector3(.6, .62, .6))
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 35, 0); l.light_energy = 1.5; l.shadow_enabled = true; root.add_child(l); var n := 0
	for r in [[0, false, "hitamputih"], [1, false, "batik"], [2, false, "keki"], [0, true, "hitamputih"], [0, true, "batik"]]:
		for y in [0, 180]:
			var t: Node3D = T.new(); root.add_child(t); t.siapkan("guru_" + g, "%s_%s" % [r[2], g]); t.rupa_pemain({"tone": 1, "rambut": r[0], "kepala": r[1], "kacamata": n == 2, "baju": r[2]}, g); t.position.x = (n - 4.5) * .78; t.rotation_degrees.y = y + float(arg.get("yaw", "12")); t.main(arg.get("anim", "idle")); n += 1
	var c := Camera3D.new(); root.add_child(c); c.fov = float(arg.get("fov", "26")); var cy := float(arg.get("cy", ".85")); c.look_at_from_position(Vector3(float(arg.get("cx", "0")), cy + .1, float(arg.get("cz", "9.4"))), Vector3(float(arg.get("cx", "0")), cy, 0)); root.msaa_3d = Viewport.MSAA_4X
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(arg.out); quit()
