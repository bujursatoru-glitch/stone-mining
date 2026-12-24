extends SceneTree
# args: out.png items=a,b,c step=2 cam= look= fov= cols=6 sun=yaw,pitch
var f := 0; var a := {}; var out := "p.png"
func v(s: String) -> Vector3: var p := s.split_floats(","); return Vector3(p[0], p[1], p[2])
func _initialize():
	for x in OS.get_cmdline_user_args():
		if "=" in x: a[x.get_slice("=", 0)] = x.get_slice("=", 1)
		else: out = x
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.62, .72, .80); e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.15; w.environment = e; root.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-42, float(a.get("sun", "35")), 0); l.light_energy = 2.2; l.light_color = Color(1, .94, .84); l.shadow_enabled = true; root.add_child(l)
	var items: PackedStringArray = a.items.split(","); var step := float(a.get("step", "2")); var cols := int(a.get("cols", "8"))
	for i in items.size():
		var n := items[i]; var s: Node3D = load("res://assets/env/%s.glb" % n).instantiate(); root.add_child(s); EnvMat.apply(s, n); s.position = Vector3((i % cols - (mini(cols, items.size()) - 1) / 2.0) * step, 0, -(i / cols) * step); s.rotation_degrees.y = float(a.get("rot", "0"))
	if not a.has("noground"):
		var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); g.mesh = pm; g.material_override = EnvMat.get_mat("concrete"); root.add_child(g)
	var c := Camera3D.new(); root.add_child(c); c.fov = float(a.get("fov", "40")); c.look_at_from_position(v(a.get("cam", "0,3,9")), v(a.get("look", "0,.8,0"))); root.msaa_3d = Viewport.MSAA_4X
func _process(_d):
	f += 1
	if f == 4: root.get_texture().get_image().save_png(out); quit()
	return false
