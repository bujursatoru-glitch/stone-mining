class_name HalPasar
extends Halaman
## Harga hari ini beserta alasannya, pembeli, produk olahan, dan kabar.


func _init() -> void:
	super()
	judul = "Pasar"
	ikon = "pasar"


func isi() -> void:
	var idx := Economy.price_index(s)
	var h: BoxContainer = Kit.col(4) if Kit.sempit else Kit.row(10)
	add_child(h)
	var v := Kit.col(0)
	v.size_flags_horizontal = SIZE_SHRINK_BEGIN
	h.add_child(v)
	v.add_child(Kit.label("TBS normal mutu B", 11, Kit.SOFT))
	v.add_child(Kit.title("%s/kg" % Fmt.rp(Db.bal.pasar.harga_dasar * idx), 20, Kit.GREEN if idx >= 1.0 else Kit.RED))
	var y: float = s.market.riwayat[-1] if not s.market.riwayat.is_empty() else idx
	var d := idx / maxf(0.01, y) - 1.0
	v.add_child(Kit.label("%s%s%% dari kemarin" % ["+" if d >= 0 else "", Fmt.dec(d * 100.0)], 11, Kit.GREEN if d >= 0 else Kit.RED))
	h.add_child(Grafik.new(s.market.riwayat + [idx]))
	add_child(Kit.head("Kenapa segini?"))
	add_child(_why("Harga dasar", Fmt.rp(Db.bal.pasar.harga_dasar)))
	add_child(_why("Permintaan pasar hari ini", Fmt.times(s.market.d)))
	var ev := s.event_effect("harga")
	if not is_equal_approx(ev, 1.0):
		add_child(_why("Kabar pasar", Fmt.times(ev)))
	var left := int(Db.bal.pasar.hari_pasar) - s.day % int(Db.bal.pasar.hari_pasar)
	if s.day % int(Db.bal.pasar.hari_pasar) == 0:
		add_child(_why("Hari pasar", Fmt.times(Db.bal.pasar.bonus_hari_pasar)))
	else:
		add_child(Kit.label("Hari pasar %d hari lagi: semua harga naik 8%%." % left, 11, Kit.SOFT, true))
	add_child(Kit.head("Pembeli"))
	var lot := {"m": [], "q": "B", "kg": 1.0, "n": 1}
	for b in Db.bal.pembeli:
		var by: Dictionary = Db.bal.pembeli[b]
		var shut: bool = by.jauh and not s.flags.get("jembatan", false)
		var q := Economy.quote(s, b, lot)
		var note := "Kuota hari ini %s dari %s. " % [Fmt.kg(maxf(0.0, by.kuota - s.market.terjual.get(b, 0.0))), Fmt.kg(by.kuota)]
		note += {"joko": "Terdekat dengan kebun.", "pabrik": "Harga terbaik untuk tandan normal, menerima kontrak.", "pasar": "Kolektor di sini membayar mutasi 20% lebih mahal."}[b]
		add_child(Kit.item(Kit.icon("pasar"), by.nama, "Di seberang sungai. Jembatan belum bisa dilewati." if shut else note, [Kit.strong("" if shut else Fmt.rp(q.unit) + "/kg", 13, Kit.GOLD)], "kartu_mati" if shut else "kartu"))
	if s.has_fac("pabrik_mini") or s.level >= 8:
		add_child(Kit.head("Produk olahan di pelabuhan"))
		for id in ["cpo", "kernel"]:
			add_child(_why(Db.items[id].nama, Fmt.rp(Economy.product_price(s, id)) + "/kg"))
	add_child(Kit.head("Cuaca dan kabar"))
	add_child(Kit.item(Kit.icon(Db.weather.jenis[s.weather_next].ikon), "Prakiraan besok: %s" % Db.weather.jenis[s.weather_next].nama, "Hari ini %s." % (Db.weather.jenis[s.weather].nama as String).to_lower()))
	for e in s.events:
		var de := Db.get_def("event", e.id)
		add_child(Kit.item(Kit.icon("seru"), de.nama, "%s %s Sisa %d hari." % [de.teks, de.get("saran", ""), int(e.sisa)]))
	var tired: Array = s.market.jenuh.keys().filter(func(k): return s.market.jenuh[k] > 0.1)
	for k in tired:
		add_child(Kit.label("Kolektor mulai jenuh dengan %s: harga tinggal %d%%, pulih beberapa hari." % [Mutation.label(k.split("+")), int(Economy.saturation(s, k.split("+")) * 100)], 11, Kit.RED, true))


func _why(a: String, b: String) -> Control:
	var h := Kit.row()
	h.add_child(Kit.label(a, 12, Kit.INK, true))
	h.add_child(Kit.strong(b))
	return h
