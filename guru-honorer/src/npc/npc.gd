class_name Npc
extends Tokoh
## NPC dengan rutinitas harian: berjalan di graf jalan, lalu memainkan kegiatan di tujuan.

var dunia: Dunia
var jadwal: Array = []      # [jam, simpul/titik, yaw, animasi, tinggi_kursi]
var idx := -1
var jalur: PackedVector3Array = []
var tiba := true
var tahan := 0              # >0 = sedang dipakai dialog/pelajaran/cinematic
var henti := false          # sedang diajak bicara: langkah ditunda sampai percakapan selesai
var kecepatan := 1.0
var tujuan_yaw := 0.0
var kegiatan := "idle"
var kursi := 0.0
var label := ""
var _v := 0.0
var _tunggu := 0.0
var _sapa := 0.0
var _sapa_jeda := 0.0
var _menyapa := false
var _awal := Vector3.ZERO      # titik awal ruas jalur (untuk tinggi)
var _tepi := 0.0              # jalan sedikit ke kanan garis supaya tidak bertabrakan dengan yang berpapasan

func pasang(d: Dunia, cid: String, j: Array) -> Npc:
	dunia = d; siapkan(cid); add_to_group("warga"); jadwal = j; _tepi = .10 + float(absi(hash(cid)) % 10) * .012; label = Game.NPC.get(cid, cid); return self

func _slot(jam: float) -> int:
	var k := 0
	for i in jadwal.size(): if jam >= float(jadwal[i][0]): k = i
	return k

func segarkan(jam: float, lompat := false) -> void:
	## pilih kegiatan menurut jam. lompat = langsung berada di tempat (waktu dipercepat / jauh dari pemain)
	if tahan > 0 or jadwal.is_empty(): return
	var k := _slot(jam)
	if k == idx and not lompat: return
	idx = k; var s: Array = jadwal[k]; var t: String = s[1]; kegiatan = s[3]; tujuan_yaw = deg_to_rad(float(s[2])); kursi = float(s[4]) if s.size() > 4 else 0.0
	visible = t != "-"; process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED
	if not visible: return
	var p := titik(t); var cam := get_viewport().get_camera_3d(); var jauh: bool = cam == null or (cam.global_position.distance_to(global_position) > 75 and cam.global_position.distance_to(p) > 45)
	if lompat or jauh: global_position = p; jalur = []; mendadak(); _sampai(true)
	else: jalur = dunia.route(global_position, _simpul(t)); jalur.append(p); _berangkat()

func titik(t: String) -> Vector3:
	if t.begins_with("@"): var q := t.substr(1).split_floats(","); return Vector3(q[0], q[1], q[2])
	return dunia.mark(t)
func _simpul(t: String) -> String:
	if dunia.ids.has(t): return t
	return dunia.ids.keys()[dunia.astar.get_closest_point(titik(t))]

func _berangkat() -> void:
	tiba = false; _v = 0.0; _awal = global_position
	if kursi > 0 and jalur.size() > 0:
		# berhenti di samping kursi, bukan menembusnya
		var asal := jalur[-2] if jalur.size() > 1 else global_position; var k := Basis(Vector3.UP, tujuan_yaw); var sisi := signf((asal - jalur[-1]).dot(k.x)); jalur[-1] += k.x * (.42 if sisi >= 0 else -.42) + k.z * .06

func _sampai(langsung := false) -> void:
	tiba = true; _v = 0.0
	if kursi > 0:
		if langsung or not _dekat: rotation.y = tujuan_yaw; global_position = titik(jadwal[idx][1]) if idx >= 0 else global_position; duduk(kegiatan, kursi, true)
		else: duduk_di(titik(jadwal[idx][1]), tujuan_yaw, kegiatan, kursi)
	else:
		if langsung: rotation.y = tujuan_yaw
		else: putar_ke(tujuan_yaw)
		main(kegiatan)

func ke(simpul: String, lalu: Callable = Callable()) -> void:
	## dipakai skrip (murid terlambat, cinematic): jalan ke simpul lalu panggil balik
	kursi = 0.0; jalur = dunia.route(global_position, simpul); _berangkat()
	while not tiba: await get_tree().process_frame
	if lalu.is_valid(): lalu.call()

func _process(d: float) -> void:
	if henti:
		_v = 0.0
		diam()
	elif not tiba:
		if gerak.keadaan == "duduk": bangun()
		elif not sibuk(): _melangkah(d)
	super(d)

func _melangkah(d: float) -> void:
	## Menyusuri jalur seperti orang: berbelok melengkung, melambat di tikungan dan menjelang berhenti, menunggu bila terhalang pemain.
	if jalur.is_empty(): _selesai(); return
	var akhir := jalur.size() == 1; var t := jalur[0]; var dv := t - global_position; var L := Vector2(dv.x, dv.z).length()
	var kanan := Vector3(-dv.z, 0, dv.x).normalized() * (_tepi if L > .8 and not akhir else 0.0); var arah := dv + kanan
	if (akhir and L < maxf(.07, _v * d * 1.5)) or (not akhir and L < .38):
		if akhir: global_position = t
		_awal = global_position; jalur.remove_at(0)
		if jalur.is_empty(): _selesai()
		return
	var beda := wrapf(atan2(arah.x, arah.z) - rotation.y, -PI, PI); var maks := hips * 1.22 * kecepatan
	var tuju := maks * clampf(1.15 - absf(beda) * .85, .12, 1.0)
	if akhir: tuju = minf(tuju, maxf(.35, L * 1.9))
	if _dihampiri(d): _v = move_toward(_v, 0, d * 4); diam(); lihat = get_tree().get_first_node_in_group("pemain").tokoh; return
	if _terhalang(): tuju = 0.0
	_v = move_toward(_v, tuju, d * (2.6 if tuju > _v else 4.2))
	rotation.y += clampf(beda * (1 - exp(-d * 7.0)), -3.2 * d, 3.2 * d)
	var geser := minf(_v * d, L); var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); var lurus := Vector3(arah.x, 0, arah.z).normalized()
	var ke_ := f.lerp(lurus, .35 if L > .5 else .85).normalized(); global_position += ke_ * geser
	var ruas := Vector2(t.x - _awal.x, t.z - _awal.z).length(); global_position.y = lerpf(t.y, _awal.y, clampf((L - geser) / maxf(ruas, .05), 0, 1))
	if _v > .16: jalan(_v)
	else: diam()

func _dihampiri(d: float) -> bool:
	## Pemain berjalan mendekat dan menuju ke sini: berhenti sebentar supaya bisa disapa.
	var u := get_tree().get_first_node_in_group("pemain") as Pemain
	if u == null or kecepatan > 1.5 or tahan > 0: return false
	if _sapa > 6.0: _sapa_jeda -= d; if _sapa_jeda <= 0: _sapa = 0.0
	var v := global_position - u.global_position; v.y = 0; var L := v.length(); var arah := Vector3(u.velocity.x, 0, u.velocity.z)
	var menuju := L < 3.4 and (L < 1.7 or (arah.length() > .4 and arah.normalized().dot(v / maxf(L, .01)) > .8)) and u.aktif and not u.naik_motor
	if menuju and _sapa <= 6.0:
		_sapa += d; _sapa_jeda = 8.0; _menyapa = true; return true
	if not menuju: _sapa = maxf(0.0, _sapa - d * .7) if _sapa <= 6.0 else _sapa
	if _menyapa: _menyapa = false; lihat = null
	return false

func _terhalang() -> bool:
	var u := get_tree().get_first_node_in_group("pemain") as Node3D
	if u == null or kecepatan > 1.5: _tunggu = 0; return false
	var v := u.global_position - global_position; v.y = 0; var L := v.length()
	if L > .85 or L < .05 or v.normalized().dot(Vector3(sin(rotation.y), 0, cos(rotation.y))) < .55: _tunggu = maxf(0, _tunggu - .01); return false
	_tunggu += get_process_delta_time(); return _tunggu < 2.5

func _selesai() -> void:
	if tahan > 0:
		tiba = true
		_v = 0
		diam()
		if gerak.keadaan != "diri":
			main("idle")
	else: _sampai()
