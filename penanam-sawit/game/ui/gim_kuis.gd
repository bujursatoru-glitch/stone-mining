class_name GimKuis
extends Gim
## Pertanyaan dengan tiga pilihan. Sesudah menjawab, alasannya dijelaskan.

var antre: Array = []
var kini := {}
var acak := [0, 1, 2]
var jawab := -1


func _cara() -> String:
	return Db.t("Tidak ada batas waktu. Baca pelan-pelan.")


func _atur() -> void:
	antre = (d.soal as Array).duplicate()
	for i in range(antre.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x: Variant = antre[i]
		antre[i] = antre[j]
		antre[j] = x
	n = mini(int(d.n), antre.size())


func _ronde() -> void:
	kini = antre[hasil.size()]
	jawab = -1
	for i in range(2, 0, -1):
		var j := rng.randi_range(0, i)
		var x: int = acak[i]
		acak[i] = acak[j]
		acak[j] = x
	_kata(d.petunjuk, Kit.SOFT)


func _meja() -> void:
	var c := Kit.card("kartu_pilih", 8)
	add_child(c)
	var t := Kit.strong(kini.t, 14, Kit.INK, true)
	c.add_child(t)
	for i in 3:
		var jenis_ := "Pilihan"
		if jawab >= 0:
			jenis_ = "Hijau" if acak[i] == 0 else ("Merah" if i == jawab else "Krem")
		var b := Kit.button(kini.p[acak[i]], pilih.bind(i), jenis_, "cek" if jawab >= 0 and acak[i] == 0 else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 32
		b.focus_mode = FOCUS_NONE
		add_child(b)
	if jawab >= 0:
		add_child(Kit.label(kini.k, 12, Kit.INK, true))
		var k := Kit.button(Db.t("Lanjut"), lanjut, "Emas", "cek")
		k.custom_minimum_size = Vector2(150, 34)
		k.size_flags_horizontal = SIZE_SHRINK_CENTER
		k.focus_mode = FOCUS_NONE
		add_child(k)


func pilih(i: int) -> void:
	if babak != "main" or jawab >= 0 or i >= 3:
		return
	jawab = i
	catat(1.0 if acak[i] == 0 else 0.0, Db.t("Benar.") if acak[i] == 0 else Db.t("Belum tepat."), INF)        # menunggu tombol Lanjut


func tekan() -> void:
	if jawab >= 0:
		lanjut()
