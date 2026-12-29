class_name EncounterDirector
extends Node
## Pengatur ketegangan. Mengirim pemburu dari luar layar bila keadaan terlalu lama tenang, dan memberi jeda aman setelah pertarungan besar.
## Tidak pernah memunculkan musuh di dekat pemain, di dalam rumah aman, atau saat dialog dan bos.

const LULL := 45.0
const CALM := 95.0  ## detik tenang sebelum kiriman pertama (dibagi tekanan kesulitan)

var lull := 30.0
var calm := 0.0
var sent := 0  ## kiriman di area ini
var _fight := 0.0
var _again := 0.0  ## gelombang kedua menyusul setelah sekian detik


func bind(_level: Level) -> void:
	lull = 30.0
	calm = 0.0
	sent = 0
	_fight = 0.0
	_again = 0.0


func tick(delta: float) -> void:
	var w := Router.world
	if w == null or w.level == null or w.boss or w.level.hunters.is_empty() or Game.flag("keputusan"):
		return
	var hot := w.robots.threat()
	if _again > 0.0:
		_again -= delta
		if _again <= 0.0 and w.robots.hunters() <= 2 and Game.health > 35.0:
			send()
	if hot >= 1.0:
		_fight += delta
		calm = 0.0
		return
	if _fight > 6.0:
		lull = LULL + minf(_fight, 30.0)
	_fight = 0.0
	if lull > 0.0:
		lull -= delta
		return
	calm += delta * urge()
	var pressure := Game.pressure()
	if pressure > 0.0 and calm > CALM / pressure and sent < 1 + Game.difficulty and (w.level.hunter_flag == "" or Game.test(w.level.hunter_flag)):
		if send():
			calm = 0.0
			sent += 1
			if Game.difficulty >= Game.Difficulty.NIGHTMARE and w.level.night > 0.5:
				_again = randf_range(14.0, 22.0)  # malam di kesulitan tinggi: gelombang kedua


## Seberapa cepat ketegangan menumpuk: suara, malam, dan ABYSS yang gelisah mempercepat; pemain yang sekarat diberi waktu.
func urge() -> float:
	var k := 1.0 + Game.noise * 1.5
	if Router.world.level.night > 0.5:
		k *= 1.35
	if Game.stage() >= 2:
		k *= 1.25
	if Game.health < 35.0:
		k *= 0.5
	return k


## Mengirim satu rombongan kecil. Kembalikan false bila tidak ada tempat muncul yang adil.
func send() -> bool:
	var w := Router.world
	var at := spot(w.player.global_position)
	if not at.is_finite():
		return false
	var pack: String = w.level.hunters[randi() % w.level.hunters.size()]
	var i := 0
	for kind in pack.split("+"):
		var r := w.robots.summon(kind, at + Vector2(18.0 * i, 10.0 * (i % 2)), "bala:%d:%d" % [Time.get_ticks_msec(), i])
		if r:
			# Mereka mendatangi suara terakhir pemain, bukan tahu tempat persisnya.
			r.senses.awareness = 0.4
			r.change("investigate", {"at": w.player.global_position + Vector2.from_angle(randf() * TAU) * 60.0, "heard": true})
		i += 1
	Sound.play("lolong" if RobotManager.family(pack.split("+")[0]) != "helix" else "sirene", -5.0)
	Events.toast.emit(tr("ui.pemburu"), &"i_petir")
	return true


## Titik bebas 420-560 piksel dari pemain, di dalam area, dan punya jalan ke pemain.
func spot(at: Vector2) -> Vector2:
	var w := Router.world
	var box := w.level.bounds().grow(-40.0)
	for i in 24:
		var p := at + Vector2.from_angle(randf() * TAU) * randf_range(420.0, 560.0)
		if box.has_point(p) and w.level.grid.is_free(p):
			var path := w.level.grid.path(p, at)
			if path.size() > 1 and path[path.size() - 1].distance_to(at) < 40.0:
				return p
	return Vector2.INF
