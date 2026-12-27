@tool
class_name LootContainer
extends Interactable
## Laci, lemari, kulkas, mobil: digeledah sekali. Isi yang tidak muat di tas tetap tersimpan di sini.

@export var table := "laci"
@export var guaranteed: Dictionary[String, int] = {}

var _spark := 0.0


func _init() -> void:
	prompt = "ui.geledah"


func is_done() -> bool:
	return world_state().get("buka", false)


func can_interact() -> bool:
	return super() and (not is_done() or not (world_state().get("sisa", {}) as Dictionary).is_empty())


func interact(player: Player) -> void:
	var items: Dictionary = world_state().get("sisa", {}) if is_done() else LootTable.roll(table, uid, guaranteed)
	if not is_done():
		Game.stats.wadah += 1
		Sound.play("buka_wadah")
	var left := {}
	for id: Variant in items:
		var rest := Game.give(StringName(str(id)), int(items[id]), false, guaranteed.has(String(id)))
		if rest > 0:
			left[String(id)] = rest
	put_state({"buka": true, "sisa": left})
	Sound.play("ambil", -4.0)
	refresh()
	if left.is_empty():
		set_focus(false)
		player.target = null


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or is_done() or not visible:
		return
	_spark -= delta
	if _spark <= 0.0:
		_spark = randf_range(1.6, 3.4)
		var p := Router.world.player if Router.world else null
		if p and p.global_position.distance_to(global_position) < 240.0:
			var h := minf(PropLib.anchor(prop_id).y, 44.0) if prop_id != "" else 12.0
			Fx.spawn("glint", global_position + Vector2(randf_range(-9, 9), -h * randf_range(0.35, 0.85)))
