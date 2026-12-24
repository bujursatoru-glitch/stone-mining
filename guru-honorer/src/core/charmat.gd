class_name CharMat
extends RefCounted
## Material karakter bersama. Satu fungsi menata semua mesh hasil pipeline Blender.

const DIR := "res://assets/char/"
static var _cache := {}
static var meta: Dictionary = {}

static func tex(n: String) -> Texture2D: return load(DIR + n + ".png")

static func info(id: String) -> Dictionary:
	if meta.is_empty(): meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "meta.json"))
	return meta.get(id, {})

static func cloth(outfit: String) -> Material:
	var k := "c_" + outfit
	if not _cache.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://assets/shaders/kain.gdshader"); m.set_shader_parameter("tex", tex("out_" + outfit)); m.set_shader_parameter("nrm", tex("cloth_n"))
		_cache[k] = m
	return _cache[k]

static func skin(id: String, tone := Color.WHITE) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://assets/shaders/skin.gdshader")
	m.set_shader_parameter("tex", tex(id + "_skin")); m.set_shader_parameter("nrm", tex("skin_n")); m.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
	return m

static func hair(col: Color) -> ShaderMaterial:
	var k := "h_" + col.to_html()
	if not _cache.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://assets/shaders/hair.gdshader"); m.set_shader_parameter("tex", tex("hair")); m.set_shader_parameter("color", col); _cache[k] = m
	return _cache[k]

static func _simple(k: String) -> Material:
	if not _cache.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://assets/shaders/env.gdshader")
		if k == "eye": m.set_shader_parameter("tex", tex("eye")); m.set_shader_parameter("rough", 0.12); m.set_shader_parameter("spec", 0.6); m.set_shader_parameter("gloss", 0.7)
		else: m.set_shader_parameter("base", Color(0.03, 0.025, 0.025)); m.set_shader_parameter("rough", 0.9)
		_cache[k] = m
	return _cache[k]

static func apply(root: Node, id: String, outfit := "", tone := Color.WHITE) -> Array:
	## mengembalikan material milik karakter ini saja (dipakai untuk mengatur cahaya sekitar per karakter)
	var milik := {}
	var inf := info(id); var sk := skin(id, tone); var hc: Array = inf.get("haircol", [26, 21, 20])
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var n := mi.mesh.surface_get_material(i).resource_name; var m: Material
			match n:
				"skin": m = sk
				"cloth": m = cloth(outfit if outfit else str(inf.get("outfit")))
				"hair": m = hair(Color(hc[0] / 255.0, hc[1] / 255.0, hc[2] / 255.0) * 1.15)
				_: m = _simple(n)
			if not milik.has(m):
				milik[m] = m.duplicate()
			mi.set_surface_override_material(i, milik[m])
	return milik.values()
