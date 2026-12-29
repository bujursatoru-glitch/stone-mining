class_name BossArena
extends Area2D
## Arena bos: mengunci gerbang, memutar perkenalan singkat (hanya pertama kali), lalu membereskan semuanya.

@export var boss_kind := "brute"
@export var size := Vector2(600, 380)
@export var condition := "gerbang_terbuka&!b07_kalah"
@export var win_flag: StringName = &"b07_kalah"
@export var met_flag: StringName = &"b07_bertemu"
@export var intro := "bos_mulai"
@export var music := "musik_bos"
@export var boss_at := Vector2.ZERO
@export var gate_at := Vector2.ZERO
@export var gate_prop := "gerbang"
## Penanda tempat pemain mulai lagi bila kalah (di luar arena).
@export var retry_mark := "gerbang"
@export var drops: Dictionary[String, int] = {"inti_daya": 1, "besi": 3, "kabel": 2}

var boss: Boss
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
	Events.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _recheck.call_deferred())
	if not Game.flag(String(win_flag)):
		boss = (load("res://scenes/boss/%s.tscn" % boss_kind) as PackedScene).instantiate()
		boss.arena = Rect2(global_position - size / 2.0, size)
		boss.position = global_position + boss_at
		get_parent().get_node("Objects").add_child.call_deferred(boss)


## Syaratnya bisa terpenuhi ketika pemain sudah berdiri di dalam arena.
func _recheck() -> void:
	if not _running and is_inside_tree() and has_overlapping_bodies():
		_begin()


func _begin() -> void:
	if _running or not Game.test(condition) or boss == null or not boss.is_inside_tree():
		return
	if not AreaTrigger.really_inside(self, size):
		return
	_running = true
	var w := Router.world
	var first := not Game.flag(String(met_flag))
	w.boss = boss
	# Simpanan ditaruh di luar gerbang, jadi pemain yang kalah bebas menyiapkan bekal dulu.
	w.safe_spot = w.level.marker(retry_mark)
	Game.set_flag(met_flag)  # sebelum menyimpan, supaya perkenalannya tidak terulang setelah kalah
	SaveGame.request_autosave()
	if gate_prop != "":
		_gate = Prop.new()
		_gate.position = global_position + gate_at
		get_parent().get_node("Objects").add_child(_gate)
		_gate.id = gate_prop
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
		if intro != "":
			w.talk(intro)
			await Events.dialogue_finished
	Sound.music(music)
	create_tween().tween_property(w.camera, "focus_weight", 0.0, 0.4)
	w.player.control = true
	boss.start()


func _on_end(victory: bool) -> void:
	if not is_inside_tree() or not victory or not _running:
		return
	var w := Router.world
	for id: String in w.robots.active.keys():
		var r: Robot = w.robots.active[id]
		if id.begins_with("bala:") and not r.dead:
			r.change("disabled", {"destroyed": true})
	await get_tree().create_timer(0.8, false).timeout
	if not is_inside_tree():
		return
	for c in get_tree().get_nodes_in_group("awan_spora"):  # sisa pecahan pengikutnya
		c.queue_free()
	w.boss = null
	w.safe_spot = Vector2.INF
	Sound.play("misi_selesai")
	Sound.music(w.level.song(), w.level.combat_music)
	if _gate:
		Fx.spawn("dust", _gate.global_position)
		_gate.queue_free()
	for id: String in drops:
		w.drop_item(StringName(id), drops[id], boss.in_arena(boss.global_position + Vector2(0, boss.body + 10.0), 20.0))
	Game.set_flag(win_flag)
	if w.level.has_method("refresh_light"):
		w.level.refresh_light(true)
