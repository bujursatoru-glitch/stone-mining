extends SceneTree
# godot --path . -s tests/preview_char.gd -- out.png cam=0,1.3,3 look=0,1,0 fov=35 names=a,b,c step=.7 anim=idle t=0.5
var f := 0; var a := {}; var out := "p.png"
func v(s: String) -> Vector3: var p := s.split_floats(","); return Vector3(p[0], p[1], p[2])
func _initialize():
	for x in OS.get_cmdline_user_args():
		if "=" in x: a[x.get_slice("=", 0)] = x.get_slice("=", 1)
		else: out = x
	var w := WorldEnvironment.new(); var e := Environment.new(); var s := Sky.new(); var pm := ProceduralSkyMaterial.new(); s.sky_material = pm; pm.sky_top_color = Color(.45, .58, .75); pm.sky_horizon_color = Color(.8, .82, .82); pm.ground_bottom_color = Color(.3, .27, .22); pm.ground_horizon_color = Color(.65, .62, .58)
	e.sky = s; e.background_mode = Environment.BG_COLOR; e.background_color = Color(.42, .46, .47); e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = .8; e.tonemap_mode = Environment.TONE_MAPPER_AGX; w.environment = e; root.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 35, 0); l.light_energy = 1.7; l.light_color = Color(1, .95, .87); l.shadow_enabled = true; root.add_child(l)
	var names: PackedStringArray = a.get("names", "rangga").split(","); var step := float(a.get("step", ".8"))
	for i in names.size():
		var n := names[i]; var id := n.get_slice(":", 0); var c: Node3D = load("res://assets/char/%s.glb" % id).instantiate(); root.add_child(c); c.position.x = (i - (names.size() - 1) / 2.0) * step; c.rotation_degrees.y = float(a.get("rot", "0"))
		CharMat.apply(c, id, n.get_slice(":", 1) if ":" in n else "")
		var hide: PackedStringArray = a.get("hide", "").split(",")
		for m in c.find_children("*", "MeshInstance3D", true, false):
			if String(m.name) in hide: m.visible = false
			if a.has("morph") and m.mesh.get_blend_shape_count() > 0: m.set_blend_shape_value(m.find_blend_shape_by_name(a.morph), 1.0)
		var an: PackedStringArray = a.get("anim", "").split(",", false)
		if an.size() > 0:
			var sk: Skeleton3D = c.find_child("Skeleton3D"); var ap := AnimationPlayer.new(); sk.get_parent().add_child(ap); ap.add_animation_library("", load("res://assets/char/anims.res")); sk.motion_scale = CharMat.info(id).hips; ap.play(an[i % an.size()]); ap.advance(float(a.get("t", "0.5"))); ap.pause()
	var c := Camera3D.new(); root.add_child(c); c.fov = float(a.get("fov", "35")); c.look_at_from_position(v(a.get("cam", "0,1.2,3")), v(a.get("look", "0,.8,0"))); root.msaa_3d = Viewport.MSAA_4X
func _process(_d):
	f += 1
	if f == 4: root.get_texture().get_image().save_png(out); quit()
	return false
