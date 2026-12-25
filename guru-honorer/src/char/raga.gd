class_name Raga
extends SkeletonModifier3D
## Gerak prosedural di atas hasil AnimationTree, berurutan:
## 1. peredam peralihan  2. condong badan dan pandangan  3. telapak kaki menapak  4. tangan memegang benda.

const LANTAI := 1 | 2           # lapisan tabrakan yang boleh dipijak
const LANGKAH := .30            # lama satu langkah penyesuaian (detik)

class Kaki:
	var paha: int
	var betis: int
	var telapak: int
	var ujung: int
	var kunci := false
	var bola := Vector3.ZERO     # titik tumpu (pangkal jari kaki) di dunia
	var arah := 0.0
	var lantai := 0.0            # tinggi lantai relatif node
	var melangkah := -1.0        # 0..1 selama langkah penyesuaian
	var dari := Vector3.ZERO
	var dari_arah := 0.0
	var koreksi := Vector3.ZERO  # sisa geseran setelah kunci dilepas
	var koreksi_arah := 0.0
	var angkat := 0.0            # jarak bebas tambahan saat kaki mengayun rendah
	var lama := Vector3.ZERO
	var ada := false

var kaki_aktif := false
var berjalan := false
var duduk := false
var laju := 0.0
var yaw := 0.0                  # arah pandang
var pitch := 0.0
var miring := 0.0               # condong ke samping saat berbelok
var maju := 0.0                 # condong ke depan saat menambah laju
var mata := Vector2.ZERO
var pegang := {}                # {"L": [Transform3D dunia, bobot, letak saja?, arah siku dunia?], "R": ...}
var pasca := Callable()         # dipanggil setelah pose akhir jadi

var s: Skeleton3D
var node: Node3D
var _b := {}
var _k: Array[Kaki] = []
var _q: Array[Quaternion] = []
var _o: Array[Quaternion] = []
var _gh := Vector3.ZERO
var _gq := Quaternion.IDENTITY
var _oh := Vector3.ZERO
var _sisa := 0.0
var _lama := .3
var _baru := false
var _turun := 0.0
var _y_mata := .08              # tinggi mata kaki saat telapak rata
var _y_bola := .02
var _w_kaki := 0.0

func pasang(skel: Skeleton3D, induk: Node3D) -> void:
	s = skel
	node = induk
	for n: String in ["hips", "spine", "chest", "neck", "head", "eye.L", "eye.R"]: _b[n] = s.find_bone(n)
	for sd: String in ["L", "R"]:
		var k := Kaki.new()
		k.paha = s.find_bone("thigh." + sd)
		k.betis = s.find_bone("shin." + sd)
		k.telapak = s.find_bone("foot." + sd)
		k.ujung = s.find_bone("toe." + sd)
		_k.append(k)
		_b["ua" + sd] = s.find_bone("upperarm." + sd)
		_b["fa" + sd] = s.find_bone("forearm." + sd)
		_b["ha" + sd] = s.find_bone("hand." + sd)
	_y_mata = s.get_bone_global_rest(_k[0].telapak).origin.y
	_y_bola = s.get_bone_global_rest(_k[0].ujung).origin.y
	_q.resize(s.get_bone_count())
	_o.resize(s.get_bone_count())

# ---------- peredam peralihan ----------
func redam(lama := .32) -> void:
	## Simpan pose yang sedang terlihat. Pose baru lalu dicapai mulus dari sana, juga bila peralihan sebelumnya belum selesai.
	if _baru: return
	var w := _bobot()
	for i in _q.size():
		var r := s.get_bone_pose_rotation(i)
		_q[i] = Quaternion.IDENTITY.slerp(_o[i], w) * r if w > 0.0 else r
	var g := s.global_transform
	_gh = g * (s.get_bone_pose_position(_b.hips) + _oh * w)
	_gq = g.basis.get_rotation_quaternion() * _q[_b.hips]
	_lama = maxf(lama, .01)
	_sisa = _lama
	_baru = true

func tenang() -> void:
	## Buang semua sisa gerak (dipakai setelah pindah tempat mendadak).
	_sisa = 0.0
	_baru = false
	for k in _k:
		k.kunci = false
		k.ada = false
		k.melangkah = -1.0
		k.koreksi = Vector3.ZERO
	_turun = 0.0
	_w_kaki = 0.0

func _bobot() -> float:
	if _sisa <= 0.0: return 0.0
	var x := clampf(_sisa / _lama, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)

func _peralihan(d: float) -> void:
	var g := s.global_transform
	if _baru:
		_baru = false
		for i in _q.size(): _o[i] = _q[i] * s.get_bone_pose_rotation(i).inverse()
		var hq := g.basis.get_rotation_quaternion().inverse() * _gq
		_o[_b.hips] = hq * s.get_bone_pose_rotation(_b.hips).inverse()
		_oh = g.affine_inverse() * _gh - s.get_bone_pose_position(_b.hips)
		if _oh.length() > 1.3:
			tenang()
			return
	else:
		_sisa -= d
	var w := _bobot()
	if w <= 0.0: return
	for i in _q.size(): s.set_bone_pose_rotation(i, Quaternion.IDENTITY.slerp(_o[i], w) * s.get_bone_pose_rotation(i))
	s.set_bone_pose_position(_b.hips, s.get_bone_pose_position(_b.hips) + _oh * w)

# ---------- badan ----------
func _tambah(b: int, y: float, p: float, r := 0.0) -> void:
	s.set_bone_pose_rotation(b, Quaternion(Vector3.UP, y) * Quaternion(Vector3.RIGHT, p) * Quaternion(Vector3.BACK, r) * s.get_bone_pose_rotation(b))

func _badan() -> void:
	if absf(miring) + absf(maju) > .004:
		_tambah(_b.hips, 0, maju * .45, miring * .55)
		_tambah(_b.spine, 0, maju * .35, miring * .30)
		_tambah(_b.chest, 0, maju * .20, miring * .15)
		_tambah(_b.neck, 0, -maju * .5, -miring * .6)
	if absf(yaw) + absf(pitch) > .003:
		_tambah(_b.spine, yaw * .08, 0)
		_tambah(_b.chest, yaw * .14, pitch * .06)
		_tambah(_b.neck, yaw * .30, pitch * .34)
		_tambah(_b.head, yaw * .48, pitch * .60)
	if mata.length_squared() > .0001:
		for e: String in ["eye.L", "eye.R"]: _tambah(_b[e], mata.x, mata.y)

# ---------- kaki ----------
func _lantai(p: Vector3) -> float:
	var w := node.get_world_3d()
	if w == null: return 0.0
	var y0 := node.global_position.y
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y0 + .45, p.z), Vector3(p.x, y0 - .40, p.z), LANTAI)
	var ps := node.get_parent()
	if ps is CollisionObject3D: q.exclude = [ps.get_rid()]
	var h := w.direct_space_state.intersect_ray(q)
	if h.is_empty() or h.normal.y < .6: return 0.0
	var dy: float = h.position.y - y0
	return dy if absf(dy) < .24 else 0.0

func _kaki(d: float) -> void:
	_w_kaki = move_toward(_w_kaki, 1.0 if kaki_aktif else 0.0, d * 5.0)
	if _w_kaki <= 0.0:
		for k in _k:
			k.ada = false
			k.kunci = false
			k.melangkah = -1.0
		_turun = 0.0
		return
	var g := s.global_transform
	var gi := g.affine_inverse()
	var y0 := node.global_position.y
	var sasaran: Array[Transform3D] = [Transform3D(), Transform3D()]
	var rendah := 0.0
	for i in 2:
		var k := _k[i]
		var a := g * s.get_bone_global_pose(k.telapak)
		var bola: Vector3 = g * s.get_bone_global_pose(k.ujung).origin
		var fz := a.basis.z
		var ar := atan2(fz.x, fz.z)
		if duduk:
			# kaki pendek di kursi tinggi: telapak tetap mencari lantai
			var jatuh := clampf(a.origin.y - y0 - _y_mata, 0.0, .13)
			a.origin.y -= jatuh
			bola.y -= jatuh
		var tinggi := minf(bola.y - y0 - _y_bola, a.origin.y - y0 - _y_mata) if not berjalan else bola.y - y0 - _y_bola
		if not k.ada:
			k.ada = true
			k.lama = bola
			k.lantai = _lantai(bola)
		var geser := Vector2(bola.x - k.lama.x, bola.z - k.lama.z).length() / maxf(d, .001)
		k.lama = bola
		var ke := Vector3.ZERO
		var putar := 0.0
		if k.melangkah >= 0.0:
			# langkah kecil: kaki diangkat lalu ditaruh di tempat yang seharusnya
			k.melangkah += d / LANGKAH
			var x := clampf(k.melangkah, 0, 1)
			var e := x * x * (3 - 2 * x)
			ke = k.dari.lerp(bola, e) - bola
			ke.y = sin(x * PI) * .055
			putar = wrapf(k.dari_arah - ar, -PI, PI) * (1 - e)
			if k.melangkah >= 1.0 or berjalan:
				k.melangkah = -1.0
				k.kunci = not berjalan
				k.bola = bola + ke * Vector3(1, 0, 1)
				k.arah = ar + putar
				k.lantai = _lantai(k.bola)
		elif k.kunci:
			var c := k.bola - bola
			c.y = 0
			var pt := wrapf(k.arah - ar, -PI, PI)
			var lepas := (tinggi > .022 or c.length() > .16 or geser > maxf(1.2, laju * 1.4)) if berjalan else false
			if lepas:
				k.kunci = false
				k.koreksi = c.limit_length(.16)
				k.koreksi_arah = pt
				ke = k.koreksi
				putar = pt
			else:
				ke = c
				putar = pt
				if not berjalan:
					if c.length() > .55:
						k.kunci = false
						ke = Vector3.ZERO
						putar = 0
					elif (c.length() > .075 or absf(pt) > .42) and _k[1 - i].melangkah < 0.0:
						k.melangkah = 0.0
						k.dari = k.bola
						k.dari.y = bola.y
						k.dari_arah = k.arah
		else:
			k.koreksi = k.koreksi.lerp(Vector3.ZERO, 1 - exp(-d * 14))
			k.koreksi_arah *= exp(-d * 11)
			ke = k.koreksi
			putar = k.koreksi_arah
			var perlu := clampf((geser - .35) * .06, 0.0, .034) - tinggi if geser > .35 else 0.0
			k.angkat = lerpf(k.angkat, maxf(perlu, 0.0), 1 - exp(-d * 22))
			ke.y = k.angkat
			if tinggi < .014 and (geser < maxf(.35, laju * .45)):
				k.kunci = true
				k.bola = bola + ke
				k.arah = ar + putar
				k.angkat = 0.0
				k.lantai = _lantai(k.bola)
		k.lantai = k.lantai if k.kunci or k.melangkah >= 0.0 else lerpf(k.lantai, _lantai(bola), 1 - exp(-d * 10)) if absf(k.lantai) > .001 or berjalan else 0.0
		var tuju := a
		if putar != 0.0:
			tuju.basis = Basis(Vector3.UP, putar * _w_kaki) * a.basis
			var lengan := bola - a.origin
			tuju.origin += lengan - Basis(Vector3.UP, putar * _w_kaki) * lengan
		tuju.origin += (ke + Vector3(0, k.lantai, 0)) * _w_kaki
		var dasar := y0 + k.lantai * _w_kaki + _y_mata * .9
		if tuju.origin.y < dasar: tuju.origin.y = lerpf(tuju.origin.y, dasar, _w_kaki)
		sasaran[i] = tuju
		rendah = minf(rendah, k.lantai)
	# panggul turun bila satu kaki berpijak lebih rendah atau jangkauan kurang
	for i in 2:
		var h := g * s.get_bone_global_pose(_k[i].paha).origin
		var L := (s.get_bone_pose_position(_k[i].betis).length() + s.get_bone_pose_position(_k[i].telapak).length()) * .9985
		var dt := sasaran[i].origin - h
		var dat := Vector2(dt.x, dt.z).length()
		if dat < L: rendah = minf(rendah, minf(dt.y + sqrt(L * L - dat * dat), 0.0))
	_turun = lerpf(_turun, clampf(rendah, -.26, 0) * _w_kaki, 1 - exp(-d * 12))
	if absf(_turun) > .0005: s.set_bone_pose_position(_b.hips, s.get_bone_pose_position(_b.hips) + Vector3(0, _turun, 0))
	for i in 2: _ruas(_k[i].paha, _k[i].betis, _k[i].telapak, gi * sasaran[i], Vector3.ZERO, 1.0)

func _ruas(a: int, b: int, c: int, t: Transform3D, siku: Vector3, w: float) -> void:
	## IK dua ruas: ujung c dibawa ke t (ruang kerangka), arah tekuk mengikuti pose semula
	var A := s.get_bone_global_pose(a)
	var B := s.get_bone_global_pose(b)
	var C := s.get_bone_global_pose(c)
	var tj := C.origin.lerp(t.origin, w)
	if tj.distance_squared_to(C.origin) < 1e-8 and w >= 1.0 and t.basis.is_equal_approx(C.basis): return
	var l1 := A.origin.distance_to(B.origin)
	var l2 := B.origin.distance_to(C.origin)
	var v := tj - A.origin
	var L := clampf(v.length(), absf(l1 - l2) + .01, (l1 + l2) * .9995)
	v = v.normalized()
	var lama := (C.origin - A.origin).normalized()
	var tekuk := B.origin - A.origin
	tekuk -= lama * tekuk.dot(lama)
	if siku != Vector3.ZERO: tekuk = tekuk.normalized().lerp(siku, w)
	elif tekuk.length_squared() < 1e-5: tekuk = C.basis.z
	tekuk = Quaternion(lama, v) * tekuk if siku == Vector3.ZERO else tekuk
	tekuk = (tekuk - v * tekuk.dot(v)).normalized()
	var cs := clampf((l1 * l1 + L * L - l2 * l2) / (2 * l1 * L), -1, 1)
	var K := A.origin + (v * cs + tekuk * sqrt(1 - cs * cs)) * l1
	var E := A.origin + v * L
	A.basis = Basis(Quaternion((B.origin - A.origin).normalized(), (K - A.origin).normalized())) * A.basis
	s.set_bone_global_pose(a, A)
	B.basis = Basis(Quaternion((C.origin - B.origin).normalized(), (E - K).normalized())) * B.basis
	B.origin = K
	s.set_bone_global_pose(b, B)
	C.basis = Basis(C.basis.get_rotation_quaternion().slerp(t.basis.get_rotation_quaternion(), w))
	C.origin = E
	s.set_bone_global_pose(c, C)

# ---------- tangan ----------
func _tangan() -> void:
	var gi := s.global_transform.affine_inverse()
	for sd: String in pegang:
		var p: Array = pegang[sd]
		if p.size() > 2 and p[2]: p[0].basis = (s.global_transform * s.get_bone_global_pose(_b["ha" + sd])).basis   # letak saja, putaran pergelangan dari klip
		if p[1] > .001: _ruas(_b["ua" + sd], _b["fa" + sd], _b["ha" + sd], gi * (p[0] as Transform3D), (gi.basis * (p[3] as Vector3)).normalized() if p.size() > 3 else Vector3.ZERO, p[1])

func _process_modification_with_delta(d: float) -> void:
	if s == null: return
	if _baru or _sisa > 0.0: _peralihan(d)
	_badan()
	if kaki_aktif or _w_kaki > 0.0: _kaki(d)
	if not pegang.is_empty(): _tangan()
	if pasca.is_valid(): pasca.call()
