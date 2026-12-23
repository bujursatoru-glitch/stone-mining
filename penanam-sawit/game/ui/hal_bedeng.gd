class_name HalBedeng
extends Halaman
## Memilih benih untuk satu bedengan kosong.

var id := ""


func _init(id_: String) -> void:
	super()
	id = id_
	judul = Db.t("Kebun sekolah") if Bedeng.sekolah(id) else Db.t("Bedengan halaman")
	ikon = "cangkul"


func isi() -> void:
	add_child(Kit.label(Db.t("Pilih yang mau ditanam. Siram setiap hari, kecuali kalau hujan. Yang empat hari kering akan layu."), 12, Kit.INK, true))
	for jenis in Db.kebun_sayur.tanaman:
		var t: Dictionary = Bedeng.tanaman(jenis)
		var n := int(s.bag.count(t.benih))
		add_child(Kit.item(Kit.icon(jenis), t.nama, "%s %s" % [t.teks, Db.t("Panen %d hari lagi, %d %s.") % [int(t.hari), int(t.hasil[1]), (Db.items[t.hasil[0]].nama as String).to_lower()]],
			[Kit.label(Db.t("Benih %d") % n, 11, Kit.SOFT if n > 0 else Kit.RED), Kit.button(Db.t("Tanam"), _tanam.bind(jenis), "Emas", "", Db.t("Benihnya habis") if n < 1 else "")], "kartu" if n > 0 else "kartu_mati"))
	add_child(Kit.label(Db.t("Rina menjual benihnya di pembibitan. Hasilnya bisa dimasak, dijual ke Kopdes, atau disetor ke Dapur MBG."), 11, Kit.SOFT, true))


func _tanam(jenis: String) -> void:
	var why := Bedeng.tanam(sim, id, jenis)
	if why != "":
		coba(why, "")
		return
	ui.stack[-1].close()
	ui.world._hand("tanam", "tanam", 1.0)
	ui.toast(Db.t("%s ditanam. Jangan lupa disiram.") % Bedeng.tanaman(jenis).nama, jenis)
