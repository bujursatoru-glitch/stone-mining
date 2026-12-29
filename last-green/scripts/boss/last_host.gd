class_name LastHost
extends Boss
## THE LAST HOST: inang pertama ABYSS, yang menunggu Sam di bilik reaktor. Akarnya menempel pada kapsul-kapsul ABYSS yang memberinya makan.
## Babak 1: putuskan kapsul. Babak 2: wujud ABYSS melukainya penuh, tetapi berada di dekatnya mempercepat Instability.
## Babak 3: ia mulai mengenali Sam. Kembali ke wujud manusia di dekatnya membuatnya berhenti dan terbuka.

const SEE := 96.0

var pods: Array[Anchor] = []
var _again := 0.0
var _seen := 0.0
var _told := false
var _hint := 0.0


func setup() -> void:
	_shader("off", 0.0)


func _asleep() -> void:
	play("crouch", 0.6)


func wake() -> void:
	super()
	Sound.play("inang_raung", 2.0)


func rest() -> String:
	return "wait"


func guard() -> float:
	if phase == 1 and not Anchor.living(pods).is_empty():
		return 0.1
	return 1.0 if prey().abyss.on else 0.5


func start() -> void:
	super()
	_raise()
	Events.toast.emit(tr("ui.putuskan_kapsul"), &"i_abyss")


func _raise() -> void:
	for i in 3:
		var a := PI * (0.16 + 0.34 * i)
		var n := Anchor.put("relai", in_arena(arena.get_center() + Vector2(cos(a) * arena.size.x * 0.36, sin(a) * arena.size.y * 0.32), 34.0), 40.0)
		n.modulate = Color(1.0, 0.45, 0.5)
		n.broken.connect(_on_pod)
		pods.append(n)


func _on_pod() -> void:
	if dead or phase > 1:
		return
	if Anchor.living(pods).is_empty():
		_again = 16.0
		run("stun", {"time": 6.0})


func ambient(delta: float) -> void:
	if phase == 1 and _again > 0.0:
		_again -= delta
		if _again <= 0.0:
			_raise()
	var p := prey()
	var near := p.global_position.distance_to(global_position) < 150.0
	if p.abyss.on:
		Game.destabilize((1.5 if near else 0.5) * delta)
	if phase == 3 and not exposed:
		_hint -= delta
		if _hint <= 0.0 and p.abyss.on:
			_hint = 12.0
			Events.toast.emit(tr("ui.dia_mengenali"), &"i_hati")
		_seen = _seen + delta if not p.abyss.on and p.global_position.distance_to(global_position) < SEE + body else maxf(_seen - delta * 0.5, 0.0)
		if _seen > 1.3 and pattern_name != "stun":
			_seen = 0.0
			Sound.play("bicara_ibu")
			Events.flash.emit(Color(1.0, 0.86, 0.7, 0.35))
			Events.toast.emit("%s: %s" % [tr("nama.ibu"), tr("ui.inang_sam")], &"i_hati")
			run("stun", {"time": 5.5})


func turns() -> Array:
	match phase:
		1: return ["grasp", "spikes", "brood", "grasp"]
		2: return ["grasp", "nova", "spikes", "embrace", "grasp"]
	return ["nova", "grasp", "embrace", "spikes", "grasp", "mist"]


func brood() -> Array[String]:
	return ["sporeling", "sporeling"] as Array[String] if phase < 3 else ["pulse"] as Array[String]


func on_phase() -> void:
	for n in Anchor.living(pods):
		n.take_hit({"damage": 999.0, "from": global_position, "knockback": 0.0})
	super()


func cleanup() -> void:
	for n in Anchor.living(pods):
		n.take_hit({"damage": 999.0, "from": global_position, "knockback": 0.0})
