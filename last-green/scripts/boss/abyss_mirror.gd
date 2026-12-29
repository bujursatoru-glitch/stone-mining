class_name AbyssMirror
extends Boss
## ABYSS MIRROR: salinan yang dibuat HELIX dari catatan tempur Sam. Ia memakai jurus yang sama, dan membalas cara Sam bertarung:
## sering memukul ringan membuatnya bertahan, sering menjauh membuatnya mencambuk. Jurusnya bisa dipatahkan dengan jurus lawannya.

var habit := {"dekat": 0.0, "jauh": 0.0}  ## kebiasaan pemain, dibaca untuk memilih serangan
var guarding := 0.0


func setup() -> void:
	_shader("off", 0.0)
	sprite.scale = Vector2(1.12, 1.12)


func _asleep() -> void:
	play("crouch")


func rest() -> String:
	return "stalk"


## Ia tahu semua gerakan Sam: di luar celah, serangan hanya menggores. Celah terbuka kalau rentetan cakarnya dihindari.
func guard() -> float:
	return 0.24


func turns() -> Array:
	match phase:
		1: return ["claw", "snare", "claw", "phase"]
		2: return ["mimic", "claw", "phase", "snare", "nova", "claw"]
	return ["nova", "phase", "claw", "mimic", "snare", "phase", "claw"]


func choose(want: String) -> String:
	var far := global_position.distance_to(prey().global_position) > 150.0
	if want == "claw" and (far or habit.jauh > habit.dekat + 3.0):
		return "snare"
	if want == "snare" and phase > 1 and not far and habit.dekat > habit.jauh + 3.0:
		return "claw"
	return want


func ambient(delta: float) -> void:
	guarding = maxf(guarding - delta, 0.0)
	habit["jauh" if global_position.distance_to(prey().global_position) > 120.0 else "dekat"] += delta
	for k: String in habit:
		habit[k] = maxf(habit[k] - delta * 0.35, 0.0)
	Game.destabilize(0.35 * delta)  # dua ABYSS dalam satu ruangan saling beresonansi


func take_hit(info: Dictionary) -> bool:
	if guarding > 0.0 and not exposed and awake and not dead:
		if info.get("heavy", false):  # pukulan berat memecahkan perisainya
			guarding = 0.0
			run("stun", {"time": 3.0})
			return super(info)
		Fx.spawn("abs_guard", global_position + Vector2(0, -18), 0.0, false, Color(0.6, 0.9, 1.4))
		Sound.play("abs_tahan")
		return false
	return super(info)


func brood() -> Array[String]:
	return []
