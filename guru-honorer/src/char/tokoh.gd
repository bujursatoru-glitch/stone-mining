class_name Tokoh
extends Node3D
## Karakter 3D: model, animasi, ekspresi, kedipan, gerak bibir, dan arah pandang.

const TONE := [Color(1.10, 1.08, 1.06), Color(1, 1, 1), Color(.86, .82, .78), Color(.68, .61, .56)]
const LOOPLESS := ["nod", "geleng", "greet", "wave", "bahu"]
const GERAK := ["walk", "walk_f", "walk_slow", "run"]
const PEREMPUAN := ["guru_p", "ratna", "lestari", "imah", "nabila", "sari", "putri", "melati", "aisyah"]
const VARIASI := ["jam", "garuk", "regang", "idle2", "pinggang", "lipat"]
static var _lib: AnimationLibrary
static var _sit_y := {}
static var _blob: ShaderMaterial
var id := ""
var model: Node3D
var skel: Skeleton3D
var gerak: Animasi
var raga: Raga
var badan: MeshInstance3D
var muka := {}          # nama morph -> indeks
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
var _sapu: MeshInstance3D
var _t_klip_sejak := 0.0       # detik sejak klip dimulai
var tempo := 1.0               # kecepatan putar klip keadaan "aksi"
var variasi := true            # sesekali mengubah gaya berdiri
var _t_klip := 0.0             # umur klip sekarang
var _t_diam := 0.0
var _laju := 0.0
var _yaw_tuju := NAN
var _y := Vector3.ZERO         # peralihan tinggi model saat duduk: dari, ke, lama
var _y_t := 1.0
var _dekat := false            # cukup dekat kamera untuk gerak penuh
var _mata_t := 0.0
var _mata := Vector2.ZERO
var _yaw_lama := 0.0
var _putar := 0.0
var _v_lama := 0.0
var _w_bawa := 0.0
var _pos_lama := Vector3.INF
var benda: Node3D              # benda yang sedang dibawa
var geser_benda := Vector3.ZERO   # titik pegang benda terhadap asalnya
var _layar: VisibleOnScreenNotifier3D

func siapkan(cid: String, outfit := "", tone := Color.WHITE) -> Tokoh:
	id = cid; var inf := CharMat.info(cid); hips = inf.hips; tinggi = inf.h
	model = (load("res://assets/char/%s.glb" % cid) as PackedScene).instantiate(); add_child(model); _mats = CharMat.apply(model, cid, outfit, tone)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]; skel.motion_scale = hips
	if _lib == null: _lib = load("res://assets/char/anims.res")
	gerak = Animasi.new(); skel.get_parent().add_child(gerak); gerak.pasang(skel.get_parent(), _lib, cid in PEREMPUAN)
	raga = Raga.new(); skel.add_child(raga); raga.pasang(skel, self); raga.pasca = _pasca
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m)
		if m.name == "Body":
			badan = m
			for i in m.mesh.get_blend_shape_count(): muka[String(m.mesh.get_blend_shape_name(i))] = i
	if _blob == null: _blob = Mutu.bahan("bayang"); _blob.render_priority = -1
	var b := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(.95, .95); b.mesh = pm; b.material_override = _blob; b.position.y = .012; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.name = "Blob"; b.add_to_group("blob"); add_child(b)
	_layar = VisibleOnScreenNotifier3D.new(); _layar.aabb = AABB(Vector3(-.7, 0, -.7), Vector3(1.4, tinggi + .2, 1.4)); add_child(_layar)
	add_to_group("tokoh"); atur_mutu(); _kedip = randf_range(.5, 4); _t_diam = randf_range(-6, 3); main("idle"); gerak.advance(randf() * 9.0); return self

func atur_mutu() -> void:
	## Dari jauh bulu mata, bola mata, dan aksesori kecil tidak terlihat; tokohnya sendiri menghilang di batas jarak pandang.
	var l := int(Setelan.q("lod")); var jp := Setelan.q("pandang")
	for m in _meshes:
		var kecil := String(m.name) in ["Lash", "Eyes", "Glasses", "Paper", "Collar"]
		m.visibility_range_end = [8.0, 12.0, 18.0, 28.0][l] if kecil else 130.0 * jp
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if kecil else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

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

# ---------- gerak ----------
func duduk_kah() -> bool: return gerak.keadaan in ["turun", "duduk"]
func sibuk() -> bool: return gerak.keadaan in ["turun", "bangun"]

func main(a: String, kembali := "", laju := 1.0) -> void:
	## Mainkan klip menurut nama. Keadaan yang tepat di pohon animasi dipilih di sini.
	if a in GERAK: jalan(float(_lib.get_animation(a).get_meta("speed")) * hips * laju, a); return
	if a in LOOPLESS and not sibuk():
		if anim == "": _ganti("diri", _gaya_diri(), .01)      # tokoh yang baru ditempatkan belum punya sikap dasar
		gerak.gestur(a)
		if kembali != "" and not duduk_kah(): main(kembali)
		return
	if a == anim: tempo = laju; return
	if not _lib.has_animation(a): push_error("Animasi tidak ada: " + a); return
	var mapan := _duduk_klip(a)
	if gerak.keadaan == "duduk" and not mapan and _dekat and anim.begins_with("sit"): bangun(a); return
	if gerak.keadaan == "bangun" and not mapan: _kembali = a; anim = a; return
	_ganti("duduk" if mapan else ("diri" if a in ["idle", "idle2", "idle_sad"] else "aksi"), a, .38)
	tempo = laju; _kembali = kembali
	if not mapan: _y_ke(0.0, .3)
	elif a in ["ride", "lie"]: _y_t = 1.0

func _duduk_klip(a: String) -> bool: return a.begins_with("sit") or a in ["ride", "lamp", "lie"]

func _ganti(k: String, a: String, lama: float) -> void:
	if _dekat: raga.redam(lama)
	else: raga.tenang()
	anim = a; _t_klip = 0.0; _t_klip_sejak = 0.0; _kembali = ""; tempo = 1.0
	if k != "diri": _t_diam = 0.0
	var awal := randf() * _lib.get_animation(a).length if k in ["duduk", "aksi"] and _lib.get_animation(a).loop_mode != Animation.LOOP_NONE and a in ["sit", "sit_write", "sit_read", "sit_bored", "sit_chat", "sit_santai", "sit_sad", "fix", "sweep"] else 0.0
	gerak.mulai(k, a, awal)
	if a == "sweep": _t_klip = awal
	_surat(a in ["read", "sit_read"])
	_pegang_sapu(a == "sweep")

func jalan(v: float, nama := "") -> void:
	## Berjalan atau berlari dengan laju nyata v (meter per detik); gaya langkah mengikuti laju.
	_laju = v; _yaw_tuju = NAN
	if gerak.keadaan != "jalan":
		if gerak.keadaan == "bangun": return
		_ganti("jalan", "walk", .30); _y_ke(0.0, .3); gerak.laju(v / hips); gerak.advance(.10)
	anim = nama if nama else ("run" if v / hips > 2.2 else "walk")
	gerak.laju(v / hips)

func diam() -> void:
	if gerak.keadaan == "jalan": _ganti("diri", _gaya_diri(), .42)

func _gaya_diri() -> String: return "idle_sad" if mood in ["sedih", "ngantuk"] else "idle"

func duduk(a: String, tinggi_kursi := .45, langsung := false) -> void:
	## Duduk di tempat node berada. Dari berdiri: badan condong, lutut menekuk, lalu mendarat di kursi.
	var y := tinggi_kursi + .085 * hips / .8 - hips_y(a) * hips
	if langsung:
		mendadak(); _ganti("duduk", a, .01); mendadak(); model.position.y = y
	elif _dekat and gerak.keadaan in ["diri", "aksi", "jalan"] and a.begins_with("sit"):
		_ganti("turun", "turun", .5); gerak.siapkan_duduk(a); anim = a; _y_ke(y, 1.05); _surat(a == "sit_read")
	elif gerak.keadaan == "turun" and _dekat: gerak.siapkan_duduk(a); anim = a; _y.y = y
	else: main(a); _y_ke(y, .3)

func duduk_di(tempat: Vector3, arah: float, a: String, tinggi_kursi := .45) -> void:
	## Dari titik mana pun di dekat kursi: node pindah ke kursi, peredam menjaga badan tetap di tempatnya semula lalu bergeser masuk.
	if gerak.keadaan != "turun" and _dekat: raga.redam(.62)
	global_position = tempat; rotation.y = arah; _yaw_tuju = NAN; _yaw_lama = arah; duduk(a, tinggi_kursi)

func bangun(lalu := "idle") -> void:
	## Bangkit dari kursi, lalu berdiri di depannya.
	if gerak.keadaan in ["bangun", "diri", "jalan", "aksi"]: return
	if not _dekat: main(lalu); model.position.y = 0; _y_t = 1.0; return
	_ganti("bangun", "bangun", .3); _y_ke(0.0, .9); _kembali = lalu; anim = lalu

func _usai_bangun() -> void:
	raga.redam(.35)
	var z := _lib.get_animation("bangun"); var maju_ := 0.0
	for t in z.get_track_count():
		if z.track_get_type(t) == Animation.TYPE_POSITION_3D: maju_ = z.track_get_key_value(t, z.track_get_key_count(t) - 1).z * hips
	var g := global_basis.z.normalized() * maju_; var akar := get_parent()
	if akar is CharacterBody3D: akar.move_and_collide(g)
	else: global_position += g
	var k := _kembali if _kembali else "idle"; gerak.keadaan = "diri"; anim = ""; _pos_lama = Vector3.INF; main(k)

func _y_ke(y: float, lama: float) -> void:
	if absf(model.position.y - y) < .001: _y_t = 1.0; model.position.y = y; return
	if not _dekat: _y_t = 1.0; model.position.y = y; return
	_y = Vector3(model.position.y, y, lama); _y_t = 0.0

func bawa(b: Node3D) -> void:
	## Pegang benda di depan dada (null = lepas). Kaki tetap bebas berjalan.
	benda = b

func mendadak() -> void:
	## Panggil setelah memindahkan tokoh secara tiba-tiba, supaya tidak ada sisa gerak dari tempat lama.
	raga.tenang(); _pos_lama = Vector3.INF; _yaw_tuju = NAN; _yaw_lama = rotation.y; _putar = 0; _y_t = 1.0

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

func _pegang_sapu(ada: bool) -> void:
	if _sapu == null:
		if not ada: return
		_sapu = MeshInstance3D.new()
		_sapu.mesh = EnvMat.mesh_of("broom")
		_sapu.visibility_range_end = 40.0
		_sapu.top_level = true
		add_child(_sapu)
	if _sapu.visible and not ada:
		raga.pegang.erase("L")
		raga.pegang.erase("R")
	_sapu.visible = ada

func _ayun_sapu() -> void:
	## Ujung sapu mengayun mengikuti irama klip, dan kedua tangan menggenggam gagangnya.
	var ayun := cos(TAU * _t_klip / _lib.get_animation("sweep").length)
	var ujung := global_transform * Vector3(ayun * .26, .012 + absf(ayun) * .02, .82)
	var atas := global_transform * Vector3(-.07 + ayun * .03, 1.22, .36)
	var gagang := (atas - ujung).normalized()
	var x := (global_basis.x - gagang * global_basis.x.dot(gagang)).normalized()
	_sapu.global_transform = Transform3D(Basis(x, gagang, x.cross(gagang)), ujung)
	var w := smoothstep(0.0, .4, _t_klip_sejak)
	raga.pegang["R"] = [_genggam(ujung + gagang * 1.20, gagang, -1.0), w, false, global_basis * Vector3(-.85, -.5, -.15)]
	raga.pegang["L"] = [_genggam(ujung + gagang * 1.03, gagang, 1.0), w]

func _genggam(titik: Vector3, batang: Vector3, sisi: float) -> Transform3D:
	## Letak tangan (ruang dunia) supaya jari melingkari batang di titik ini. sisi: 1 = kiri, -1 = kanan.
	## Poros diukur dari kerangka: kelingking ke telunjuk = poros genggam, pergelangan ke buku jari = arah tangan.
	var poros := Vector3(-.51 * sisi, .44, .74).normalized()
	var arah := Vector3(.40 * sisi, -.468, .789)
	arah = (arah - poros * arah.dot(poros)).normalized()
	var dalam := arah.cross(poros) * sisi
	var bahu := skel.global_transform * skel.get_bone_global_pose(raga._b["uaL" if sisi > 0 else "uaR"]).origin
	var maju := titik - bahu
	maju = (maju - batang * maju.dot(batang)).normalized()
	var b := Basis(maju, batang, maju.cross(batang)) * Basis(arah, poros, arah.cross(poros)).inverse()
	return Transform3D(b, titik - b * (arah * .078 + dalam * .030))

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
	var tampak := _layar.is_on_screen() or dist < 3.0
	_dekat = dist < 16.0 and tampak
	_acc += d; var step := 0.0 if _dekat else (.05 if dist < 30 and tampak else (.12 if tampak else .3))   # LOD animasi
	if _acc < step: return
	var dd := _acc; _acc = 0; _t_klip += dd * tempo; _t_klip_sejak += dd
	if not is_nan(_yaw_tuju): _hadap_halus(dd)
	if _y_t < 1.0:
		_y_t = minf(1.0, _y_t + dd / maxf(_y.z, .01)); model.position.y = lerpf(_y.x, _y.y, _y_t * _y_t * (3 - 2 * _y_t))
	gerak.advance(dd * (tempo if gerak.keadaan == "aksi" else 1.0))
	if gerak.keadaan == "turun" and _t_klip > _lib.get_animation("turun").length + .02: gerak.keadaan = "duduk"
	elif gerak.keadaan == "bangun" and _t_klip >= _lib.get_animation("bangun").length: _usai_bangun()
	elif gerak.keadaan == "aksi" and _lib.get_animation(anim).loop_mode == Animation.LOOP_NONE and _t_klip > _lib.get_animation(anim).length - .05: main(_kembali if _kembali else _gaya_diri())
	if _sapu != null and _sapu.visible: _ayun_sapu()
	raga.active = dist < 26.0
	if dist > 26 or badan == null: return
	_ragawi(dd, dist)
	# wajah
	_kedip -= dd; var bl := 0.0
	if _kedip < .16: bl = 1.0 - absf(_kedip - .08) / .08
	if _kedip <= 0: _kedip = randf_range(1.8, 5.5)
	var tw := {"blink": maxf(bl, .10)}   # kelopak santai, tidak melotot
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

func _ragawi(dd: float, dist: float) -> void:
	## kaki, condong badan, arah pandang, dan gerak mata
	var berjalan := gerak.keadaan == "jalan"
	raga.kaki_aktif = _dekat and dist < Setelan.jarak_ik() and not anim in ["ride", "lie", "fix"]
	raga.berjalan = berjalan; raga.duduk = duduk_kah() or gerak.keadaan == "bangun"; raga.laju = _laju
	var w := wrapf(rotation.y - _yaw_lama, -PI, PI) / maxf(dd, .001); _yaw_lama = rotation.y; _putar = lerpf(_putar, clampf(w, -5, 5), 1 - exp(-dd * 9))
	var v := _laju if berjalan else 0.0; var a := clampf((v - _v_lama) / maxf(dd, .001), -9, 9); _v_lama = v
	raga.miring = lerpf(raga.miring, clampf(-_putar * v * .030, -.24, .24), 1 - exp(-dd * 7)); raga.maju = lerpf(raga.maju, clampf(a * .020, -.12, .14), 1 - exp(-dd * 6))
	_w_bawa = move_toward(_w_bawa, 1.0 if benda else 0.0, dd * 3.5); gerak.bobot_bawa(_w_bawa * _w_bawa * (3 - 2 * _w_bawa))
	# variasi berdiri supaya tidak mematung
	if gerak.keadaan == "diri" and variasi and lihat == null and bicara <= 0 and benda == null:
		_t_diam += dd
		if _t_diam > 9.0: _t_diam = randf_range(-9, 0); var g: String = VARIASI[randi() % VARIASI.size()]; main(g); if _lib.get_animation(g).loop_mode != Animation.LOOP_NONE: _t_diam = -randf_range(5, 9)
	elif gerak.keadaan == "aksi" and anim in ["pinggang", "lipat"] and variasi:
		_t_diam += dd
		if _t_diam > 0 or lihat != null: _t_diam = randf_range(-6, 0); main(_gaya_diri())
	# pandangan: mata lebih dulu, kepala menyusul, badan ikut sedikit
	var ty := 0.0; var tp := 0.0; var ada := false
	if lihat != null and (not lihat is Node3D or is_instance_valid(lihat)):
		var p: Vector3 = lihat.global_position + Vector3(0, 1.45, 0) if lihat is Node3D else lihat
		if lihat is Tokoh: p = lihat.kepala()
		var l := global_transform.affine_inverse() * p - Vector3(0, kepala().y - global_position.y, 0); ty = atan2(l.x, l.z); tp = -atan2(l.y, Vector2(l.x, l.z).length()); ada = absf(ty) < 1.9
		if not ada: ty = 0; tp = 0
	elif berjalan: ty = clampf(_putar * .16, -.5, .5)
	if bicara > 0:
		# tekanan kata: kepala ikut bergerak saat berbicara
		var s := Time.get_ticks_msec() * .001 + float(hash(id) % 97); tp += sin(s * 5.3) * .035 + sin(s * 2.1 + 1.0) * .04; ty += sin(s * 1.7) * .05
	var k2 := 1.0 - exp(-dd * 4.5); raga.yaw = lerpf(raga.yaw, clampf(ty, -1.2, 1.2), k2); raga.pitch = lerpf(raga.pitch, clampf(tp, -.5, .5), k2)
	_mata_t -= dd
	if _mata_t <= 0: _mata_t = randf_range(.5, 2.4); _mata = Vector2(randf_range(-.07, .07), randf_range(-.03, .04)) if ada else Vector2(randf_range(-.22, .22), randf_range(-.05, .08))
	raga.mata = raga.mata.lerp(Vector2(clampf(ty - raga.yaw, -.42, .42), clampf(tp - raga.pitch, -.22, .22)) + _mata, 1.0 - exp(-dd * 26.0))

var _kep := Vector3.INF         # letak tulang kepala pada pose terakhir, dalam ruang rangka
func _pasca() -> void:
	## dipanggil Raga setelah pose akhir jadi: letakkan benda dan kertas di antara kedua tangan
	_kep = skel.get_bone_global_pose(raga._b.head).origin
	var ada_kertas := _kertas != null and _kertas.visible
	if benda == null and not ada_kertas: return
	var g := skel.global_transform; var a := g * skel.get_bone_global_pose(raga._b.haL); var b := g * skel.get_bone_global_pose(raga._b.haR); var maju := global_basis.z.normalized()
	if ada_kertas:
		var m := (a.origin + b.origin) * .5 + maju * .085 + Vector3.UP * .035
		_kertas.look_at_from_position(m, m + maju * .72 - Vector3.UP * .55, Vector3.UP); _kertas.rotate_object_local(Vector3.RIGHT, PI / 2)
	if benda != null and is_instance_valid(benda) and _w_bawa > .5: var m := (a.origin + b.origin) * .5 + maju * .07; benda.global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y).scaled(benda.scale), m) * Transform3D(Basis.IDENTITY, geser_benda)

func kepala() -> Vector3:
	## setinggi mata, menurut pose yang benar-benar terlihat (duduk, membungkuk, berdiri)
	if _kep == Vector3.INF: return global_position + Vector3(0, tinggi * .93 + model.position.y, 0)
	return skel.global_transform * _kep + Vector3(0, tinggi * .038, 0)
func hadap(p: Vector3, t := 1.0) -> void:
	## menoleh ke titik p. Tokoh yang sedang berdiri dekat kamera berputar halus sambil melangkahkan kaki.
	var v := p - global_position
	if Vector2(v.x, v.z).length() < .05: return
	var y := atan2(v.x, v.z)
	if t >= 1.0 and _dekat and gerak.keadaan in ["diri", "aksi"]: _yaw_tuju = y
	else: rotation.y = lerp_angle(rotation.y, y, t)

func putar_ke(y: float) -> void:
	if _dekat: _yaw_tuju = y
	else: rotation.y = y

func _hadap_halus(d: float) -> void:
	var s := wrapf(_yaw_tuju - rotation.y, -PI, PI)
	if absf(s) < .01: rotation.y = _yaw_tuju; _yaw_tuju = NAN; return
	rotation.y += clampf(s * (1 - exp(-d * 6.0)), -3.4 * d, 3.4 * d)
