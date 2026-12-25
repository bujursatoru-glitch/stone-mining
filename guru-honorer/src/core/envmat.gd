class_name EnvMat
extends RefCounted
## Material lingkungan: nama material dari pipeline Blender -> material PBR bersama.

const DIR := "res://assets/env/"
const P := {
	"plaster": [0.86, 0.0, 0.25, 0.7, 0.0], "dado": [0.7, 0.0, 0.3, 0.6, 0.0], "ulin": [0.82, 0.0, 0.25, 1.1, 0.0], "papan": [0.78, 0.0, 0.28, 0.9, 0.0],
	"zinc": [0.5, 0.35, 0.4, 1.0, 0.15], "tile": [0.32, 0.0, 0.45, 0.5, 0.35], "concrete": [0.9, 0.0, 0.2, 0.8, 0.0], "lacquer": [0.38, 0.0, 0.45, 0.6, 0.3],
	"board": [0.85, 0.0, 0.2, 0.4, 0.05], "bark": [0.95, 0.0, 0.15, 1.2, 0.0], "fabric": [0.95, 0.0, 0.15, 0.8, 0.0]}
## material luar bangunan: [noda hujan dan lumut, menggelap saat basah]
const CUACA := {"plaster": [.85, 0.0], "dado": [.9, 0.0], "concrete": [.8, 1.0], "zinc": [.55, 1.0], "papan": [.45, .6], "ulin": [.35, .8]}
static var _c := {}
static var meta: Dictionary = {}

static func tex(n: String) -> Texture2D: return Tekstur.ambil(DIR + n + ".png", 512 if n == "signs" else (256 if n.begins_with("leaves") else 128))

static func info(n: String) -> Dictionary:
	if meta.is_empty(): meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "meta.json"))
	return meta.get(n, {})

static func get_mat(n: String, gi := "") -> Material:
	var k := n + "|" + gi
	if _c.has(k): return _c[k]
	var m: ShaderMaterial
	match n:
		"leaves", "leaves2": m = Mutu.bahan("daun"); m.set_shader_parameter("tex", tex(n))
		"glass": m = Mutu.bahan("kaca")
		_:
			m = Mutu.bahan("env")
			if P.has(n):
				var p: Array = P[n]; m.set_shader_parameter("tex", tex(n if n != "dado" else "plaster")); m.set_shader_parameter("nrm", tex((n if n != "dado" else "plaster") + "_n")); _par(m, p)
			else:
				match n:
					"signs": m.set_shader_parameter("tex", tex("signs")); _par(m, [0.6, 0.0, 0.3, 0.0, 0.08])
					"metal": _par(m, [0.45, 0.6, 0.4, 0.0, 0.25])
					"chrome": m.set_shader_parameter("base", Color(0.75, 0.76, 0.78)); _par(m, [0.18, 0.9, 0.5, 0.0, 0.9])
					"gloss": _par(m, [0.22, 0.0, 0.5, 0.0, 0.8])
					"paint": _par(m, [0.6, 0.0, 0.35, 0.0, 0.1])
					"rubber": m.set_shader_parameter("base", Color(0.05, 0.05, 0.052)); _par(m, [0.9, 0.0, 0.2, 0.0, 0.0])
					"seat": m.set_shader_parameter("base", Color(0.045, 0.043, 0.045)); _par(m, [0.6, 0.0, 0.3, 0.0, 0.12])
					"headlight": m.set_shader_parameter("base", Color(0.85, 0.87, 0.85)); _par(m, [0.12, 0.1, 0.6, 0.0, 0.9])
					"taillight": m.set_shader_parameter("base", Color(0.55, 0.03, 0.02)); _par(m, [0.2, 0.0, 0.6, 0.0, 0.6])
					"screen": m.set_shader_parameter("base", Color(0.03, 0.05, 0.08)); _par(m, [0.15, 0.0, 0.6, 0.0, 0.6])
					"lampon": m.set_shader_parameter("base", Color(1, 0.95, 0.85)); _par(m, [0.5, 0.0, 0.3, 0.0, 0.0])
					_: _par(m, [0.7, 0.0, 0.3, 0.0, 0.0])
			if gi: m.set_shader_parameter("gi", tex(gi + "_gi")); m.set_shader_parameter("gi_on", 1.0)
			if CUACA.has(n):
				m.set_shader_parameter("awan", tex("clouds"))
				m.set_shader_parameter("lapuk", CUACA[n][0])
				m.set_shader_parameter("basah", CUACA[n][1])
	_c[k] = m; return m

static func _par(m: ShaderMaterial, p: Array) -> void:
	for i in 5: m.set_shader_parameter(["rough", "metal", "spec", "nscale", "gloss"][i], p[i])

static func apply(root: Node, n: String) -> void:
	var gi: String = n if info(n).get("bake", false) else ""
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count(): mi.set_surface_override_material(i, get_mat(mi.mesh.surface_get_material(i).resource_name, gi))

static func mesh_of(n: String, amb := 1.0) -> Mesh:
	## mesh dengan material siap pakai untuk MultiMesh; amb = porsi cahaya langit yang masuk
	var k := "mesh|%s|%.2f" % [n, amb]
	if _c.has(k): return _c[k]
	var s: Node = (load(DIR + n + ".glb") as PackedScene).instantiate()
	var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	var me: Mesh = mi.mesh.duplicate()
	for i in me.get_surface_count():
		var m := get_mat(mi.mesh.surface_get_material(i).resource_name, n if info(n).get("bake", false) else "")
		if amb < 1.0:
			var q := "amb|%d|%.2f" % [m.get_instance_id(), amb]
			if not _c.has(q):
				_c[q] = m.duplicate()
				_c[q].set_shader_parameter("amb", amb)
			m = _c[q]
		me.surface_set_material(i, m)
	s.free()
	_c[k] = me
	return me
