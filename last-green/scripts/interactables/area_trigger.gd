class_name AreaTrigger
extends Area2D
## Zona tak terlihat: menyalakan penanda, memulai dialog, atau mencatat lokasi baru di peta.

@export var size := Vector2(64, 64)
@export var condition := ""
@export var flag: StringName
@export var dialogue := ""
## Kunci nama lokasi; memunculkan nama besar dan titik di peta.
@export var place := ""


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var c := CollisionShape2D.new()
	var b := RectangleShape2D.new()
	b.size = size
	c.shape = b
	add_child(c)
	if place != "" and place in Game.places:
		place = ""
	body_entered.connect(func(_b: Node2D) -> void: _try.call_deferred())  # penanda bisa mengubah badan benda, dan itu dilarang di tengah hitungan fisika
	Events.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _retry())
	Events.quest_advanced.connect(func(_f: StringName) -> void: _retry())


## Satu langkah fisika setelah pindah area, badan pemain masih tercatat di koordinat area lama, jadi letaknya diperiksa langsung.
static func really_inside(zone: Node2D, extent: Vector2) -> bool:
	var p := Router.world.player if Router.world else null
	return p != null and Rect2(zone.global_position - extent / 2.0, extent).grow(12.0).has_point(p.global_position)


func _retry() -> void:
	if not is_inside_tree():
		return
	if not get_overlapping_bodies().is_empty():
		_try.call_deferred()


func _try() -> void:
	if not is_inside_tree() or not really_inside(self, size):
		return
	if condition != "" and not Game.test(condition):
		return
	if place != "":
		Game.places.append(place)
		Events.toast.emit(tr(place), &"i_peta")
		Sound.play("misi_maju", -10.0)
		place = ""
	if flag != &"" and not Game.flag(String(flag)):
		Game.set_flag(flag)
		if dialogue != "":
			Router.world.talk(dialogue)
