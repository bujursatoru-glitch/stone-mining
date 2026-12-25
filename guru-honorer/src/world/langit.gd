class_name Langit
extends Node3D
## Matahari, langit, kabut, hujan, dan warna GI global menurut jam & cuaca.

var env := Environment.new()
var sun := DirectionalLight3D.new()
var dome := MeshInstance3D.new()
var rain := MeshInstance3D.new()
var sm := ShaderMaterial.new()
var rm := ShaderMaterial.new()
var hour := 7.0
var overcast := 0.0      # 0 cerah .. 1 mendung
var rain_amt := 0.0
var wet := 0.0
var target_overcast := 0.15
var target_rain := 0.0
var indoor := 0.0        # adaptasi mata saat di dalam ruangan
var expo := 1.0
var gl := RenderingServer.get_current_rendering_method() == "gl_compatibility"
var warnai := false      # penyesuaian warna aktif; tanpanya kecerahan dikoreksi lewat pajanan
var _t := 0.0

# [jam, langit_atas, cakrawala, matahari, energi_matahari, ambien_atas, ambien_bawah]
const K := [
	[0.0, Color(.010, .017, .042), Color(.030, .044, .076), Color(.50, .60, .86), .34, Color(.058, .078, .128), Color(.024, .028, .036)],
	[4.9, Color(.026, .040, .090), Color(.120, .112, .136), Color(.50, .60, .86), .26, Color(.080, .098, .150), Color(.034, .037, .044)],
	[5.6, Color(.10, .17, .34), Color(.78, .52, .38), Color(1.0, .60, .38), .45, Color(.27, .29, .39), Color(.12, .105, .095)],
	[6.4, Color(.19, .35, .62), Color(.94, .78, .60), Color(1.0, .75, .50), 1.55, Color(.43, .49, .60), Color(.21, .18, .145)],
	[8.0, Color(.095, .265, .640), Color(.62, .77, .90), Color(1.0, .90, .74), 2.2, Color(.52, .63, .80), Color(.26, .235, .175)],
	[12.0, Color(.070, .230, .620), Color(.54, .72, .89), Color(1.0, .97, .90), 2.7, Color(.60, .71, .86), Color(.31, .285, .215)],
	[15.5, Color(.095, .255, .610), Color(.68, .77, .83), Color(1.0, .91, .74), 2.3, Color(.54, .63, .78), Color(.28, .25, .185)],
	[17.4, Color(.16, .27, .56), Color(1.02, .72, .45), Color(1.0, .71, .44), 1.75, Color(.45, .47, .58), Color(.22, .185, .145)],
	[18.3, Color(.12, .17, .36), Color(.88, .57, .40), Color(1.0, .58, .36), .70, Color(.33, .33, .44), Color(.15, .13, .125)],
	[19.0, Color(.026, .040, .090), Color(.130, .108, .140), Color(.50, .60, .86), .30, Color(.088, .104, .162), Color(.036, .038, .048)],
	[24.0, Color(.010, .017, .042), Color(.030, .044, .076), Color(.50, .60, .86), .34, Color(.058, .078, .128), Color(.024, .028, .036)]]

const SURYA_GL := .27
const AGX_PUTIH := 1.0    # penyangga gambar OpenGL terpotong di 1,0, jadi nilai itulah yang dijadikan putih

func _ready() -> void:
	env.background_mode = Environment.BG_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_energy = 0.0; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.12
	env.adjustment_saturation = 1.14; env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sun.shadow_enabled = true; sun.shadow_blur = 1.2; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.6; sun.light_angular_distance = 0.4; add_child(sun)
	var sp := SphereMesh.new(); sp.radius = 1.0; sp.height = 2.0; sp.radial_segments = 48; sp.rings = 24; dome.mesh = sp; dome.scale = Vector3.ONE * 700.0; dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; dome.extra_cull_margin = 10000
	sm.shader = Mutu.shader("langit"); sm.set_shader_parameter("awan", EnvMat.tex("clouds")); sm.render_priority = -100; dome.material_override = sm; add_child(dome)
	_make_rain(); apply_now()

func _make_rain() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT); var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 1500:
		var c := Color(r.randf(), r.randf(), r.randf(), r.randf())
		for q: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]: st.set_custom(0, c); st.set_uv(Vector2(q.x, q.y)); st.add_vertex(Vector3(q.x, q.y, 0))
	rain.mesh = st.commit(); rm.shader = Mutu.shader("hujan"); rain.material_override = rm; rain.extra_cull_margin = 10000; rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rain.visible = false; add_child(rain)

var _kabut := 1.0
func atur_mutu() -> void:
	var by := int(Setelan.q("bayang")); var ps := int(Setelan.q("pasca"))
	sun.shadow_enabled = by > 0; sun.visible = by > 0; var i := maxi(by - 1, 0)
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 3072, 4096][i], by < 3); sun.directional_shadow_max_distance = [22.0, 40.0, 60.0, 90.0][i]
	sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][i]; sun.directional_shadow_blend_splits = by >= 3; sun.directional_shadow_split_1 = .16; sun.directional_shadow_fade_start = .82; sun.directional_shadow_pancake_size = 40.0
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][i])
	warnai = Setelan.pasca_mesin(); env.adjustment_enabled = warnai; env.set("tonemap_agx_contrast", (1.42 if ps >= 1 else 1.32) - (.12 if gl and Setelan.langsung() else 0.0)); env.set("tonemap_agx_white", AGX_PUTIH if gl and not warnai else 16.29)
	env.glow_enabled = ps >= 2 and warnai; env.glow_intensity = .35; env.glow_bloom = .02; env.glow_hdr_threshold = 1.1
	env.ssao_enabled = Setelan.q("ao") >= 3 and Setelan.ssao_ada(); env.ssao_radius = .7; env.ssao_intensity = 2.2; env.ssao_light_affect = .15
	_kabut = pow(1.0 / Setelan.q("pandang"), .8); rm.set_shader_parameter("jumlah", [.30, .62, 1.0][int(Setelan.q("partikel"))]); apply_now()

func set_weather(o: float, r: float, instant := false) -> void:
	target_overcast = o; target_rain = r
	if instant: overcast = o; rain_amt = r; wet = 1.0 if r > 0.05 else (0.55 if o > 0.6 else 0.0); apply_now()

func _process(d: float) -> void:
	overcast = move_toward(overcast, target_overcast, d * 0.05); rain_amt = move_toward(rain_amt, target_rain, d * 0.08); wet = move_toward(wet, 1.0 if rain_amt > 0.05 else 0.0, d * (0.05 if rain_amt > 0.05 else 0.004))
	expo = lerpf(expo, lerpf(1.0, 1.75, indoor), 1.0 - exp(-d * 2.2))
	var c := get_viewport().get_camera_3d()
	if c: dome.global_position = c.global_position; rain.global_position = c.global_position
	_t -= d
	if _t <= 0: _t = 0.1; apply_now()

func apply_now() -> void:
	var i := 0
	while i < K.size() - 2 and hour >= K[i + 1][0]: i += 1
	var a: Array = K[i]; var b: Array = K[i + 1]; var t: float = clampf((hour - a[0]) / (b[0] - a[0]), 0, 1); t = t * t * (3 - 2 * t)
	var top: Color = a[1].lerp(b[1], t); var hor: Color = a[2].lerp(b[2], t); var sc: Color = a[3].lerp(b[3], t); var se: float = lerpf(a[4], b[4], t); var sky: Color = a[5].lerp(b[5], t); var gnd: Color = a[6].lerp(b[6], t)
	var o := overcast; var lum := sky.get_luminance(); var grey := Color(.80, .86, .92) * lum * 0.92
	var g2 := (Color(.74, .79, .84) * hor.get_luminance() * 0.86).lerp(hor * 0.88, .38); top = top.lerp(g2 * 0.82, o); hor = hor.lerp(g2, o); sky = sky.lerp(grey, o * 0.85); gnd = gnd.lerp(gnd * 0.85, o); se *= lerpf(1.0, 0.10, smoothstep(0.25, 1.0, o))
	var day := hour > 5.35 and hour < 18.65; var h2 := (hour - 6.0) / 12.2 * PI; var el := sin(h2) if day else 0.75
	var dir := Vector3(cos(h2) * 0.92, maxf(sin(h2), 0.03), 0.42).normalized() if day else Vector3(-0.4, 0.8, 0.45).normalized()
	sun.look_at_from_position(dir * 50, Vector3.ZERO); sun.light_color = sc; var kuat_surya := se * (clampf(el * 6.0 + 0.15, 0, 1) if day else 1.0);
	# OpenGL menjumlahkan cahaya matahari sesudah pengodean sRGB, sehingga energinya diperkecil agar hasil akhirnya setara.
	sun.light_energy = kuat_surya * (SURYA_GL * (.8 if Setelan.langsung() else 1.0) if gl else 1.0); sun.shadow_opacity = lerpf(1.0, 0.75, o)
	var nightf := clampf((5.6 - hour) / 0.8, 0, 1) if hour < 12 else clampf((hour - 18.5) / 0.7, 0, 1)
	sm.set_shader_parameter("top", _v(top)); sm.set_shader_parameter("hor", _v(hor)); sm.set_shader_parameter("sun_c", _v(sc) * minf(se, 1.6) * (1.0 - o * 0.9) * (0.0 if not day else 1.0)); sm.set_shader_parameter("sun_d", dir); sm.set_shader_parameter("cover", lerpf(0.40, 1.02, o)); sm.set_shader_parameter("night", nightf * (1.0 - o))
	var cl := _v(sky) * 1.25 + _v(sc) * se * 0.16; sm.set_shader_parameter("cl_a", cl); sm.set_shader_parameter("cl_b", _v(sky) * lerpf(0.78, 0.62, o) + _v(hor) * 0.12)
	RenderingServer.global_shader_parameter_set("g_sun_d", dir); RenderingServer.global_shader_parameter_set("g_sun_c", _v(sun.light_color.srgb_to_linear()) * kuat_surya); RenderingServer.global_shader_parameter_set("g_sky", _v(sky)); RenderingServer.global_shader_parameter_set("g_gnd", _v(gnd)); RenderingServer.global_shader_parameter_set("g_hor", _v(hor)); RenderingServer.global_shader_parameter_set("g_wet", wet)
	env.background_color = hor; env.fog_light_color = hor.lerp(sky, 0.35 + 0.25 * clampf(1.0 - absf(hour - 18.2), 0.0, 1.0)); env.fog_density = _kabut * lerpf(0.0022, 0.0075, maxf(o * 0.5, rain_amt)) + (0.0022 if hour < 7.2 and hour > 5 else 0.0)
	# fajar dan senja: OpenGL tanpa penyesuaian warna lebih gelap di layar ponsel
	var remang := maxf(1.0 - absf(hour - 5.7) / 1.0, 1.0 - absf(hour - 18.4) / 0.9) if (absf(hour - 5.7) < 1.0 or absf(hour - 18.4) < 0.9) else 0.0
	# mata menyesuaikan diri saat fajar dan senja: tanah terang, langit tetap pada warnanya
	var adaptasi := lerpf(1.0, 1.75, remang * (1.0 - indoor))
	env.tonemap_exposure = 1.18 * expo * lerpf(1.0, 1.95, nightf) * adaptasi
	sm.set_shader_parameter("energi", 1.0 / lerpf(1.0, adaptasi, .7))
	env.fog_light_energy = 1.0 / lerpf(1.0, adaptasi, .55)
	rain.visible = rain_amt > 0.02; rm.set_shader_parameter("kuat", rain_amt); rm.set_shader_parameter("rmin", 6.5 * indoor)

func _v(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)
