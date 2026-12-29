class_name Level
extends Node2D
## Satu area yang bisa dimainkan (distrik atau interior). Dibuat oleh tools/godot/build_levels.gd, boleh disunting di editor.

const TILE := 32.0
const SURFACES := ["beton", "rumput", "lantai"]
## Pencahayaan hari menurut kemajuan cerita: [syarat, warna, kadar malam].
const DAYLIGHT := [
	["keputusan", Color(1.0, 0.82, 0.74), 0.3],
	["bab4_tamat", Color(0.60, 0.50, 0.74), 0.9],
	["tahu_sam", Color(0.94, 0.64, 0.62), 0.6],
	["maw_kalah", Color(0.98, 0.76, 0.66), 0.55],
	["rumah_jatuh", Color(0.84, 0.82, 0.92), 0.15],
	["malam_bersama", Color(0.46, 0.46, 0.78), 1.0],
	["laras_selamat", Color(0.96, 0.82, 0.74), 0.45],
	["bab2_tamat", Color(0.92, 0.96, 1.0), 0.05],
	["bab2_mulai", Color(0.86, 0.90, 1.0), 0.2],
	["bab1_tamat", Color(0.50, 0.55, 0.86), 1.0],
	["b07_kalah", Color(0.62, 0.60, 0.88), 0.9],
	["past:utama/gerbang", Color(0.90, 0.70, 0.72), 0.65],
	["past:utama/bahan_generator", Color(1.0, 0.84, 0.74), 0.45],
	["past:utama/ke_laundry", Color(1.0, 0.95, 0.88), 0.2],
	["past:utama/keluar", Color(1.0, 1.0, 1.0), 0.0],
	["", Color(0.93, 0.96, 1.0), 0.12],
]

@export var level_id := ""
@export var title_key := ""
@export var indoor := false
@export var music := "musik_eksplorasi"
@export var ambience := "suasana_kota"
## Lapisan musik tempur yang naik saat ada musuh memburu.
@export var combat_music := "musik_tempur"
## Cuaca tetap area ini; -1 mengikuti cuaca dunia.
@export var weather := -1
## Rombongan yang boleh dikirim EncounterDirector, misalnya "hound+hound". Kosong = area aman.
@export var hunters: Array[String] = []
@export var hunter_flag := ""
@export var size_tiles := Vector2i(40, 24)
@export var tint := Color.WHITE
## Interior yang listriknya bisa pulih: warna setelah penanda ini menyala.
@export var lit_flag := ""
@export var lit_tint := Color.WHITE
## Interior yang rusak karena cerita: warna dan musik setelah penanda ini menyala.
@export var ruin_flag := ""
@export var ruin_tint := Color.WHITE
@export var ruin_music := ""
## Petak permukaan untuk suara langkah: 0 beton, 1 rumput, 2 lantai.
@export var surface := PackedByteArray()
## Warna tiap petak untuk peta mini.
@export var map_colors := PackedByteArray()

var grid := PathGrid.new()
var night := 0.0
var _tall: Array[Prop] = []
var _fade_time := 0.0

@onready var objects: Node2D = $Objects
@onready var markers: Node2D = $Markers


## Tempat orang tinggal: ABYSS tidak dilepas di sini.
func is_safe() -> bool:
	return level_id == "laundry" and not ruined()


func ruined() -> bool:
	return ruin_flag != "" and Game.flag(ruin_flag)


func song() -> String:
	return ruin_music if ruined() else music


func bounds() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(size_tiles) * TILE)


func _ready() -> void:
	var blocked: Array[Rect2] = []
	var solid := get_node_or_null("Solid") as TileMapLayer
	if solid:
		for c in solid.get_used_cells():
			blocked.append(Rect2(Vector2(c) * TILE, Vector2(TILE, TILE)))
	for p: Prop in find_children("*", "Prop", true, false):
		if p.solid:
			for r: Rect2 in p.foot_rects():
				blocked.append(Rect2(r.position + p.global_position, r.size))
		if p.sprite.region_rect.size.y > 74.0:
			_tall.append(p)
	grid.build(bounds(), blocked)
	refresh_light()
	Events.flag_changed.connect(func(_f: StringName, _v: Variant) -> void: refresh_light(true))
	Events.quest_advanced.connect(func(_q: StringName) -> void: refresh_light(true))


func marker(name_: String) -> Vector2:
	var m := markers.get_node_or_null(name_) as Node2D
	if m == null:
		push_warning("Penanda '%s' tidak ada di %s" % [name_, level_id])
		return bounds().get_center()
	return m.global_position


func has_marker(name_: String) -> bool:
	return markers.has_node(name_)


func surface_at(p: Vector2) -> String:
	var c := Vector2i((p / TILE).floor())
	var i := c.y * size_tiles.x + c.x
	if c.x < 0 or c.x >= size_tiles.x or i < 0 or i >= surface.size():
		return "beton"
	return SURFACES[surface[i]]


func refresh_light(smooth := false) -> void:
	if not is_inside_tree():
		return
	var color := tint
	var n := 0.35 if indoor else 0.0
	if indoor:
		if ruined():
			color = ruin_tint
		elif lit_flag != "" and Game.flag(lit_flag):
			color = lit_tint
	else:
		for row: Array in DAYLIGHT:
			if row[0] == "" or Game.test(row[0]):
				color = row[1]
				n = row[2]
				break
	var mod := get_node_or_null("Cahaya") as CanvasModulate
	if mod:
		if smooth and mod.color != color:
			create_tween().tween_property(mod, "color", color, 2.5)
		else:
			mod.color = color
	night = n
	get_tree().call_group("cahaya", "set_night", n)


func _process(delta: float) -> void:
	_fade_time -= delta
	if _fade_time > 0.0 or Router.world == null or Router.world.player == null:
		return
	_fade_time = 0.08
	var at := Router.world.player.global_position
	for p in _tall:
		if not is_instance_valid(p):
			continue
		var gap := p.global_position.y - at.y
		var hidden := false
		if gap > 2.0 and gap < 340.0 and absf(p.global_position.x - at.x) < 220.0:
			hidden = p.draw_rect_global().grow(-8.0).has_point(at - Vector2(0, 22))
		var goal := 0.42 if hidden else 1.0
		if not is_equal_approx(p.sprite.modulate.a, goal):
			p.sprite.modulate.a = move_toward(p.sprite.modulate.a, goal, 0.16)
