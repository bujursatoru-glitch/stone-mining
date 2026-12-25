class_name Satwa
extends Node3D
## Ayam kampung yang mengais dan kabur bila didekati, serta kawanan burung di langit.

const RUMAH := [Vector3(-124, 0, 14), Vector3(-111, 0, 26), Vector3(-76, 0, 27), Vector3(-141, 0, 14), Vector3(58, 0, -30), Vector3(-54, 0, 13)]
var dunia: Dunia
var _ayam: Array[Dictionary] = []
var _burung := MultiMeshInstance3D.new()
var _t := 0.0
var _r := RandomNumberGenerator.new()
var _siap := false

func siapkan(d: Dunia) -> void:
	dunia = d
	_r.seed = 21
	for i in RUMAH.size():
		for j in 3:
			var m := MeshInstance3D.new()
			m.mesh = EnvMat.mesh_of("ayam_jago" if j == 0 else "ayam")
			m.visibility_range_end = 45
			add_child(m)
			_ayam.append({"n": m, "rumah": RUMAH[i], "p": RUMAH[i], "tuju": RUMAH[i], "s": 1.1 if j == 0 else _r.randf_range(.72, .95), "y": _r.randf() * TAU, "v": 0.0, "t": _r.randf() * 4, "f": _r.randf() * 9})
	_kawanan()

func _kawanan() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(0, 0, .18), Vector3(-.5, 0, -.04), Vector3(0, 0, -.10), Vector3(0, 0, .18), Vector3(0, 0, -.10), Vector3(.5, 0, -.04)]:
		st.set_uv(Vector2(absf(v.x) * 2, 0))
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 9
	for i in 9:
		var baris := (i + 1) / 2
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((i % 2 * 2 - 1) * baris * 1.5 + _r.randf_range(-.4, .4), _r.randf_range(-.6, .6), -baris * 1.6)))
	_burung.multimesh = mm
	_burung.material_override = Mutu.bahan("burung")
	_burung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burung.extra_cull_margin = 4
	add_child(_burung)

func atur_mutu() -> void:
	## tingkat partikel rendah: seekor ayam per halaman, tanpa bayangan
	var tk := int(Setelan.q("partikel"))
	for i in _ayam.size():
		_ayam[i].on = i % 3 <= tk
		_ayam[i].n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tk > 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(d: float) -> void:
	_t += d
	var c := get_viewport().get_camera_3d()
	if c == null: return
	if not _siap: _sebar()
	var siang := dunia.langit.hour > 5.6 and dunia.langit.hour < 18.4 and dunia.langit.rain_amt < .2
	_burung.visible = siang
	var a := _t * .055
	_burung.position = Vector3(-30 + cos(a) * 120, 34 + sin(a * 3) * 5, 5 + sin(a) * 75)
	_burung.rotation = Vector3(0, -a + PI, -.18)
	var orang := get_tree().get_first_node_in_group("pemain") as Node3D
	for k in _ayam:
		k.n.visible = siang and k.get("on", true)
		if k.n.visible and k.p.distance_squared_to(c.global_position) < 2300: _satu(k, d, orang)

func _sebar() -> void:
	_siap = true
	for k in _ayam:
		for _i in 12:
			var p: Vector3 = k.rumah + Vector3(_r.randf_range(-3, 3), 0, _r.randf_range(-3, 3))
			if _bebas(p):
				k.p = p
				break
		k.tuju = k.p
		_tempel(k, 0.0)

func _satu(k: Dictionary, d: float, orang: Node3D) -> void:
	var lari := orang != null and orang.global_position.distance_squared_to(k.p) < 4.0
	k.t -= d
	if lari:
		var v: Vector3 = k.p - orang.global_position
		v.y = 0
		k.tuju = k.p + v.normalized() * 3.5
		k.t = 1.2
	elif k.t <= 0:
		k.t = _r.randf_range(1.5, 6.0)
		k.tuju = k.rumah + Vector3(_r.randf_range(-4, 4), 0, _r.randf_range(-4, 4)) if _r.randf() < .55 else k.p
	var s: Vector3 = k.tuju - k.p
	s.y = 0
	var jalan := s.length() > .15
	k.v = move_toward(k.v, (2.6 if lari else .55) if jalan else 0.0, d * 5)
	if jalan:
		k.y = lerp_angle(k.y, atan2(s.x, s.z), 1 - exp(-d * 7))
		var ke: Vector3 = k.p + Vector3(sin(k.y), 0, cos(k.y)) * k.v * d
		if _bebas(ke): k.p = ke
		else: k.tuju = k.rumah
	k.f += d * (3.0 + k.v * 9.0)
	_tempel(k, 0.0 if jalan else maxf(0.0, sin(k.f * .9)) * float(sin(k.f * .21) > -.2))

func _tempel(k: Dictionary, patuk: float) -> void:
	var b := Basis(Vector3.UP, k.y) * Basis(Vector3.RIGHT, patuk * .85 + sin(k.f * 2) * .05 * minf(1, k.v))
	k.n.transform = Transform3D(b.scaled(Vector3.ONE * k.s), k.p + Vector3.UP * (dunia.tinggi_tanah(k.p) + absf(sin(k.f)) * .018 * minf(1, k.v * 2)))

func _bebas(p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p + Vector3.UP * (.35 + dunia.tinggi_tanah(p))
	return get_world_3d().direct_space_state.intersect_point(q, 1).is_empty()
