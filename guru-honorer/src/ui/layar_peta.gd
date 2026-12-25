class_name LayarPeta
extends Control
## Peta besar: geser dengan jari atau tetikus, perbesar dengan cubitan, roda, atau tombol.

var menu: Menu
var u: Node
var _tex: Texture2D
var _z := 2.6                  # piksel per meter
var _p := Vector2.ZERO         # titik dunia di tengah layar
var _jari := {}
var _t := 0.0

static func buat(m: Menu) -> LayarPeta:
	var l := LayarPeta.new()
	l.menu = m
	l.u = m.u
	return l

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	_tex = GambarPeta.gambar()
	_ke_pemain()
	var atas := Ui.kabut(Vector2(0, 0), Vector2(0, .24), .92)
	add_child(atas)
	add_child(Ui.kabut(Vector2(0, 1), Vector2(0, .80), .85))
	var h := Ui.hbox(16)
	h.position = Vector2(Menu.TEPI, 30)
	add_child(h)
	h.add_child(Ui.tombol_ikon("kiri", func(): menu._kembali.call(), 48))
	var t := Ui.vbox(0)
	h.add_child(t)
	t.add_child(Ui.judul("Desa Sotek", 32))
	t.add_child(Ui.mini("Penajam Paser Utara, Kalimantan Timur"))
	var k := Ui.vbox(10)
	k.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	k.offset_left = -Menu.TEPI - 52
	k.offset_right = -Menu.TEPI
	k.offset_top = -206
	k.offset_bottom = -30
	for x: Array in [["tambah", func(): _zum(1.35, size / 2)], ["kurang", func(): _zum(1 / 1.35, size / 2)], ["arah", _ke_pemain]]: k.add_child(Ui.tombol_ikon(x[0], x[1], 52))
	add_child(k)
	var tj := Game.tujuan()
	var b := Ui.vbox(2)
	b.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	b.offset_left = Menu.TEPI
	b.offset_top = -96
	b.offset_bottom = -30
	b.grow_vertical = GROW_DIRECTION_BEGIN
	b.alignment = BoxContainer.ALIGNMENT_END
	add_child(b)
	if tj:
		b.add_child(Ui.bagian(tj.judul))
		var jr: Variant = u.posisi_tujuan()
		b.add_child(Ui.label(tj.teks + ("  (%d m)" % int(u.pemain.global_position.distance_to(jr)) if jr != null else ""), 20, Ui.KERTAS, "Jakarta-SemiBold"))
	Ui.muncul(self, Vector2.ZERO, .2)

func _ke_pemain() -> void:
	var p: Vector3 = u.pemain.global_position
	_p = Vector2(p.x, p.z)
	_batas()

func _batas() -> void:
	var paling_kecil := maxf(size.x / GambarPeta.LUAS.x, size.y / GambarPeta.LUAS.y) if size.x > 0 else 2.0
	_z = clampf(_z, paling_kecil, 14.0)
	var s := size / _z * .5
	var a := GambarPeta.ASAL + s
	var b := GambarPeta.ASAL + GambarPeta.LUAS - s
	_p = Vector2(clampf(_p.x, minf(a.x, b.x), maxf(a.x, b.x)), clampf(_p.y, minf(a.y, b.y), maxf(a.y, b.y)))
	queue_redraw()

func _zum(k: float, di: Vector2) -> void:
	var dunia := _p + (di - size / 2) / _z
	_z *= k
	_batas()
	_p = dunia - (di - size / 2) / _z
	_batas()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _zum(1.15 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.15, e.position)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT and _jari.size() < 2:
		_p -= e.relative / _z
		_batas()
	elif e is InputEventScreenTouch:
		if e.pressed: _jari[e.index] = e.position
		else: _jari.erase(e.index)
	elif e is InputEventScreenDrag and _jari.has(e.index):
		if _jari.size() == 2:
			var k: Array = _jari.keys()
			var lain: Vector2 = _jari[k[1] if k[0] == e.index else k[0]]
			var dulu: float = (_jari[e.index] as Vector2).distance_to(lain)
			if dulu > 8: _zum(e.position.distance_to(lain) / dulu, (e.position + lain) / 2)
		_jari[e.index] = e.position

func _process(d: float) -> void:
	_t += d
	queue_redraw()

func _s(x: float, z: float) -> Vector2: return size / 2 + (Vector2(x, z) - _p) * _z

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.36, .43, .30))
	var a := _s(GambarPeta.ASAL.x, GambarPeta.ASAL.y)
	draw_texture_rect(_tex, Rect2(a, GambarPeta.LUAS * _z), false)
	var f := Ui.huruf("Jakarta-SemiBold")
	for x: Array in GambarPeta.TEMPAT:
		if x[3] == 2 and _z < 6.0: continue
		var uk := 17 if x[3] == 1 else 14
		var s := _s(x[1], x[2]) - Vector2(f.get_string_size(x[0], HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x * .5, 0)
		draw_string_outline(f, s, x[0], HORIZONTAL_ALIGNMENT_LEFT, -1, uk, 7, Color(Ui.TINTA, .75))
		draw_string(f, s, x[0], HORIZONTAL_ALIGNMENT_LEFT, -1, uk, Ui.KERTAS)
	if not u.pemain.naik_motor and u.motor.global_position.distance_to(u.pemain.global_position) * _z > 22:
		var m: Vector3 = u.motor.global_position
		var sm := _s(m.x, m.z)
		draw_circle(sm, 13, Color(Ui.TINTA, .85), true, -1, true)
		draw_circle(sm + Vector2(-5, 2), 3.2, Ui.KERTAS, false, 1.6, true)
		draw_circle(sm + Vector2(5, 2), 3.2, Ui.KERTAS, false, 1.6, true)
		draw_polyline(PackedVector2Array([sm + Vector2(-5, 2), sm + Vector2(-1, -3), sm + Vector2(3, -3), sm + Vector2(5, 2)]), Ui.KERTAS, 1.6, true)
	var p: Vector3 = u.pemain.global_position
	var tj: Variant = u.posisi_tujuan()
	if tj != null and p.distance_to(tj) * _z > 16: GambarPeta.tujuan(self, _s(tj.x, tj.z), 8.0 + sin(_t * 3.0) * 1.2)
	GambarPeta.panah(self, _s(p.x, p.z), -u.pemain.tokoh.rotation.y, 14)
