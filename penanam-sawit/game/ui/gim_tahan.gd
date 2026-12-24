class_name GimTahan
extends Gim
## Tahan tombol untuk naik, lepas untuk turun. Jaga penunjuk tetap di dalam pita yang bergerak.

var t := 0.0
var letak := 0.35
var laju := 0.0
var pita := 0.45
var didalam := 0.0
var paksa := false                  ## tombol dianggap ditahan, dipakai tes
var _fase := [0.0, 0.0, 0.0]
var _papan: Control
var _tahan := false


func _cara() -> String:
	return Db.t("Tahan dan lepas tombol besar.") if Settings.use_touch() else Db.t("Tahan dan lepas Spasi, atau tombol di layar.")


func _atur() -> void:
	n = 1
	_kata(d.petunjuk, Kit.SOFT)
	_fase = [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]


func _ronde() -> void:
	t = 0.0
	didalam = 0.0
	pita = _pita(0.0)
	letak = pita


func _pita(at: float) -> float:
	var g := float(d.gerak)
	return clampf(0.5 + 0.24 * sin(at * 1.05 * g * 2.0 + _fase[0]) + 0.13 * sin(at * 1.9 * g * 2.0 + _fase[1]) + 0.05 * sin(at * 3.7 * g + _fase[2]), float(d.pita) * 0.5, 1.0 - float(d.pita) * 0.5)


func _meja() -> void:
	var h := Kit.row(8)
	add_child(h)
	if not Kit.sempit: h.add_child(orang())
	_papan = Control.new()
	_papan.custom_minimum_size = Vector2(0 if Kit.sempit else 300, 118)
	_papan.size_flags_horizontal = SIZE_EXPAND_FILL
	_papan.mouse_filter = MOUSE_FILTER_IGNORE
	_papan.draw.connect(_gambar)
	h.add_child(_papan)
	var b := tombol_besar(Db.t("Tahan"), ikon)
	b.button_down.connect(func(): _tahan = true)
	b.button_up.connect(func(): _tahan = false)


func ditahan() -> bool:
	return paksa or _tahan or Input.is_action_pressed("aksi") or Input.is_action_pressed("interaksi")


## Majukan permainan. Dipisah dari `_process` supaya bisa diuji tanpa layar.
func maju(delta: float) -> void:
	t += delta
	laju += (2.3 if ditahan() else -2.1) * delta
	laju *= exp(-delta * 1.7)
	letak += laju * delta
	if letak < 0.0 or letak > 1.0:
		letak = clampf(letak, 0.0, 1.0)
		laju *= -0.25
	pita = _pita(t)
	if absf(letak - pita) <= float(d.pita) * 0.5:
		didalam += delta
	if t >= float(d.detik):
		var k := didalam / float(d.detik)
		catat(clampf(k / 0.88, 0.0, 1.0), Db.t("Berhasil!") if k > 0.6 else (Db.t("Hampir lepas.") if k > 0.35 else Db.t("Lepas kendali.")), 0.9)


func _process(delta: float) -> void:
	super(delta)
	if jalan():
		if _gerak < 0.0: _gerak = 0.0
		var lama := ditahan()
		maju(minf(delta, 0.05))
		if lama and int(t * 3.0) != int((t - delta) * 3.0):
			Sfx.play(d.suara, 0.35)
	if _papan != null and is_instance_valid(_papan):
		_papan.queue_redraw()


func _gambar() -> void:
	var c := _papan
	var tinggi := 106.0
	var air := isi_id == "pancing"
	var r := Rect2(10, 6, c.size.x - 74.0, tinggi)
	c.draw_rect(r.grow(3), Color("3a2a1c"))
	c.draw_rect(r.grow(2), Color("8a641f"))
	c.draw_rect(r, Color("2f5f74") if air else Color("5a4636"))
	for i in 5:
		c.draw_rect(Rect2(r.position.x, r.position.y + 12 + i * 20, r.size.x, 1), Color(1, 1, 1, 0.07))
	# lintasan pita yang akan datang, supaya bisa diikuti
	var th := float(d.pita) * tinggi
	var m := int(r.size.x / 4.0)
	for i in m:
		var y := r.end.y - _pita(t + i * 0.018 * 1.6) * tinggi
		c.draw_rect(Rect2(r.position.x + i * 4, roundf(y - th * 0.5), 4, roundf(th)), Color("57b06f", 0.85 if i < 9 else 0.34))
	var py := roundf(r.end.y - letak * tinggi)
	var kena := absf(letak - pita) <= float(d.pita) * 0.5
	c.draw_line(Vector2(r.position.x + 18, py), Vector2(r.position.x + 18, r.position.y), Color(1, 1, 1, 0.25), 1.0)
	var ic := Art.icon({"pancing": "ikan", "siram": "w_angin"}.get(isi_id, "api"))
	c.draw_texture(ic, Vector2(r.position.x + 6, py - 12))
	c.draw_rect(Rect2(r.position.x, py - 1, 6, 3), Color("fff3d6") if kena else Color("ff8f6a"))
	# batang kemajuan di kanan: hijau waktu di dalam pita, garis tipis sisa waktu
	var b := Rect2(c.size.x - 46, 6, 18, tinggi)
	c.draw_rect(b.grow(2), Color("3a2a1c"))
	c.draw_rect(b, Color("4b3826"))
	var k := clampf(didalam / float(d.detik) / 0.88, 0.0, 1.0)
	c.draw_rect(Rect2(b.position.x, b.end.y - tinggi * k, 18, tinggi * k), Color("ffd84d") if k > 0.7 else Color("57b06f"))
	var w := clampf(t / float(d.detik), 0.0, 1.0)
	c.draw_rect(Rect2(c.size.x - 20, 6, 5, tinggi), Color("3a2a1c"))
	c.draw_rect(Rect2(c.size.x - 19, 7 + (tinggi - 2) * w, 3, (tinggi - 2) * (1.0 - w)), Color("9fd0ea"))
