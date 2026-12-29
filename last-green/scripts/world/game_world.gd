class_name GameWorld
extends Node
## Wadah dunia yang sedang dimainkan: memuat area, menaruh pemain, mengatur robot, peluru, dan tingkat ancaman.

const LEVEL := "res://scenes/world/levels/%s.tscn"
const PLAYER := preload("res://scenes/player/player.tscn")

var level: Level
var player: Player
var robots: RobotManager
var director := EncounterDirector.new()
var fog := FogMap.new()
var camera: GameCamera
var boss: Node2D
var companion: Companion
var safe_spot := Vector2.INF  ## bila terisi, simpanan memakai titik ini, bukan posisi pemain
var _shots: Array[Projectile] = []
var _tick := 0.0
var _drop_n := 0
var scent: Array[Vector2] = []  ## jejak langkah pemain, yang terbaru di belakang

@onready var viewport: SubViewport = %World
@onready var ui: GameUI = %UI


func _ready() -> void:
	Router.world = self
	robots = RobotManager.new()
	add_child(robots)
	add_child(director)
	add_child(FrameGuard.new())
	var grade := Grade.new()
	grade.bind(viewport.get_parent() as CanvasItem)
	add_child(grade)
	viewport.add_child(Fx.new())
	viewport.add_child(Drift.new())
	viewport.add_child(Weather.new())
	camera = GameCamera.new()
	viewport.add_child(camera)
	camera.make_current()
	get_viewport().size_changed.connect(_fit)
	Events.robot_destroyed.connect(func(_k: StringName, _a: Vector2) -> void:
		for id: String in robots.active:
			var r: Robot = robots.active[id]
			if r.dead:
				robots.mark_dead(r))
	Events.flag_changed.connect(func(f: StringName, _v: Variant) -> void:
		if f in [&"mira_ikut", &"raka_ikut", &"jaya_ikut"]:
			_bring_friend.call_deferred())
	load_level(Game.level_id, Game.marker)
	_resume.call_deferred()
	Game.running = true


func _fit() -> void:
	if level:
		await get_tree().process_frame
		camera.set_bounds(level.bounds(), Vector2(viewport.size))


func load_level(id: String, marker: String) -> void:
	var t0 := Time.get_ticks_msec()
	if player:
		player.get_parent().remove_child(player)
	if level:
		level.queue_free()
		viewport.remove_child(level)
	_shots.clear()
	scent.clear()
	boss = null
	Game.level_id = id
	Game.marker = marker
	level = (load(LEVEL % id) as PackedScene).instantiate()
	if player == null:
		player = PLAYER.instantiate()
	var at := Game.position
	viewport.add_child(level)
	viewport.move_child(level, 0)
	if not at.is_finite():
		at = level.marker(marker)
		Game.facing = int(level.markers.get_node(marker).get_meta("arah", 0)) if level.has_marker(marker) else 0
	player.position = at
	player.facing = Game.facing
	player.velocity = Vector2.ZERO
	level.objects.add_child(player)
	if player.state:
		player.change("idle")
	player.target = null
	camera.target = player
	camera.focus_weight = 0.0
	camera.set_bounds(level.bounds(), Vector2(viewport.size))
	camera.snap()
	camera.reset_smoothing()
	_bring_friend()
	robots.bind(level)
	director.bind(level)
	fog.bind(level)
	fog.reveal(at)
	_restore_drops()
	Sound.music(level.song(), level.combat_music)
	Sound.ambience(level.ambience)
	Events.threat_changed.emit(0.0)
	Events.interact_target_changed.emit(null)
	Events.level_ready.emit(level)
	PerfView.load_ms = Time.get_ticks_msec() - t0


func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or player == null:
		return
	_tick = 0.2
	fog.reveal(player.global_position)
	if scent.is_empty() or scent[-1].distance_to(player.global_position) > 34.0:
		scent.append(player.global_position)
		if scent.size() > (26 if Weather.now() == Weather.Kind.CLEAR else 12):  # hujan menghapus jejak lebih cepat
			scent.pop_front()
	director.tick(0.2)
	Events.threat_changed.emit(1.0 if boss else robots.threat())


## Teman seperjalanan muncul bersama pemain di tiap area.
func _bring_friend() -> void:
	if is_instance_valid(companion):
		companion.queue_free()
	companion = null
	var who := Companion.current()
	if who == "" or level == null:
		return
	companion = Companion.new()
	companion.who = who
	companion.position = level.grid._grid.get_point_position(level.grid.nearest_free(player.position + Vector2(26, 8)))
	level.objects.add_child(companion)


## Titik-titik jejak setelah tempat tertentu; dipakai mutan untuk mengendus.
func scent_after(at: Vector2, n: int) -> Array[Vector2]:
	var best := -1
	var best_d := 90.0
	for i in scent.size():
		if scent[i].distance_to(at) < best_d:
			best_d = scent[i].distance_to(at)
			best = i
	var out: Array[Vector2] = []
	if best >= 0:
		for i in range(best + 1, mini(best + 1 + n * 2, scent.size()), 2):
			out.append(scent[i])
	return out


func in_danger() -> bool:
	return boss != null or robots.threat() >= 1.0


## Meneruskan dialog atau layar tamat yang terputus karena aplikasi ditutup.
func _resume() -> void:
	if Game.talk.size() == 2:
		var row := Game.talk
		Game.talk = []
		ui.start_dialogue(row[0], row[1])
	elif Game.flag("tamat") and not Game.flag("akhir_dilihat"):
		ui.open(&"ending")


func talk(id: String) -> void:
	ui.start_dialogue(id)


# ---------------------------------------------------------------- barang jatuh
func drop_item(id: StringName, amount: int, at: Vector2) -> void:
	_drop_n += 1
	var uid := "jatuh:%s:%d:%d" % [Game.level_id, Time.get_ticks_msec(), _drop_n]
	var goal := at + Vector2.from_angle(randf() * TAU) * randf_range(10, 24)
	if not level.grid.is_free(goal):
		goal = at
	Game.world[uid] = {"id": String(id), "n": amount, "x": goal.x, "y": goal.y}
	_place_drop(uid, at, goal)


func _restore_drops() -> void:
	for uid: String in Game.world:
		if uid.begins_with("jatuh:%s:" % Game.level_id):
			var d: Dictionary = Game.world[uid]
			_place_drop(uid, Vector2(d.x, d.y), Vector2(d.x, d.y))


func _place_drop(uid: String, from: Vector2, to: Vector2) -> void:
	var d: Dictionary = Game.world[uid]
	var p := Pickup.new()
	p.item = StringName(str(d.id))
	p.amount = int(d.n)
	p.uid = uid
	p.position = from
	level.objects.add_child(p)
	if from != to:
		p.create_tween().tween_property(p, "position", to, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- peluru & umpan
func shoot(from: Vector2, dir: Vector2, speed: float, damage: float, source: Node) -> void:
	for s in _shots:
		if not s.live:
			s.fire(from, dir, speed, damage, source)
			return
	var n := Projectile.new()
	level.objects.add_child(n)
	_shots.append(n)
	n.fire(from, dir, speed, damage, source)


func spawn_decoy(from: Vector2, dir: Vector2, d: ItemData) -> void:
	var n := Decoy.new()
	level.objects.add_child(n)
	n.setup(from, dir, d)


func spawn_flare(from: Vector2, dir: Vector2, d: ItemData) -> void:
	var n := Flare.new()
	level.objects.add_child(n)
	n.setup(from, dir, d)


# ---------------------------------------------------------------- penunjuk tujuan
## Titik tujuan misi di area ini: penanda langsung, atau pintu yang mengarah ke areanya.
func goal_point() -> Vector2:
	var s := Game.quests.step(Game.quests.tracked)
	if s.is_empty() or not s.has("at") or level == null:
		return Vector2.INF
	return point_for(str(s.at[0]), str(s.at[1]))


func point_for(where: String, mark: String) -> Vector2:
	if where == level.level_id:
		return level.marker(mark) if level.has_marker(mark) else Vector2.INF
	# Pintu pertama pada rute terpendek ke area tujuan, dihitung dari peta sambungan antar area.
	var next := WorldMap.next_step(level.level_id, where)
	for d: Doorway in level.find_children("*", "Doorway", true, false):
		if d.to_level == next:
			return d.global_position
	return Vector2.INF
