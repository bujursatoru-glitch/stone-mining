class_name Takarir
extends PanelContainer
## Takarir adegan di bawah layar: nama pembicara dan kalimatnya, paling banyak dua baris. Lebarnya mengikuti layar, di antara tombol sentuh
## dan di atas tulisan interaksi, jadi tidak menutupi apa pun yang perlu disentuh. Nyala matinya dan ukurannya ada di Pengaturan, Kenyamanan.

const LEBAR := 420.0
const SEMPIT := 190.0

var _nama: Label
var _teks: Label
var _sisa := 0.0
var _lama := 1.0
var _ukuran := 0.0


func _init() -> void:
	add_theme_stylebox_override("panel", Kit.box("gelap", [6], [10, 4, 10, 6]))
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	var v := Kit.col(0)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(v)
	_nama = Kit.strong("", 11, Color("ffd76a"))
	_teks = Kit.label("", 13, Kit.CREAM)
	for l: Label in [_nama, _teks]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(l)
	_teks.max_lines_visible = 2


func ucap(nama: String, teks: String, lama: float) -> void:
	if not Settings.values.takarir: return
	_nama.text = nama
	_nama.visible = nama != ""
	_teks.text = teks
	_lama = lama
	_sisa = lama
	_ukuran = 0.0


## Kalimat yang sedang tampil, atau "" kalau tidak ada.
func kini() -> String:
	return _teks.text if visible else ""


## `atas` = tepi atas benda HUD terbawah di tengah layar. `sentuh` = tombol layar sentuh yang harus dihindari kiri dan kanannya.
func atur(delta: float, layar: Vector2, atas: float, sentuh: Control, sembunyi: bool) -> void:
	_sisa -= delta
	visible = _sisa > 0.0 and not sembunyi and Settings.values.takarir
	if not visible: return
	modulate.a = clampf(minf(_sisa * 5.0, (_lama - _sisa) * 9.0 + 0.2), 0.0, 1.0)
	var k := float(Settings.values.takarir_ukuran)
	var kiri := 8.0
	var kanan := layar.x - 8.0
	if sentuh != null and sentuh.has_method("ruang_tengah"):
		var r: Vector2 = sentuh.ruang_tengah()
		if r.y - r.x >= SEMPIT:
			kiri = r.x
			kanan = r.y
		else: atas = minf(atas, sentuh.tepi_atas())           # layar tegak: di atas semua tombolnya
	var lebar := minf(LEBAR * k, kanan - kiri)
	if _ukuran != lebar:                                    # dihitung sekali untuk tiap kalimat dan ukuran layar
		_ukuran = lebar
		_nama.add_theme_font_size_override("font_size", int(roundf(11.0 * k)))
		_teks.add_theme_font_size_override("font_size", int(roundf(13.0 * k)))
		var f := _teks.get_theme_font("font")
		var w := f.get_string_size(_teks.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(roundf(13.0 * k))).x + 2.0
		var muat := lebar - 20.0
		_teks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if w > muat else TextServer.AUTOWRAP_OFF
		_teks.custom_minimum_size.x = clampf(w * 0.58, minf(muat, 150.0), muat) if w > muat else 0.0
		reset_size()
	position = Vector2(clampf((layar.x - size.x) * 0.5, kiri, maxf(kiri, kanan - size.x)), atas - size.y - 5.0).round()
