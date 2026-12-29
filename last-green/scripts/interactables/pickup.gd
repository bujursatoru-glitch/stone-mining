class_name Pickup
extends Area2D
## Barang di tanah. Tertarik ke pemain bila dekat, lalu masuk tas.

@export var item: StringName
@export var amount := 1
@export var uid := ""

var _t := randf() * 6.0
var _wait := 0.35
var _icon: Sprite2D
var _full := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	if uid != "" and Game.world.has(uid) and Game.world[uid].get("ambil", false):
		queue_free()
		return
	var sh := Sprite2D.new()
	sh.texture = Fx.FRAMES.get_frame_texture("shadow_s", 0)
	add_child(sh)
	_icon = Sprite2D.new()
	_icon.texture = DB.item(item).icon if DB.item(item) else null
	_icon.position = Vector2(0, -10)
	add_child(_icon)


func _physics_process(delta: float) -> void:
	_t += delta
	_wait -= delta
	_full -= delta
	_icon.position.y = -11.0 + sin(_t * 3.2) * 2.0
	var p := Router.world.player if Router.world else null
	if p == null or _wait > 0.0 or _full > 0.0 or Game.health <= 0.0:
		return
	var to := p.global_position - global_position
	var d := to.length()
	if d < 40.0:
		if Game.bag.room_for(item) <= 0 and DB.item(item).category != ItemData.Category.UPGRADE:
			_full = 2.0
			Events.toast.emit(tr("ui.tas_penuh"), &"i_tas")
			return
		global_position += to.normalized() * minf(210.0 * delta * (1.4 - d / 40.0) + 1.0, d)
		if d < 11.0:
			_collect()


## Tersambar sulur ABYSS: terbang ke tangan Sam.
func yank(p: Player) -> void:
	_wait = 0.0
	var t := create_tween()
	t.tween_property(self, "global_position", p.global_position, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _collect() -> void:
	var left := Game.give(item, amount)
	Sound.play("ambil_penting" if DB.item(item).category in [ItemData.Category.STORY, ItemData.Category.UPGRADE, ItemData.Category.WEAPON] else "ambil", -4.0)
	if left > 0:
		amount = left
		_full = 2.0
		if uid.begins_with("jatuh:"):
			Game.world[uid]["n"] = left
		return
	if uid.begins_with("jatuh:"):
		Game.world.erase(uid)
	elif uid != "":
		Game.world[uid] = {"ambil": true}
	queue_free()
