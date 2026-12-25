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
var veg: Array = []          # [MultiMeshInstance3D atau mesh gabungan, nama, jumlah penuh]
var bayang_gedung: Array[MeshInstance3D] = []
var prop: Array = []         # [GeometryInstance3D, kelas kecil/besar/tiang, porsi cahaya langit]
var gedung: Array[GeometryInstance3D] = []
var kontak: MultiMeshInstance3D
var cermin: Cermin
var tag := {}                # penanda properti -> Transform3D
var buildings := {}
var flag_mat: ShaderMaterial
var lamps: Array[OmniLight3D] = []
var pintu: Array[Pintu] = []
var satwa := Satwa.new()
var hawa := Hawa.new()
var _tinggi: PackedFloat32Array   # peta tinggi tanah

func build() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")); add_child(langit)
	progress.emit(.05, "Menyiapkan medan"); await _frame(); _terrain()
	progress.emit(.2, "Membangun sekolah dan desa"); await _frame()
	for b in data.b:
		var s: Node3D = (load("res://assets/env/%s.glb" % b.n) as PackedScene).instantiate(); add_child(s); s.position = V(b.p); s.rotation_degrees.y = b.yaw; EnvMat.apply(s, b.n); buildings[b.id] = s
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			gedung.append(mi)
			bayang_gedung.append(_mesh_bayangan(mi))
	progress.emit(.45, "Menata perabot"); await _frame(); _props()
	progress.emit(.6, "Menanam pepohonan"); await _frame(); _veg()
	progress.emit(.8, "Memasang batas dan jalan"); await _frame(); _collision(); _penghalang(); _graph(); _extras(); _pintu(); add_child(satwa); satwa.siapkan(self); add_child(hawa); hawa.siapkan(self)

func _frame() -> void: if is_inside_tree(): await get_tree().process_frame
static func V(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func mark(n: String) -> Vector3: return V(data.marks[n]) if data.marks.has(n) else node_pos(n)
func node_pos(n: String) -> Vector3: return V(data.nodes[n])

func _terrain() -> void:
	var m := ShaderMaterial.new(); m.shader = Mutu.shader("tanah")
	for k in {"splat": "splat", "t_g": "grass", "t_l": "laterite", "t_a": "asphalt", "t_c": "concrete", "n_l": "laterite_n", "n_a": "asphalt_n", "awan": "clouds"}.keys(): m.set_shader_parameter(k, EnvMat.tex({"splat": "splat", "t_g": "grass", "t_l": "laterite", "t_a": "asphalt", "t_c": "concrete", "n_l": "laterite_n", "n_a": "asphalt_n", "awan": "clouds"}[k]))
	var t: Node3D = load("res://assets/env/terrain.glb").instantiate(); add_child(t)
	for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false): mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hm := ShaderMaterial.new(); hm.shader = Mutu.shader("hutan"); hm.set_shader_parameter("awan", EnvMat.tex("clouds")); var h: Node3D = load("res://assets/env/bukit.glb").instantiate(); add_child(h)
	for mi: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false): mi.material_override = hm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var k: Node3D = load("res://assets/env/kabel.glb").instantiate(); add_child(k); EnvMat.apply(k, "kabel")
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(26, 260); w.mesh = pm; w.position = Vector3(88, -.95, 16); var wm := ShaderMaterial.new(); wm.shader = Mutu.shader("air"); wm.set_shader_parameter("nrm", EnvMat.tex("water_n")); w.material_override = wm; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.layers = 2; add_child(w)
	cermin = Cermin.new(); add_child(cermin); cermin.pasang(w, wm)

func _mm(n: String, xf: Array, amb: float, parent: Node3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = EnvMat.mesh_of(n, amb); mm.instance_count = xf.size()
	for i in xf.size(): mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; parent.add_child(mi)
	return mi

static var _m_bayangan := StandardMaterial3D.new()
static func _mesh_bayangan(mi: MeshInstance3D) -> MeshInstance3D:
	## Bangunan punya belasan material. Untuk peta bayangan material tidak penting, jadi cukup satu mesh berisi posisi saja.
	var kasar := ArrayMesh.new()
	for i in mi.mesh.get_surface_count():
		if mi.get_active_material(i) == EnvMat.get_mat("glass"): continue
		var a := mi.mesh.surface_get_arrays(i)
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
		b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
		kasar.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	var semua := []
	semua.resize(Mesh.ARRAY_MAX)
	semua[Mesh.ARRAY_VERTEX] = kasar.get_faces()
	var st := SurfaceTool.new()
	st.create_from_arrays(semua)
	st.index()
	st.set_material(_m_bayangan)
	var h := MeshInstance3D.new()
	h.mesh = st.commit()
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.add_child(h)
	return h

static func _segitiga(m: ArrayMesh) -> int:
	var n := 0
	for i in m.get_surface_count(): n += maxi(m.surface_get_array_index_len(i), 0) / 3
	return n

func _gabung(isi: Array) -> MeshInstance3D:
	## [[Mesh, Transform3D], ...] menjadi satu mesh dengan satu permukaan per material
	var st := {}
	for x: Array in isi:
		var me: Mesh = x[0]
		for i in me.get_surface_count():
			var m := me.surface_get_material(i)
			if not st.has(m):
				st[m] = SurfaceTool.new()
				st[m].begin(Mesh.PRIMITIVE_TRIANGLES)
			st[m].append_from(me, i, x[1])
	var hasil := ArrayMesh.new()
	for m: Material in st:
		st[m].set_material(m)
		st[m].commit(hasil)
	var mi := MeshInstance3D.new()
	mi.mesh = hasil
	add_child(mi)
	return mi

func _props() -> void:
	var g := {}
	for p in data.props:
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(p.yaw)).scaled(Vector3.ONE * float(p.s)), V(p.p))
		if p.has("tag"): tag[p.tag] = t
		var k := "%s|%s|%d|%d" % [p.n, p.amb, floori(p.p[0] / 60.0), floori(p.p[2] / 60.0)]; if not g.has(k): g[k] = []
		g[k].append(t)
	# Benda sederhana digabung menurut petak dan material supaya satu ruangan cukup beberapa draw call.
	var gabung := {}
	for k: String in g:
		var q := k.split("|")
		var me := EnvMat.mesh_of(q[0], float(q[1]))
		if _segitiga(me) > 300 or _segitiga(me) * g[k].size() > 2000:
			# yang rumit atau banyak (pagar) tetap memakai MultiMesh karena punya versi sederhana untuk jarak jauh
			prop.append([_mm(q[0], g[k], float(q[1]), self), "kecil" if q[0] in KECIL else "besar", float(q[1])])
			continue
		var kelas := "tiang" if q[0] in ["pole", "flagpole"] else ("kecil" if q[0] in KECIL else "besar")
		var kk := "%s|%s|%s|%s" % [kelas, "dalam" if float(q[1]) < .9 else "luar", q[2], q[3]]
		if not gabung.has(kk): gabung[kk] = []
		for t: Transform3D in g[k]: gabung[kk].append([me, t])
	for k: String in gabung: prop.append([_gabung(gabung[k]), k.get_slice("|", 0), .5 if k.get_slice("|", 1) == "dalam" else 1.0])
	_bayangan_kontak()

const BERKAKI := ["chair", "stool", "desk", "table", "tdesk", "shelf", "cupboard", "motor", "bed", "pot", "bucket", "chair_broken", "stove"]
func _bayangan_kontak() -> void:
	## Bercak gelap lembut di bawah perabot supaya tidak tampak mengambang.
	var xf: Array[Transform3D] = []
	for p in data.props:
		if not p.n in BERKAKI: continue
		var ab := EnvMat.mesh_of(p.n).get_aabb(); var t := Transform3D(Basis(Vector3.UP, deg_to_rad(p.yaw)).scaled(Vector3.ONE * float(p.s)), V(p.p))
		var c := t * Vector3(ab.get_center().x, 0, ab.get_center().z); xf.append(Transform3D(t.basis * Basis.from_scale(Vector3(ab.size.x * 1.35, 1, ab.size.z * 1.35)), c + Vector3(0, .008, 0)))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = PlaneMesh.new(); (mm.mesh as PlaneMesh).size = Vector2.ONE; mm.instance_count = xf.size()
	for i in xf.size(): mm.set_instance_transform(i, xf[i])
	kontak = MultiMeshInstance3D.new(); kontak.multimesh = mm; var m := Mutu.bahan("bayang"); m.render_priority = -1; m.set_shader_parameter("kuat", .42); m.set_shader_parameter("kotak", 1.0); kontak.material_override = m; kontak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(kontak)

const RENDAH := ["grassclump", "alang", "pakis", "keladi", "kembang", "bush"]   # tumbuhan tanah: tidak punya versi jauh
const PUNYA_LO := ["tree_a", "tree_b", "akasia", "meranti", "bambu", "oilpalm"]
const POHON_GABUNG := ["tree_a", "tree_b", "akasia", "meranti"]   # versi jauhnya memakai material yang sama, jadi bisa digabung

static func _rona(p: Vector3) -> int:
	## rona daun per pohon (0-7), rumusnya sama dengan daun.gdshader
	return int(fposmod(floorf(p.x * 3.0) * .618034 + floorf(p.z * 3.0) * .754878, 1.0) * 8.0)

var _jauh := {}
func _pohon_jauh(n: String, rona: int) -> Mesh:
	## mesh pohon jauh dengan rona daun yang sudah tersimpan di warna titiknya
	var k := "%s|%d" % [n, rona]
	if _jauh.has(k): return _jauh[k]
	var asal := EnvMat.mesh_of(n + "_lo")
	var f := Color(.86, .95, .80).lerp(Color(1.12, 1.05, .92), (rona + .5) / 8.0)
	var h := ArrayMesh.new()
	for i in asal.get_surface_count():
		var a := asal.surface_get_arrays(i)
		var m: ShaderMaterial = asal.surface_get_material(i)
		if m == EnvMat.get_mat("leaves2"):
			var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for x in c.size(): c[x] = Color(c[x].r * f.r / 1.12, c[x].g * f.g / 1.12, c[x].b * f.b / 1.12, c[x].a)
			a[Mesh.ARRAY_COLOR] = c
			if not _jauh.has("daun"):
				_jauh["daun"] = Mutu.bahan("daun")
				_jauh["daun"].set_shader_parameter("tex", EnvMat.tex("leaves2"))
				_jauh["daun"].set_shader_parameter("rona_titik", 1.0)
			m = _jauh["daun"]
		h.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		h.surface_set_material(i, m)
	_jauh[k] = h
	return h

func _veg() -> void:
	var g := {}
	var jauh := {}
	for n: String in data.veg:
		var c := 20.0 if n in RENDAH else CELL
		for v in data.veg[n]:
			var k := "%s|%d|%d" % [n, floori(v[0] / c), floori(v[2] / c)]; if not g.has(k): g[k] = []
			g[k].append(v)
	for k: String in g:
		var n := k.get_slice("|", 0); var c := 20.0 if n in RENDAH else CELL; var o := Vector3((int(k.get_slice("|", 1)) + .5) * c, 0, (int(k.get_slice("|", 2)) + .5) * c); var xf := []
		for v in g[k]: xf.append(Transform3D(Basis(Vector3.UP, v[3]).scaled(Vector3.ONE * v[4]), Vector3(v[0], v[1], v[2]) - o))
		var mi := _mm(n, xf, 1.0, self); mi.position = o; veg.append([mi, n, xf.size()])
		if n in POHON_GABUNG:
			var kc := k.trim_prefix(n + "|")
			if not jauh.has(kc): jauh[kc] = {"o": o, "isi": [], "dekat": []}
			var j: Dictionary = jauh[kc]
			j.dekat.append(mi)
			for x: Transform3D in xf: j.isi.append([_pohon_jauh(n, _rona(x.origin + o)), x])
		elif n in PUNYA_LO: var lo := _mm(n + "_lo", xf, 1.0, self); lo.position = o; veg.append([lo, n + "_lo", xf.size()])
	for k: String in jauh:
		var lo := _gabung(jauh[k].isi)
		lo.position = jauh[k].o
		veg.append([lo, "pohon_lo", 1])
		# versi dekat hanya tampil selama gabungan jauhnya tersembunyi, jadi pergantiannya selalu pas
		for m: MultiMeshInstance3D in jauh[k].dekat: m.visibility_parent = m.get_path_to(lo)
	var h := {}   # garis hutan di bukit, dibagi per arah supaya yang di belakang kamera tidak digambar
	for v in data.hutan:
		var k := int(fposmod(atan2(v[2] - 16.0, v[0] + 32.0), TAU) / TAU * 10.0); if not h.has(k): h[k] = []
		h[k].append(Transform3D(Basis(Vector3.UP, v[3]) * Basis.from_scale(Vector3(v[4], v[5], 1)), Vector3(v[0], v[1], v[2])))
	for k in h: veg.append([_mm("garishutan", h[k], 1.0, self), "garishutan", h[k].size()])

func _box(c: Vector3, s: Vector3, yaw: float) -> void:
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = s; cs.shape = b; cs.position = c; cs.rotation_degrees.y = yaw; body.add_child(cs)

func _collision() -> void:
	for c in data.col: _box(Vector3(c[0], c[1], c[2]), Vector3(maxf(c[3], .04), maxf(c[4], .04), maxf(c[5], .04)), c[6])
	for r in data.ramp:
		var a := V(r.a); var b := V(r.b); var d := b - a; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(r.w, .1, d.length() + .1); cs.shape = bx; var xf := Transform3D.IDENTITY.looking_at(d); xf.origin = (a + b) / 2 - xf.basis.y * .05; cs.transform = xf; body.add_child(cs)
	var h: Dictionary = data.h; var f := FileAccess.get_file_as_bytes("res://data/height.bin").to_float32_array(); var hs := HeightMapShape3D.new(); hs.map_width = int(h.nx); hs.map_depth = int(h.nz); _tinggi = f; var q := PackedFloat32Array(); q.resize(f.size())
	for i in f.size(): q[i] = f[i] / h.g
	hs.map_data = q; var cs := CollisionShape3D.new(); cs.shape = hs; cs.scale = Vector3.ONE * float(h.g); cs.position = Vector3(h.x0 + (h.nx - 1) * h.g / 2.0, 0, h.z0 + (h.nz - 1) * h.g / 2.0); body.add_child(cs); add_child(body)

func tinggi_tanah(p: Vector3) -> float:
	var h: Dictionary = data.h
	var x := clampf((p.x - h.x0) / h.g, 0, h.nx - 1.001)
	var z := clampf((p.z - h.z0) / h.g, 0, h.nz - 1.001)
	var i := int(x)
	var j := int(z) * int(h.nx)
	var fx := x - i
	return lerpf(lerpf(_tinggi[j + i], _tinggi[j + i + 1], fx), lerpf(_tinggi[j + i + int(h.nx)], _tinggi[j + i + int(h.nx) + 1], fx), z - int(z))

func _pintu() -> void:
	var yaw := {}
	for b in data.b: yaw[b.id] = float(b.yaw)
	for m: String in data.marks:
		if not ".engsel_" in m: continue
		var p := Pintu.buat("pintu_rumah" if m.ends_with("rumah") else "pintu", mark(m), yaw[m.get_slice(".", 0)], m.replace(".engsel_", "."), .7)
		add_child(p)
		pintu.append(p)

func _penghalang() -> void:
	## Dinding sekolah dan rumah dipakai sebagai penghalang: benda di baliknya tidak dikirim ke GPU sama sekali.
	get_viewport().use_occlusion_culling = true
	for b in data.b:
		var vs := PackedVector3Array(); var ix := PackedInt32Array()
		for c: Array in EnvMat.info(b.n).get("col", []):
			if c[4] < 2.0 or maxf(c[3], c[5]) < .8: continue
			var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(c[6])), Vector3(c[0], c[1], c[2])); var h := Vector3(maxf(c[3], .05), c[4], maxf(c[5], .05)) * .5; var o := vs.size()
			for i in 8: vs.append(xf * (h * Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)))
			for i: int in [0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3]: ix.append(o + i)
		if vs.is_empty(): continue
		var oc := ArrayOccluder3D.new(); oc.set_arrays(vs, ix); var oi := OccluderInstance3D.new(); oi.occluder = oc; oi.position = V(b.p); oi.rotation_degrees.y = b.yaw; add_child(oi)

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
	flag_mat = Mutu.bahan("bendera"); f.material_override = flag_mat; f.position = mark("flag"); f.name = "Bendera"; add_child(f)
	for m: Array in [["kelas.room_VIII-B", 2.6, 0.9, 7.0], ["kantor.room_GURU", 2.6, 0.9, 7.0], ["kantor.room_TU", 2.6, 0.9, 6.0], ["rumah_pemain.room", 2.2, 1.0, 6.0], ["warung.counter", 2.0, 0.9, 5.0], ["perpus.room_PERPUS", 2.6, 0.7, 6.0], ["kantin.counter", 2.0, 0.6, 5.0], ["rumah_rangga.door", 1.9, 0.8, 5.0]]:
		var l := OmniLight3D.new(); l.position = mark(m[0]) + Vector3(0, m[1], 0); l.light_energy = m[2]; l.omni_range = m[3]; l.light_color = Color(1, .86, .66); l.distance_fade_enabled = true; l.distance_fade_begin = 35; l.distance_fade_length = 10; add_child(l); l.set_meta("e", m[2]); lamps.append(l)

func update_lamps(hour: float, overcast: float) -> void:
	var night := 1.0 if hour < 6.0 or hour > 17.7 else 0.0
	for l in lamps: l.light_energy = l.get_meta("e") * maxf(night, 0.30 + 0.35 * overcast) * (1.6 if night > 0 else 1.0)

const KECIL := ["papers", "books", "laptop", "broom", "lamp", "fish", "bucket", "pot", "chair", "stool"]
func atur_mutu() -> void:
	## Terapkan Setelan.g pada isi dunia. Dipanggil saat mulai dan setiap kali pemain menekan Terapkan.
	var by := int(Setelan.q("bayang")); var jp := Setelan.q("pandang"); var padat := Setelan.q("veg"); var ada := GeometryInstance3D.SHADOW_CASTING_SETTING_ON; var tanpa := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	langit.atur_mutu(); satwa.atur_mutu(); hawa.atur_mutu(); cermin.aktif = Setelan.q("pantul") >= 2 and Setelan.q("shader") >= 1
	for m in gedung: m.visibility_range_end = 260.0 * jp; m.visibility_range_end_margin = 6; m.cast_shadow = tanpa
	for m in bayang_gedung: m.visible = by >= 1; m.visibility_range_end = 260.0 * jp
	for p in prop:
		var mi: GeometryInstance3D = p[0]; var dalam: bool = p[2] < .9; var kecil: bool = p[1] == "kecil"
		mi.visibility_range_end = 460.0 * jp if p[1] == "tiang" else ((26.0 if kecil else 48.0) * jp + 8.0 if dalam else (50.0 if kecil else 105.0) * jp); mi.visibility_range_end_margin = 3
		mi.cast_shadow = ada if by >= (3 if dalam or kecil else 2) else tanpa
	kontak.visible = Setelan.q("ao") >= 2; kontak.visibility_range_end = 0.0
	for l in lamps: l.distance_fade_begin = 40.0 * jp; l.distance_fade_length = 10; l.visible = true
	for v in veg:
		var mi: GeometryInstance3D = v[0]; var n: int = v[2]; mi.cast_shadow = tanpa; mi.visibility_range_end_margin = 5; mi.visible = true
		var j: String = v[1]; var dekat := (48.0 if j.begins_with("bambu") else 58.0) * jp
		if j == "garishutan": continue
		if j in ["grassclump", "alang", "pakis", "keladi"]:
			mi.multimesh.visible_instance_count = int(n * padat); mi.visible = padat > .02; mi.visibility_range_end = (40.0 if j == "grassclump" else 62.0) * jp * lerpf(.6, 1.0, padat)
		elif j in RENDAH: mi.multimesh.visible_instance_count = ceili(n * lerpf(.35, 1.0, padat)); mi.visibility_range_end = 90.0 * jp; mi.cast_shadow = ada if by >= 3 else tanpa
		elif j.ends_with("_lo"): mi.visibility_range_begin = dekat; mi.visibility_range_end = 420.0 * jp
		elif j in PUNYA_LO: mi.visibility_range_end = dekat if mi.visibility_parent.is_empty() else 0.0; mi.cast_shadow = ada if by >= (1 if j == "tree_a" else 2) else tanpa
		else: mi.visibility_range_end = 220.0 * jp; mi.cast_shadow = ada if by >= 2 else tanpa
	get_tree().call_group("tokoh", "atur_mutu")
	get_tree().call_group("blob", "set_visible", by == 0 or Setelan.q("ao") >= 2)
