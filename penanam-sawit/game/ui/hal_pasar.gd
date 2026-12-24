class_name HalPasar
extends Halaman
## Harga hari ini beserta alasannya, pembeli, produk olahan, dan kabar.


func _init() -> void:
	super()
	judul = Db.t("Pasar")
	ikon = "pasar"


func isi() -> void:
	var idx := Economy.price_index(s)
	var h: BoxContainer = Kit.col(4) if Kit.sempit else Kit.row(10)
	add_child(h)
	var v := Kit.col(0)
	v.size_flags_horizontal = SIZE_SHRINK_BEGIN
	h.add_child(v)
	v.add_child(Kit.label(Db.t("TBS normal mutu B"), 11, Kit.SOFT))
	v.add_child(Kit.title("%s/kg" % Fmt.rp(Db.bal.pasar.harga_dasar * idx), 20, Kit.GREEN if idx >= 1.0 else Kit.RED))
	var y: float = s.market.riwayat[-1] if not s.market.riwayat.is_empty() else idx
	var d := idx / maxf(0.01, y) - 1.0
	v.add_child(Kit.label(Db.t("%s%s%% dari kemarin") % ["+" if d >= 0 else "", Fmt.dec(d * 100.0)], 11, Kit.GREEN if d >= 0 else Kit.RED))
	h.add_child(Grafik.new(s.market.riwayat + [idx]))
	add_child(Kit.head(Db.t("Kenapa segini?")))
	add_child(_why(Db.t("Harga dasar"), Fmt.rp(Db.bal.pasar.harga_dasar)))
	add_child(_why(Db.t("Permintaan pasar hari ini"), Fmt.times(s.market.d)))
	var sahabat := Cerita.tetap(s, "harga")
	if not is_equal_approx(sahabat, 1.0):
		add_child(_why(Db.t("Nama baikmu di mata juragan"), Fmt.times(sahabat)))
	var ev := s.event_effect("harga") / sahabat
	if not is_equal_approx(ev, 1.0):
		add_child(_why(Db.t("Kabar pasar"), Fmt.times(ev)))
	var left := int(Db.bal.pasar.hari_pasar) - s.day % int(Db.bal.pasar.hari_pasar)
	if s.day % int(Db.bal.pasar.hari_pasar) == 0:
		add_child(_why(Db.t("Hari pasar"), Fmt.times(Db.bal.pasar.bonus_hari_pasar)))
	else:
		add_child(Kit.label(Db.t("Hari pasar %d hari lagi: semua harga naik 8%%.") % left, 11, Kit.SOFT, true))
	add_child(Kit.head(Db.t("Pembeli")))
	var lot := {"m": [], "q": "B", "kg": 1.0, "n": 1}
	for b in Db.bal.pembeli:
		var by: Dictionary = Db.bal.pembeli[b]
		var shut: bool = by.jauh and not s.flags.get("jembatan", false)
		var q := Economy.quote(s, b, lot)
		var note := Db.t("Kuota hari ini %s dari %s. ") % [Fmt.kg(maxf(0.0, Economy.kuota(s, b) - s.market.terjual.get(b, 0.0))), Fmt.kg(Economy.kuota(s, b))]
		note += str(by.ket)
		add_child(Kit.item(Kit.icon(by.ikon), by.nama, Db.t("Di seberang sungai. Jembatan belum bisa dilewati.") if shut else note, [Kit.strong("" if shut else Fmt.rp(q.unit) + "/kg", 13, Kit.GOLD)], "kartu_mati" if shut else "kartu"))
	if s.has_fac("pabrik_mini") or s.level >= 8:
		add_child(Kit.head(Db.t("Produk olahan di pelabuhan")))
		for id in ["cpo", "kernel"]:
			add_child(_why(Db.items[id].nama, Fmt.rp(Economy.product_price(s, id)) + "/kg"))
	add_child(Kit.head(Db.t("Cuaca dan kabar")))
	add_child(Kit.item(Kit.icon(Db.weather.jenis[s.weather_next].ikon), Db.t("Prakiraan besok: %s") % Db.weather.jenis[s.weather_next].nama, Db.t("Hari ini %s.") % (Db.weather.jenis[s.weather].nama as String).to_lower()))
	for e in s.events:
		var de := Db.get_def("event", e.id)
		add_child(Kit.item(Kit.icon("seru"), de.nama, Db.t("%s %s Sisa %d hari.") % [de.teks, de.get("saran", ""), int(e.sisa)]))
	var tired: Array = s.market.jenuh.keys().filter(func(k): return s.market.jenuh[k] > 0.1)
	for k in tired:
		add_child(Kit.label(Db.t("Kolektor mulai jenuh dengan %s: harga tinggal %d%%, pulih beberapa hari.") % [Mutation.label(k.split("+")), int(Economy.saturation(s, k.split("+")) * 100)], 11, Kit.RED, true))


func _why(a: String, b: String) -> Control:
	var h := Kit.row()
	h.add_child(Kit.label(a, 12, Kit.INK, true))
	h.add_child(Kit.strong(b))
	return h
