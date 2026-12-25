class_name Kendali
extends RefCounted
## Lapisan masukan. Keyboard, gamepad, dan analog layar menghasilkan niat yang sama.
## Profil PC: WASD, ketuk dua kali untuk lari, Shift sebagai pengganti. Profil Android: analog dan tombol lari.

const ARAH := ["atas", "bawah", "kiri", "kanan"]
const JEDA_KETUK := 280            ## milidetik: dua tekanan pada arah yang sama dalam jeda ini berarti lari
const BINGKAI_KETUK := 4           ## di perangkat lambat ketukan baru terbaca per gambar, jadi empat gambar juga dihitung cepat
const JEDA_LEPAS := 110            ## milidetik: ganti arah secepat ini tidak menghentikan lari

static var stick := Vector2.ZERO   ## diisi analog layar, sudah melewati zona mati dan penghalusan
static var tombol_lari := false    ## tombol lari di layar sentuh
static var kilat := false          ## lari karena arah ditekan dua kali
static var _akhir := ""
static var _waktu := -100000
static var _lepas := 0
static var _bingkai := 0           ## nomor gambar sekarang, dan nomor gambar saat tekanan terakhir
static var _bingkai_tekan := -100


static func move() -> Vector2:
	var v := Input.get_vector("kiri", "kanan", "atas", "bawah")
	if not Input.get_connected_joypads().is_empty():
		v += Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	v += stick
	return v.limit_length(1.0) if v.length() > 0.08 else Vector2.ZERO


static func run() -> bool:
	return Input.is_action_pressed("lari") or tombol_lari or kilat or (not Input.get_connected_joypads().is_empty() and Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK))


## Perhatikan tekanan tombol arah. `kini` hanya diisi oleh uji.
static func catat(e: InputEvent, kini := -1) -> void:
	for a in ARAH:
		if e.is_action_pressed(a):
			var t := kini if kini >= 0 else Time.get_ticks_msec()
			if a == _akhir and (t - _waktu <= JEDA_KETUK or _bingkai - _bingkai_tekan <= BINGKAI_KETUK and t - _waktu <= 1000):
				kilat = true
			_akhir = a
			_waktu = t
			_bingkai_tekan = _bingkai


## Dipanggil tiap frame: lari berakhir setelah semua tombol arah dilepas.
static func jaga(kini := -1) -> void:
	_bingkai += 1
	if not kilat:
		return
	var t := kini if kini >= 0 else Time.get_ticks_msec()
	if ARAH.any(func(a): return Input.is_action_pressed(a)):
		_lepas = t
	elif t - _lepas > JEDA_LEPAS:
		kilat = false


## Lepaskan semua masukan, misalnya saat aplikasi ditinggalkan, supaya tidak ada tombol yang tertinggal.
static func lepas() -> void:
	stick = Vector2.ZERO
	tombol_lari = false
	kilat = false
	_akhir = ""
	for a in Settings.ACTIONS:
		if Input.is_action_pressed(a):
			Input.action_release(a)
