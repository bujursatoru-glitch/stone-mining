class_name HalDapur
extends Halaman
## Dapur di rumah: bahan belanjaan menjadi bekal yang lebih murah daripada makan di warung.


func _init() -> void:
	super()
	judul = Db.t("Dapur")
	ikon = "makan"


func isi() -> void:
	add_child(Kit.label(Db.t("Memasak memakan waktu 45 menit. Bekalnya masuk tas dan bisa dimakan kapan saja."), 12, Kit.SOFT, true))
	for i in Db.bal.layanan.resep.size():
		var r: Dictionary = Db.bal.layanan.resep[i]
		var kurang := Layanan.resep_kurang(s, r)
		var bahan := []
		for id in r.bahan:
			bahan.append("%s %d/%d" % [Db.items[id].nama, int(s.bag.count(id)), int(r.bahan[id])])
		add_child(Kit.item(HalTas._icon(r.hasil), r.nama, "%s\n%s" % [", ".join(bahan), Db.t("Jadi %d %s, energi +%d per porsi.") % [int(r.n), Db.items[r.hasil].nama, int(Db.items[r.hasil].energi)]],
			[Kit.button(Db.t("Masak"), _masak.bind(i, r), "Emas", "", "x" if not kurang.is_empty() else "")], "kartu" if kurang.is_empty() else "kartu_mati"))
	add_child(Kit.label(Db.t("Beras, telur, sayur, dan bumbu dijual di Pasar Desa, kios, koperasi, dan pasar modern. Ikan bisa dipancing sendiri."), 11, Kit.SOFT, true))


func _masak(i: int, r: Dictionary) -> void:
	coba(Layanan.masak(sim, i), Db.t("%s matang, harumnya sampai jalan") % r.nama, "makan", "makan")
