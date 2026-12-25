class_name Tekstur
extends RefCounted
## Tekstur dunia yang resolusinya bisa diganti saat permainan berjalan.
## Berkas .ctex menyimpan seluruh tingkat mip. Pada kualitas rendah, tingkat teratas tidak dibaca sama sekali,
## sehingga berkas yang dimuat, RAM, dan VRAM ikut mengecil (setengah sisi = seperempat memori).

const KEPALA := 52              # panjang kepala berkas GST2 sebelum data mip pertama
static var turun := 0           # berapa tingkat mip teratas yang dilewati
static var _c := {}             # path -> [ImageTexture, sisi terkecil yang diizinkan]

static func ambil(p: String, sisi_min := 64) -> Texture2D:
	if _c.has(p): return _c[p][0]
	var im := _baca(p, sisi_min)
	if im == null: return load(p)
	var t := ImageTexture.create_from_image(im)
	_c[p] = [t, sisi_min]
	return t

static func atur(tingkat: int) -> void:
	## Semua material memegang objek tekstur yang sama, jadi mengganti isinya langsung berlaku di mana-mana.
	if tingkat == turun: return
	turun = tingkat
	for p: String in _c:
		var im := _baca(p, _c[p][1])
		if im: (_c[p][0] as ImageTexture).set_image(im)

static func ukuran() -> int:
	## byte yang dipakai tekstur terkelola
	var n := 0
	for p: String in _c:
		var t: ImageTexture = _c[p][0]
		n += Image.create_empty(t.get_width(), t.get_height(), true, t.get_format()).get_data_size()
	return n

static func _berkas(p: String) -> String:
	var c := ConfigFile.new()
	if c.load(p + ".import") != OK: return ""
	for f: String in c.get_section_keys("remap"):
		if f == "path" or (f.begins_with("path.") and OS.has_feature(f.get_slice(".", 1))):
			var b: String = c.get_value("remap", f)
			if FileAccess.file_exists(b): return b
	return ""

static func _baca(p: String, sisi_min: int) -> Image:
	var b := _berkas(p)
	if b == "": return null
	var f := FileAccess.open(b, FileAccess.READ)
	if f == null or f.get_length() <= KEPALA or f.get_buffer(4).get_string_from_ascii() != "GST2": return null
	f.seek(36)
	if f.get_32() != 0: return null            # bukan data GPU mentah (mis. WebP): biarkan pemuat bawaan
	var w := f.get_16(); var h := f.get_16(); var mip := f.get_32(); var fmt := f.get_32() as Image.Format
	if mip == 0: return null
	var loncat := 0; var k := 0
	while k < turun and mini(w, h) >> (k + 1) >= sisi_min:
		loncat += _byte(w >> k, h >> k, fmt); k += 1
	f.seek(KEPALA + loncat)
	var im := Image.create_from_data(w >> k, h >> k, true, fmt, f.get_buffer(f.get_length() - KEPALA - loncat))
	return im if im and not im.is_empty() else null

static func _byte(w: int, h: int, fmt: Image.Format) -> int:
	return Image.create_empty(w, h, false, fmt).get_data_size()
