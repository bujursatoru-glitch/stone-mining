class_name Sinema
extends CanvasLayer
## Momen kamera pendek: perkenalan tempat saat pertama didatangi, senja, dan acara desa. Kamera pergi, berhenti sebentar,
## lalu kembali ke pemain. Tekanan apa pun melewatinya. Hanya muncul saat pemain berjalan kaki dan tidak sedang sibuk.

signal berubah                      ## mulai atau selesai: tampilan layar dan kendali pemain menyesuaikan

const DEKAT := 210.0                ## jarak ke pintu yang memicu perkenalan tempat
const JEDA := 25.0                  ## jarak minimal antar momen, detik
const DIAM := 6.0                   ## diam selama ini saat senja sebelum kameranya bergerak

var w: World
var aktif := false
var judul := ""
var teks := ""
var _dari := Vector2.ZERO
var _ke := Vector2.ZERO
var _geser := Vector2.ZERO          ## gerak pelan selama berhenti
var _t := 0.0
var _pergi := 1.0
var _tahan := 2.6
var _tunggu := 8.0                  ## baru masuk dunia: biarkan pemain melihat sekeliling dulu
var _cek := 0.0
var _diam := 0.0
var _sudah := {}                    ## acara yang sudah disorot: id -> hari
var _layar := Control.new()
var _a := 0.0                       ## seberapa jauh bingkai hitamnya masuk


func _init(world: World) -> void:
	w = world
	layer = 6
	_layar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layar.draw.connect(_gambar)
	_layar.visible = false
	add_child(_layar)


func mulai(ke: Vector2, nama: String, isi: String, tahan := 2.6, geser := Vector2.ZERO) -> void:
	aktif = true
	judul = nama
	teks = isi
	_dari = w._cam_pos
	_ke = ke
	_geser = geser
	_tahan = tahan
	_pergi = clampf(_dari.distance_to(ke) / 420.0, 0.8, 1.9)
	_t = 0.0
	_layar.visible = true
	berubah.emit()


func usai() -> void:
	if not aktif: return
	aktif = false
	_tunggu = JEDA
	_diam = 0.0
	berubah.emit()


## Letak kamera sekarang. `tengah` adalah tempat biasanya, yaitu pemain.
func letak(tengah: Vector2) -> Vector2:
	if _t < _pergi: return _dari.lerp(_ke, smoothstep(0.0, 1.0, _t / _pergi))
	var u := clampf((_t - _pergi) / _tahan, 0.0, 1.0)
	var akhir := _ke + _geser * u
	return akhir if _t < _pergi + _tahan else akhir.lerp(tengah, smoothstep(0.0, 1.0, (_t - _pergi - _tahan) / _pergi))


func tick(delta: float) -> void:
	_a = move_toward(_a, 1.0 if aktif and _t < _pergi + _tahan else 0.0, delta * 2.6)
	_layar.visible = _a > 0.0
	if _layar.visible: _layar.queue_redraw()
	if aktif:
		if not Game.paused: _t += delta
		if _t >= _pergi * 2.0 + _tahan or w.player.vehicle != "": usai()
		return
	_tunggu -= delta
	_diam = _diam + delta if w.control and w.player.speed_now < 1.0 else 0.0
	_cek -= delta
	if _cek > 0.0 or _tunggu > 0.0 or get_tree().root.has_meta("tes") or not boleh(): return
	_cek = 0.4
	var d := pilih()
	if not d.is_empty(): mulai(d.ke, d.nama, d.teks, d.get("tahan", 2.6), d.get("geser", Vector2.ZERO))


## Pemain sedang luang: berjalan kaki, tidak dikejar tugas, dan tidak ada keadaan darurat.
func boleh() -> bool:
	var s := w.sim.s
	return Settings.values.sinema and w.control and not Game.paused and w.player.vehicle == "" and w.tumpang.m == null and w.player.busy <= 0.0 \
		and not w.raga.sibuk() and not Tugas.ada(s) and s.kejadian.is_empty() and w.drama.kini.is_empty()


## Momen yang pantas sekarang, atau {} kalau tidak ada. Yang dipilih langsung dicatat supaya tidak terulang.
func pilih() -> Dictionary:
	var s := w.sim.s
	var p := w.player.pos
	for id in Db.sinema.tempat:
		if s.flags.has("jumpa:" + id): continue
		var b := Db.get_def("bangunan", id)
		var pintu := Vector2(b.pintu[0], b.pintu[1])
		if p.distance_to(pintu) < DEKAT:
			s.flags["jumpa:" + id] = s.day
			return {"ke": pintu + Vector2(0, -56), "nama": Tempat.nama(id), "teks": Db.sinema.tempat[id], "geser": Vector2(0, -14)}
	for id in Acara.kini(s):
		if _sudah.get(id, -1) == s.day: continue
		var a := Acara.lengkap(s, id)
		var at := Acara.pusat(a)
		if p.distance_to(at) < 760.0:
			_sudah[id] = s.day
			return {"ke": at + Vector2(0, -20), "nama": a.nama, "teks": Db.t("%s, sampai jam %s") % [Acara.di(a), Fmt.clock(a.jam[1])], "tahan": 3.2, "geser": Vector2(24, 0)}
	if _diam > DIAM and int(s.flags.get("senja", 0)) != s.day and Cahaya.senja(s.hour) > 0.6 and w.sky.rain < 0.05 and not WeatherLogic.is_wet(s.weather):
		s.flags["senja"] = s.day
		return {"ke": w._cam_pos + Vector2(-70, -46), "nama": Db.t("Senja"), "teks": Db.sinema.senja[s.day % Db.sinema.senja.size()], "tahan": 6.0, "geser": Vector2(140, 0)}
	return {}


func _input(e: InputEvent) -> void:
	if not aktif or _t < 0.3: return
	if (e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventJoypadButton or e is InputEventKey and not e.echo) and e.is_pressed():
		usai()
		if not e is InputEventKey: get_viewport().set_input_as_handled()


func _gambar() -> void:
	var k := maxf(0.5, minf(Settings.values.skala_ui, 1.15) * float(Settings.dasar) / Settings.pixel_scale)
	var u := _layar.size
	var a := smoothstep(0.0, 1.0, _a)
	var h := roundf(u.y * 0.115 * a)
	_layar.draw_rect(Rect2(0, 0, u.x, h), Color("0b0f10"))
	_layar.draw_rect(Rect2(0, u.y - h, u.x, h), Color("0b0f10"))
	if a < 0.4: return
	var c := Color(1, 1, 1, (a - 0.4) / 0.6)
	var y := u.y - u.y * 0.115 - 14.0 * k
	var uk := int(26 * k)
	var kecil := int(12 * k)
	var lebar := u.x - 40.0 * k
	_layar.draw_string_outline(Kit.bold, Vector2(20 * k, y), teks, HORIZONTAL_ALIGNMENT_LEFT, lebar, kecil, int(5 * k), Color("0b0f10", c.a * 0.85))
	_layar.draw_string(Kit.bold, Vector2(20 * k, y), teks, HORIZONTAL_ALIGNMENT_LEFT, lebar, kecil, Color("fff3d6", c.a))
	y -= 18.0 * k
	_layar.draw_string_outline(Kit.display, Vector2(20 * k, y), judul, HORIZONTAL_ALIGNMENT_LEFT, lebar, uk, int(7 * k), Color("0b0f10", c.a * 0.9))
	_layar.draw_string(Kit.display, Vector2(20 * k, y), judul, HORIZONTAL_ALIGNMENT_LEFT, lebar, uk, Color("ffd87a", c.a))
	_layar.draw_string(Kit.body, Vector2(20 * k, u.y - h * 0.5 + 4.0 * k), Db.t("Ketuk atau tekan tombol apa saja untuk melewati"), HORIZONTAL_ALIGNMENT_RIGHT, lebar, int(11 * k), Color("cbbda0", c.a * 0.8))
