@tool
class_name Interactable
extends Area2D
## Dasar semua benda yang bisa dipakai pemain. Turunannya cukup mengisi interact().

const OUTLINE := preload("res://shaders/outline.gdshader")

## Id unik untuk menyimpan keadaannya di berkas simpan.
@export var uid := ""
@export var prompt := "ui.periksa"
@export var prop_id := "":
	set(v):
		prop_id = v
		_refresh_prop()
## Gambar setelah dipakai (kosong = tidak berubah).
@export var prop_done := ""
@export var flip := false
## Syarat Game.test agar bisa dipakai.
@export var condition := ""
@export var hide_when_false := false
@export var rank := 0.0
@export var reach := 13.0
@export var gesture_speed := 1.5

var prop: Prop
var human_only := false  ## tidak bisa dipakai dalam wujud ABYSS
var _shape: CollisionShape2D
var _focused := false


func _ready() -> void:
	collision_layer = 32
	collision_mask = 0
	monitoring = false
	_refresh_prop()
	if Engine.is_editor_hint():
		return
	_shape = CollisionShape2D.new()
	add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	_fit_shape()
	Events.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: refresh())
	Events.quest_advanced.connect(func(_q: StringName) -> void: refresh())
	refresh()


func _fit_shape() -> void:
	var f := PropLib.foot(prop_id) if prop_id != "" else Rect2()
	if not f.has_area():
		f = Rect2(-10, -4, 20, 26) if prop_id != "" else Rect2(-9, -9, 18, 18)
	var b := RectangleShape2D.new()
	b.size = f.grow(reach).size
	_shape.shape = b
	_shape.position = f.get_center()


func _refresh_prop() -> void:
	if not is_inside_tree() or prop_id == "":
		return
	if prop == null:
		prop = Prop.new()
		add_child(prop, false, Node.INTERNAL_MODE_FRONT)
	prop.flip = flip
	prop.id = current_prop()


func current_prop() -> String:
	return prop_done if prop_done != "" and not Engine.is_editor_hint() and is_done() else prop_id


func world_state() -> Dictionary:
	return Game.world.get(uid, {})


func put_state(d: Dictionary) -> void:
	Game.world[uid] = d


func is_done() -> bool:
	return not world_state().is_empty()


## Dipanggil setiap kali penanda cerita berubah.
func refresh() -> void:
	if not is_inside_tree():
		return
	if hide_when_false:
		visible = condition == "" or Game.test(condition)
		if prop:
			prop.solid = visible
	if prop and prop.id != current_prop():
		prop.id = current_prop()


func can_interact() -> bool:
	return is_visible_in_tree() and (condition == "" or Game.test(condition))


func prompt_text() -> String:
	return tr(prompt)


func focus_point() -> Vector2:
	return global_position + (_shape.position if _shape else Vector2.ZERO)


## Titik di atas benda untuk tulisan petunjuk.
func label_point() -> Vector2:
	var h := 30.0
	if prop and prop.sprite:
		h = minf(PropLib.anchor(prop.id).y, 74.0) + 4.0
	return global_position + Vector2(0, -h)


func set_focus(on: bool) -> void:
	_focused = on
	if prop and prop.sprite:
		if on:
			var m := ShaderMaterial.new()
			m.shader = OUTLINE
			prop.sprite.material = m
		else:
			prop.sprite.material = null


func interact(_player: Player) -> void:
	pass
