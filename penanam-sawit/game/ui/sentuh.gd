class_name Sentuh
extends Control
## Kontrol Android: analog kiri dan lima tombol kanan. Tiap jari dilacak sendiri, jadi menekan tombol
## tidak pernah mengganggu analog. Antarmuka meneruskan semua sentuhan ke sini lewat `terima()`.

const ZONA_MATI := 0.14            ## bagian tengah analog yang diabaikan
const HALUS := 24.0                ## kecepatan analog mengejar jari
const TAHAN := 0.38                ## detik menahan tombol alat sampai daftar alat muncul

var ui: Antarmuka
var _finger := -1
var _base := Vector2.ZERO
var _raw := Vector2.ZERO           ## letak jari terhadap analog, 0..1
var _act := {}                     ## nama tombol -> Rect2
var _down := {}                    ## jari -> [nama tombol, detik ditekan]
var _picker := HFlowContainer.new()
var _swallow := false
var _flash := {}                   ## nama tombol -> sisa kilau setelah disentuh
var _diam := 0.0


func _init(u: Antarmuka) -> void:
	ui = u
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	_picker.visible = false
	_picker.add_theme_constant_override("h_separation", 4)
	_picker.add_theme_constant_override("v_separation", 4)
	add_child(_picker)
	for t in Sim.TOOL_ORDER:
		var b := Kit.button(Db.t(Hud.TOOL_NAME[t]), _pick.bind(t), "Tab", Hud.TOOL_ICON[t])
		b.custom_minimum_size = Vector2(92, 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_picker.add_child(b)
	resized.connect(refresh)
	Settings.berubah.connect(refresh)
	refresh()


func _k() -> float:
	return Settings.values.skala_tombol


func _rumah() -> Vector2:
	var p := Vector2(78 * _k(), size.y - 76 * _k())
	return _letak("analog", Vector2(size.x - p.x, p.y) if Settings.values.kidal else p, 50.0 * _k())


## Letak pilihan pemain kalau ada, disimpan sebagai pecahan layar supaya tetap benar di layar lain.
func _letak(nama: String, bawaan: Vector2, jari: float) -> Vector2:
	var t: Variant = Settings.values.tata.get(nama)
	if not t is Vector2: return bawaan
	return (t * size).clamp(Vector2.ONE * jari, size - Vector2.ONE * jari)


## Susun ulang tombol. Analog yang sedang dipegang tidak pernah dipindahkan atau dilepas di sini.
func refresh() -> void:
	visible = Settings.use_touch() and not ui.busy() and not (ui.world != null and ui.world.sinema != null and ui.world.sinema.aktif)
	self_modulate.a = Settings.values.pudar_tombol
	if not visible:
		_picker.visible = false
	var k := _k()
	var c := Vector2(size.x - 50 * k, size.y - 52 * k)
	var ride := ui.world != null and ui.world.player.vehicle != ""
	var tumpang := _menumpang()
	_act = {}
	for d in [["interaksi", Vector2.ZERO, 34], ["aksi", Vector2(-77, 13), 28], ["lari", Vector2(-59, -46), 23], ["kendaraan", Vector2(0, -78), 23], ["tas", Vector2(-120, -29), 20]]:
		if d[0] == "lari" and ride or tumpang and d[0] in ["lari", "kendaraan"]:
			continue
		var r: Vector2 = Vector2.ONE * d[2] * k
		var q: Vector2 = c + d[1] * k
		if Settings.values.kidal: q.x = size.x - q.x
		_act[d[0]] = Rect2(_letak(d[0], q, r.x) - r, r * 2.0)
	if _finger < 0:
		_base = _rumah()
	_picker.size = Vector2(200, 160)
	_picker.position = Vector2(10 if Settings.values.kidal else size.x - 210, maxf(4.0, size.y - 168 - 112 * k))
	queue_redraw()


func letak(nama: String) -> Rect2:
	return _act.get(nama, Rect2())


func letak_analog() -> Rect2:
	return Rect2(_rumah() - Vector2.ONE * 46.0 * _k(), Vector2.ONE * 92.0 * _k())


## Semua daerah tombol dan analog yang sedang tampil.
func _daerah() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r in _act.values(): out.append(r)
	if not _menumpang(): out.append(letak_analog())
	return out


## Bentang x di bagian bawah layar yang tidak dipakai tombol: [kiri, kanan] sebagai Vector2. Dipakai takarir.
func ruang_tengah() -> Vector2:
	var kiri := 8.0
	var kanan := size.x - 8.0
	for r in _daerah():
		if r.end.y < size.y - 110.0: continue
		if r.get_center().x < size.x * 0.5: kiri = maxf(kiri, r.end.x + 6.0)
		else: kanan = minf(kanan, r.position.x - 6.0)
	return Vector2(kiri, kanan)


## Tepi atas tombol dan analog yang paling tinggi.
func tepi_atas() -> float:
	return _daerah().reduce(func(a: float, r: Rect2) -> float: return minf(a, r.position.y), size.y) - 4.0


func _pick(t: String) -> void:
	_picker.visible = false
	ui.set_tool(t)


# ---------------------------------------------------------------- sentuhan
## Kembali true kalau peristiwa ini milik kontrol layar dan tidak boleh sampai ke antarmuka lain.
func terima(e: InputEvent) -> bool:
	var used := false
	if e is InputEventScreenTouch:
		used = _touch(e.index, _local(e.position), e.pressed and not e.canceled)
	elif e is InputEventScreenDrag:
		used = _drag(e.index, _local(e.position))
	elif e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		# Godot mengirim klik tiruan sebelum sentuhan aslinya: telan kalau jatuh di kontrol ini
		if e is InputEventMouseButton:
			if e.pressed:
				_swallow = _owns(_local(e.position))
			used = _swallow
			if not e.pressed:
				_swallow = false
		else:
			used = _swallow
	elif visible and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		used = _touch(99, _local(e.position), e.pressed)      # kontrol sentuh dinyalakan di komputer
	elif e is InputEventMouseMotion and (_finger == 99 or _down.has(99)):
		used = _drag(99, _local(e.position))
	if used:
		queue_redraw()
	return used


## Sedang menjadi penumpang: tidak ada yang perlu dikemudikan.
func _menumpang() -> bool:
	return ui.world != null and ui.world.tumpang.m != null


func _joy_zone(p: Vector2) -> bool:
	if _menumpang():
		return false
	var x := size.x - p.x if _rumah().x > size.x * 0.5 else p.x      # analog di kanan: daerahnya ikut pindah
	if Settings.values.analog == "ikut":
		return x < size.x * 0.42 and p.y > size.y * 0.42
	return p.distance_to(_rumah()) < 84.0 * _k() or not Settings.values.tata.has("analog") and x < 150.0 * _k() and p.y > size.y - 130.0 * _k()


func _button_at(p: Vector2) -> String:
	if _picker.visible and _picker.get_rect().has_point(p):
		return ""
	var best := ""
	var top := 1.22                # sasaran sentuh sedikit lebih besar daripada gambarnya; yang terdekat menang
	for n in _act:
		var r: Rect2 = _act[n]
		var d := p.distance_to(r.get_center()) / (r.size.x * 0.5)
		if d < top:
			top = d
			best = n
	return best


func _owns(p: Vector2) -> bool:
	if not visible or _picker.visible and _picker.get_rect().has_point(p):
		return false
	return _button_at(p) != "" or (_finger < 0 and _joy_zone(p) and not ui.hud.menutupi(p))


func _touch(i: int, p: Vector2, pressed: bool) -> bool:
	if pressed:
		if i == _finger or _down.has(i):          # lepasnya jari sebelumnya tidak pernah sampai: anggap sudah lepas
			_up(i)
		if not _owns(p):
			return false
		var n := _button_at(p)
		if n != "":
			_down[i] = [n, 0.0]
			_press(n)
			return true
		_finger = i
		_base = p.clamp(Vector2(52, 52) * _k(), size - Vector2(52, 52) * _k()) if Settings.values.analog == "ikut" else _rumah()
		_aim(p)
		return true
	return _up(i)


func _up(i: int) -> bool:
	if i == _finger:
		_finger = -1
		_raw = Vector2.ZERO
		Kendali.stick = Vector2.ZERO
		_base = _rumah()
		return true
	if _down.has(i):
		var d: Array = _down[i]
		_down.erase(i)
		if d[0] == "lari" and d[1] > TAHAN:       # ditahan: lari berhenti saat dilepas. Diketuk: menyala terus
			Kendali.tombol_lari = false
		if d[0] == "aksi" and d[1] < TAHAN and visible:
			ui.world.act()
		return true
	return false


func _drag(i: int, p: Vector2) -> bool:
	if i == _finger:
		_aim(p)
		return true
	return _down.has(i)


func _aim(p: Vector2) -> void:
	_raw = ((p - _base) / (44.0 * _k())).limit_length(1.0)


## Analog mentah menjadi arah gerak: zona mati di tengah, lalu naik halus dari nol sampai penuh.
static func olah(raw: Vector2) -> Vector2:
	var n := raw.length()
	if n <= ZONA_MATI:
		return Vector2.ZERO
	var a := raw.angle()
	var near := snappedf(a, PI * 0.5)
	if absf(angle_difference(a, near)) < 0.09:      # hampir lurus dianggap lurus
		a = near
	return Vector2.from_angle(a) * clampf((n - ZONA_MATI) / (0.92 - ZONA_MATI), 0.0, 1.0)


func _local(p: Vector2) -> Vector2:
	return (p - ui.root.position) / ui.root.scale.x


func _press(n: String) -> void:
	Settings.vibrate(12)
	_flash[n] = 1.0
	if n != "aksi":
		_picker.visible = false
	match n:
		"interaksi": ui.world.interact()
		"kendaraan": ui.world.toggle_vehicle()
		"tas": ui.menu("tas")
		"lari": Kendali.tombol_lari = not Kendali.tombol_lari


## Lepaskan semua jari: aplikasi ditinggalkan atau dunia diganti.
func lepas() -> void:
	_finger = -1
	_raw = Vector2.ZERO
	_down.clear()
	_swallow = false
	Kendali.lepas()
	refresh()


func _process(d: float) -> void:
	d = minf(d, 0.05)                               # gambar yang tersendat tidak boleh mengubah ketukan menjadi tahanan
	if _finger >= 0:
		var goal := olah(_raw)
		Kendali.stick = goal if goal == Vector2.ZERO else Kendali.stick.lerp(goal, 1.0 - exp(-d * HALUS))
		_diam = 0.0
	elif Kendali.tombol_lari and not _down.values().any(func(x): return x[0] == "lari"):
		_diam += d
		if _diam > 0.8:                             # berhenti berjalan: tombol lari padam sendiri
			Kendali.tombol_lari = false
			_diam = 0.0
	for i in _down:
		_down[i][1] += d
		if _down[i][0] == "aksi" and _down[i][1] >= TAHAN and _down[i][1] - d < TAHAN and visible and ui.world.player.vehicle == "" and not _menumpang():
			_picker.visible = true
			Settings.vibrate(20)
			Sfx.play("klik", 0.6)
	for n in _flash:
		_flash[n] = maxf(0.0, _flash[n] - d * 5.0)
	if visible:
		if _act.has("lari") == (ui.world.player.vehicle != "" or _menumpang()) or _act.has("kendaraan") == _menumpang():
			refresh()
		queue_redraw()


func _draw() -> void:
	if ui.world == null:
		return
	var k := _k()
	var on := _finger >= 0
	var pad := Vector2(100, 100) * k
	var ikut := _menumpang()
	if not ikut:
		draw_texture_rect(Art.tex("ui/joy_alas"), Rect2(_base - pad * 0.5, pad), false, Color(1, 1, 1, 0.8 if on else 0.5))
	if on and _raw.length() > ZONA_MATI:            # penunjuk arah di tepi analog
		var dir := _raw.normalized()
		var at := _base + dir * 52.0 * k
		draw_colored_polygon(PackedVector2Array([at + dir * 9.0 * k, at + dir.orthogonal() * 7.0 * k, at - dir.orthogonal() * 7.0 * k]), Color("ffd84d", 0.45 + 0.5 * _raw.length()))
	var kn := Vector2(46, 46) * k
	if not ikut:
		draw_texture_rect(Art.tex("ui/joy_knop"), Rect2(_base + _raw * 34.0 * k - kn * 0.5, kn), false, Color(1, 1, 1, 0.98 if on else 0.75))
	var w := ui.world
	for n in _act:
		var r: Rect2 = _act[n]
		var held := _down.values().any(func(x): return x[0] == n)
		var ic := ""
		var lit := false                             # tombol emas: ada yang bisa dilakukan sekarang
		match n:
			"interaksi":
				ic = w.target.get("ikon", "bicara")
				lit = not w.target.is_empty()
			"aksi":
				ic = "klakson" if w.player.vehicle != "" else "jam" if w.tumpang.m != null else (w.garapan.get("ikon", "") if w.tool == "auto" and not w.garapan.is_empty() else Hud.TOOL_ICON[w.tool])
				lit = not w.garapan.is_empty() and w.player.vehicle == ""
			"lari":
				ic = "lari"
				lit = Kendali.tombol_lari
			"kendaraan":
				ic = "keluar" if w.player.vehicle != "" else "kendaraan"
				lit = w.player.vehicle != "" or w.dekat_kendaraan
			"tas": ic = "tas"
		draw_texture_rect(Art.tex("ui/btn_emas" if lit else "ui/btn_bulat"), r.grow(-2 if held else 0), false, Color(1, 1, 1, 0.94 if lit or held else 0.78))
		if _flash.get(n, 0.0) > 0.0:
			draw_arc(r.get_center(), r.size.x * (0.5 + 0.16 * (1.0 - _flash[n])), 0, TAU, 28, Color("fff3d6", _flash[n] * 0.9), 2.0 * k)
		var sz := Vector2(24, 24) * (1.7 if n == "interaksi" else (1.45 if n == "aksi" else 1.15)) * k
		draw_texture_rect(Art.icon(ic if Art.has("ikon/" + ic) else "periksa"), Rect2(r.get_center() - sz * 0.5, sz), false, Color(1, 1, 1, 1.0 if lit or n != "interaksi" else 0.5))
		if n == "aksi" and w.player.vehicle == "" and not ikut:  # titik tiga: tahan untuk memilih alat
			for i in 3:
				draw_rect(Rect2(r.position.x + r.size.x * 0.5 - 7 * k + i * 6 * k, r.end.y - 8 * k, 2 * k, 2 * k), Color("33261b", 0.8))
