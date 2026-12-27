class_name GreenMaw
extends Boss
## THE GREEN MAW, penghuni rumah kaca. Ia menyelam ke bawah tanah dan menggigit dari bawah kaki pemain.
## Celahnya: gigitan yang meleset membuat kepalanya tertahan di atas tanah. Dinding akar mengubah arena, tetapi juga menahan durinya.


func setup() -> void:
	_shader("off", 0.0)


func _asleep() -> void:
	play("crouch", 0.5)
	sprite.stop()


func rest() -> String:
	return "wait"


func guard() -> float:
	return 0.45


func turns() -> Array:
	var hard := Game.difficulty >= Game.Difficulty.NIGHTMARE
	match phase:
		1: return ["burrow", "spikes", "burrow", "pods"] + (["walls"] if hard else [])
		2: return ["walls", "burrow", "spikes", "volley", "burrow"]
	return ["walls", "burrow", "burrow", "volley", "spikes", "burrow"]


func brood() -> Array[String]:
	return ["sporeling", "sporeling", "sporeling"]
