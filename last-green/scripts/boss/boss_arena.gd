class_name BossArena
extends Area2D
## Arena bos: mengunci gerbang, memutar perkenalan singkat (bisa dilewati setelah pertama kali), lalu membereskan semuanya.

const BOSS := preload("res://scenes/boss/brute.tscn")

@export var size := Vector2(600, 380)
@export var condition := "gerbang_terbuka&!b07_kalah"
@export var win_flag: StringName = &"b07_kalah"
@export var boss_at := Vector2.ZERO
@export var gate_at := Vector2.ZERO

var boss: Brute
var _gate: Prop
var _running := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = size
	c.shape = s
	add_child(c)
	body_entered.connect(func(_b: Node2D) -> void: _begin.call_deferred())
	Events.boss_ended.connect(_on_end)
	if not Game.flag(String(win_flag)):
		boss = BOSS.instantiate()
		boss.arena = Rect2(global_position - size / 2.0, size)
		boss.position = global_position + boss_at
		get_parent().get_node("Objects").add_child.call_deferred(boss)


func _begin() -> void:
	if _running or not Game.test(condition) or boss == null:
		return
	_running = true
	var w := Router.world
	var first := not Game.flag("b07_bertemu")
	w.boss = boss
	# Simpanan ditaruh di luar gerbang, jadi pemain yang kalah bebas menyiapkan bekal dulu.
	w.safe_spot = w.level.marker("gerbang")
	SaveGame.request_autosave()
	_gate = Prop.new()
	_gate.position = global_position + gate_at
	get_parent().get_node("Objects").add_child(_gate)
	_gate.id = "gerbang"
	Sound.play("bos_hentak", -6.0)
	Sound.music("")
	w.camera.focus = boss.global_position + Vector2(0, -30)
	w.player.control = false
	w.player.velocity = Vector2.ZERO
	create_tween().tween_property(w.camera, "focus_weight", 1.0, 0.5)
	await get_tree().create_timer(0.9 if first else 0.35, false).timeout
	boss.wake()
	await get_tree().create_timer(1.3 if first else 0.6, false).timeout
	if first:
		w.talk("bos_mulai")
		await Events.dialogue_finished
		Game.set_flag(&"b07_bertemu")
	Sound.music("musik_bos")
	create_tween().tween_property(w.camera, "focus_weight", 0.0, 0.4)
	w.player.control = true
	boss.start()


func _on_end(victory: bool) -> void:
	if not is_inside_tree():
		return
	if not victory:
		return
	var w := Router.world
	for id: String in w.robots.active.keys():
		var r: Robot = w.robots.active[id]
		if id.begins_with("bala:") and not r.dead:
			r.change("disabled", {"destroyed": true})
	await get_tree().create_timer(0.8, false).timeout
	w.boss = null
	w.safe_spot = Vector2.INF
	Sound.play("misi_selesai")
	Sound.music("musik_eksplorasi")
	if _gate:
		Fx.spawn("dust", _gate.global_position)
		_gate.queue_free()
	Game.set_flag(win_flag)
	w.drop_item(&"inti_daya", 1, boss.global_position + Vector2(0, 26))
	w.drop_item(&"besi", 3, boss.global_position)
	w.drop_item(&"kabel", 2, boss.global_position)
