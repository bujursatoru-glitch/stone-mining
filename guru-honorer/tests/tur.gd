extends SceneTree
# tur kamera: args out_prefix q=2 shots=nama:jam:cuaca:cam:look:fov;...
var a := {}; var out := "s"; var w; var shots: PackedStringArray; var i := -1; var f := 0; var cam := Camera3D.new(); var ok := false
func v(s: String) -> Vector3: var p := s.split_floats(","); return Vector3(p[0], p[1], p[2])
func _initialize():
	for x in OS.get_cmdline_user_args():
		if "=" in x: a[x.get_slice("=", 0)] = x.substr(x.find("=") + 1)
		else: out = x
	await process_frame; w = load("res://src/world/dunia.gd").new(); root.add_child(w); cam.far = 900; cam.near = .08; root.add_child(cam); cam.make_current(); shots = a.shots.split(";", false); var t := Time.get_ticks_msec(); await w.build(); root.get_node("Setelan").atur_grafis(root.get_node("Setelan").isi_preset(int(a.get("q", "3")))); w.atur_mutu(); print("rakit ", Time.get_ticks_msec() - t, " ms"); ok = true; _next()
func _next():
	i += 1; f = 0
	if i >= shots.size(): quit(); return
	var s := shots[i].split(":"); w.langit.hour = float(s[1]); var c := s[2].split_floats(","); w.langit.set_weather(c[0], c[1], true); cam.look_at_from_position(v(s[3]), v(s[4])); cam.fov = float(s[5]); var ind := 1.0 if w.zone_at(cam.position).get("amb", 1.0) < .7 else 0.0; w.langit.indoor = ind; w.langit.expo = lerpf(1, 1.75, ind); w.update_lamps(w.langit.hour, c[0])
func _process(_d):
	if not ok or i >= shots.size(): return false
	f += 1
	if f == 4:
		var s := shots[i].split(":"); root.get_texture().get_image().save_png("%s_%s.png" % [out, s[0]]); print(s[0], " draw=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tri=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " vram=", int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0), "MB"); _next()
	return false
