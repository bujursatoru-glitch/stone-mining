class_name Pemain
extends CharacterBody3D
## Pemain: gerak relatif kamera, langkah naik undakan, kamera orang ketiga, dan motor.

signal interaksi(t: Dictionary)
var tokoh: Tokoh
var dunia: Dunia
var cam := Camera3D.new()
var aktif := false              # boleh digerakkan
var yaw := 0.0
var pitch := -.12
var jarak := 3.1
var _jarak := 3.1
var stik := Vector2.ZERO        # joystick layar
var lari_layar := false
var naik_motor := false
var motor: Node3D
var laju := 0.0
var belok := 0.0
var _vy := 0.0
var _goyang := 0.0
var _langkah := 0.0
var _sp := 0.0
var fokus: Variant = null       # titik interaksi terdekat
var cam_bebas := false          # kamera dipegang cinematic / pelajaran
var capai := 0.0
var membawa := false            # sedang membawa benda: tidak bisa berlari
var _otomatis := false          # sedang melangkah sendiri menuju benda atau pintu
var _ofs := Vector3.ZERO        # peredam visual saat naik undakan

func _ready() -> void:
	var cs := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .26; c.height = 1.6; cs.shape = c; cs.position.y = .82; cs.name = "Badan"; add_child(cs)
	add_to_group("pemain"); floor_max_angle = deg_to_rad(50); floor_snap_length = .35; safe_margin = .02
	cam.near = .08; cam.far = 900; cam.top_level = true; add_child(cam); cam.make_current()

func _rata() -> bool: return _ofs.length_squared() < .000001

func bentuk() -> void:
	if tokoh: tokoh.queue_free()
	tokoh = Tokoh.new(); add_child(tokoh); tokoh.siapkan("guru_" + Game.S.gender, "%s_%s" % [Game.S.rupa.baju, Game.S.gender]); tokoh.rupa_pemain(Game.S.rupa, Game.S.gender); tokoh.tinggi = CharMat.info(tokoh.id).h

func pasang_motor(m: Node3D) -> void: motor = m

func taruh(p: Vector3, y: float) -> void:
	global_position = p; velocity = Vector3.ZERO; _vy = 0; _ofs = Vector3.ZERO; tokoh.position = Vector3.ZERO; tokoh.rotation.y = y; tokoh.mendadak(); yaw = y + PI; pitch = -.12; _jarak = jarak; if not cam_bebas: _kamera(1.0)

func input_kamera(d: Vector2) -> void:
	var s: float = Setelan.v.sens * .0042; yaw -= d.x * s; pitch = clampf(pitch - d.y * s * (-1 if Setelan.v.balik_y else 1), -1.1, .62)

func arah_input() -> Vector2:
	var v := Input.get_vector("kiri", "kanan", "maju", "mundur"); return v if v.length() > .05 else stik

func _physics_process(d: float) -> void:
	if tokoh == null or not aktif:
		if tokoh and aktif == false and not cam_bebas and not naik_motor and not _otomatis: tokoh.diam()
		laju = 0 if not aktif else laju; return
	if naik_motor: _motor(d)
	else: _jalan(d)
	var j := global_position; if j.y < -6: taruh(dunia.mark("gate"), PI)

func _jalan(d: float) -> void:
	var v := arah_input(); var kuat := clampf(v.length(), 0, 1); var h := tokoh.hips; var lari: bool = (Input.is_action_pressed("lari") or lari_layar) and Game.S.energi > 4 and not membawa
	var arah := Vector3(v.x, 0, v.y).rotated(Vector3.UP, yaw) if kuat > .08 else Vector3.ZERO
	var maks := h * (3.3 if lari else 1.55) * (1.0 if kuat > .75 else maxf(.5, kuat)); var tuju := arah.normalized() * maks if kuat > .08 else Vector3.ZERO
	var hv := Vector3(velocity.x, 0, velocity.z).lerp(tuju, 1 - exp(-d * (5.5 if kuat > .08 else 8.0))); _vy = 0.0 if is_on_floor() and _vy < 0 else _vy - 14 * d
	if Input.is_action_just_pressed("lompat") and is_on_floor(): _vy = 4.2
	velocity = Vector3(hv.x, _vy, hv.z)
	if is_on_floor() and hv.length() > .2: _undakan(hv, d)
	move_and_slide()
	# laju nyata (sesudah tabrakan) yang menggerakkan kaki, jadi tidak ada langkah di tempat saat menabrak dinding
	var nyata := get_real_velocity(); var sp := minf(hv.length(), Vector2(nyata.x, nyata.z).length() + .05); _sp = lerpf(_sp, sp, 1 - exp(-d * 14)); sp = _sp
	if kuat > .08:
		var beda := wrapf(atan2(arah.x, arah.z) - tokoh.rotation.y, -PI, PI); tokoh.rotation.y += clampf(beda * (1 - exp(-d * 10)), -8.5 * d, 8.5 * d)
	if sp > .24: tokoh.jalan(sp)
	else: tokoh.diam()
	if sp > h * 2.2: capai += d
	if capai > 2.0: capai = 0; Game.ubah("energi", -.35)
	_langkah += sp * d
	if _langkah > h * (1.05 if sp > h * 2.2 else .74) and is_on_floor(): _langkah = 0; Sfx.langkah(global_position, dunia.zone_at(global_position).size() > 0)

func dekati(ke: Vector3, lihat: Vector3) -> void:
	## Beberapa langkah kecil menuju titik `ke`, lalu berputar menghadap `lihat`.
	_otomatis = true
	var saat := 0.0
	while saat < 1.8:
		var d := get_physics_process_delta_time()
		var v := ke - global_position
		v.y = 0
		var sisa := v.length()
		if sisa < .04: break
		var sp := minf(1.3, sisa * 5.0 + .2)
		velocity = v / sisa * sp + Vector3.DOWN * 2.0
		move_and_slide()
		tokoh.jalan(sp)
		if sisa > .2: tokoh.rotation.y = lerp_angle(tokoh.rotation.y, atan2(v.x, v.z), 1 - exp(-d * 9))
		saat += d
		await get_tree().physics_frame
	velocity = Vector3.ZERO
	tokoh.diam()
	tokoh.putar_ke(atan2(lihat.x - global_position.x, lihat.z - global_position.z))
	await get_tree().create_timer(.4).timeout
	_otomatis = false

func _undakan(hv: Vector3, d: float) -> void:
	## naik undakan sampai 36 cm: angkat, maju, turunkan. Loncatan kecilnya diredam lewat _ofs agar mata tidak melihatnya.
	var arah := hv.normalized()
	var t := global_transform
	if not test_move(t, arah * maxf(hv.length() * d, .06)): return
	var m := arah * .17
	var up := t.translated(Vector3.UP * .36)
	if test_move(t, Vector3.UP * .36) or test_move(up, m): return
	var k := KinematicCollision3D.new()
	if not test_move(up.translated(m), Vector3.DOWN * .36, k) or k.get_normal().y < .7: return
	var naik_ := .36 - k.get_travel().length()
	if naik_ < .03: return
	var pindah := m + Vector3.UP * (naik_ + .005)
	global_position += pindah
	_ofs -= pindah

# ---------- motor ----------
func naik() -> void:
	naik_motor = true; laju = 0; global_position = motor.global_position; global_position.y += .05; tokoh.rotation.y = motor.rotation.y; motor.reparent(tokoh, false); motor.transform = Transform3D.IDENTITY; tokoh.main("ride"); tokoh.model.position = Vector3(0, .02, -.12); yaw = tokoh.rotation.y + PI; Sfx.motor(true)

func turun() -> void:
	naik_motor = false; laju = 0; var t := tokoh.global_transform; motor.reparent(dunia, false); motor.global_transform = Transform3D(Basis(Vector3.UP, tokoh.rotation.y), t.origin); tokoh.model.position = Vector3.ZERO; tokoh.model.rotation = Vector3.ZERO; tokoh.rotation.x = 0; tokoh.rotation.z = 0
	for s: float in [-.75, .75]:
		var off := Basis(Vector3.UP, tokoh.rotation.y) * Vector3(s, 0, 0)
		if not test_move(global_transform, off): global_position += off; break
	tokoh.main("idle"); simpan_motor(); Sfx.motor(false)

func simpan_motor() -> void: var p := motor.global_position; Game.S.motor = [p.x, p.y, p.z, rad_to_deg(motor.global_rotation.y)]

func _motor(d: float) -> void:
	var v := arah_input(); var gas := -v.y; var ada: bool = Game.S.bensin > 0
	var maks := 11.5 if ada else 1.6
	if gas > .1: laju = move_toward(laju, maks * gas, d * (3.4 if laju < 5 else 2.2))
	elif gas < -.1: laju = move_toward(laju, -1.8 if laju < .2 else 0.0, d * 7)
	else: laju = move_toward(laju, 0, d * 1.8)
	belok = lerpf(belok, -v.x, 1 - exp(-d * 5)); var putar := belok * clampf(absf(laju) / 2.2, 0, 1) * lerpf(1.7, .75, clampf(laju / 11, 0, 1)) * signf(laju if absf(laju) > .01 else 1.0)
	tokoh.rotation.y += putar * d; var f := Vector3(sin(tokoh.rotation.y), 0, cos(tokoh.rotation.y)); _vy = 0.0 if is_on_floor() else _vy - 14 * d; velocity = f * laju + Vector3(0, _vy, 0)
	if is_on_floor() and absf(laju) > .3: _undakan(Vector3(velocity.x, 0, velocity.z), d)
	var sblm := global_position; move_and_slide(); var maju := (global_position - sblm).dot(f) / maxf(d, .001)
	if absf(laju) > 1 and absf(maju) < absf(laju) * .4: laju = maju
	tokoh.model.rotation.z = lerpf(tokoh.model.rotation.z, -belok * clampf(laju / 9, 0, 1) * .32, 1 - exp(-d * 6)); motor.rotation.z = tokoh.model.rotation.z
	yaw = lerp_angle(yaw, tokoh.rotation.y + PI, 1 - exp(-d * (1.6 if laju > 1 else 0.0)))
	if ada and absf(laju) > .2: Game.S.bensin = maxf(0, Game.S.bensin - absf(laju) * d * .022); if Game.S.bensin <= 0: Game.notif.emit("Bensin habis. Dorong pelan-pelan, atau isi di warung.", "buruk")
	Sfx.motor_laju(absf(laju) / 11.5, ada)

# ---------- kamera ----------
func _process(d: float) -> void:
	_ofs = _ofs.lerp(Vector3.ZERO, 1 - exp(-d * 12))
	if tokoh and not _rata(): tokoh.position = _ofs
	if tokoh and not cam_bebas: _kamera(d)

func _kamera(d: float) -> void:
	var dalam: bool = dunia != null and dunia.zone_at(global_position).get("amb", 1.0) < .7; var tj := 4.6 if naik_motor else (1.95 if dalam else jarak)
	var h := tokoh.tinggi * .90; var pusat := global_position + _ofs + Vector3(0, h, 0); var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch); var kanan := b.x * (.0 if naik_motor else (.34 if dalam else .42)); var asal := pusat + kanan * .9
	var q := PhysicsRayQueryParameters3D.create(pusat, asal, 1, [get_rid()]); var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit: asal = pusat.lerp(hit.position, .7)
	var ke := asal + b.z * tj; q = PhysicsRayQueryParameters3D.create(asal, ke + b.z * .2, 1, [get_rid()]); hit = get_world_3d().direct_space_state.intersect_ray(q)
	var L := tj if hit.is_empty() else maxf(.35, asal.distance_to(hit.position) - .22)
	_jarak = L if L < _jarak else lerpf(_jarak, L, 1 - exp(-d * 4)); var p := asal + b.z * _jarak
	if Setelan.v.gerak_kamera and naik_motor: _goyang += d * absf(laju) * 2.0; p.y += sin(_goyang) * .008 * clampf(laju / 8, 0, 1)
	cam.global_transform = Transform3D(b, p); cam.fov = lerpf(cam.fov, Setelan.v.fov + (8.0 * clampf(laju / 11, 0, 1) if naik_motor and Setelan.v.gerak_kamera else 0.0), 1 - exp(-d * 4)); tokoh.visible = _jarak > .55

func cari_fokus(titik: Array) -> void:
	fokus = null
	if not aktif: return
	var skor := 1e9; var f := -cam.global_basis.z; f.y = 0; f = f.normalized()
	for t: Dictionary in titik:
		var p: Vector3 = t.pos; var v := p - global_position; var dy := absf(v.y); v.y = 0; var L := v.length(); var r: float = t.get("r", 1.8)
		if L > r or dy > 1.7: continue
		var s := L - .9 * (v.normalized().dot(f) if L > .3 else 1.0) + float(t.get("urut", 0))
		if s < skor: skor = s; fokus = t
