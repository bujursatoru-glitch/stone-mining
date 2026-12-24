class_name GimTawar
extends Gim
## Perundingan. Setiap kalimat menggeser dua hal: hasil untuk pihakmu dan kepercayaan lawan bicara. Yang dinilai yang terendah dari keduanya.

var untung := 40.0
var percaya := 40.0
var acak := [0, 1, 2]
var jawab := -1
var _mundur := false


func _cara() -> String:
	return Db.t("Dengarkan yang dikhawatirkannya. Kedua batang harus sama-sama tinggi.")


func _atur() -> void:
	n = d.babak.size()
	untung = 40.0
	percaya = 40.0
	_mundur = false
	_kata(d.petunjuk, Kit.SOFT)


func _ronde() -> void:
	jawab = -1
	for i in range(2, 0, -1):
		var j := rng.randi_range(0, i)
		var x: int = acak[i]
		acak[i] = acak[j]
		acak[j] = x
	if not hasil.is_empty():
		_kata("", Kit.SOFT)


func _meja() -> void:
	var b: Dictionary = d.babak[mini(hasil.size() - (1 if jawab >= 0 else 0), n - 1)]
	var h := Kit.row(8)
	add_child(h)
	var raut := "senang" if percaya >= 62.0 else ("cemas" if percaya < 34.0 else "biasa")
	if Art.has("potret/%s/%s" % [d.rupa, raut]):
		h.add_child(Kit.framed(d.rupa, raut, 52))
	var v := Kit.col(3)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(v)
	var kata := Kit.label(b.p[acak[jawab]][3] if jawab >= 0 else b.kata, 12, Kit.INK, true)
	kata.custom_minimum_size.y = 36
	v.add_child(kata)
	var f := Kit.row(6)
	v.add_child(f)
	for e in [[d.untung, untung, "kuning"], [Db.t("Kepercayaan"), percaya, "biru"]]:
		var c := Kit.col(0)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		f.add_child(c)
		c.add_child(Kit.label(e[0], 10, Kit.SOFT))
		c.add_child(Kit.bar(e[1], 100, e[2], 96, 9))
	if jawab >= 0:
		var k := Kit.button(Db.t("Lanjut"), lanjut, "Emas", "cek")
		k.custom_minimum_size = Vector2(150, 34)
		k.size_flags_horizontal = SIZE_SHRINK_CENTER
		k.focus_mode = FOCUS_NONE
		add_child(k)
		return
	for i in 3:
		var t := Kit.button(b.p[acak[i]][0], pilih.bind(i), "Pilihan")
		t.alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		t.custom_minimum_size.y = 30
		t.focus_mode = FOCUS_NONE
		add_child(t)


func pilih(i: int) -> void:
	if babak != "main" or jawab >= 0 or i >= 3:
		return
	jawab = i
	var p: Array = d.babak[hasil.size()].p[acak[i]]
	untung = clampf(untung + float(p[1]), 0.0, 100.0)
	percaya = clampf(percaya + float(p[2]), 0.0, 100.0)
	var v := clampf((minf(float(p[1]), float(p[2])) + 8.0) / 20.0, 0.0, 1.0)
	catat(v, Db.t("Kalian makin dekat ke kesepakatan.") if v >= 0.75 else (Db.t("Masih ada yang mengganjal.") if v >= 0.4 else Db.t("Suasananya jadi kaku.")), INF)


func berhenti() -> void:
	_mundur = true
	super()


func nilai() -> float:
	if hasil.is_empty() or _mundur:
		return 0.0
	return clampf(minf(untung, percaya) * 0.6 + (untung + percaya) * 0.2, 0.0, 100.0)


func tekan() -> void:
	if jawab >= 0:
		lanjut()
