class_name HalLaundry
extends Halaman
## Laundry Tante Lisya: titip cucian, lihat tahapnya, dan ambil yang sudah wangi.


func _init() -> void:
	super()
	judul = Db.t("Laundry Lisya")
	ikon = "laundry"


func isi() -> void:
	var x := Badan.isi(s)
	var ada := HalLaundry.dijaga(s)
	var h := Kit.row(8)
	add_child(h)
	h.add_child(Kit.framed("lisya", "senang" if ada else "biasa", 48))
	h.add_child(Kit.label(_sapa(ada), 12, Kit.INK, true))
	(h.get_child(1) as Control).size_flags_horizontal = SIZE_EXPAND_FILL
	if not x.cuci.is_empty():
		add_child(Kit.head(Db.t("Cucianmu")))
		for p in x.cuci:
			var t := Cucian.tahap(s, p)
			var kanan := [Kit.button(Db.t("Ambil"), _ambil.bind(int(p.no)), "Emas", "cucian")] if t == 3 else [Kit.bar(Kejadian.sekarang(s) - float(p.mulai), float(p.siap) - float(p.mulai), "biru", 74)]
			add_child(Kit.item(Kit.icon("cucian" if t == 3 else "laundry"), Db.t("Nota %d: %s, %d setelan") % [int(p.no), Cucian.layanan(p.l).nama, int(p.n)],
				Db.badan.tahap[t] if t == 3 else Db.t("%s. Siap sekitar pukul %s.") % [Db.badan.tahap[t], Fmt.clock(fposmod(float(p.siap), 24.0))], kanan, "kartu_pilih" if t == 3 else "kartu"))
	add_child(Kit.head(Db.t("Titip cucian")))
	var n := int(x.kotor)
	add_child(Kit.label(Db.t("Kamu membawa %d setelan kotor.") % n if n > 0 else Db.t("Tidak ada setelan kotor. Ganti baju di rumah dulu, lalu bawa yang kotor ke sini."), 12, Kit.INK if n > 0 else Kit.SOFT, true))
	for l in Db.badan.laundry:
		var biaya := Cucian.harga(s, l.id, maxi(1, n))
		add_child(Kit.item(Kit.icon({"reguler": "laundry", "setrika": "bersih", "kilat": "jam"}[l.id]), l.nama, "%s %s" % [l.teks, Db.t("Selesai %d jam.") % int(l.jam)],
			[Kit.button(Fmt.rp(biaya), _titip.bind(l), "Emas", "", "x" if n < 1 or s.money < biaya else "")]))
	if int(x.langganan) >= 5:
		add_child(Kit.label(Db.t("Harga langganan: potongan 10%."), 11, Kit.GREEN, true))
	else:
		add_child(Kit.label(Db.t("%d kali titip lagi untuk harga langganan.") % (5 - int(x.langganan)), 11, Kit.SOFT, true))


static func dijaga(s_: GameState) -> bool:
	return NpcLogic.plan(s_, Db.get_def("npc", "lisya"))[0].begins_with("laundry")


func _sapa(ada: bool) -> String:
	if not ada and str(NpcLogic.plan(s, Db.get_def("npc", "lisya"))[0]).begins_with("jemuran"):
		return Db.t("\"Sebentar, Nak! Tante di jemuran!\" Pintunya terbuka, dan buku notanya ada di meja.")
	if not ada:
		return Db.t("Tante Lisya sedang keluar. Keponakannya mencatat pesanan sambil menonton HP.")
	if Badan.noda(s) > 0.6:
		return Db.t("Ya ampun, itu baju atau petak sawah? Sini, titip. Jangan bersandar di tembok, ya.")
	if not Cucian.siap(s).is_empty():
		return Db.t("Nah, datang juga. Cucianmu sudah menunggu dari tadi, wangi pula.")
	if int(Badan.isi(s).langganan) >= 5:
		return Db.t("Langganan tante datang! Taruh di timbangan, seperti biasa.")
	return Db.t("Selamat datang di Laundry Lisya. Periksa kantongnya dulu, tante sudah punya koleksi uang basah.")


func _titip(l: Dictionary) -> void:
	coba(Cucian.pesan(sim, l.id), Db.t("Nota nomor %d. Tante kabari kalau sudah selesai.") % (int(Badan.isi(s).no) + 1), "laundry")


func _ambil(no: int) -> void:
	coba(Cucian.ambil(sim, no), Db.t("Baju bersih kembali ke lemari"), "cucian", "ambil")
