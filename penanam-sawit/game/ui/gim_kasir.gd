class_name GimKasir
extends Gim
## Melayani pembeli: hitung uang kembalian, ketuk uangnya, lalu serahkan.

const UANG := [500, 1000, 2000, 5000, 10000, 20000, 50000]

var beli: Array = []                ## [nama, ikon, harga]
var bayar := 0
var nampan := 0
var salah := 0


func _cara() -> String:
	return Db.t("Kembalian = uang pembeli dikurangi total belanja.")


func _atur() -> void:
	n = int(d.n)


func total() -> int:
	return int(beli.reduce(func(a, b): return a + int(b[2]), 0))


func _ronde() -> void:
	var l: Array = (d.barang as Array).duplicate()
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x: Variant = l[i]
		l[i] = l[j]
		l[j] = x
	beli = l.slice(0, 1 + mini(2, hasil.size() / 2 + rng.randi_range(0, 1)))
	var harga := total()
	var pas := [10000, 20000, 50000, 100000].filter(func(u): return u > harga)
	bayar = pas[0] if rng.randf() < 0.7 or pas.size() < 2 else pas[1]
	nampan = 0
	salah = 0
	_kata(Db.t("Pembeli %d dari %d") % [hasil.size() + 1, n], Kit.SOFT)


func _meja() -> void:
	var c := Kit.card("kartu_pilih", 7)
	add_child(c)
	var h: BoxContainer = Kit.col(6) if Kit.sempit else Kit.row(10)
	c.add_child(h)
	var f := Kit.flow(8)
	h.add_child(f)
	for b in beli:
		var r := Kit.row(4)
		r.add_child(Kit.icon(b[1]))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -2)
		v.add_child(Kit.strong(b[0], 12))
		v.add_child(Kit.label(Fmt.rp(b[2]), 11, Kit.SOFT))
		r.add_child(v)
		f.add_child(r)
	var v2 := VBoxContainer.new()
	v2.custom_minimum_size.x = 150
	h.add_child(v2)
	v2.add_child(Kit.pair(Db.t("Total"), Fmt.rp(total())))
	v2.add_child(Kit.pair(Db.t("Uang pembeli"), Fmt.rp(bayar)))
	v2.add_child(Kit.pair(Db.t("Kembalian"), Fmt.rp(nampan), Kit.GOLD, true))
	var u := Kit.flow(4)
	u.alignment = FlowContainer.ALIGNMENT_CENTER
	add_child(u)
	for i in UANG.size():
		var b := Kit.button("+" + Fmt.num(UANG[i]), pilih.bind(i), "Krem", "uang" if UANG[i] >= 1000 else "koin")
		b.custom_minimum_size = Vector2(88, 34)
		b.focus_mode = FOCUS_NONE
		u.add_child(b)
	var k := Kit.row(8)
	k.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(k)
	var x := Kit.button(Db.t("Ulangi"), kosongkan, "Merah", "tutup", "x" if nampan == 0 else "")
	x.custom_minimum_size = Vector2(110, 38)
	k.add_child(x)
	var y := Kit.button(Db.t("Serahkan"), tekan, "Emas", "cek")
	y.custom_minimum_size = Vector2(150, 38)
	y.focus_mode = FOCUS_NONE
	k.add_child(y)


func kosongkan() -> void:
	nampan = 0
	ulang()


func pilih(i: int) -> void:
	if not jalan() or i >= UANG.size():
		return
	nampan += UANG[i]
	Sfx.play("koin" if UANG[i] < 1000 else "ketik", 0.6)
	ulang()


func tekan() -> void:
	if not jalan():
		return
	var kembali := bayar - total()
	if nampan == kembali:
		catat([1.0, 0.5, 0.2][mini(salah, 2)], Db.t("Pas! Terima kasih, katanya."), 0.8)
		return
	salah += 1
	if salah >= 3:
		catat(0.0, Db.t("Seharusnya %s. Pembelinya menghitung sendiri.") % Fmt.rp(kembali), 1.8)
		return
	_kata(Db.t("Kurang, kata pembelinya.") if nampan < kembali else Db.t("Kelebihan. Pembelinya jujur dan mengembalikannya."), Kit.RED)
	Sfx.play("salah", 0.7)
	nampan = 0
	ulang()
