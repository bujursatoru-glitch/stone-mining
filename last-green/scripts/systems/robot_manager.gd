class_name RobotManager
extends Node
## Memunculkan robot di sekitar pemain dan mengembalikannya ke kolam saat jauh, sehingga hanya sedikit yang aktif.

const SCENE := "res://scenes/enemies/%s.tscn"
const NEAR := 560.0
const FAR := 760.0
const SAFE_ENTRY := 150.0  ## saat baru masuk area, musuh tidak boleh berdiri sedekat ini
const UNSEEN := 400.0  ## setelah itu musuh hanya muncul di luar layar
const ATTACKERS := [1, 2, 3, 3]  ## berapa musuh boleh menyerang bersamaan, menurut kesulitan

var active: Dictionary = {}  ## uid -> Robot
var _spawns: Array[RobotSpawn] = []
var _pool: Dictionary = {}
var _parent: Node2D
var _tick := 0.0
var _fresh := true


func bind(level: Level) -> void:
	active.clear()
	_pool.clear()
	_spawns.clear()
	_parent = level.objects
	for s: RobotSpawn in level.find_children("*", "RobotSpawn", true, false):
		if s.min_difficulty <= Game.difficulty:
			_spawns.append(s)
	_tick = 0.0
	_fresh = true
	update()
	_fresh = false


func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.35
		update()


static func family(kind: String) -> String:
	return (load("res://data/characters/%s.tres" % kind) as RobotData).family


## Setelah HELIX dihentikan atau dijaga Ibu, mesin-mesinnya tidak memburu lagi.
func _silent(kind: String) -> bool:
	return Game.flag("keputusan") and family(kind) == "helix"


func _uid(s: RobotSpawn) -> String:
	return "robot:%s:%s" % [Game.level_id, s.name]


func update() -> void:
	if Router.world == null or Router.world.player == null or not is_instance_valid(_parent):
		return
	var at := Router.world.player.global_position
	for s in _spawns:
		var id := _uid(s)
		var d := s.global_position.distance_to(at)
		if active.has(id):
			var r: Robot = active[id]
			if d > FAR and not r.hunting() and not r.near_player(FAR * 0.75):
				release(r, false)
		elif d < NEAR and not _silent(s.kind) and not Game.world.has(id) and (s.condition == "" or Game.test(s.condition)):
			var from := _entry_point(s, at)
			if from.is_finite():
				var r := _take(s.kind)
				active[id] = r
				r.deploy(from, s.route, id)
				r.home = s.global_position


## Tempat muncul yang adil: jauh dari pemain saat masuk area, dan di luar layar sesudahnya. INF = tunda dulu.
func _entry_point(s: RobotSpawn, player_at: Vector2) -> Vector2:
	var need := SAFE_ENTRY if _fresh else UNSEEN
	if s.still:  # penjaga tetap (sarang, menara) boleh terlihat sejak awal
		need = 60.0
	var best := Vector2.INF
	var best_d := need
	for q: Vector2 in [Vector2.ZERO] + Array(s.route):
		var p := s.global_position + q
		var d := p.distance_to(player_at)
		if d > best_d:
			best_d = d
			best = p
			if q == Vector2.ZERO:
				break
	return best


func attacking() -> int:
	var n := 0
	for r: Robot in active.values():
		if r.state_name() == "attack":
			n += 1
	return n


## Giliran menyerang: mencegah pemain dikeroyok dari segala arah tanpa sempat bereaksi.
func may_attack(r: Robot) -> bool:
	return r.data.elite or attacking() < ATTACKERS[clampi(Game.difficulty, 0, 3)]


## Musuh yang sedang memburu, terurut tetap supaya pembagian tempatnya tidak berganti-ganti.
func pack() -> Array[Robot]:
	var out: Array[Robot] = []
	for id: String in active:
		var r: Robot = active[id]
		if not r.dead and r.hunting():
			out.append(r)
	out.sort_custom(func(a: Robot, b: Robot) -> bool: return a.get_instance_id() < b.get_instance_id())
	return out


func hunters() -> int:
	return pack().size()


## Sudut tempat musuh ini berdiri saat mengepung: pertama di depan pemain, lalu kiri dan kanan, lalu memotong jalan mundur.
func slot(r: Robot) -> float:
	var list := pack()
	var p := Router.world.player
	var front := p.dir_vector().angle()
	var at := list.find(r)
	return front + [0.35, 1.75, -1.75, PI, 2.5, -2.5][maxi(at, 0) % 6]


## Arah pencarian yang berbeda untuk tiap musuh.
func search_turn(r: Robot) -> int:
	var n := 0
	for id: String in active:
		var o: Robot = active[id]
		if o != r and o.state_name() == "search":
			n += 1
	return [0, 1, -1, 2, -2][n % 5]


func idle_near(r: Robot, reach: float) -> int:
	var n := 0
	for id: String in active:
		var o: Robot = active[id]
		if _can_rally(o, r, reach):
			n += 1
	return n


func _can_rally(o: Robot, r: Robot, reach: float) -> bool:
	return o != r and not o.dead and not o.hunting() and o.state_name() in ["patrol", "investigate", "return", "search"] and (o.data.family == r.data.family or o.data.family == "hibrida") and o.data.patrol_speed > 0.0 and o.global_position.distance_to(r.global_position) < reach


## Panggilan sampai: paling banyak dua kawan mendatangi tempat pemain terakhir terlihat.
func rally(r: Robot, reach: float) -> void:
	var n := 0
	for id: String in active:
		var o: Robot = active[id]
		if n < 2 and _can_rally(o, r, reach):
			n += 1
			o.senses.last_seen = r.senses.last_seen
			o.senses.awareness = maxf(o.senses.awareness, 0.7)
			o.change("investigate", {"at": r.senses.last_seen, "heard": true})


func _take(kind: String) -> Robot:
	var free: Array = _pool.get_or_add(kind, [])
	if not free.is_empty():
		return free.pop_back()
	var r: Robot = (load(SCENE % kind) as PackedScene).instantiate()
	r.name = kind.to_pascal_case()
	_parent.add_child(r)
	return r


## Dipanggil juga untuk memanggil bala bantuan bos.
func summon(kind: String, at: Vector2, id: String) -> Robot:
	var r := _take(kind)
	active[id] = r
	r.deploy(at, PackedVector2Array(), id)
	r.senses.awareness = 1.0
	r.senses.last_seen = r.prey().global_position
	r.senses.since_seen = 0.0
	r.change("alert")
	return r


func release(r: Robot, killed := true) -> void:
	active.erase(r.uid)
	if killed:
		mark_dead(r)
	r.retire()
	_pool.get_or_add(String(r.data.id), []).append(r)


## Robot yang hancur langsung dicatat, walau bangkainya masih terlihat.
func mark_dead(r: Robot) -> void:
	if r.uid.begins_with("bala:"):
		return
	var permanent := false
	for s in _spawns:
		if _uid(s) == r.uid:
			permanent = s.permanent
	Game.world[r.uid] = {"tamat": true} if permanent else {"mati": Game.day}


func threat() -> float:
	var t := 0.0
	for id: String in active:
		t = maxf(t, (active[id] as Robot).threat())
	return t
