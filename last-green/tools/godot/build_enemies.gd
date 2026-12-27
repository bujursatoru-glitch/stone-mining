extends RefCounted
## Menulis scenes/enemies/<jenis>.tscn: badan, gambar, dan otak bersama. Yang membedakan tiap jenis ada di data/characters/ dan scripts/ai/kits/.
## Jalankan:  godot --headless --path . -s tools/godot/run.gd -- build_enemies

const STATES := ["patrol", "investigate", "alert", "chase", "attack", "recover", "return", "disabled", "lurk"]


func run(_args: PackedStringArray) -> void:
	var n := 0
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


func _add(root: Node, parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = root
