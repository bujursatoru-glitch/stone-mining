extends SceneTree
## Penjalan uji tanpa layar:
##   godot --headless --path . -s tests/run.gd              semua uji
##   godot --headless --path . -s tests/run.gd -- data      satu berkas (tests/test_data.gd)

## Galat skrip menghentikan fungsi uji di tengah jalan tanpa menggagalkannya, jadi dicatat dan dihitung sebagai gagal.
class ErrorCatcher extends Logger:
	var list: PackedStringArray = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, type: int, _trace: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_SCRIPT and not "flushing queries" in code + rationale:  # galat mesin biasa dilewati, kecuali mengubah badan di tengah hitungan fisika
			return
		_lock.lock()
		list.append("%s (%s, %s:%d)" % [rationale if rationale != "" else code, function, file, line])
		_lock.unlock()

	func take() -> PackedStringArray:
		_lock.lock()
		var out := list.duplicate()
		list.clear()
		_lock.unlock()
		return out


var catcher := ErrorCatcher.new()
var fails := 0
var checks := 0
var _now := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.add_logger(catcher)
	await process_frame
	var want := OS.get_cmdline_user_args()
	var only := OS.get_environment("UJI")  # potongan nama uji, untuk menjalankan satu uji saja
	root.get_node("Settings").set("persist", false)
	root.get_node("SaveGame").set("folder", "user://uji_%d" % OS.get_process_id())
	for f in ResourceLoader.list_directory("res://tests"):
		if not f.begins_with("test_") or f.get_extension() != "gd":
			continue
		var id := f.get_basename().trim_prefix("test_")
		if not want.is_empty() and not id in want:
			continue
		var s: RefCounted = (load("res://tests/" + f) as GDScript).new()
		s.set("t", self)
		for m in s.get_method_list():
			if String(m.name).begins_with("test_"):
				_now = "%s.%s" % [id, m.name]
				if not only.is_empty() and not only in _now:
					continue
				var before := fails
				var t0 := Time.get_ticks_msec()
				catcher.take()
				await s.call(m.name)
				var errors := catcher.take()
				ok(errors.is_empty(), "tanpa galat skrip: %s" % ", ".join(errors.slice(0, 3)))
				print("%s %s (%.1f dtk)" % ["OK   " if fails == before else "GAGAL", _now, (Time.get_ticks_msec() - t0) / 1000.0])
	print("%d pemeriksaan, %d gagal" % [checks, fails])
	quit(1 if fails or checks == 0 else 0)


func ok(cond: bool, msg: String) -> bool:
	checks += 1
	if not cond:
		fails += 1
		print("   x %s: %s" % [_now, msg])
	return cond


func eq(a: Variant, b: Variant, msg: String) -> bool:
	return ok(a == b, "%s (dapat %s, seharusnya %s)" % [msg, a, b])


func wait(sec: float) -> void:
	await create_timer(sec, true, true).timeout


func frames(n: int) -> void:
	for i in n:
		await physics_frame


## Masuk ke dunia tanpa transisi layar.
func enter(level: String, marker := "masuk") -> Node:
	var game := root.get_node("Game")
	game.level_id = level
	game.marker = marker
	game.position = Vector2.INF
	paused = false
	root.get_node("Router").world = null  # sama seperti Router._swap: simpanan otomatis dunia lama tidak boleh menimpa posisi
	change_scene_to_file("res://scenes/world/game.tscn")
	await scene_changed
	await process_frame
	await physics_frame
	return root.get_node("Router").world


func until(cond: Callable, limit: float) -> bool:
	var left := limit
	while left > 0.0:
		if cond.call():
			return true
		await physics_frame
		left -= 1.0 / Engine.physics_ticks_per_second
	print("   . batas waktu %.0f dtk: jeda=%s skala=%s area=%s layar=%s" % [limit, paused, Engine.time_scale, root.get_node("Game").level_id, root.get_node("Router").world.ui.overlay if root.get_node("Router").world else null])
	return cond.call()
