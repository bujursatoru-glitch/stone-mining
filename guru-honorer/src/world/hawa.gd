class_name Hawa
extends Node3D
## Partikel suasana: daun gugur, debu di sinar jendela, asap dapur, kunang-kunang, dan percik hujan.
## Memakai CPUParticles3D karena partikel GPU tidak stabil di sebagian ponsel OpenGL.

var dunia: Dunia
var _daun: CPUParticles3D
var _debu: CPUParticles3D
var _kunang: CPUParticles3D
var _percik: CPUParticles3D
var _asap: Array[CPUParticles3D] = []
var _tk := 1

func siapkan(d: Dunia) -> void:
	dunia = d
	_daun = _buat(26, 7.0, Vector3(11, 1, 11), Vector2(.05, .09), Color(.62, .60, .22), .95, false)
	_daun.direction = Vector3(.5, -1, .2)
	_daun.initial_velocity_min = .25
	_daun.initial_velocity_max = .6
	_daun.gravity = Vector3(.06, -.16, 0)
	_daun.angular_velocity_min = -120
	_daun.angular_velocity_max = 120
	_debu = _buat(34, 6.0, Vector3(3.2, 1.3, 3.2), Vector2(.008, .016), Color(1, .93, .78), .55)
	_debu.gravity = Vector3(0, -.004, 0)
	_debu.initial_velocity_max = .05
	_kunang = _buat(22, 5.0, Vector3(9, 1.0, 9), Vector2(.03, .05), Color(.86, 1.0, .42), 1.0)
	_kunang.gravity = Vector3.ZERO
	_kunang.initial_velocity_min = .1
	_kunang.initial_velocity_max = .35
	_percik = _buat(60, .32, Vector3(7, .02, 7), Vector2(.03, .055), Color(.86, .90, .95), .5)
	_percik.direction = Vector3.UP
	_percik.initial_velocity_min = .5
	_percik.initial_velocity_max = 1.1
	_percik.gravity = Vector3(0, -7, 0)
	for p: Vector3 in [dunia.mark("warung.seller") + Vector3(1.9, 2.7, -1.6), dunia.mark("rumah_a.room") + Vector3(-1.2, 3.6, -2.8), dunia.mark("rumah_rangga.room") + Vector3(-1, 3.3, 1.4)]:
		var a := _buat(12, 4.5, Vector3(.08, .02, .08), Vector2(.45, .8), Color(.80, .80, .80), .16)
		a.position = p
		a.gravity = Vector3(.10, .16, .03)
		a.initial_velocity_min = .3
		a.initial_velocity_max = .5
		a.direction = Vector3.UP
		a.spread = 12
		a.visibility_range_end = 70
		a.emitting = true
		_asap.append(a)
		var k := Curve.new()
		k.add_point(Vector2(0, .3))
		k.add_point(Vector2(1, 1))
		a.scale_amount_curve = k

func _buat(n: int, umur: float, kotak: Vector3, besar: Vector2, w: Color, a: float, bulat := true) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = umur
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = kotak
	p.spread = 180
	p.local_coords = false
	p.preprocess = umur * .6
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.scale_amount_min = besar.x
	p.scale_amount_max = besar.y
	p.angle_max = 360
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if bulat: m.albedo_texture = _bulat()
	else: q.size = Vector2(1, .5)
	q.material = m
	p.mesh = q
	p.color = Color(w, a)
	var r := Gradient.new()
	r.offsets = PackedFloat32Array([0, .15, .8, 1])
	r.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = r
	add_child(p)
	return p

func atur_mutu() -> void:
	_tk = int(Setelan.q("partikel"))
	var k: float = [0.0, .5, 1.0][_tk]
	for x: Array in [[_daun, 26], [_debu, 34], [_kunang, 22], [_percik, 60]]:
		x[0].amount = maxi(1, int(x[1] * k))
		x[0].visible = _tk > 0
		if _tk == 0: x[0].emitting = false
	for a in _asap:
		a.visible = _tk > 0
		a.emitting = _tk > 0

func _process(_d: float) -> void:
	if _tk == 0: return
	var c := get_viewport().get_camera_3d()
	if c == null: return
	var L: Langit = dunia.langit
	var p := c.global_position
	var dalam := L.indoor > .8
	var siang := L.hour > 6.0 and L.hour < 18.0
	var depan := p - c.global_basis.z * 5.0
	_atur(_daun, not dalam and siang and L.rain_amt < .3, Vector3(depan.x, p.y + 3.2, depan.z))
	_atur(_debu, dalam and siang and L.overcast < .7, p - c.global_basis.z * 2.4)
	_atur(_kunang, not dalam and (L.hour > 18.6 or L.hour < 5.2) and L.rain_amt < .1, Vector3(depan.x, dunia.tinggi_tanah(depan) + 1.1, depan.z))
	_atur(_percik, not dalam and L.rain_amt > .25, Vector3(depan.x, dunia.tinggi_tanah(depan) + .03, depan.z))
	for a in _asap: a.emitting = siang

func _atur(p: CPUParticles3D, on: bool, pos: Vector3) -> void:
	p.global_position = pos
	if p.emitting != on: p.emitting = on

static func _bulat() -> GradientTexture2D:
	var gr := Gradient.new()
	gr.set_color(0, Color.WHITE)
	gr.set_color(1, Color(1, 1, 1, 0))
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(.5, .5)
	g.fill_to = Vector2(.5, 0)
	g.width = 32
	g.height = 32
	g.gradient = gr
	return g
