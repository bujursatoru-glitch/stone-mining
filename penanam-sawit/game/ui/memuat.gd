class_name Memuat
extends CanvasLayer
## Layar masuk dunia: sawit dari kecambah sampai berbuah, nama kebun, dan satu kiat. Dunia disusun selagi layar ini menutup.

const TAHAP := ["bibit/normal/0", "kecambah/normal/0", "muda/normal/0", "berkembang/normal/0", "dewasa/normal/1", "produktif/normal/2"]

static var _urut := -1               ## kiat berikutnya, supaya tidak mengulang yang baru saja dibaca

var _l := Control.new()
var _t := 0.0
var _pudar := false
var _a := 1.0
var _kebun := ""
var _hari := ""
var _kiat := ""


func _init(s: GameState) -> void:
	layer = 30
	_kebun = s.farm_name
	_hari = s.date_text()
	if _urut < 0: _urut = randi() % Db.kiat.size()
	_urut = (_urut + 5) % Db.kiat.size()
	_kiat = Db.kiat[_urut]
	_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_l.mouse_filter = Control.MOUSE_FILTER_STOP
	_l.draw.connect(_gambar)
	add_child(_l)
	add_to_group("memuat")


## Selesai setelah layarnya sungguh tergambar, supaya tidak ada gambar beku tanpa keterangan.
func terlihat() -> void:
	while _t < 0.55: await get_tree().process_frame
	_t = 1.0
	_l.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame


func usai() -> void:
	_pudar = true


func _process(d: float) -> void:
	_t += minf(d, 0.05)
	if _pudar:
		_a = move_toward(_a, 0.0, minf(d, 0.05) * 2.4)
		_l.modulate.a = _a
		if _a < 0.7 and _l.mouse_filter != Control.MOUSE_FILTER_IGNORE:      # tombol di baliknya sudah terlihat, jadi harus sudah bisa ditekan
			_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			remove_from_group("memuat")
		if _a <= 0.0: queue_free()
	_l.queue_redraw()


func _gambar() -> void:
	var u := _l.size
	var k := maxf(0.5, minf(Settings.values.skala_ui, 1.15) * float(Settings.dasar) / Settings.pixel_scale)
	# langit fajar bertingkat, bukit, lalu tanah
	var n := 14
	for i in n:
		_l.draw_rect(Rect2(0, floorf(u.y * i / n), u.x, ceilf(u.y / n) + 1), Color("123a35").lerp(Color("e79a4c"), pow(float(i) / n, 1.5)))
	var matahari := Vector2(u.x * 0.5, u.y * 0.64)
	for i in 5:
		_l.draw_circle(matahari, (92.0 - i * 15.0) * k, Color(1.0, 0.82, 0.45, 0.10 + 0.05 * i))
	_l.draw_circle(matahari, 26.0 * k, Color("ffe6a3"))
	for i in 6:                                          # awan tipis bertingkat
		var aw := Vector2(fposmod(u.x * (0.13 + 0.19 * i) + _t * 5.0, u.x + 160.0) - 80.0, u.y * (0.30 + 0.045 * (i * 5 % 7)))
		for j in 3:
			_l.draw_rect(Rect2((aw + Vector2(j * 14.0 - 20.0, -j * 3.0) * k).round(), (Vector2(78 - j * 20, 3) * k).round()), Color(1.0, 0.86, 0.66, 0.20))
	for lap in 2:
		var dasar := u.y * (0.66 + lap * 0.05)
		var pts := PackedVector2Array([Vector2(0, u.y)])
		for i in 33:
			pts.append(Vector2(u.x * i / 32.0, dasar - sin(i * 0.42 + lap * 2.1) * 13.0 * k - sin(i * 0.95 + lap) * 6.0 * k))
		pts.append(Vector2(u.x, u.y))
		_l.draw_colored_polygon(pts, [Color("21493d"), Color("16352d")][lap])
	var tanah := roundf(u.y * 0.755)
	_l.draw_rect(Rect2(0, tanah, u.x, u.y - tanah), Color("2b1c14"))
	_l.draw_rect(Rect2(0, tanah, u.x, 3), Color("5d3a22"))
	# sawit tumbuh dari kiri ke kanan
	var maju := clampf(_t / 0.9, 0.0, 1.0) * TAHAP.size()
	var lebar := minf(u.x - 40.0, 560.0)
	for i in TAHAP.size():
		var nm: String = "sawit/" + TAHAP[i]
		if not Art.has(nm): continue
		var b := clampf(maju - i, 0.0, 1.0)
		if b <= 0.0: continue
		var r := Art.rect(nm)
		var o := Art.offset(nm)
		var at := Vector2(roundf((u.x - lebar) * 0.5 + lebar * (i + 0.5) / TAHAP.size()), tanah + 4.0)
		var naik := 1.0 - pow(1.0 - b, 3.0)
		_l.draw_texture_rect_region(Art.sheet(nm), Rect2(at + Vector2(o.x, o.y * naik), Vector2(r.size.x, r.size.y * naik)), r)
	var tengah := func(f: Font, y: float, t: String, uk: int, c: Color, garis: int) -> void:
		_l.draw_string_outline(f, Vector2(12, y), t, HORIZONTAL_ALIGNMENT_CENTER, u.x - 24, uk, garis, Color("0d1f1b"))
		_l.draw_string(f, Vector2(12, y), t, HORIZONTAL_ALIGNMENT_CENTER, u.x - 24, uk, c)
	tengah.call(Kit.display, u.y * 0.15, _kebun, int(28 * k), Color("ffd87a"), int(8 * k))
	tengah.call(Kit.bold, u.y * 0.15 + 18.0 * k, _hari, int(12 * k), Color("fff3d6"), int(5 * k))
	_l.draw_multiline_string_outline(Kit.bold, Vector2(28 * k, tanah + (u.y - tanah) * 0.42), _kiat, HORIZONTAL_ALIGNMENT_CENTER, u.x - 56 * k, int(13 * k), 3, int(4 * k), Color("0d0906"))
	_l.draw_multiline_string(Kit.bold, Vector2(28 * k, tanah + (u.y - tanah) * 0.42), _kiat, HORIZONTAL_ALIGNMENT_CENTER, u.x - 56 * k, int(13 * k), 3, Color("fff3d6"))
	if _kiat == "": return
	tengah.call(Kit.body, u.y - 8.0 * k, Db.t("Menyiapkan desa") + ".".repeat(1 + int(_t * 3.0) % 3), int(11 * k), Color("cbbda0"), 0)
