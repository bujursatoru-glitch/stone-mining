class_name Mutu
extends RefCounted
## Satu sumber shader untuk semua material. Tingkat kerumitan dipilih lewat `#define MUTU n` di dalam kode shader:
## 0 sederhana (cahaya per titik, tanpa peta normal), 1 sedang, 2 tinggi, 3 ultra.

const DIR := "res://assets/shaders/"
static var tingkat := 2
static var pantulan := 1        # 0 mati, 1 pantulan langit, 2 ditambah cermin sungai
static var bake := 1            # 1 = bayangan sudut hasil bake dipakai
static var surya := 0           # 1 = matahari dihitung di shader (tanpa peta bayangan)
static var rona := 0            # 1 = kejenuhan warna dihitung di shader (OpenGL)
static var _s := {}             # nama -> [Shader, kode asli]

static func shader(n: String) -> Shader:
	if not _s.has(n):
		var s: Shader = load(DIR + n + ".gdshader")
		_s[n] = [s, s.code]
		s.code = _susun(s.code)
	return _s[n][0]

static func bahan(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(n)
	return m

static func atur(t: int, p: int, b: int, sy: int, ro: int) -> void:
	if t == tingkat and p == pantulan and b == bake and sy == surya and ro == rona: return
	tingkat = t; pantulan = p; bake = b; surya = sy; rona = ro
	for n: String in _s: _s[n][0].code = _susun(_s[n][1])

static func _susun(kode: String) -> String:
	return kode.replace("#define MUTU 2", "#define MUTU %d\n#define PANTUL %d\n#define BAKE %d\n#define SURYA %d\n#define SRGB %d\n#define RONA %d" % [tingkat, pantulan, bake, surya, 1 if Setelan.gl else 0, rona])
