extends Node
## Pengaturan pemain: grafik, FPS, audio, kontrol, bahasa, aksesibilitas. Disimpan di user://setelan.cfg.

const PATH := "user://setelan.cfg"
const DEFAULTS := {
	"language": "id", "graphics": 1, "auto_graphics": true, "fps": 60, "vol_master": 0.9, "vol_music": 0.7, "vol_sfx": 0.9, "vol_voice": 0.9,
	"ui_scale": 1.0, "text_scale": 1.0, "button_opacity": 0.8, "stick_sensitivity": 1.0, "stick_floating": true, "vibration": true,
	"shake": 1.0, "flash": 1.0, "text_speed": 1.0, "quest_marker": true, "show_touch": 0, "perf_info": false, "finished": false, "endings": [], "layout": {}, "keys": {},
}
## Tombol bawaan. Bisa diganti lewat menu Kontrol.
const ACTIONS := {
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT], "move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
	"walk": [KEY_SHIFT, KEY_CTRL], "attack": [KEY_J], "heavy": [KEY_K], "dodge": [KEY_SPACE], "interact": [KEY_E], "gadget": [KEY_Q], "abyss": [KEY_R],
	"quick_1": [KEY_1], "quick_2": [KEY_2], "quick_3": [KEY_3], "bag": [KEY_TAB, KEY_I], "map": [KEY_M], "pause": [KEY_ESCAPE, KEY_P],
}
const PADS := {
	"attack": JOY_BUTTON_X, "heavy": JOY_BUTTON_Y, "dodge": JOY_BUTTON_B, "interact": JOY_BUTTON_A, "gadget": JOY_BUTTON_RIGHT_SHOULDER, "abyss": JOY_BUTTON_LEFT_SHOULDER,
	"quick_1": JOY_BUTTON_DPAD_LEFT, "quick_2": JOY_BUTTON_DPAD_UP, "quick_3": JOY_BUTTON_DPAD_RIGHT, "bag": JOY_BUTTON_BACK, "map": JOY_BUTTON_DPAD_DOWN, "pause": JOY_BUTTON_START,
}
const REMAPPABLE: Array[String] = ["attack", "heavy", "dodge", "interact", "gadget", "abyss", "quick_1", "quick_2", "quick_3", "bag", "map"]

enum Graphics { LOW, BALANCED, HIGH }

var data: Dictionary = DEFAULTS.duplicate(true)
var persist := true  ## uji otomatis mematikan ini supaya pengaturan pemain tidak tertimpa


func _enter_tree() -> void:
	_load()
	_register_actions()


func _ready() -> void:
	apply()


func value(key: String) -> Variant:
	return data.get(key, DEFAULTS.get(key))


func put(key: String, v: Variant, save_now := true) -> void:
	data[key] = v
	apply()
	if save_now:
		save()
	Events.settings_changed.emit()


func reset() -> void:
	var lang: String = data["language"]
	var done: bool = data["finished"]
	data = DEFAULTS.duplicate(true)
	data["language"] = lang
	data["finished"] = done
	_register_actions()
	apply()
	save()
	Events.settings_changed.emit()


func apply() -> void:
	Engine.max_fps = int(data["fps"])
	TranslationServer.set_locale(data["language"])
	for pair: Array in [["Master", "vol_master"], ["Music", "vol_music"], ["SFX", "vol_sfx"], ["Voice", "vol_voice"]]:
		var bus := AudioServer.get_bus_index(pair[0])
		if bus >= 0:
			var v := float(data[pair[1]])
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.0001)))
			AudioServer.set_bus_mute(bus, v <= 0.001)


## Batas partikel dan efek hias mengikuti preset grafis.
func effects() -> int:
	return int(data["graphics"])


func touch_visible() -> bool:
	match int(data["show_touch"]):
		1: return true
		2: return false
	return DisplayServer.is_touchscreen_available() and OS.has_feature("mobile")


func vibrate(ms: int, strength := 0.5) -> void:
	if data["vibration"] and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, strength)


func rebind(action: String, keycode: int) -> void:
	data["keys"][action] = keycode
	_register_actions()
	save()
	Events.settings_changed.emit()


func key_name(action: String) -> String:
	var key: int = data["keys"].get(action, ACTIONS[action][0])
	return OS.get_keycode_string(key)


func _register_actions() -> void:
	for action: String in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		InputMap.action_erase_events(action)
		var keys: Array = ACTIONS[action].duplicate()
		if data["keys"].has(action):
			keys[0] = data["keys"][action]
		for k: int in keys:
			var e := InputEventKey.new()
			e.physical_keycode = k as Key
			InputMap.action_add_event(action, e)
		if PADS.has(action):
			var b := InputEventJoypadButton.new()
			b.button_index = PADS[action]
			InputMap.action_add_event(action, b)
	for stick: Array in [["move_left", JOY_AXIS_LEFT_X, -1.0], ["move_right", JOY_AXIS_LEFT_X, 1.0], ["move_up", JOY_AXIS_LEFT_Y, -1.0], ["move_down", JOY_AXIS_LEFT_Y, 1.0]]:
		var m := InputEventJoypadMotion.new()
		m.axis = stick[1]
		m.axis_value = stick[2]
		InputMap.action_add_event(stick[0], m)


func save() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	for k: String in data:
		cfg.set_value("setelan", k, data[k])
	cfg.save(PATH)


## Pertama kali dibuka: ponsel sederhana langsung memakai preset Rendah dan 30 FPS, supaya kesan pertama tetap lancar.
func _guess_device() -> void:
	if not OS.has_feature("mobile"):
		return
	var ram := int(OS.get_memory_info().get("physical", 0)) / 1073741824.0
	if OS.get_processor_count() <= 4 or (ram > 0.0 and ram < 3.6):
		data["graphics"] = Graphics.LOW
		data["fps"] = 30


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		_guess_device()
		return
	for k: String in DEFAULTS:
		var v: Variant = cfg.get_value("setelan", k, DEFAULTS[k])
		if typeof(v) == typeof(DEFAULTS[k]) or (v is float and DEFAULTS[k] is int) or (v is int and DEFAULTS[k] is float):
			data[k] = v
