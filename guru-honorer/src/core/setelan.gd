extends Node
## Autoload "Setelan": pengaturan pemain, tersimpan di user://setelan.cfg.

signal berubah
const PATH := "user://setelan.cfg"
const DEF := {"grafis": -1, "skala": 1.0, "fps": 60, "sens": 1.0, "balik_y": false, "fov": 62, "gerak_kamera": true, "tombol": 1.0, "kidal": false, "subtitle": 1.0, "teks": 1.0, "warna": 0, "v_utama": 0.9, "v_musik": 0.7, "v_suasana": 0.8, "v_efek": 0.9, "peta": true, "bantu": true, "sentuh": -1, "hemat": false}
const AKSI := {"maju": KEY_W, "mundur": KEY_S, "kiri": KEY_A, "kanan": KEY_D, "lari": KEY_SHIFT, "lompat": KEY_SPACE, "aksi": KEY_E, "hp": KEY_TAB, "jeda": KEY_ESCAPE, "jurnal": KEY_J}
const NAMA_AKSI := {"maju": "Maju", "mundur": "Mundur", "kiri": "Kiri", "kanan": "Kanan", "lari": "Lari", "lompat": "Lompat / lewati", "aksi": "Berinteraksi", "hp": "Buka ponsel", "jeda": "Jeda", "jurnal": "Daftar tugas"}
const TANDA := "user://memuat.txt"
var v := DEF.duplicate()
var aman := false        # mode aman: peluncuran sebelumnya tidak selesai memuat
var gl := RenderingServer.get_current_rendering_method() == "gl_compatibility"
var kunci := AKSI.duplicate()

func _ready() -> void:
	muat(); _petakan(); terapkan()

func muat() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK: return
	for k in DEF:
		var x = c.get_value("s", k, DEF[k])
		if typeof(x) == typeof(DEF[k]) or (x is float and DEF[k] is int) or (x is int and DEF[k] is float): v[k] = x
	for k in AKSI: kunci[k] = int(c.get_value("k", k, AKSI[k]))

func simpan() -> void:
	var c := ConfigFile.new()
	for k in v: c.set_value("s", k, v[k])
	for k in kunci: c.set_value("k", k, kunci[k])
	c.save(PATH)

func atur(k: String, x) -> void:
	v[k] = x; terapkan(); simpan(); berubah.emit()

func atur_kunci(a: String, code: int) -> void:
	for k in kunci: if kunci[k] == code and k != a: kunci[k] = kunci[a]
	kunci[a] = code; _petakan(); simpan(); berubah.emit()

func _petakan() -> void:
	for a: String in kunci:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.3)
		InputMap.action_erase_events(a); var e := InputEventKey.new(); e.physical_keycode = kunci[a]; InputMap.action_add_event(a, e)
	var pad := {"maju": [JOY_AXIS_LEFT_Y, -1.0], "mundur": [JOY_AXIS_LEFT_Y, 1.0], "kiri": [JOY_AXIS_LEFT_X, -1.0], "kanan": [JOY_AXIS_LEFT_X, 1.0]}
	for a: String in pad: var m := InputEventJoypadMotion.new(); m.axis = pad[a][0]; m.axis_value = pad[a][1]; InputMap.action_add_event(a, m)
	var btn := {"aksi": JOY_BUTTON_A, "lompat": JOY_BUTTON_X, "lari": JOY_BUTTON_LEFT_SHOULDER, "hp": JOY_BUTTON_Y, "jeda": JOY_BUTTON_START}
	for a: String in btn: var b := InputEventJoypadButton.new(); b.button_index = btn[a]; InputMap.action_add_event(a, b)

func nama_kunci(a: String) -> String:
	return {KEY_SHIFT: "Shift", KEY_SPACE: "Spasi", KEY_ESCAPE: "Esc", KEY_TAB: "Tab"}.get(kunci[a], OS.get_keycode_string(kunci[a]))

func sentuh() -> bool:
	if v.sentuh >= 0: return v.sentuh == 1
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")

func grafis() -> int:
	## -1 = otomatis dari perangkat
	if aman: return 0
	if v.grafis >= 0: return v.grafis
	if not sentuh(): return 2
	var ram: float = float(OS.get_memory_info().get("physical", 0)) / 1073741824.0
	return 0 if OS.get_processor_count() < 6 or (ram > 0 and ram < 3.6) else 1

func jarak_ik() -> float: return [3.5, 7.0, 11.0, 16.0][grafis()]   # sejauh ini telapak kaki tokoh lain dihitung menapak

func terapkan() -> void:
	Engine.max_fps = 30 if v.hemat else int(v.fps)
	var vp := get_viewport(); var q := grafis(); vp.scaling_3d_scale = v.skala * [0.72, 0.85, 1.0, 1.0][q]; vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	# MSAA bersama skala 3D atau penyesuaian warna bermasalah di sebagian GPU Mali (godotengine/godot#126228).
	if gl and sentuh(): vp.msaa_3d = Viewport.MSAA_DISABLED
	for b: Array in [["Master", v.v_utama], ["Musik", v.v_musik], ["Suasana", v.v_suasana], ["Efek", v.v_efek]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(b[1], 0.0001))); AudioServer.set_bus_mute(i, b[1] < 0.01)

func mulai_muat() -> void:
	## Tanda ini dihapus selesai_muat(). Bila masih ada, peluncuran sebelumnya macet atau tertutup paksa saat memuat.
	aman = FileAccess.file_exists(TANDA)
	var f := FileAccess.open(TANDA, FileAccess.WRITE)
	if f: f.store_string(perangkat()); f.close()
	terapkan()

func selesai_muat() -> void:
	if FileAccess.file_exists(TANDA): DirAccess.remove_absolute(TANDA)

func perangkat() -> String:
	var gpu := RenderingServer.get_video_adapter_name()
	var api := " ".join(RenderingServer.get_video_adapter_api_version().split(" ").slice(0, 3))
	return "%s · %s%s" % [gpu.get_slice(" (", 0) if gpu else "GPU tidak dikenal", api if gl else "Vulkan " + api, " · mode aman" if aman else ""]
