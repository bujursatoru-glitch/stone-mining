class_name Pintu
extends Node3D
## Pintu kayu yang bisa dibuka dan ditutup pemain. Terbuka sendiri bila warga hendak lewat.

const BUKA := 105.0
var terbuka := true
var nama := ""
var lebar := .9
var _daun := MeshInstance3D.new()
var _bentuk := CollisionShape3D.new()
var _periksa := 0.0
var _gerak: Tween

static func buat(aset: String, posisi: Vector3, yaw: float, nama_: String, amb: float) -> Pintu:
	var p := Pintu.new()
	p.nama = nama_
	p.position = posisi
	p.rotation_degrees.y = yaw
	p._daun.mesh = EnvMat.mesh_of(aset, amb)
	p._daun.rotation_degrees.y = BUKA
	p._daun.visibility_range_end = 70
	p.lebar = .85 if aset == "pintu_rumah" else .9
	p.add_child(p._daun)
	var kotak := BoxShape3D.new()
	kotak.size = Vector3(p.lebar, 2.0, .06)
	p._bentuk.shape = kotak
	p._bentuk.position = Vector3(p.lebar * .5, 1.0, 0)
	p._bentuk.disabled = true
	var badan := StaticBody3D.new()
	badan.add_child(p._bentuk)
	p.add_child(badan)
	p.add_to_group("pintu")
	return p

func tengah() -> Vector3:
	return global_transform * Vector3(lebar * .5, 0, 0)

func gagang(sisi: float) -> Vector3:
	## titik gagang pintu saat ini; sisi +1 = muka luar, -1 = muka dalam
	return _daun.global_transform * Vector3(lebar - .13, 1.04, .07 * sisi)

func setel(buka: bool, lama := .8) -> void:
	if buka == terbuka: return
	terbuka = buka
	if _gerak: _gerak.kill()
	_bentuk.set_deferred("disabled", true)
	_gerak = create_tween()
	_gerak.tween_property(_daun, "rotation_degrees:y", BUKA if buka else 0.0, lama).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if buka: Sfx.main("pintu_buka", -7)
	else: _gerak.tween_callback(_rapat)

func langsung(buka: bool) -> void:
	if _gerak: _gerak.kill()
	terbuka = buka
	_daun.rotation_degrees.y = BUKA if buka else 0.0
	_bentuk.set_deferred("disabled", buka)

func _rapat() -> void:
	Sfx.main("pintu_tutup", -5)
	var p := get_tree().get_first_node_in_group("pemain") as Node3D
	if p:
		var l := to_local(p.global_position)
		if absf(l.z) < .32 and l.x > -.25 and l.x < lebar + .25:
			setel(true)
			return
	_bentuk.set_deferred("disabled", false)

func pakai(pemain: Pemain) -> void:
	## Pemain mendekat, meraih gagang, lalu mendorong atau menarik daun pintu.
	var sisi := 1.0 if to_local(pemain.global_position).z > 0 else -1.0
	var g := gagang(sisi)
	var luar := global_basis.z.normalized() * sisi
	var ke := g + luar * .52 - global_basis.x.normalized() * .10
	if terbuka: ke = tengah() + luar * .72 + global_basis.x.normalized() * .05
	ke.y = pemain.global_position.y
	await pemain.dekati(ke, g if g.distance_to(ke) < 1.6 else tengah())
	var t := pemain.tokoh
	t.main("pintu")
	var buka := not terbuka
	var lama := .85
	var mulai := .32
	var w := 0.0
	var saat := 0.0
	while saat < mulai + lama + .3:
		var d := get_process_delta_time()
		saat += d
		if saat >= mulai and terbuka != buka: setel(buka, lama)
		g = gagang(sisi)
		var bahu := t.global_position + Vector3.UP * t.tinggi * .80
		var jangkau := g.distance_to(bahu) < t.tinggi * .40
		w = move_toward(w, 1.0 if jangkau and saat < mulai + lama * .8 else 0.0, d * 4.5)
		var arah := (bahu - g).normalized()
		t.raga.pegang["R"] = [Transform3D(Basis.IDENTITY, g + arah * .085), smoothstep(0.0, 1.0, w), true]
		await get_tree().process_frame
	t.raga.pegang.erase("R")
	var s: Dictionary = Game.S.get("pintu", {})
	s[nama] = terbuka
	Game.S.pintu = s

func _process(d: float) -> void:
	if terbuka: return
	_periksa -= d
	if _periksa > 0: return
	_periksa = .2
	var c := tengah()
	for n: Npc in get_tree().get_nodes_in_group("warga"):
		if n.visible and not n.tiba and n.global_position.distance_squared_to(c) < 2.2 and absf(n.global_position.y - c.y) < .8:
			setel(true, .5)
			return
