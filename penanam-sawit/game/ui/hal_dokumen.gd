class_name HalDokumen
extends Halaman
## Izin, sertifikat, lahan, dan pajak simulasi.

var land := false


func _init(with_land := false) -> void:
	super()
	land = with_land
	judul = Db.t("Administrasi") if with_land else Db.t("Dokumen")
	ikon = "dokumen"


func isi() -> void:
	add_child(Kit.head(Db.t("Pajak simulasi")))
	var due := int(s.tax.tagihan)
	var b: Dictionary = Db.bal.pajak
	add_child(Kit.item(Kit.icon("koin"), Db.t("Tagihan %s") % Fmt.rp(due) if due > 0 else Db.t("Tidak ada tagihan"),
		Db.t("Omzet bulan ini %s. Tarif permainan %d%% untuk omzet di atas %s, ditagih tiap tanggal 1.%s") % [Fmt.rp(s.tax.omzet), int(b.tarif * 100), Fmt.rp(b.bebas), Db.t(" Tenggat hari ke-%d.") % int(s.tax.tenggat) if due > 0 else ""],
		[Kit.button(Db.t("Bayar"), _tax, "Emas", "", "" if due > 0 and s.money >= due else "x")] if due > 0 else []))
	if land:
		var more := Db.plots.filter(func(p): return not s.parcels.has(p.id))
		if not more.is_empty():
			add_child(Kit.head(Db.t("Lahan bersertifikat")))
			for p in more:
				var why := Business.plot_block(s, p.id)
				var pt := Db.get_def("petak", p.id)
				add_child(Kit.item(Kit.icon("kebun"), Db.t("%s, %d titik tanam") % [pt.nama, pt.titik.size()], p.teks + ("" if why == "" else "\n" + why), [Kit.button(Fmt.rp(p.harga), _buy.bind(p.id), "Emas", "", why)], "kartu" if why == "" else "kartu_mati"))
	add_child(Kit.head(Db.t("Berkas usaha")))
	for d in Db.docs:
		var why := Business.doc_block(s, d.id)
		var own := s.has_doc(d.id)
		var right := []
		if own:
			right.append(Kit.icon("cek"))
		elif land:
			right.append(Kit.button(Fmt.rp(d.harga), _ask.bind(d.id), "Emas", "", why))
		var sub: String = Db.t("%s Selesai dalam %d hari.") % [d.teks, int(d.hari)] if not own else d.teks
		if why != "" and not own: sub += "\n" + why
		add_child(Kit.item(Kit.icon("dokumen"), d.nama, sub, right, "kartu" if own or why == "" else "kartu_mati"))
	if not land:
		add_child(Kit.label(Db.t("Berkas diurus di Pak Rahmat, di Balai Desa atau Kantor Kabupaten."), 12, Kit.SOFT, true))
	if not land and not s.tiket.is_empty():
		add_child(Kit.head(Db.t("Nota timbang terakhir")))
		var n: Array = s.tiket.slice(-4)
		n.reverse()
		for t in n:
			add_child(HalJual.tiket(t))
	add_child(Kit.label(Db.t("Pajak, izin, dan sertifikat di sini hanya simulasi untuk permainan. Bukan nasihat pajak atau hukum, dan bukan daftar syarat ISPO yang sebenarnya."), 11, Kit.SOFT, true))


func _tax() -> void:
	coba("" if Economy.pay_tax(s) else Db.t("Uang belum cukup"), Db.t("Pajak lunas"), "dokumen")


func _ask(id: String) -> void:
	coba("" if sim.request_doc(id) else Business.doc_block(s, id), Db.t("%s sedang diurus") % Db.get_def("doc", id).nama, "dokumen", "stempel")


func _buy(id: String) -> void:
	var ok := sim.buy_plot(id)
	coba("" if ok else Business.plot_block(s, id), Db.t("%s sekarang milikmu") % Db.get_def("petak", id).nama, "kebun", "naik_level")
	if ok:
		ui.world.refresh_everything()
