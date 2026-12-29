extends RefCounted
## Menulis scenes/enemies/<jenis>.tscn: badan, gambar, dan otak bersama. Yang membedakan tiap jenis ada di data/characters/ dan scripts/ai/kits/.
## Jalankan:  godot --headless --path . -s tools/godot/run.gd -- build_enemies

const STATES := ["patrol", "investigate", "alert", "chase", "attack", "recover", "return", "disabled", "lurk", "surround", "retreat", "call", "search"]


## jenis -> [skrip, kesehatan, satu arah, badan, batas fase, zirah (ringan, kuat), pengali terbuka, keluarga]
const BOSSES := {
	"brute": ["brute", 700.0, false, 24.0, [0.5], Vector2(0.34, 0.5), 1.75, "helix"],
	"motherspore": ["mother_spore", 860.0, true, 30.0, [0.66, 0.33], Vector2(0.9, 1.0), 1.7, "mutan"],
	"greenmaw": ["green_maw", 1500.0, true, 30.0, [0.65, 0.32], Vector2(0.8, 1.0), 1.7, "hibrida"],
	"saint": ["iron_saint", 1700.0, false, 27.0, [0.62, 0.3], Vector2(0.4, 0.6), 1.75, "helix"],
	"avatar": ["helix_avatar", 1300.0, true, 26.0, [0.66, 0.33], Vector2(0.5, 0.65), 1.6, "helix"],
	"mirror": ["abyss_mirror", 1350.0, false, 20.0, [0.6, 0.28], Vector2(0.8, 1.0), 1.6, "hibrida"],
	"lasthost": ["last_host", 2100.0, true, 34.0, [0.66, 0.33], Vector2(0.75, 0.9), 1.7, "mutan"],
}


func run(_args: PackedStringArray) -> void:
	var n := 0
	for id: String in BOSSES:
		_boss(id, BOSSES[id])
	for f in DirAccess.get_files_at("res://data/characters"):
		var id := f.get_basename()
		var size: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/out/%s.json" % id))
		_write(id, load("res://data/characters/" + f), Vector2(size.origin[0], size.origin[1]))
		n += 1
	print("%d adegan musuh" % n)


func _write(id: String, d: RobotData, origin: Vector2) -> void:
	var root := Robot.new()
	root.name = id.to_pascal_case()
	root.collision_layer = 4
	root.collision_mask = 1
	root.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	root.data = d
	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	_add(root, root, shadow)
	var spr := AnimatedSprite2D.new()
	spr.name = "Sprite"
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/robot.gdshader")
	if id == "lasthost":
		m.set_shader_parameter("rim", Color(0.86, 0.16, 0.26, 0.75))
	spr.material = m
	spr.sprite_frames = d.frames
	spr.animation = &"idle_s"
	spr.centered = false
	spr.offset = -origin
	_add(root, root, spr)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var c := CircleShape2D.new()
	c.radius = 9.0
	c.resource_local_to_scene = true
	shape.shape = c
	shape.position = Vector2(0, -4)
	_add(root, root, shape)
	var emote := Sprite2D.new()
	emote.name = "Emote"
	emote.visible = false
	_add(root, root, emote)
	var states := Node.new()
	states.name = "States"
	_add(root, root, states)
	for s: String in STATES:
		var st: Node = (load("res://scripts/ai/states/%s.gd" % s) as GDScript).new()
		st.name = s.capitalize()
		_add(root, states, st)
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "res://scenes/enemies/%s.tscn" % id)
	root.free()


func _boss(id: String, d: Array) -> void:
	var size: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/out/%s.json" % id))
	var root: Boss = (load("res://scripts/boss/%s.gd" % d[0]) as GDScript).new()
	root.name = id.to_pascal_case()
	root.kind = id
	root.base_hp = d[1]
	root.one_side = d[2]
	root.body = d[3]
	root.phase_at.assign(d[4])
	root.armor = d[5]
	root.open_factor = d[6]
	root.family = d[7]
	root.collision_layer = 4
	root.collision_mask = 1
	root.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	_add(root, root, shadow)
	var spr := AnimatedSprite2D.new()
	spr.name = "Sprite"
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/mirror.gdshader" if id == "mirror" else "res://shaders/robot.gdshader")
	spr.material = m
	spr.sprite_frames = load("res://assets/enemies/%s.tres" % id)
	spr.animation = &"idle_s"
	spr.centered = false
	spr.offset = -Vector2(size.origin[0], size.origin[1])
	_add(root, root, spr)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var c := CircleShape2D.new()
	c.radius = d[3]
	shape.shape = c
	shape.position = Vector2(0, -12 if id == "brute" else -8)
	_add(root, root, shape)
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "res://scenes/boss/%s.tscn" % id)
	root.free()


func _add(root: Node, parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = root
