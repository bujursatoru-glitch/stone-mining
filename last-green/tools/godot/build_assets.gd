extends RefCounted
## Menyusun sumber daya Godot dari hasil tools/art: SpriteFrames, TileSet, ikon, tema antarmuka, dan tata bus audio.
## Jalankan:  godot --headless --path . -s tools/godot/run.gd -- build_assets

const SRC := "res://tools/art/out/%s.json"
const PANEL := "res://assets/ui/panel/%s.png"

## nama animasi -> [fps, berulang, [lama tiap frame]]
const PLAYER := {
	"idle": [5, true], "walk": [10, true], "run": [13.5, true], "turn": [16, false],
	"attack1": [17, false, [1.1, 0.7, 0.7, 1.0, 1.0, 1.2]], "attack2": [17, false, [1.1, 0.7, 0.7, 1.0, 1.0, 1.2]], "attack3": [16, false, [1.7, 0.7, 1.0, 1.1, 1.2, 1.4]],
	"heavy": [14, false, [1.3, 1.2, 1.7, 0.6, 1.0, 1.7, 1.2, 1.0]], "dodge": [16, false], "hurt": [10, false], "defeat": [8, false, [1, 1, 1.4, 1, 1, 1]],
	"climb": [8, true], "interact": [9, false], "use": [7, false, [1, 1.6, 1.4, 1]], "work": [6, true], "talk": [4, true, [2.0, 1.0, 1.0, 1.0]], "guard": [1.2, true], "sit": [1.4, true], "brace": [5, true],
	"transform": [10, false, [1.0, 1.5, 1.1, 0.8, 0.9, 1.3]], "partial": [15, false, [1.2, 0.8, 1.2, 1.2, 1.0]], "exhaust": [5, true],
}
## Wujud ABYSS milik Sam.
const ABYSS := {
	"idle": [7, true], "walk": [11, true], "run": [15, true], "turn": [16, false],
	"attack1": [20, false, [1.0, 0.7, 0.7, 1.0, 1.0, 1.1]], "attack2": [20, false, [0.9, 0.7, 0.7, 1.0, 1.0, 1.1]], "attack3": [17, false, [1.7, 0.7, 1.1, 1.2, 1.2, 1.2]],
	"lash": [15, false, [1.6, 0.7, 1.0, 1.4, 1.4, 1.0]], "guard": [16, false], "dodge": [18, false], "hurt": [11, false], "roar": [8, false, [1.6, 0.8, 1.0, 1.0, 1.0]], "interact": [10, false], "fall": [8, false],
}
const ROBOT := {
	"idle": [6, true], "move": [10, true], "windup": [7, false], "attack": [14, false], "hurt": [10, false], "disabled": [8, false], "crouch": [5, false], "charge": [14, true], "stun": [6, true], "hide": [5, false],
	"lash": [13, false], "dodge": [16, false], "attack3": [15, false],
}
const MOVE_FPS := {"drone": 9, "crawler": 15, "sentinel": 10, "brute": 8, "hound": 15, "bulwark": 8, "weaver": 13, "reclaimer": 7, "stalker": 13, "grazer": 7, "sporeling": 11, "rift": 13,
	"bloom": 8, "maw": 10, "rootbound": 7, "grafted": 10, "saint": 8, "glassback": 9, "pulse": 8, "railstalk": 14, "mirror": 11}
const ENEMIES := ["drone", "crawler", "sentinel", "brute", "hound", "bulwark", "weaver", "reclaimer", "stalker", "grazer", "sporeling", "rift", "matriarch", "bloom", "maw", "rootbound", "grafted", "choir",
	"saint", "greenmaw", "motherspore", "avatar", "glassback", "pulse", "railstalk", "lasthost", "mirror"]
## Animasi yang harus berulang pada musuh tertentu (kelopak tertutup, geraman peringatan).
const LOOP_CROUCH := ["bloom", "grazer", "motherspore", "avatar", "lasthost"]
const LOOPED_FX := ["stun", "bolt", "leaf"]


func run(_args: PackedStringArray) -> void:
	for d: String in ["res://assets/ui/ikon", "res://assets/ui/ikon_item"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))
	for who: String in ["player", "mira", "raka", "laras", "ibu", "jaya"]:
		_frames("characters", who, PLAYER)
	_frames("characters", "abyss", ABYSS)
	for bot: String in ENEMIES:
		_frames("enemies", bot, ROBOT)
	_fx()
	_icons("ikon_ui", "res://assets/ui/ikon_ui.png", "res://assets/ui/ikon/")
	_icons("ikon_item", "res://assets/ui/ikon_item.png", "res://assets/ui/ikon_item/")
	_tileset()
	_theme()
	_buses()
	print("aset Godot selesai")


func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _save(r: Resource, path: String) -> void:
	r.take_over_path(path)
	var err := ResourceSaver.save(r, path)
	if err != OK:
		push_error("gagal menyimpan %s: %s" % [path, error_string(err)])


func _atlas(tex: Texture2D, f: Array, size: Vector2) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = Rect2(f[0], f[1], f[2], f[3])
	a.margin = Rect2(f[4], f[5], size.x - f[2], size.y - f[3])
	return a


func _frames(folder: String, id: String, spec: Dictionary) -> void:
	var d := _json(SRC % id)
	var tex: Texture2D = load("res://assets/%s/%s.png" % ([folder, id] if id != "mirror" else ["characters", "abyss"]))
	var size := Vector2(d.size[0], d.size[1])
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim: String in d.anims:
		var s: Array = spec[anim]
		var fps: float = MOVE_FPS.get(id, 9) if anim == "move" else s[0]
		for dir: String in d.anims[anim]:
			var n := "%s_%s" % [anim, dir]
			sf.add_animation(n)
			sf.set_animation_speed(n, fps)
			sf.set_animation_loop(n, s[1] or (anim == "crouch" and id in LOOP_CROUCH))
			var rows: Array = d.anims[anim][dir]
			for i in rows.size():
				var hold: float = s[2][i] if s.size() > 2 and i < s[2].size() else 1.0
				sf.add_frame(n, _atlas(tex, rows[i], size), hold)
	_save(sf, "res://assets/%s/%s.tres" % [folder, id])


func _fx() -> void:
	var d := _json(SRC % "efek")
	var tex: Texture2D = load("res://assets/vfx/efek.png")
	var speeds := {"slash1": 24, "slash2": 24, "thrust": 26, "slam": 20, "hit": 24, "hit_big": 22, "zap": 22, "dust": 14, "dust_s": 16, "smoke": 11, "boom": 15, "emp": 17, "shock": 15, "ping": 12, "glint": 10, "sparkle_g": 10, "heal": 9, "stun": 14, "bolt": 12, "leaf": 6, "spora": 9, "getah": 20, "akar": 13, "leaf_burst": 13,
		"abs_slash1": 26, "abs_slash2": 26, "abs_thrust": 24, "abs_ubah": 15, "abs_jejak": 13, "abs_kena": 24, "abs_guard": 20, "abs_indra": 12, "abs_ledak": 16}
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for n: String in d:
		sf.add_animation(n)
		sf.set_animation_speed(n, speeds.get(n, 10))
		sf.set_animation_loop(n, n in LOOPED_FX and n != "stun")
		for f: Array in d[n].f:
			sf.add_frame(n, _atlas(tex, f, Vector2(d[n].size[0], d[n].size[1])))
	_save(sf, "res://assets/vfx/efek.tres")


func _icons(src: String, png: String, out: String) -> void:
	var d := _json(SRC % src)
	var tex: Texture2D = load(png)
	for n: String in d:
		var a := AtlasTexture.new()
		a.atlas = tex
		a.region = Rect2(d[n][0], d[n][1], d[n][2], d[n][3])
		_save(a, out + n + ".tres")


func _tileset() -> void:
	var names := _json("res://data/world/ubin.json")
	var ts := TileSet.new()
	ts.tile_size = Vector2i(32, 32)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1 | 64)
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "nama")
	ts.set_custom_data_layer_type(0, TYPE_STRING)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/environment/ubin.png")
	src.texture_region_size = Vector2i(32, 32)
	ts.add_source(src, 0)
	var boxes := {"solid": Rect2(-16, -16, 32, 32), "solid_t": Rect2(-16, -16, 32, 16), "solid_b": Rect2(-16, 0, 32, 16), "solid_l": Rect2(-16, -16, 16, 32), "solid_r": Rect2(0, -16, 16, 32)}
	var made := {}
	for n: String in names:
		var c := Vector2i(names[n][0], names[n][1])
		if made.has(c):
			continue
		made[c] = true
		src.create_tile(c)
		var td := src.get_tile_data(c, 0)
		td.set_custom_data("nama", n)
		if boxes.has(n):
			var b: Rect2 = boxes[n]
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)]))
	_save(ts, "res://assets/environment/ubin.tres")


func _sb(style: String, margin: int, pad_x: int, pad_y: int) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(PANEL % style)
	s.set_texture_margin_all(margin)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


func _theme() -> void:
	var t := Theme.new()
	var cream := Color("f3ead2")
	var font: FontFile = load("res://assets/ui/fonts/Jersey15-Regular.ttf")
	t.default_font = font
	t.default_font_size = 15
	for kind: String in ["Button", "TombolUtama"]:
		if kind == "TombolUtama":
			t.set_type_variation(kind, "Button")
		var main := kind == "TombolUtama"
		t.set_stylebox("normal", kind, _sb("tombol_utama" if main else "tombol_normal", 6, 9, 3))
		t.set_stylebox("hover", kind, _sb("tombol_utama" if main else "tombol_hover", 6, 9, 3))
		t.set_stylebox("pressed", kind, _sb("tombol_utama_tekan" if main else "tombol_tekan", 6, 9, 3))
		t.set_stylebox("hover_pressed", kind, _sb("tombol_tekan", 6, 9, 3))
		t.set_stylebox("disabled", kind, _sb("tombol_mati", 6, 9, 3))
		var focus := _sb("fokus", 6, 9, 3)
		focus.draw_center = false
		t.set_stylebox("focus", kind, focus)
		t.set_color("font_color", kind, cream)
		t.set_color("font_hover_color", kind, Color.WHITE)
		t.set_color("font_focus_color", kind, Color.WHITE)
		t.set_color("font_pressed_color", kind, Color("d6f58a"))
		t.set_color("font_hover_pressed_color", kind, Color("d6f58a"))
		t.set_color("font_disabled_color", kind, Color("6a7a7c"))
		t.set_constant("h_separation", kind, 6)
	t.set_color("font_color", "Label", cream)
	t.set_stylebox("panel", "PanelContainer", _sb("panel", 7, 10, 10))
	t.set_stylebox("normal", "LineEdit", _sb("slot", 5, 9, 5))
	t.set_stylebox("focus", "LineEdit", _sb("slot_pilih", 5, 9, 5))
	t.set_color("font_color", "LineEdit", cream)
	t.set_color("caret_color", "LineEdit", Color("a8dc6a"))
	var track := _sb("geser", 3, 0, 4)
	var fill := _sb("geser_isi", 3, 0, 4)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	for g: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(g, "HSlider", load(PANEL % "geser_knob"))
	for g: String in ["checked", "checked_mirrored"]:
		t.set_icon(g, "CheckButton", load(PANEL % "cek_on"))
	for g: String in ["unchecked", "unchecked_mirrored"]:
		t.set_icon(g, "CheckButton", load(PANEL % "cek_off"))
	for s: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		t.set_stylebox(s, "CheckButton", StyleBoxEmpty.new())
	for bar: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", bar, _sb("geser", 3, 3, 3))
		for g: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(g, bar, _sb("geser_isi", 3, 3, 3))
	_save(t, "res://assets/ui/tema.tres")


func _buses() -> void:
	# Disusun lewat AudioServer supaya formatnya selalu cocok dengan versi Godot.
	while AudioServer.bus_count > 1:
		AudioServer.remove_bus(1)
	for n: String in ["Music", "SFX", "Voice"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Master")
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)
	_save(AudioServer.generate_bus_layout(), "res://assets/audio/bus.tres")
