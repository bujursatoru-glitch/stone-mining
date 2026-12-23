class_name HalPelabuhan
extends Halaman


func _init() -> void:
	super()
	judul = "Gudang Pelabuhan"
	ikon = "cpo"


func isi() -> void:
	add_child(Kit.label("Kapal tongkang mengambil CPO dan inti sawit dari gudangmu. Harganya bergerak sendiri, terpisah dari harga tandan.", 12, Kit.INK, true))
	for id in ["cpo", "kernel"]:
		var kg := s.store.count(id)
		var p := Economy.product_price(s, id)
		add_child(Kit.item(Kit.icon(id), "%s, stok %s" % [Db.items[id].nama, Fmt.kg(kg)], "%s/kg hari ini. %s" % [Fmt.rp(p), Db.items[id].teks], [Kit.button("Jual %s" % Fmt.rp_short(p * kg), _sell.bind(id), "Emas", "", "" if kg > 0.0 else "x")]))
	if not s.has_fac("pabrik_mini"):
		add_child(Kit.label("Kamu belum punya pabrik mini. Bangun setelah Izin Pengolahan keluar.", 12, Kit.SOFT, true))
	else:
		var u := HalUsaha.new()
		u.pasang_diam(ui)
		u.induk = self
		add_child(u.kartu("distribusi"))
		tree_exited.connect(func(): if is_instance_valid(u): u.queue_free(), CONNECT_ONE_SHOT)


func _sell(id: String) -> void:
	var r := Economy.sell_product(s, id, 1e9)
	sim.after()
	coba("" if r > 0 else "Stok kosong", "+%s" % Fmt.rp(r), "koin")
