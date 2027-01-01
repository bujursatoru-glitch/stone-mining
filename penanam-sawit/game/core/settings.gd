extends Node
## Pengaturan pemain, pemetaan tombol, dan skala layar. Disimpan terpisah dari simpanan permainan.

signal berubah
signal ganti_bahasa

const PATH := "user://pengaturan.cfg"
const BEBAS := 999
const ACTIONS := {
	"atas": ["Gerak ke atas", [KEY_W, KEY_UP]], "bawah": ["Gerak ke bawah", [KEY_S, KEY_DOWN]], "kiri": ["Gerak ke kiri", [KEY_A, KEY_LEFT]], "kanan": ["Gerak ke kanan", [KEY_D, KEY_RIGHT]],
	"interaksi": ["Interaksi", [KEY_E]], "aksi": ["Aksi sesuai alat", [KEY_SPACE]], "lari": ["Lari", [KEY_SHIFT]], "alat": ["Ganti alat", [KEY_Q]], "kendaraan": ["Naik atau turun kendaraan", [KEY_F]],
	"tas": ["Tas", [KEY_I]], "peta": ["Peta", [KEY_M]], "misi": ["Misi", [KEY_J]], "dex": ["SAWITDEX", [KEY_K]], "hp": ["Handphone", [KEY_H]], "menu": ["Menu dan jeda", [KEY_ESCAPE]],
}

var values := {"musik": 0.7, "efek": 0.85, "suasana": 0.6, "skala_ui": 1.0, "skala_tombol": 1.0, "getar": true, "kilat": true, "goyang": true, "bayangan": "otomatis", "mutu": "otomatis", "fps": 60, "sentuh": "otomatis", "bahasa": "id", "analog": "tetap", "utama": 1.0, "celoteh": 0.45, "takarir": true, "takarir_ukuran": 1.0, "tekstur": "ikut", "vfx": "ikut", "tanaman": "ikut", "warga": "ikut", "render": "ikut", "pandang": "biasa", "pudar_tombol": 1.0, "kidal": false, "tata": {}, "kontras": false, "sinema": true, "panduan_pc": false, "panduan_sentuh": false, "tombol": {}}
const RINCI := ["bayangan", "tekstur", "vfx", "tanaman", "warga", "render"]     ## kembali mengikuti mutu gambar saat mutunya dipilih ulang

var pixel_scale := 2
var dasar := 2                     ## pixel_scale sebelum jarak pandang
var touch_seen := false
var auto_tier := 2                 ## mutu yang sedang dipakai saat pilihannya "otomatis"
var auto_cap := BEBAS              ## batas laju yang dipasang mode otomatis di perangkat yang berat
var layar_hz := 60                 ## laju tercepat yang pas dengan layar perangkat ini
var _seen := 0.0
var _frames := 0


func _ready() -> void:
	var cfg := ConfigFile.new()
	# di peramban, salinan localStorage lebih baru daripada berkas (lihat SaveStore)
	var twin := ""
	if OS.has_feature("web"):
		twin = str(JavaScriptBridge.eval("(() => { try { return localStorage.getItem('sawit_atur') || '' } catch (e) { return '' } })()"))
	if (twin != "" and cfg.parse(twin) == OK) or cfg.load(PATH) == OK:
		for k in values:
			var v: Variant = cfg.get_value("umum", k, values[k])
			if k == "bayangan" and v is bool:                   # pengaturan versi lama: hanya nyala atau mati
				v = "otomatis" if v else "mati"
			if typeof(v) == typeof(values[k]) or (v is float and values[k] is int) or (v is int and values[k] is float):
				values[k] = v
	touch_seen = DisplayServer.is_touchscreen_available() and (OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"))
	Db.set_language(values.bahasa)
	apply_keys()
	get_window().size_changed.connect(apply_display)
	apply_display()
	layar_hz = laju_pas(DisplayServer.screen_get_refresh_rate())
	auto_tier = mutu_awal(ponsel(), int(OS.get_memory_info().get("physical", 0)))
	apply_cap()


## Mutu awal mode otomatis. Ponsel dengan memori 3 GB ke bawah mulai dari yang ringan, 4 sampai 6 GB dari yang sedang,
## yang lebih lapang dari yang penuh. Memori yang tidak diketahui (peramban) dianggap sedang.
static func mutu_awal(ponsel_: bool, memori: int) -> int:
	if not ponsel_:
		return 2
	var gb := memori / 1073741824.0
	if gb <= 0.0:
		return 1
	return 0 if gb < 3.1 else (1 if gb < 6.6 else 2)


## Batas laju yang membagi rata laju layar. Layar 90 Hz yang dibatasi 60 FPS bergerak patah-patah, jadi ikut 90.
static func laju_pas(hz: float) -> int:
	if not hz >= 50.0 or not is_finite(hz) or absf(hz / 60.0 - roundf(hz / 60.0)) < 0.03:
		return 60
	return roundi(hz)


## Mutu gambar: 2 penuh, 1 sedang, 0 hemat. Bayangan, partikel, dan satwa mengikuti angka ini.
func tier() -> int:
	return {"tinggi": 2, "sedang": 1, "hemat": 0}.get(values.mutu, auto_tier)


## Mutu bayangan: 2 lembut, 1 ringan, 0 tidak ada. "otomatis" mengikuti mutu gambar.
func shadow() -> int:
	return {"halus": 2, "ringan": 1, "mati": 0}.get(values.bayangan, tier())


## Mutu satu golongan: 2 penuh, 1 sedang, 0 sedikit. "ikut" mengikuti mutu gambar.
func rinci(k: String) -> int:
	return {"penuh": 2, "sedang": 1, "sedikit": 0}.get(values[k], tier())


## Titik gambar per titik kanvas yang benar-benar dirender. Lebih kecil daripada pixel_scale berarti gambarnya diperbesar belakangan.
func titik() -> int:
	match str(values.render):
		"penuh": return pixel_scale
		"sedang": return maxi(1, roundi(pixel_scale * 0.67))
		"sedikit": return maxi(1, pixel_scale / 2)
	return pixel_scale - 1 if tier() == 0 and pixel_scale >= 3 else pixel_scale


## Pilihan jarak pandang yang mungkin di layar ini. Selalu kelipatan bulat supaya pixel art tetap rapi.
func pandangan() -> Array:
	return ["dekat", "biasa"] + (["jauh"] if dasar >= 3 else [])


func apply_cap() -> void:
	Engine.max_fps = mini(layar_hz if int(values.fps) >= 60 else int(values.fps), auto_cap if values.mutu == "otomatis" else BEBAS)


## Mode otomatis menilai laju tiap lima detik. Kalau berat, mutu turun setingkat.
## Kalau mutu terendah pun masih berat, laju dikunci 30 FPS supaya rata.
func _process(delta: float) -> void:
	if values.mutu != "otomatis" or get_tree().paused or DisplayServer.get_name() == "headless":
		return
	if delta > 0.5:                    # baru kembali dari aplikasi lain atau habis memuat, bukan tanda perangkat berat
		_seen = 0.0
		_frames = 0
		return
	_seen += delta / Engine.time_scale
	_frames += 1
	if _seen >= 5.0:
		judge(_frames / _seen)
		_seen = 0.0
		_frames = 0


func judge(rate: float) -> void:
	if Engine.max_fps > 0 and Engine.max_fps < 45 or rate >= 46.0:
		return
	if auto_tier > 0:
		auto_tier -= 1
		apply_display()
		berubah.emit()
	else:
		auto_cap = 30
		apply_cap()


func put(k: String, v: Variant) -> void:
	values[k] = v
	if k == "mutu":
		auto_cap = BEBAS
		for r in RINCI: values[r] = "otomatis" if r == "bayangan" else "ikut"
	if k in ["fps", "mutu"]:
		apply_cap()
	if k in ["mutu", "render", "pandang"]:
		apply_display()
	save()
	if k == "bahasa":
		Db.set_language(v)
		ganti_bahasa.emit()
	berubah.emit()


func save() -> void:
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("umum", k, values[k])
	cfg.save(PATH)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { localStorage.setItem('sawit_atur', %s) } catch (e) {}" % JSON.stringify(cfg.encode_to_text()))


func apply_keys() -> void:
	for a in ACTIONS:
		if InputMap.has_action(a):
			InputMap.erase_action(a)
		InputMap.add_action(a, 0.3)
		var keys: Array = [values.tombol[a]] if values.tombol.has(a) else ACTIONS[a][1]
		for k in keys:
			var e := InputEventKey.new()
			e.physical_keycode = int(k)
			InputMap.action_add_event(a, e)


## Pasang tombol baru. Kembali nama tindakan yang bentrok, atau "".
func rebind(action: String, key: int) -> String:
	for a in ACTIONS:
		if a != action and key_of(a) == key:
			return Db.t(ACTIONS[a][0])
	values.tombol[action] = key
	apply_keys()
	save()
	berubah.emit()
	return ""


func reset_keys() -> void:
	values.tombol = {}
	apply_keys()
	save()
	berubah.emit()


func key_of(action: String) -> int:
	return int(values.tombol.get(action, ACTIONS[action][1][0]))


func key_name(action: String) -> String:
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(key_of(action)) if not OS.has_feature("web") and DisplayServer.get_name() != "headless" else key_of(action))


## Satu pixel gambar selalu menempati jumlah pixel layar yang bulat, jadi pixel art tidak pernah gepeng.
func apply_display() -> void:
	var win := get_window()
	var size := Vector2(win.size)
	if size.x < 2 or size.y < 2:
		return
	if mengetik():                       # papan ketik ponsel memotong tinggi layar: skala gambar tidak ikut berubah
		_kanvas(win, size)
		return
	var s: float
	if size.x >= size.y:
		s = minf(size.x / 600.0, size.y / 330.0)
	else:
		s = minf(size.x / 360.0, size.y / 600.0)
	dasar = maxi(1, int(s + 0.12))
	pixel_scale = dasar + (1 if values.pandang == "dekat" else (-1 if values.pandang == "jauh" and dasar >= 3 else 0))
	_kanvas(win, size)


func _kanvas(win: Window, size: Vector2) -> void:
	var f := titik()
	var hemat := f < pixel_scale
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if hemat else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_factor = float(f) if hemat else 1.0
	win.content_scale_size = Vector2i((size / pixel_scale).ceil()) * (f if hemat else 1)


func use_touch() -> bool:
	return values.sentuh == "selalu" or (values.sentuh == "otomatis" and touch_seen)


func ponsel() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## Pemain sedang mengisi kolom tulisan dengan papan ketik layar.
func mengetik() -> bool:
	var f := get_window().gui_get_focus_owner()
	return use_touch() and (f is LineEdit or f is TextEdit)


## Profil kontrol mengikuti alat yang terakhir dipakai. Papan ketik layar ponsel tidak pernah mengubahnya.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not touch_seen:
		touch_seen = true
		berubah.emit()
	elif event is InputEventKey and touch_seen and event.pressed and not ponsel() and not mengetik():
		if Kendali.ARAH.any(func(a): return event.is_action(a)):
			touch_seen = false
			berubah.emit()


func vibrate(ms: int) -> void:
	if values.getar and use_touch():
		Input.vibrate_handheld(ms)
