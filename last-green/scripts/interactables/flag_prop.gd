@tool
class_name FlagProp
extends Prop
## Properti yang berubah atau hilang menurut cerita (gerbang, pintu geser, tanaman di pot).

@export var condition := ""
## Id pengganti saat syarat terpenuhi; kosong = benda menghilang.
@export var id_when_true := ""
## Bila aktif: benda justru baru muncul saat syarat terpenuhi.
@export var appear := false

var _base := ""
var _was := false


func _ready() -> void:
	_base = id
	super()
	if Engine.is_editor_hint():
		return
	Events.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: _apply())
	_apply(true)


func _apply(first := false) -> void:
	if not is_inside_tree():
		return
	var on := Game.test(condition)
	if on == _was and not first:
		return
	_was = on
	if appear:
		visible = on
		solid = on
	elif on:
		if id_when_true == "":
			visible = false
			solid = false
		else:
			id = id_when_true
			solid = PropLib.foot(id_when_true).has_area()
		_open_grid()
	if on and not first:
		Fx.spawn("dust", global_position)


func _open_grid() -> void:
	if Router.world and Router.world.level:
		var f := PropLib.foot(_base)
		if f.has_area():
			Router.world.level.grid.set_rect(Rect2(f.position + global_position, f.size), false)
