class_name GimPilah
extends Gim
## Satu barang muncul, masukkan ke wadah yang benar sebelum waktunya habis.

var antre: Array = []
var kini := []
var sisa := 0.0
var _batang: Batang


func _cara() -> String:
	return Db.t("Ketuk wadahnya.") if Settings.use_touch() else Db.t("Klik wadahnya, atau tekan angka %s.") % ("1, 2, 3" if d.wadah.size() == 3 else "1, 2")


func _atur() -> void:
	n = int(d.n)
	antre = []
	while antre.size() < n:
		var l: Array = (d.barang as Array).duplicate()
		for i in range(l.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var x: Variant = l[i]
			l[i] = l[j]
			l[j] = x
		if not antre.is_empty() and l[0] == antre[-1]:
			l.reverse()
		antre.append_array(l)
	antre = antre.slice(0, n)


func _ronde() -> void:
	kini = antre[hasil.size()]
	sisa = float(d.detik)
	_kata(Db.t("Masuk ke mana?"), Kit.SOFT)


func _meja() -> void:
	var c := Kit.card("kartu_pilih", 9)
	add_child(c)
	var v := Kit.col(5)
	c.add_child(v)
	var h := Kit.row(12)
	v.add_child(h)
	h.add_child(Kit.icon(kini[1], 2.0))
	var t := Kit.strong(kini[0], 15, Kit.INK, true)
	t.custom_minimum_size.y = 48
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(t)
	_batang = Kit.bar(sisa, float(d.detik), "kuning", 200, 8)
	_batang.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_child(_batang)
	var f: BoxContainer = Kit.col(6) if Kit.sempit else Kit.row(8)
	f.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(f)
	for i in d.wadah.size():
		var b := Kit.button(d.wadah[i][0], pilih.bind(i), "Hijau" if _sela > 0.0 and i == int(kini[2]) else "Krem", d.wadah[i][1])
		b.custom_minimum_size = Vector2(118, 46)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.focus_mode = FOCUS_NONE
		f.add_child(b)


func pilih(i: int) -> void:
	if not jalan() or i >= d.wadah.size():
		return
	if i == int(kini[2]):
		catat(1.0, Db.t("Benar."), 0.42)
	else:
		catat(0.0, Db.t("Seharusnya: %s.") % d.wadah[int(kini[2])][0], 1.3)


func _process(delta: float) -> void:
	super(delta)
	if jalan():
		sisa -= delta
		if _batang != null and is_instance_valid(_batang):
			_batang.value = maxf(0.0, sisa)
			_batang.color = "kuning" if sisa > float(d.detik) * 0.35 else "merah"
		if sisa <= 0.0:
			catat(0.0, Db.t("Terlambat. Seharusnya: %s.") % d.wadah[int(kini[2])][0], 1.3)
