class_name HelixAvatar
extends Boss
## HELIX AVATAR, wajah yang dipakai HELIX di pusat data. Tiga babak: drone dan relai, bayangan tiruan, lalu hibrida.
## Di babak terakhir suara Ibu menahan perisainya.

var relays: Array[Anchor] = []
var _again := 0.0
var _mother := false


func rest() -> String:
	return "wait"


func guard() -> float:
	return 0.05 if phase == 1 and not Anchor.living(relays).is_empty() else (0.3 if phase == 2 else 1.6)


func start() -> void:
	super()
	_raise()


func _raise() -> void:
	for i in 3:
		var a := PI / 2.0 + TAU / 3.0 * i
		var n := Anchor.put("relai", in_arena(arena.get_center() + Vector2(cos(a) * arena.size.x * 0.34, sin(a) * arena.size.y * 0.3), 34.0), 34.0)
		n.broken.connect(_on_relay)
		relays.append(n)


func _on_relay() -> void:
	if dead or phase > 1:
		return
	if Anchor.living(relays).is_empty():
		_again = 15.0
		run("stun", {"time": 5.5})


func ambient(delta: float) -> void:
	if phase == 1 and _again > 0.0:
		_again -= delta
		if _again <= 0.0:
			_raise()


func turns() -> Array:
	var hard := Game.difficulty >= Game.Difficulty.NIGHTMARE
	match phase:
		1: return ["grid", "brood", "volley", "grid"]
		2: return ["blink", "pods", "volley", "blink", "grid"] if hard else ["blink", "grid", "volley"]  # pola tambahan diimbangi celah tambahan
	return ["grid", "volley", "blink", "grid", "brood"]


func brood() -> Array[String]:
	match phase:
		1: return ["drone", "drone"]
		2: return ["hound", "drone"]
	return ["grafted"]


func on_phase() -> void:
	for n in Anchor.living(relays):
		n.take_hit({"damage": 999.0, "from": global_position, "knockback": 0.0})
	if phase == 3 and not _mother:
		_mother = true
		_voice()
	super()


## Ibu ikut melawan: sisa dirinya di dalam mesin mematikan perisai dari dalam.
func _voice() -> void:
	await get_tree().create_timer(2.2, false).timeout
	if dead or not is_inside_tree():
		return
	Events.flash.emit(Color(1.0, 0.9, 0.6, 0.4))
	Sound.play("bicara_ibu")
	Events.toast.emit("%s: %s" % [tr("nama.ibu"), UiKit.fill_name(tr("ui.ibu_menahan"))], &"i_hati")
	run("stun", {"time": 6.0})


func cleanup() -> void:
	for n in Anchor.living(relays):
		n.take_hit({"damage": 999.0, "from": global_position, "knockback": 0.0})
