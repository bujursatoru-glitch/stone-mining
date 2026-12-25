extends SceneTree
# godot --headless --path . -s tools/build_anims.gd : anims.json -> anims.res (pustaka animasi bersama)
func _init():
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/char/anims.json")); var lib := AnimationLibrary.new(); var fps: float = d.fps
	for n in d.clips:
		var c: Dictionary = d.clips[n]; var a := Animation.new(); fps = c.get("fps", d.fps); a.length = c.len; a.loop_mode = Animation.LOOP_LINEAR if c.loop else Animation.LOOP_NONE; a.set_meta("speed", c.speed); a.set_meta("dur", c.get("dur", c.len))
		var h: Array = c.hips; var cnt := h.size() / 3; var t := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(t, "Skeleton3D:hips")
		for i in cnt: a.position_track_insert_key(t, i / fps, Vector3(h[i * 3], h[i * 3 + 1], h[i * 3 + 2]))
		for b in c.rot:
			var q: Array = c.rot[b]; t = a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(t, "Skeleton3D:" + b)
			for i in cnt: a.rotation_track_insert_key(t, i / fps, Quaternion(q[i * 4], q[i * 4 + 1], q[i * 4 + 2], q[i * 4 + 3]).normalized())
		a.optimize(0.002, 0.004, 4); lib.add_animation(n, a)
	print(ResourceSaver.save(lib, "res://assets/char/anims.res", ResourceSaver.FLAG_COMPRESS)); quit()
