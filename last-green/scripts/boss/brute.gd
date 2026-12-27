class_name Brute
extends Boss
## B-07 "Penjaga Gerbang". Zirah depannya tebal; celahnya muncul saat ia menabrak dinding atau terkena EMP.

var _shock := 4.0


func turns() -> Array:
	if phase == 1:
		return ["slam", "charge", "sweep", "charge"] if Game.difficulty < Game.Difficulty.NIGHTMARE else ["slam", "charge", "sweep", "sweep", "charge"]
	return ["slam", "charge", "sweep", "slam", "charge"]


func choose(want: String) -> String:
	if want in ["slam", "sweep"] and global_position.distance_to(prey().global_position) > 130.0:
		_queue.push_front(want)
		return "charge"
	return want


func ambient(delta: float) -> void:
	if phase >= 2:
		_electric_floor(delta)


## Fase 2: lantai arena mengalirkan listrik di beberapa titik, selalu ditandai lebih dulu.
func _electric_floor(delta: float) -> void:
	_shock -= delta
	if _shock > 0.0:
		return
	_shock = 5.2 if Game.difficulty < Game.Difficulty.NIGHTMARE else 4.2
	var spots: Array[Vector2] = []
	for i in 3:
		spots.append(in_arena(prey().global_position + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(60, 120))))
		mark().circle(spots[i], 30.0, 1.15)
	await get_tree().create_timer(1.15, false, true).timeout
	if dead or not is_inside_tree():
		return
	Sound.play("setrum")
	for at in spots:
		Fx.spawn("stun", at + Vector2(0, -8))
		Fx.spawn("ping", at, 0.0, true, Color(0.6, 1, 1), 0.7)
		blast(at, 30.0, 9.0, 90.0)
