class_name HalKafe
extends Halaman
## Meja kasir Kopi Senja: pesan dan bayar di sini, lalu duduk. Pesanannya diantar ke meja.


func _init() -> void:
	super()
	judul = Db.t("Kopi Senja")
	ikon = "kafe"


func isi() -> void:
	var o := Kafe.pesanan(s)
	if o.is_empty():
		add_child(Kit.label(Db.t("Pesan di sini, pilih kursi di luar, dan pesananmu diantar ke meja."), 12, Kit.SOFT, true))
	else:
		var isi_: Array = o.m.map(func(id): return Kafe.menu(str(id)).nama)
		add_child(Kit.item(Kit.icon("bon" if Art.has("ikon/bon") else "kafe"), Db.t("Nomor %d: %s") % [int(o.no), ", ".join(isi_)], Db.t("Sudah dibayar %s. Duduk di kursi mana saja, nanti diantar.") % Fmt.rp(int(o.bayar)),
			[Kit.button(Db.t("Cari kursi"), _duduk, "Emas", "kafe")], "kartu_pilih"))
	var penuh: bool = not o.is_empty() and o.m.size() >= Kafe.MAKS
	for m in Db.badan.kafe:
		add_child(Kit.item(Kit.icon(m.ikon), m.nama, "%s\n%s" % [m.teks, HalKafe.guna(m.isi, float(m.energi))],
			[Kit.button(Fmt.rp(int(m.harga)), _pesan.bind(m), "Emas", "", "x" if penuh or s.money < int(m.harga) else "")]))
	add_child(Kit.head(Db.t("Yang sedang nongkrong")))
	var di := ui.world.penduduk.tampak.filter(func(n): return n.path.is_empty() and n.pos.distance_to(Tempat.titik("kafe")) < 190.0 and n.gaya != "tamu")
	if di.is_empty():
		add_child(Kit.label(Db.t("Belum ada siapa-siapa. Paling ramai sesudah jam empat sore."), 12, Kit.SOFT, true))
	else:
		var f := Kit.flow(6)
		add_child(f)
		for n in di.slice(0, 6):
			var r := Kit.row(4)
			r.add_child(Kit.framed(Db.rupa(n.id), "biasa", 32))
			r.add_child(Kit.label(Db.orang(n.id).nama, 12))
			f.add_child(r)


## Ringkasan manfaat satu hidangan.
static func guna(m: Array, energi: float) -> String:
	var l := []
	if energi > 0.0: l.append(Db.t("Energi +%d") % int(energi))
	if float(m[0]) >= 8.0: l.append(Db.t("Kenyang +%d") % int(m[0]))
	if float(m[1]) >= 8.0: l.append(Db.t("Segar +%d") % int(m[1]))
	return ", ".join(l)


func _pesan(m: Dictionary) -> void:
	coba(Kafe.pesan(sim, m.id), Db.t("%s dicatat. Silakan duduk.") % m.nama, m.ikon)


func _duduk() -> void:
	var r := ui.world.raga
	var k := r.kosong()
	if k == "":
		puas(Db.t("Semua kursi penuh. Tunggu sebentar."), "kafe")
		return
	tutup()
	r.menuju(k)
