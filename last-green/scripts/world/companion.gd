class_name Companion
extends Node2D
## Teman perjalanan. Mengikuti pemain lewat peta jalan, sesekali membantu, dan mengobrol. Tidak bisa mati di luar cerita.
## Mira: membalut luka saat pemain sekarat. Raka dan Pak Jaya: menghantam musuh yang mendekat sampai limbung.

const WALK := 84.0
const RUN := 150.0

var who := "mira"
var velocity := Vector2.ZERO
var _sprite: AnimatedSprite2D
var _say: Label
var _route := PackedVector2Array()
var _again := 0.0
var _help := 6.0
var _talk := 14.0
var _hold := 0.0
var _facing := 0
var _line := 0


## Siapa yang sedang ikut menurut cerita; kosong bila sendirian.
static func current() -> String:
	if Game.flag("raka_ikut"):
		return "raka"
	if Game.flag("jaya_ikut"):
		return "jaya"
	return "mira" if Game.flag("mira_ikut") else ""


func _ready() -> void:
	var sh := Sprite2D.new()
	sh.texture = Fx.FRAMES.get_frame_texture("shadow_m", 0)
	add_child(sh)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://assets/characters/%s.tres" % who)
	_sprite.centered = false
	_sprite.offset = Vector2(-48, -62)
	add_child(_sprite)
	_say = UiKit.outlined(UiKit.label("", 10, UiKit.CREAM, true), 4)
	_say.custom_minimum_size = Vector2(150, 0)
	_say.position = Vector2(-75, -92)
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_say.z_index = 20
	_say.modulate.a = 0.0
	add_child(_say)
	_play("idle")


func _physics_process(delta: float) -> void:
	var w := Router.world
	if w == null or w.player == null:
		return
	_again -= delta
	_help -= delta
	_hold -= delta
	_talk -= delta
	var p := w.player
	var gap := p.global_position.distance_to(global_position)
	if _hold > 0.0:
		velocity = Vector2.ZERO
		return
	if gap > 620.0:  # tertinggal jauh: menyusul dari luar layar
		var spot := w.level.grid._grid.get_point_position(w.level.grid.nearest_free(p.global_position - p.dir_vector() * 40.0))
		global_position = spot
		_route.clear()
	if _help <= 0.0 and Game.health > 0.0 and _assist():
		return
	if _talk <= 0.0:
		_talk = randf_range(34.0, 55.0)
		if not w.in_danger():
			_line = _line % 5 + 1
			say("kawan.%s.%d" % [who, _line])
	if gap > 58.0 or (velocity != Vector2.ZERO and gap > 40.0):
		if _again <= 0.0:
			_again = 0.35
			_route = w.level.grid.path(global_position, p.global_position)
		while _route.size() > 1 and global_position.distance_to(_route[0]) < 8.0:
			_route.remove_at(0)
		var aim := _route[0] if _route.size() > 1 else p.global_position
		var speed := RUN if gap > 120.0 else WALK
		velocity = (aim - global_position).normalized() * speed
		global_position += velocity * delta
		_facing = posmod(roundi((PI / 2.0 - velocity.angle()) / (PI / 4.0)), 8)
		_play("walk", speed / WALK)
	else:
		velocity = Vector2.ZERO
		_play("idle")


## Terkena amukan ABYSS saat Sam kehilangan kendali. Tidak mati, tetapi tidak akan lupa.
func struck(from: Vector2) -> void:
	_hold = 2.4
	_help = 60.0
	global_position += (global_position - from).normalized() * 16.0
	_play("defeat" if _sprite.sprite_frames.has_animation("defeat_s") else "hurt")
	Fx.spawn("hit", global_position + Vector2(0, -18))
	Sound.play("pemain_kena")
	say("kawan.%s.dilukai" % who)


func _assist() -> bool:
	var p := Router.world.player
	if who == "mira":
		if Game.health < 38.0 and global_position.distance_to(p.global_position) < 90.0:
			_help = 75.0
			_hold = 0.7
			_play("interact")
			Game.health = minf(Game.health + 22.0, Game.HP_MAX)
			Events.stats_changed.emit()
			Fx.spawn("heal" if Fx.FRAMES.has_animation("heal") else "glint", p.global_position + Vector2(0, -24))
			Sound.play("pulih", -4.0)
			say("kawan.mira.tolong")
			return true
		return false
	for r: Robot in Router.world.robots.active.values():
		if not r.dead and r.hunting() and r.is_targetable() and r.global_position.distance_to(global_position) < 74.0:
			_help = 9.0
			_hold = 0.5
			_facing = posmod(roundi((PI / 2.0 - (r.global_position - global_position).angle()) / (PI / 4.0)), 8)
			_play("brace")
			r.take_hit({"damage": 12.0, "stun": 0.55, "from": global_position, "knockback": 150.0, "heavy": true})
			Sound.play_at("ayun_kuat", global_position)
			if randf() < 0.5:
				say("kawan.%s.tolong" % who)
			return true
	return false


func say(key: String) -> void:
	_say.text = UiKit.fill_name(tr(key))
	_say.reset_size()
	_say.position = Vector2(-75, -70 - _say.get_combined_minimum_size().y)
	var t := create_tween()
	t.tween_property(_say, "modulate:a", 1.0, 0.2)
	t.tween_interval(3.4)
	t.tween_property(_say, "modulate:a", 0.0, 0.5)


func _play(anim: String, speed := 1.0) -> void:
	var full := "%s_%s" % [anim, Player.DIRS[_facing]]
	if not _sprite.sprite_frames.has_animation(full):
		full = "%s_s" % anim if _sprite.sprite_frames.has_animation(anim + "_s") else "idle_s"
	_sprite.speed_scale = speed
	if _sprite.animation != full or not _sprite.is_playing():
		_sprite.play(full)
