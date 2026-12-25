class_name Dunia
extends Node3D
## Merakit desa dari data/world.json: bangunan, properti (MultiMesh), vegetasi per petak, tabrakan, dan graf jalan NPC.

signal progress(p: float, t: String)
const CELL := 40.0
var data: Dictionary
var langit := Langit.new()
var body := StaticBody3D.new()
var astar := AStar3D.new()
var ids := {}
var veg: Array = []          # [MultiMeshInstance3D, nama, jumlah penuh]
var tag := {}                # penanda properti -> Transform3D
var buildings := {}
var flag_mat: ShaderMaterial
var lamps: Array[OmniLight3D] = []

func build() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")); add_child(langit)
	progress.emit(.05, "Menyiapkan medan"); await _frame(); _terrain()
	progress.emit(.2, "Membangun sekolah dan desa"); await _frame()
	for b in data.b:
		var s: Node3D = (load("res://assets/env/%s.glb" % b.n) as PackedScene).instantiate(); add_child(s); s.position = V(b.p); s.rotation_degrees.y = b.yaw; EnvMat.apply(s, b.n); buildings[b.id] = s
	progress.emit(.45, "Menata perabot"); await _frame(); _props()
	progress.emit(.6, "Menanam pepohonan"); await _frame(); _veg()
	progress.emit(.8, "Memasang batas dan jalan"); await _frame(); _collision(); _graph(); _extras()

func _frame() -> void: if is_inside_tree(): await get_tree().process_frame
static func V(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func mark(n: String) -> Vector3: return V(data.marks[n]) if data.marks.has(n) else node_pos(n)
func node_pos(n: String) -> Vector3: return V(data.nodes[n])

func _terrain() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://assets/shaders/tanah.gdshader")
	for k in {"splat": "splat", "t_g": "grass", "t_l": "laterite", "t_a": "asphalt", "t_c": "concrete", "n_l": "laterite_n", "n_a": "asphalt_n", "awan": "clouds"}.keys(): m.set_shader_parameter(k, EnvMat.tex({"splat": "splat", "t_g": "grass", "t_l": "laterite", "t_a": "asphalt", "t_c": "concrete", "n_l": "laterite_n", "n_a": "asphalt_n", "awan": "clouds"}[k]))
	var t: Node3D = load("res://assets/env/terrain.glb").instantiate(); add_child(t)
	for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false): mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hm := ShaderMaterial.new(); hm.shader = load("res://assets/shaders/hutan.gdshader"); hm.set_shader_parameter("awan", EnvMat.tex("clouds")); var h: Node3D = load("res://assets/env/bukit.glb").instantiate(); add_child(h)
	for mi: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false): mi.material_override = hm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var k: Node3D = load("res://assets/env/kabel.glb").instantiate(); add_child(k); EnvMat.apply(k, "kabel")
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(26, 260); w.mesh = pm; w.position = Vector3(88, -.95, 16); var wm := ShaderMaterial.new(); wm.shader = load("res://assets/shaders/air.gdshader"); wm.set_shader_parameter("nrm", EnvMat.tex("water_n")); w.material_override = wm; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(w)

func _mm(n: String, xf: Array, amb: float, parent: Node3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = EnvMat.mesh_of(n, amb); mm.instance_count = xf.size()
	for i in xf.size(): mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; parent.add_child(mi)
	return mi

func _props() -> void:
	var g := {}
	for p in data.props:
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(p.yaw)).scaled(Vector3.ONE * float(p.s)), V(p.p))
		if p.has("tag"): tag[p.tag] = t
		var k := "%s|%s|%d|%d" % [p.n, p.amb, floori(p.p[0] / 60.0), floori(p.p[2] / 60.0)]; if not g.has(k): g[k] = []
		g[k].append(t)
	var small := ["papers", "books", "laptop", "broom", "lamp", "fish", "bucket", "pot", "chair"]
	for k: String in g:
		var q := k.split("|"); var mi := _mm(q[0], g[k], float(q[1]), self); mi.visibility_range_end = 45.0 if q[0] in small else (400.0 if q[0] in ["pole", "flagpole"] else 90.0); mi.visibility_range_end_margin = 4.0

func _veg() -> void:
	var g := {}
	for n: String in data.veg:
		var c := 20.0 if n == "grassclump" else CELL
		for v in data.veg[n]:
			var k := "%s|%d|%d" % [n, floori(v[0] / c), floori(v[2] / c)]; if not g.has(k): g[k] = []
			g[k].append(v)
	for k: String in g:
		var n := k.get_slice("|", 0); var c := 20.0 if n == "grassclump" else CELL; var o := Vector3((int(k.get_slice("|", 1)) + .5) * c, 0, (int(k.get_slice("|", 2)) + .5) * c); var xf := []
		for v in g[k]: xf.append(Transform3D(Basis(Vector3.UP, v[3]).scaled(Vector3.ONE * v[4]), Vector3(v[0], v[1], v[2]) - o))
		var mi := _mm(n, xf, 1.0, self); mi.position = o; veg.append([mi, n, xf.size()])
		if n == "grassclump": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 38; mi.visibility_range_end_margin = 6
		elif n == "oilpalm":
			mi.visibility_range_end = 62; var lo := _mm("oilpalm_lo", xf, 1.0, self); lo.position = o; lo.visibility_range_begin = 62; lo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; veg.append([lo, "oilpalm_lo", xf.size()])
		elif n == "bush": mi.visibility_range_end = 80; mi.visibility_range_end_margin = 5

func _box(c: Vector3, s: Vector3, yaw: float) -> void:
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = s; cs.shape = b; cs.position = c; cs.rotation_degrees.y = yaw; body.add_child(cs)

func _collision() -> void:
	for c in data.col: _box(Vector3(c[0], c[1], c[2]), Vector3(maxf(c[3], .04), maxf(c[4], .04), maxf(c[5], .04)), c[6])
	for r in data.ramp:
		var a := V(r.a); var b := V(r.b); var d := b - a; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(r.w, .1, d.length() + .1); cs.shape = bx; var xf := Transform3D.IDENTITY.looking_at(d); xf.origin = (a + b) / 2 - xf.basis.y * .05; cs.transform = xf; body.add_child(cs)
	var h: Dictionary = data.h; var f := FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array(); var hs := HeightMapShape3D.new(); hs.map_width = int(h.nx); hs.map_depth = int(h.nz); var q := PackedFloat32Array(); q.resize(f.size())
	for i in f.size(): q[i] = f[i] / h.g
	hs.map_data = q; var cs := CollisionShape3D.new(); cs.shape = hs; cs.scale = Vector3.ONE * float(h.g); cs.position = Vector3(h.x0 + (h.nx - 1) * h.g / 2.0, 0, h.z0 + (h.nz - 1) * h.g / 2.0); body.add_child(cs); add_child(body)

func _graph() -> void:
	var i := 0
	for n: String in data.nodes: ids[n] = i; astar.add_point(i, V(data.nodes[n])); i += 1
	for e in data.edges: astar.connect_points(ids[e[0]], ids[e[1]])

func route(from: Vector3, to_node: String) -> PackedVector3Array:
	var a := astar.get_closest_point(from); var p := astar.get_point_path(a, ids[to_node])
	if p.size() > 1:
		# jangan mundur ke simpul bila sudah berada di ruas pertama
		var q := Geometry3D.get_closest_point_to_segment(from, p[0], p[1])
		if q.distance_to(from) < 0.6: p.remove_at(0)
	return p

func zone_at(p: Vector3) -> Dictionary:
	for z in data.zones:
		var l := (p - V(z.c)).rotated(Vector3.UP, -deg_to_rad(z.yaw))
		if absf(l.x) < z.s[0] / 2 and absf(l.y) < z.s[1] / 2 + .5 and absf(l.z) < z.s[2] / 2: return z
	return {}

func area_at(p: Vector3) -> String:
	var z := zone_at(p)
	if z: return z.n
	for a in data.areas: if p.x > a.r[0] and p.x < a.r[2] and p.z > a.r[1] and p.z < a.r[3]: return a.n
	return ""

func _extras() -> void:
	var f := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1.8, 1.2); pm.subdivide_width = 14; pm.subdivide_depth = 6; pm.orientation = PlaneMesh.FACE_Z; pm.center_offset = Vector3(.92, -.62, 0); f.mesh = pm
	flag_mat = ShaderMaterial.new(); flag_mat.shader = load("res://assets/shaders/bendera.gdshader"); f.material_override = flag_mat; f.position = mark("flag"); f.name = "Bendera"; add_child(f)
	for m: Array in [["kelas.room_VIII-B", 2.6, 0.9, 7.0], ["kantor.room_GURU", 2.6, 0.9, 7.0], ["kantor.room_TU", 2.6, 0.9, 6.0], ["rumah_pemain.room", 2.2, 1.0, 6.0], ["warung.counter", 2.0, 0.9, 5.0], ["perpus.room_PERPUS", 2.6, 0.7, 6.0], ["kantin.counter", 2.0, 0.6, 5.0], ["rumah_rangga.door", 1.9, 0.8, 5.0]]:
		var l := OmniLight3D.new(); l.position = mark(m[0]) + Vector3(0, m[1], 0); l.light_energy = m[2]; l.omni_range = m[3]; l.light_color = Color(1, .86, .66); l.distance_fade_enabled = true; l.distance_fade_begin = 35; l.distance_fade_length = 10; add_child(l); l.set_meta("e", m[2]); lamps.append(l)

func update_lamps(hour: float, overcast: float) -> void:
	var night := 1.0 if hour < 6.0 or hour > 17.7 else 0.0
	for l in lamps: l.light_energy = l.get_meta("e") * maxf(night, 0.30 + 0.35 * overcast) * (1.6 if night > 0 else 1.0)

func set_quality(q: int) -> void:
	## 0 Rendah, 1 Sedang, 2 Tinggi, 3 Ultra
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 3072, 4096][q], q < 2); langit.sun.directional_shadow_max_distance = [28.0, 42.0, 60.0, 90.0][q]
	langit.sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][q]
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	langit.env.glow_enabled = q >= 2 and not langit.gl; langit.sun.shadow_enabled = not Setelan.aman; langit.env.glow_intensity = 0.35; langit.env.glow_bloom = 0.02; langit.env.glow_hdr_threshold = 1.1
	for v in veg:
		var mi: MultiMeshInstance3D = v[0]
		match v[1]:
			"grassclump": mi.multimesh.visible_instance_count = int(v[2] * [0.0, .4, .75, 1.0][q]); mi.visible = q > 0; mi.visibility_range_end = [10, 24, 34, 48][q]
			"bush": mi.multimesh.visible_instance_count = int(ceil(v[2] * [.5, .8, 1.0, 1.0][q])); mi.visibility_range_end = [40, 60, 80, 110][q]
			"oilpalm": mi.visibility_range_end = [26, 44, 62, 90][q]
			"oilpalm_lo": mi.visibility_range_begin = [26, 44, 62, 90][q]
