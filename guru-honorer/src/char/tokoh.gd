class_name Tokoh
extends Node3D
## Karakter 3D: model, animasi, ekspresi, kedipan, gerak bibir, dan arah pandang.

const TONE := [Color(1.10, 1.08, 1.06), Color(1, 1, 1), Color(.86, .82, .78), Color(.68, .61, .56)]
const LOOPLESS := ["nod", "greet", "wave"]
static var _lib: AnimationLibrary
static var _sit_y := {}
static var _blob: ShaderMaterial
var id := ""
var model: Node3D
var skel: Skeleton3D
var ap: AnimationPlayer
var badan: MeshInstance3D
var muka := {}          # nama morph -> indeks
var pandang: Pandang
var anim := ""
var mood := ""
var bicara := 0.0
var hips := .85
var tinggi := 1.6
var lihat: Variant = null  # Vector3 atau Node3D
var _kedip := 2.0
var _acc := 0.0
var _w := {}
var _amb := -1.0
var _meshes: Array[MeshInstance3D] = []
var _mats: Array = []
var _kembali := ""
var _kertas: MeshInstance3D

class Pandang extends SkeletonModifier3D:
	var yaw := 0.0
	var pitch := 0.0
	var hb := -1
	var nb := -1
	func _process_modification() -> void:
		var s := get_skeleton()
		if s == null or (absf(yaw) < .002 and absf(pitch) < .002): return
		if hb < 0: hb = s.find_bone("head"); nb = s.find_bone("neck")
		for b: Array in [[nb, .4], [hb, .6]]: s.set_bone_pose_rotation(b[0], Quaternion(Vector3.UP, yaw * b[1]) * Quaternion(Vector3.RIGHT, pitch * b[1]) * s.get_bone_pose_rotation(b[0]))

func siapkan(cid: String, outfit := "", tone := Color.WHITE) -> Tokoh:
	id = cid; var inf := CharMat.info(cid); hips = inf.hips; tinggi = inf.h
	model = (load("res://assets/char/%s.glb" % cid) as PackedScene).instantiate(); add_child(model); _mats = CharMat.apply(model, cid, outfit, tone)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]; skel.motion_scale = hips
	if _lib == null: _lib = load("res://assets/char/anims.res")
	ap = AnimationPlayer.new(); skel.get_parent().add_child(ap); ap.add_animation_library("", _lib); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; ap.playback_default_blend_time = .28
	pandang = Pandang.new(); skel.add_child(pandang)
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m)
		if m.name == "Body":
			badan = m
			for i in m.mesh.get_blend_shape_count(): muka[String(m.mesh.get_blend_shape_name(i))] = i
	if _blob == null: _blob = ShaderMaterial.new(); _blob.shader = load("res://assets/shaders/bayang.gdshader"); _blob.render_priority = -1
	var b := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(.95, .95); b.mesh = pm; b.material_override = _blob; b.position.y = .012; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.name = "Blob"; add_child(b)
	_kedip = randf_range(.5, 4); main("idle"); ap.seek(randf() * 2, true); return self

func bagian(tampil: Dictionary) -> void:
	for m in _meshes: if tampil.has(String(m.name)): m.visible = tampil[String(m.name)]

func rupa_pemain(r: Dictionary, g: String) -> void:
	## terapkan pilihan pembuat karakter pada model guru
	var t: Dictionary = {}; var gaya: Array = ["rapi", "cepak", "ikal"] if g == "l" else ["kuncir", "bob", "panjang"]
	for m in _meshes:
		var n := String(m.name)
		if n.begins_with("Hair_"): t[n] = n == "Hair_" + gaya[int(r.rambut)] and not (g == "p" and r.kepala)
	t["Glasses"] = bool(r.kacamata); t["Peci"] = bool(r.kepala); t["Hijab"] = bool(r.kepala); t["Collar"] = not bool(r.kepala); bagian(t)
	_mats = CharMat.apply(model, "guru_" + g, "%s_%s" % [r.baju, g], TONE[int(r.tone)]); _amb = -1

func amb(a: float) -> void:
	if absf(a - _amb) < .01: return
	_amb = a
	for m: ShaderMaterial in _mats: m.set_shader_parameter("amb", a)

func main(a: String, kembali := "", laju := 1.0) -> void:
	if a == anim and not a in LOOPLESS: ap.speed_scale = laju; return
	if not _lib.has_animation(a): push_error("Animasi tidak ada: " + a); return
	anim = a; ap.speed_scale = laju; _kembali = kembali if kembali else ("idle" if a in LOOPLESS else ""); ap.play(a)
	model.position.y = 0.0
	_surat(a == "read")

func _surat(ada: bool) -> void:
	## lembar kertas di antara kedua tangan selama animasi membaca
	if _kertas == null:
		if not ada: return
		var q := PlaneMesh.new()
		q.size = Vector2(.17, .23)
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(.93, .90, .82)
		mt.roughness = .95
		mt.emission_enabled = true
		mt.emission = Color(.42, .40, .36)
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = mt
		_kertas = MeshInstance3D.new()
		_kertas.mesh = q
		add_child(_kertas)
	_kertas.visible = ada

func duduk(a: String, tinggi_kursi := .45) -> void:
	main(a); model.position.y = tinggi_kursi + .085 * hips / .8 - hips_y(a) * hips

static func hips_y(a: String) -> float:
	if not _sit_y.has(a):
		var an := _lib.get_animation(a); var y := 1.0
		for t in an.get_track_count(): if an.track_get_type(t) == Animation.TYPE_POSITION_3D and str(an.track_get_path(t)).ends_with(":hips"): y = an.track_get_key_value(t, 0).y
		_sit_y[a] = y
	return _sit_y[a]

func ekspresi(m: String) -> void: mood = m
func ucap(teks: String) -> void: bicara = clampf(teks.length() * .048, .6, 7.0)

func _process(d: float) -> void:
	if model == null or not is_visible_in_tree(): return
	var c := get_viewport().get_camera_3d(); var dist := c.global_position.distance_to(global_position) if c else 0.0
	_acc += d; var step := 0.0 if dist < 14 else (.05 if dist < 30 else .12)   # LOD animasi
	if _acc < step: return
	var dd := _acc; _acc = 0; ap.advance(dd)
	if _kembali and not ap.is_playing(): var k := _kembali; _kembali = ""; anim = ""; main(k)
	if _kertas != null and _kertas.visible:
		var a := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("hand.L")).origin
		var b := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("hand.R")).origin
		var maju := global_basis.z.normalized()
		var m := (a + b) * .5 + maju * .085 + Vector3.UP * .035
		_kertas.look_at_from_position(m, m + maju * .72 - Vector3.UP * .55, Vector3.UP)
		_kertas.rotate_object_local(Vector3.RIGHT, PI / 2)
	if dist > 26 or badan == null: return
	# pandangan
	var ty := 0.0; var tp := 0.0
	if lihat != null and (not lihat is Node3D or is_instance_valid(lihat)):
		var p: Vector3 = lihat.global_position + Vector3(0, 1.45, 0) if lihat is Node3D else lihat
		if lihat is Tokoh: p = lihat.kepala()
		var l := global_transform.affine_inverse() * p - Vector3(0, tinggi * .9 + model.position.y, 0); ty = atan2(l.x, l.z); tp = -atan2(l.y, Vector2(l.x, l.z).length())
		if absf(ty) > 1.9: ty = 0; tp = 0
	var k2 := 1.0 - exp(-dd * 5.0); pandang.yaw = lerpf(pandang.yaw, clampf(ty, -1.15, 1.15), k2); pandang.pitch = lerpf(pandang.pitch, clampf(tp, -.5, .5), k2)
	# wajah
	_kedip -= dd; var bl := 0.0
	if _kedip < .16: bl = 1.0 - absf(_kedip - .08) / .08
	if _kedip <= 0: _kedip = randf_range(1.8, 5.5)
	var tw := {"blink": bl}
	match mood:
		"senyum": tw["smile"] = .85
		"sedih": tw["sad"] = .9
		"marah": tw["angry"] = .8
		"kaget": tw["up"] = .9; tw["open"] = .25
		"ragu": tw["sad"] = .35; tw["up"] = .4
		"ngantuk": tw["blink"] = maxf(bl, .62)
	if bicara > 0:
		bicara -= dd; var s := Time.get_ticks_msec() * .001; var o := maxf(0, sin(s * 17.0) * .5 + sin(s * 11.3 + 1) * .4); tw["open"] = maxf(tw.get("open", 0), o * .62); tw["oo"] = maxf(0, sin(s * 6.7)) * .4
	for n: String in muka:
		var g: float = tw.get(n, 0.0); var cur: float = _w.get(n, 0.0); var nw := g if n == "blink" else lerpf(cur, g, 1.0 - exp(-dd * 14.0))
		if absf(nw - cur) > .004 or (g == 0 and cur != 0):
			if absf(nw) < .004: nw = 0
			_w[n] = nw; badan.set_blend_shape_value(muka[n], nw)

func kepala() -> Vector3: return global_position + Vector3(0, tinggi * .93 + model.position.y, 0)
func hadap(p: Vector3, t := 1.0) -> void:
	var v := p - global_position
	if Vector2(v.x, v.z).length() > .05: rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), t)
