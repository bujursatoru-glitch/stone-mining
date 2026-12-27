class_name MotherSpore
extends Boss
## MOTHER SPORE, tumbuh di peron metro yang terendam. Tudungnya menutup dan kebal selama udara penuh spora.
## Nyalakan ketiga pompa untuk menyedot udaranya: tudungnya terbuka beberapa detik. Lalu pompa macet lagi.

var _fog := 0.0
var _clock := 0.0


func setup() -> void:
	_shader("off", 0.0)


func _asleep() -> void:
	play("crouch", 0.6)


func rest() -> String:
	return "wait"


func guard() -> float:
	return 0.12


func start() -> void:
	super()
	Events.boss_switch.connect(_on_pump)
	reset_pumps()
	Events.toast.emit(tr("ui.nyalakan_pompa"), &"i_spora")


func pumps() -> Array[Node]:
	return get_tree().get_nodes_in_group("saklar_bos")


func reset_pumps() -> void:
	for p: ArenaSwitch in pumps():
		p.reset()


func _on_pump() -> void:
	if dead:
		return
	var on := pumps().filter(func(p: ArenaSwitch) -> bool: return p.on).size()
	Events.toast.emit("%s %d/%d" % [tr("ui.pompa"), on, pumps().size()], &"i_air")
	if on >= pumps().size():
		for c in get_tree().get_nodes_in_group("awan_spora"):
			c.queue_free()
		run("stun", {"time": [10.0, 8.0, 7.0, 6.5][Game.difficulty]})


## Pompa macet lagi begitu celahnya tertutup, apa pun sebabnya (waktunya habis atau fase berganti di tengahnya).
func run(id: String, arg: Dictionary = {}) -> void:
	var closing := pattern_name == "stun" and id != "stun"
	super(id, arg)
	if closing:
		reset_pumps()


func turns() -> Array:
	match phase:
		1: return ["pods", "spikes", "pods", "brood"]
		2: return ["pods", "mist", "spikes", "brood", "pods"]
	return ["spikes", "pods", "mist", "pods", "spikes", "brood"]


func brood() -> Array[String]:
	return ["sporeling", "sporeling"] as Array[String] if phase < 3 else ["sporeling", "sporeling", "stalker"] as Array[String]


func ambient(delta: float) -> void:
	if exposed:
		return
	play_closed()
	# Udara di arena sendiri sudah beracun; masker membuatnya jauh lebih pelan.
	Game.exposure = minf(Game.exposure + (3.4 + phase) * delta * (0.4 if Game.flag("punya_masker") else 1.0), 100.0)


func play_closed() -> void:
	if pattern_name == "wait":
		play("crouch")

