class_name LayarTas
extends RefCounted
## Isi tas: barang yang dibawa, kegunaannya, dan tindakan yang bisa dilakukan langsung.

static func isi(menu: Menu, v: VBoxContainer) -> void:
	var S: Dictionary = Game.S
	var t: Dictionary = S.tas
	var u := menu.u
	var h := Ui.hbox(28)
	v.add_child(h)
	for x: Array in [["Uang", Game.rp(S.uang)], ["Energi", "%d%%" % int(S.energi)], ["Beban pikiran", "%d%%" % int(S.stres)], ["Bensin", "%d%%" % int(S.bensin)]]:
		var k := Ui.vbox(0)
		k.add_child(Ui.mini(x[0]))
		k.add_child(Ui.label(x[1], 24, Ui.KERTAS, "Jakarta-Bold"))
		h.add_child(Ui.isi(k))
	v.add_child(Ui.garis())
	var g := Ui.grid(3, 12)
	v.add_child(Ui.gulir(g))
	var bekal := int(t.get("bekal", 0))
	_barang(g, "mangkuk", "Bekal roti dan air", bekal, "Mengembalikan 14 energi. Dijual di warung.", "Makan" if bekal > 0 and u.mode == "main" else "", func():
		S.tas.bekal = bekal - 1
		Game.ubah("energi", 14)
		Game.waktu(5)
		Game.notif.emit("Bekal dimakan. Energi bertambah.", "baik")
		menu.tas())
	_barang(g, "beras", "Beras", int(t.beras), "Untuk %d kali memasak di dapur rumah." % int(t.beras))
	_barang(g, "mangkuk", "Lauk", int(t.lauk), "Telur, tempe, dan sayur untuk %d kali makan." % int(t.lauk))
	_barang(g, "kertas", "Lembar latihan", int(t.fotokopi), "Paket fotokopi untuk satu pelajaran. Dipilih saat menyiapkan bahan ajar.")
	var siap: bool = S.siap.get("hari", 0) == S.hari
	_barang(g, "buku", "Bahan ajar hari ini", 1 if siap else 0, str(u.mapel_data().topik[int(S.siap.topik)]) if siap else "Belum disiapkan. Buat di meja kerja rumah.")
	var b: Bawaan = u.bawaan
	if b.dibawa != "": _barang(g, "kotak", str(Bawaan.DAFTAR[b.dibawa][1]).capitalize(), 1, "Sedang kamu bawa dengan dua tangan.")

static func _barang(g: Control, ikon: String, nama: String, n: int, ket: String, aksi := "", cb := Callable()) -> void:
	var ada := n > 0
	var p := Ui.panel(16, Color(1, 1, 1, .06 if ada else .025), 14)
	p.custom_minimum_size.y = 168
	var v := Ui.vbox(4)
	p.add_child(v)
	var h := Ui.hbox(10)
	v.add_child(h)
	h.add_child(Ui.Ikon.new(ikon, 34, Ui.KUNYIT if ada else Color(Ui.REDUP, .45)))
	h.add_child(Ui.isi(Control.new()))
	h.add_child(Ui.label(str(n), 26, Ui.KERTAS if ada else Color(Ui.REDUP, .45), "Jakarta-Bold"))
	v.add_child(Ui.label(nama, 18, Ui.KERTAS if ada else Ui.REDUP, "Jakarta-SemiBold"))
	v.add_child(Ui.label(ket, 15, Ui.REDUP, "Jakarta-Regular", true))
	if aksi:
		var b := Ui.tombol(aksi, cb, true)
		b.custom_minimum_size.y = 42
		v.add_child(b)
	g.add_child(Ui.isi(p))
