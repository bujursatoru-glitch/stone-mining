class_name HalDagang
extends Halaman
## Dagangan satu orang: gerobak keliling, kantin sekolah, atau lapak pasar.

var id := ""


func _init(id_: String) -> void:
	super()
	id = id_
	judul = Db.orang(id).nama
	ikon = "pasar"


func isi() -> void:
	var d := Db.orang(id)
	var h := Kit.row(8)
	add_child(h)
	h.add_child(Kit.framed(d.sprite, "senang", 48))
	var v := Kit.col(1)
	h.add_child(v)
	v.add_child(Kit.strong(Db.vendors[id].teks, 12, Kit.INK, true))
	v.add_child(Kit.label(Db.t("Persediaan diisi lagi setiap pagi. Pelanggan yang akrab mendapat harga lebih murah."), 11, Kit.SOFT, true))
	var l := Dagang.isi(s, id)
	for i in l.size():
		var b: Dictionary = l[i]
		var habis: bool = int(b.sisa) <= 0
		add_child(Kit.item(Kit.icon(b.ikon if Art.has("ikon/" + b.ikon) else "tas"), b.nama, "%s %s" % [b.teks, Db.t("Habis.") if habis else Db.t("Tersisa %d.") % int(b.sisa)],
			[Kit.button(Fmt.rp(b.harga), _beli.bind(i), "Emas", "", "x" if habis or s.money < int(b.harga) else "")], "kartu_mati" if habis else "kartu"))


func _beli(i: int) -> void:
	var b: Dictionary = Dagang.isi(s, id)[i]
	coba(Dagang.beli(sim, id, i), Db.t("%s, energi +%d") % [b.nama, int(b.energi)] if b.item == "" else Db.t("%s masuk tas") % b.nama, b.ikon if Art.has("ikon/" + b.ikon) else "tas", "makan" if b.item == "" else "koin")
