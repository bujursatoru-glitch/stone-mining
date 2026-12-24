class_name GimBeda
extends Gim
## Dua catatan tentang hal yang sama. Cari baris yang isinya tidak cocok, atau nyatakan semuanya cocok.

const BARIS := 4

var antre: Array = []               ## lembar tiap ronde
var lengkap := -1                   ## ronde yang semua barisnya cocok
var baris: Array = []               ## [[nama, kiri, kanan], ...] yang sedang tampil
var beda := -1                      ## baris yang tidak cocok. Kalau semuanya cocok, sama dengan banyaknya baris
var jawab := -1
var _lembar := {}


func _cara() -> String:
	return Db.t("Tidak ada batas waktu. Ketuk baris yang berbeda.")


func _atur() -> void:
	antre = _kocok((d.lembar as Array).duplicate())
	n = mini(int(d.n), antre.size())
	lengkap = rng.randi_range(0, n - 2) if n >= 4 else -1
	_kata(d.petunjuk, Kit.SOFT)


func _kocok(l: Array) -> Array:
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x: Variant = l[i]
		l[i] = l[j]
		l[j] = x
	return l


func _ronde() -> void:
	_lembar = antre[hasil.size()]
	jawab = -1
	var nomor := _kocok(range(_lembar.baris.size())).slice(0, BARIS)
	nomor.sort()
	beda = nomor.size() if hasil.size() == lengkap else rng.randi_range(0, nomor.size() - 1)
	baris = []
	for i in nomor.size():
		var b: Array = _lembar.baris[nomor[i]]
		if b[1] is String:                              # [nama, isi, isi yang keliru]
			baris.append([b[0], b[1], b[2] if i == beda else b[1]])
		else:                                           # [nama, angka, satuan]
			baris.append([b[0], _angka(float(b[1]), b[2]), _angka(_selisih(float(b[1])) if i == beda else float(b[1]), b[2])])
	_kata(_lembar.nama, Kit.INK)


static func _angka(v: float, satuan: String) -> String:
	return Fmt.rp(int(v)) if satuan == "Rp" else ("%s %s" % [Fmt.num(v), Db.t(satuan)]).strip_edges()


## Angka yang mirip tetapi tidak sama, sebulat angka aslinya.
func _selisih(v: float) -> float:
	var bulat := 1.0
	while fmod(v, bulat * 10.0) == 0.0 and bulat * 10.0 <= v:
		bulat *= 10.0
	var k := v
	for i in 20:
		k = maxf(0.0, roundf(v * rng.randf_range(0.62, 1.48) / bulat) * bulat)
		if k != v and k > 0.0:
			return k
	return v + bulat


func _meja() -> void:
	var g := Kit.col(3)
	add_child(g)
	var kepala := _kolom(g, ["", d.kiri, d.kanan], true)
	kepala.custom_minimum_size.y = 16
	for i in baris.size():
		var rupa := "Pilihan"
		if jawab >= 0:
			rupa = "Hijau" if i == beda else ("Merah" if i == jawab else "Krem")
		var b := Kit.button("", pilih.bind(i), rupa)
		b.custom_minimum_size.y = 28
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.focus_mode = FOCUS_NONE
		g.add_child(b)
		var h := _kolom(b, baris[i], false, jawab >= 0 and (i == beda or i == jawab))
		h.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
		h.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(28.0, h.get_combined_minimum_size().y + 8.0))
	var semua := beda == baris.size()
	var k := Kit.button(Db.t("Semuanya cocok"), pilih.bind(baris.size()), "Krem" if jawab < 0 else ("Hijau" if semua else ("Merah" if jawab == baris.size() else "Krem")), "cek")
	k.custom_minimum_size = Vector2(170, 30)
	k.size_flags_horizontal = SIZE_SHRINK_CENTER
	k.focus_mode = FOCUS_NONE
	add_child(k)


func _kolom(induk: Control, isi_: Array, tebal: bool, terang := false) -> HBoxContainer:
	var h := Kit.row(6)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	induk.add_child(h)
	for i in 3:
		var warna := Color("fff6dc") if terang else (Kit.GOLD if tebal else Kit.INK)
		var l := Kit.strong(isi_[i], 11 if tebal else 12, warna) if tebal or i > 0 else Kit.label(isi_[i], 12, warna)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		l.size_flags_stretch_ratio = 1.25 if i == 0 else 1.0
		l.size_flags_vertical = SIZE_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART       # catatan yang panjang turun ke baris kedua: bagian yang berbeda harus terbaca
		l.mouse_filter = MOUSE_FILTER_IGNORE
		h.add_child(l)
	return h


func pilih(i: int) -> void:
	if babak != "main" or jawab >= 0 or i > baris.size():
		return
	jawab = i
	var teks := Db.t("Tepat, dua catatan ini tidak sama.") if beda < baris.size() else Db.t("Benar, semuanya cocok.")
	if i != beda:
		teks = Db.t("Ada baris yang terlewat.") if i == baris.size() else (Db.t("Baris itu sama. Yang berbeda ditandai hijau.") if beda < baris.size() else Db.t("Baris itu sama. Lembar ini cocok semua."))
	catat(1.0 if i == beda else 0.0, teks, 1.7)


func tekan() -> void:
	if jawab >= 0:
		lanjut()
