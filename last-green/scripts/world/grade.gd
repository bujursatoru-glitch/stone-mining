class_name Grade
extends Node
## Warna dunia menurut cerita: makin jauh Sam berjalan makin pudar kotanya, kecuali di rumah yang masih berpenghuni.

const SHADER := preload("res://shaders/grade.gdshader")
## [syarat, kesuraman]; baris pertama yang terpenuhi dipakai.
const GLOOM := [["avatar_kalah", 1.0], ["bab4_tamat", 0.9], ["rumah_jatuh", 0.8], ["bab2_tamat", 0.62], ["punya_abyss", 0.5], ["", 0.4]]
const HOME := 0.12

var _mat := ShaderMaterial.new()
var _gloom := -1.0
var _beast := 0.0


func _init() -> void:
	name = "Warna"
	_mat.shader = SHADER


func bind(screen: CanvasItem) -> void:
	screen.material = _mat


static func goal() -> float:
	if Router.world and Router.world.level and Router.world.level.is_safe():
		return HOME
	for row: Array in GLOOM:
		if row[0] == "" or Game.flag(row[0]):
			return row[1]
	return 0.4


func _process(delta: float) -> void:
	var w := Router.world
	if w == null or w.player == null:
		return
	var g := goal()
	_gloom = g if _gloom < 0.0 else move_toward(_gloom, g, delta * 0.4)
	var on: bool = w.player.abyss != null and w.player.abyss.on
	_beast = move_toward(_beast, 1.0 if on else clampf((Game.instability - 40.0) / 120.0, 0.0, 0.5), delta * 2.0)
	_mat.set_shader_parameter("gloom", _gloom)
	_mat.set_shader_parameter("beast", _beast)
