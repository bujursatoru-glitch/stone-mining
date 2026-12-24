class_name Npc
extends Tokoh
## NPC dengan rutinitas harian: berjalan di graf jalan, lalu memainkan kegiatan di tujuan.

var dunia: Dunia
var jadwal: Array = []      # [jam, simpul/titik, yaw, animasi, tinggi_kursi]
var idx := -1
var jalur: PackedVector3Array = []
var tiba := true
var tahan := 0              # >0 = sedang dipakai dialog/pelajaran/cinematic
var kecepatan := 1.0
var tujuan_yaw := 0.0
var kegiatan := "idle"
var kursi := 0.0
var label := ""
const PEREMPUAN := ["guru_p", "ratna", "lestari", "imah", "nabila", "sari", "putri", "melati", "aisyah"]

func pasang(d: Dunia, cid: String, j: Array) -> Npc:
	dunia = d; siapkan(cid); jadwal = j; label = Game.NPC.get(cid, cid); return self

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
	if lompat or jauh: global_position = p; jalur = []; _sampai()
	else: jalur = dunia.route(global_position, _simpul(t)); jalur.append(p); tiba = false; model.position.y = 0

func titik(t: String) -> Vector3:
	if t.begins_with("@"): var q := t.substr(1).split_floats(","); return Vector3(q[0], q[1], q[2])
	return dunia.mark(t)
func _simpul(t: String) -> String:
	if dunia.ids.has(t): return t
	return dunia.ids.keys()[dunia.astar.get_closest_point(titik(t))]

func _sampai() -> void:
	tiba = true; rotation.y = tujuan_yaw
	if kursi > 0: duduk(kegiatan, kursi)
	else: main(kegiatan)

func ke(simpul: String, lalu: Callable = Callable()) -> void:
	## dipakai skrip (murid terlambat, cinematic): jalan ke simpul lalu panggil balik
	jalur = dunia.route(global_position, simpul); tiba = false; model.position.y = 0
	while not tiba: await get_tree().process_frame
	if lalu.is_valid(): lalu.call()

func _process(d: float) -> void:
	if not tiba:
		var v := hips * 1.24 * kecepatan; var sisa := v * d
		while sisa > 0 and jalur.size() > 0:
			var t := jalur[0]; var dv := t - global_position; var L := dv.length()
			if L <= sisa: global_position = t; sisa -= L; jalur.remove_at(0)
			else: global_position += dv / L * sisa; sisa = 0
			if Vector2(dv.x, dv.z).length() > .01: rotation.y = lerp_angle(rotation.y, atan2(dv.x, dv.z), 1 - exp(-d * 9))
		if jalur.is_empty():
			if tahan > 0: tiba = true; main("idle")
			else: _sampai()
		else: main("walk_f" if id in PEREMPUAN else "walk", "", kecepatan)
	super(d)
