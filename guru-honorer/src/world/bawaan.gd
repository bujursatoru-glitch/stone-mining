class_name Bawaan
extends Node
## Benda yang bisa diangkat, dibawa, dan diletakkan pemain. Letak terakhirnya ikut tersimpan.

## id: [aset, sebutan, letak awal, arah hadap]
const DAFTAR := {
	"kardus": ["kardus", "kardus buku", Vector3(-22.05, .28, -13.2), 92.0],
	"buku": ["books", "tumpukan buku tulis", Vector3(-28.2, 1.08, -10.0), 98.0],
	"ember": ["bucket", "ember", Vector3(-147.6, .55, 12.75), 0.0]}
var utama: Node
var benda := {}          # id -> MeshInstance3D
var dibawa := ""

func siapkan(u: Node) -> void:
	utama = u
	for id: String in DAFTAR:
		var m := MeshInstance3D.new()
		m.mesh = EnvMat.mesh_of(DAFTAR[id][0], .6)
		m.name = "bawaan_" + id
		m.visibility_range_end = 45
		u.dunia.add_child(m)
		benda[id] = m

func muat() -> void:
	## kembalikan semua benda ke letak yang tersimpan
	dibawa = ""
	utama.pemain.tokoh.bawa(null)
	utama.pemain.membawa = false
	var s: Dictionary = Game.S.get("benda", {})
	for id: String in benda:
		var p: Vector3 = DAFTAR[id][2]
		var y: float = DAFTAR[id][3]
		var q: Array = s.get(id, [])
		if q.size() == 4:
			p = Vector3(q[0], q[1], q[2])
			y = q[3]
		benda[id].global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(y)), p)

func titik(pp: Vector3) -> Array:
	var o := []
	if dibawa != "": return [{"pos": pp, "r": 9.0, "label": "Letakkan " + DAFTAR[dibawa][1], "fn": letakkan}]
	for id: String in benda:
		var p: Vector3 = benda[id].global_position
		if p.distance_squared_to(pp) < 4.0 and absf(p.y - pp.y) < 1.2:
			o.append({"pos": Vector3(p.x, pp.y, p.z), "r": 1.35, "label": "Angkat " + DAFTAR[id][1], "fn": angkat.bind(id), "urut": .5})
	return o

func angkat(id: String) -> void:
	var b: MeshInstance3D = benda[id]
	var p: Pemain = utama.pemain
	var meja := b.global_position.y - p.global_position.y > .45
	var v := p.global_position - b.global_position
	v.y = 0
	if v.length() < .05: v = -p.tokoh.global_basis.z
	await p.dekati(b.global_position + v.normalized() * (.50 if meja else .44), b.global_position)
	p.tokoh.main("angkat_meja" if meja else "angkat_lantai", "idle")
	var lama := 1.5 if meja else 1.9
	await _tunggu(lama * .42)
	var ab := b.mesh.get_aabb()
	p.tokoh.geser_benda = Vector3(-ab.get_center().x, -ab.size.y * .42, -ab.get_center().z)
	p.tokoh.bawa(b)
	p.membawa = true
	dibawa = id
	Sfx.main("angkat", -8)
	await _tunggu(lama * .58)
	if id == "kardus" and not Game.S.misi.has("kardus"): Game.misi_mulai("kardus")

func letakkan() -> void:
	var p: Pemain = utama.pemain
	var t := p.tokoh
	var asal := p.global_position + t.global_basis.z.normalized() * .50 + Vector3.UP * 1.25
	var q := PhysicsRayQueryParameters3D.create(asal, asal + Vector3.DOWN * 2.2, 1, [p.get_rid()])
	var h := p.get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or h.normal.y < .7:
		Game.notif.emit("Tidak ada tempat datar di depanmu.", "info")
		return
	var y: float = h.position.y - p.global_position.y
	if y > 1.0:
		Game.notif.emit("Tempat ini terlalu tinggi.", "info")
		return
	var meja := y > .45
	var id := dibawa
	var b: MeshInstance3D = benda[id]
	t.main("letak_meja" if meja else "letak_lantai", "idle")
	var lama := (1.5 if meja else 1.9) * .95
	await _tunggu(lama * .56)
	t.bawa(null)
	p.membawa = false
	dibawa = ""
	var ke := Transform3D(Basis(Vector3.UP, t.global_rotation.y), h.position + Vector3.UP * .004)
	create_tween().tween_property(b, "global_transform", ke, .14)
	Sfx.main("letak", -7)
	await _tunggu(lama * .44)
	_simpan()
	if id == "kardus" and Game.S.misi.has("kardus") and not Game.misi_selesai("kardus") and utama.dunia.zone_at(ke.origin + Vector3.UP * .2).get("n", "") == "Perpustakaan":
		Game.jalankan("misi:kardus:1;reputasi:3;rel.ratna:4;notif:Kardus buku sudah di Perpustakaan. Bu Ratna pasti lega.")

func lepas_paksa() -> void:
	## dipakai saat cerita memindahkan pemain (tidur, pulang paksa): benda ditinggal di tempat terakhir ia tersimpan
	if dibawa != "": muat()

func _simpan() -> void:
	var s := {}
	for id: String in benda:
		var p: Vector3 = benda[id].global_position
		s[id] = [snappedf(p.x, .001), snappedf(p.y, .001), snappedf(p.z, .001), snappedf(rad_to_deg(benda[id].global_rotation.y), .1)]
	Game.S.benda = s

func _tunggu(d: float) -> void:
	await get_tree().create_timer(d).timeout
