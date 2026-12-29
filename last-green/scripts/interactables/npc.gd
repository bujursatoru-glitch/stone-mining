@tool
class_name Npc
extends Interactable
## Tokoh yang bisa diajak bicara. Dialognya dipilih dari daftar: baris pertama yang syaratnya terpenuhi.

@export var who := "mira":
	set(v):
		who = v
		_setup_sprite()
@export var anim := "idle"
@export_enum("s", "se", "e", "ne", "n", "nw", "w", "sw") var look := "s"
## Baris "syarat|id_dialog"; syarat boleh kosong.
@export var talks: PackedStringArray = []

var body: AnimatedSprite2D
var _mark: Sprite2D
var _t := 0.0


func _init() -> void:
	human_only = true
	prompt = "ui.bicara"
	rank = 1.0
	reach = 18.0


func _ready() -> void:
	_setup_sprite()
	super()
	if Engine.is_editor_hint():
		return
	var solid := StaticBody2D.new()
	var c := CollisionShape2D.new()
	var s := CircleShape2D.new()
	s.radius = 7.0
	c.shape = s
	solid.add_child(c)
	add_child(solid)
	var sh := Sprite2D.new()
	sh.texture = Fx.FRAMES.get_frame_texture("shadow_m", 0)
	sh.show_behind_parent = true
	add_child(sh)
	move_child(sh, 0)
	_mark = Sprite2D.new()
	_mark.texture = Fx.FRAMES.get_frame_texture("em_misi", 0)
	_mark.position = Vector2(0, -62)
	add_child(_mark)
	refresh()


func _setup_sprite() -> void:
	if not is_inside_tree():
		return
	if body == null:
		body = AnimatedSprite2D.new()
		body.centered = false
		body.offset = Vector2(-48, -62)
		add_child(body, false, Node.INTERNAL_MODE_FRONT)
	var f := "res://assets/characters/%s.tres" % who
	if ResourceLoader.exists(f):
		body.sprite_frames = load(f)
		_play()


func _play() -> void:
	var full := "%s_%s" % [anim, look]
	if body.sprite_frames.has_animation(full):
		body.play(full)
	else:
		body.play("idle_s")


func current_talk() -> String:
	for row in talks:
		var p := row.split("|")
		if p.size() == 2 and (p[0] == "" or Game.test(p[0])):
			return p[1]
	return ""


func refresh() -> void:
	if not is_inside_tree():
		return
	super()
	if _mark:
		var t := current_talk()
		_mark.visible = t != "" and not Game.flags.get("bicara", {}).has(t)
	var shape_on := visible
	for c in get_children():
		if c is StaticBody2D:
			(c.get_child(0) as CollisionShape2D).set_deferred("disabled", not shape_on)


func is_done() -> bool:
	return false


func can_interact() -> bool:
	return super() and current_talk() != ""


func label_point() -> Vector2:
	return global_position + Vector2(0, -56)


func interact(player: Player) -> void:
	var to := player.global_position - global_position
	var i := posmod(roundi((PI / 2.0 - to.angle()) / (PI / 4.0)), 8)
	body.play("idle_%s" % Player.DIRS[i])
	Router.world.talk(current_talk())
	await Events.dialogue_finished
	refresh()
	_play()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _mark == null:
		return
	_t += delta
	_mark.position.y = -62.0 + roundf(sin(_t * 3.0) * 2.0)
