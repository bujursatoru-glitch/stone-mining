class_name HpBerita
extends Halaman
## Berita Desa: kejadian yang berlangsung, pengumuman pagi, harga, kegiatan, dan kabar dari mulut ke mulut beserta kebenarannya.

var hp: Ponsel


func _init() -> void:
	super()
	judul = Db.t("Berita Desa")
	ikon = "koran"


func isi() -> void:
	var kini := s.kejadian.filter(func(k): return Kejadian.umum(k) and not k.has("usai"))
	if not kini.is_empty():
		add_child(Kit.head(Db.t("Sedang terjadi")))
		for k in kini:
			add_child(Kit.item(Kit.icon(Kejadian.jenis(k).ikon), Kejadian.nama(k), Kejadian.teks(k), [Kit.button(Db.t("Peta"), func():
				hp.buka("peta")
				hp.halaman()._pilih("kejadian:" + k.id), "Emas", "peta")], "kartu_pilih"))
	add_child(Kit.head(Db.t("Pengumuman hari ini")))
	var i := Economy.price_index(s)
	add_child(Kit.item(Kit.icon("timbang"), Db.t("Harga tandan %s/kg") % Fmt.rp(int(Db.bal.pasar.harga_dasar * i)), Db.t("Di atas biasanya. Banyak yang bergegas menjual.") if i >= 1.08 else (Db.t("Di bawah biasanya. Simpan dulu kalau ada gudang.") if i <= 0.92 else Db.t("Seperti biasanya."))))
	for e in s.events:
		var d := Db.get_def("event", e.id)
		if not d.is_empty(): add_child(Kit.item(Kit.icon("seru"), d.nama, d.get("teks", "")))
	for t in s.news.slice(0, 6):
		add_child(Kit.item(Kit.icon("koran"), t, ""))
	var l := Acara.mendatang(s, 3)
	if not l.is_empty():
		add_child(Kit.head(Db.t("Kegiatan warga")))
		for e in l.slice(0, 4):
			add_child(Kit.item(Kit.icon(e[1].ikon), e[1].nama, "%s, %s. %s." % [HalAgenda.nama_hari(s, e[0]), Fmt.clock(e[1].jam[0]), Acara.di(e[1])]))
	add_child(Kit.head(Db.t("Kata orang")))
	var g := Sosial.terbaru(s).filter(func(x): return x.t.has(Sosial.PEMAIN) or int(x.n) < 2)
	if g.is_empty():
		add_child(Kit.label(Db.t("Belum ada kabar yang beredar."), 12, Kit.SOFT, true))
	for x in g.slice(0, 7):
		add_child(Kit.item(Kit.icon("gosip"), Sosial.teks(s, x), Batin.status_kabar(s, x)))
	add_child(Kit.label(Db.t("Kabar yang beredar belum tentu benar. Tanyakan kepada yang bersangkutan sebelum percaya."), 11, Kit.SOFT, true))
