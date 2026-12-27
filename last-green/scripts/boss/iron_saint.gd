class_name IronSaint
extends Brute
## IRON SAINT, penjaga pabrik perakitan. Empat tiang daya di aula melindunginya: pancing serbuannya menabrak tiang,
## atau hancurkan sendiri. Setelah tiang habis, dinding pun cukup untuk membuatnya goyah.

var pylons: Array[Anchor] = []


func setup() -> void:
	(func() -> void:
		for s: Vector2 in [Vector2(-0.3, -0.18), Vector2(0.3, -0.18), Vector2(-0.3, 0.26), Vector2(0.3, 0.26)]:
			var n := Anchor.put("relai", arena.get_center() + s * arena.size, 90.0)
			n.broken.connect(_on_pylon)
			pylons.append(n)).call_deferred()


func guard() -> float:
	return 0.18 if not Anchor.living(pylons).is_empty() else 1.0


func _on_pylon() -> void:
	if not dead and awake:
		Events.toast.emit("%s %d/4" % [tr("ui.tiang_daya"), 4 - Anchor.living(pylons).size()], &"i_petir")


## Menabrak tiang saat menyerbu menghancurkannya seketika.
func ambient(delta: float) -> void:
	super(delta)
	if pattern_name == "charge" and velocity.length() > 150.0:
		for n in Anchor.living(pylons):
			if n.global_position.distance_to(global_position) < 40.0:
				n.take_hit({"damage": 999.0, "from": global_position, "knockback": 0.0})
				Fx.spawn("boom", n.global_position)
				Events.shake.emit(0.9)
				run("stun", {"time": 4.2})
				return


func turns() -> Array:
	var extra: Array = ["leap"] if Game.difficulty >= Game.Difficulty.NIGHTMARE else []
	match phase:
		1: return ["charge", "sweep", "slam", "charge"] + extra
		2: return ["leap", "charge", "grid", "sweep", "charge"] + extra
	return ["leap", "leap", "charge", "grid", "slam", "charge"]


func choose(want: String) -> String:
	if want == "sweep" and global_position.distance_to(prey().global_position) > 130.0:
		return "leap" if phase > 1 else "charge"
	return want


func brood() -> Array[String]:
	return ["hound", "hound"] as Array[String] if phase == 2 else ["bulwark"] as Array[String]


func cleanup() -> void:
	for n in Anchor.living(pylons):
		n.take_hit({"damage": 999.0, "from": global_position, "knockback": 0.0})
