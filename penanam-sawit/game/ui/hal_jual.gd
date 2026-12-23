class_name HalJual
extends Halaman
## Menjual tandan ke satu pembeli. Setiap harga bisa dibuka rinciannya.

var buyer := ""
var from_store := false
var open_row := -1
var nota := {}                     ## tiket timbang dari penjualan terakhir di halaman ini


func _init(id: String, store := false) -> void:
	super()
	buyer = id
	from_store = store
	judul = Db.bal.pembeli[id].nama
	ikon = "pasar"


func isi() -> void:
	var by: Dictionary = Db.bal.pembeli[buyer]
	var idx := Economy.price_index(s)
	add_child(Kit.label(Db.t("Harga tandan normal mutu B: %s/kg. Kuota tersisa %s.") % [Fmt.rp(Db.bal.pasar.harga_dasar * idx * by.faktor), Fmt.kg(maxf(0.0, Economy.kuota(s, buyer) - s.market.terjual.get(buyer, 0.0)))], 12, Kit.SOFT, true))
	if s.has_fac("gudang") and s.vehicles.keys().any(func(v): return v in ["pickup", "truk", "traktor"]):
		var h := Kit.row(4)
		h.add_child(Kit.button(Db.t("Dari tas"), _src.bind(false), "Krem" if from_store else "Emas"))
		h.add_child(Kit.button(Db.t("Dari gudang"), _src.bind(true), "Emas" if from_store else "Krem"))
		add_child(h)
	if not nota.is_empty():
		add_child(tiket(nota))
	var inv := s.store if from_store else s.bag
	if inv.lots.is_empty():
		add_child(Kit.label(Db.t("Tidak ada tandan untuk dijual."), 13, Kit.INK, true))
	else:
		var total := 0
		for l in inv.lots: total += int(Economy.quote(s, buyer, l).total)
		var h := Kit.flow(5)
		add_child(h)
		h.add_child(Kit.button(Db.t("Jual semua, sekitar %s") % Fmt.rp(total), _all.bind(true), "Emas", "koin"))
		if inv.lots.any(func(l): return not l.m.is_empty()) and inv.lots.any(func(l): return l.m.is_empty()):
			h.add_child(Kit.button(Db.t("Hanya yang normal"), _all.bind(false), "Krem"))
	for i in inv.lots.size():
		var l: Dictionary = inv.lots[i]
		var q := Economy.quote(s, buyer, l)
		add_child(Kit.item(HalTas._lot_icon(l), Mutation.label(l.m), Db.t("Mutu %s, %s × %s/kg") % [l.q, Fmt.kg(l.kg), Fmt.rp(q.unit)],
			[Kit.button(Db.t("Rincian"), _row.bind(i), "Krem"), Kit.button(Fmt.rp(q.total), _sell.bind(i), "Hijau")]))
		if i == open_row:
			var c := Kit.card("kartu_pilih")
			var v := Kit.col(1)
			c.add_child(v)
			v.add_child(_line(Db.t("Harga dasar per kg"), Fmt.rp(q.dasar)))
			for f in q.faktor:
				v.add_child(_line(f[0], Fmt.times(f[1])))
			v.add_child(_line(Db.t("Harga akhir per kg"), Fmt.rp(q.unit), true))
			add_child(c)
	if buyer == "pabrik":
		_contract()


func _contract() -> void:
	add_child(Kit.head(Db.t("Kontrak pasokan")))
	if not s.contract.is_empty():
		add_child(Kit.item(Kit.icon("dokumen"), Db.t("Sisa kiriman %s dari %s") % [Fmt.kg(s.contract.sisa), Fmt.kg(s.contract.kg)], Db.t("Tenggat hari ke-%d, sekarang hari ke-%d. Bonus harga %s sampai kontrak penuh.") % [int(s.contract.tenggat), s.day, Fmt.times(s.contract.bonus)], [Kit.bar(s.contract.kg - s.contract.sisa, s.contract.kg, "kuning", 60)]))
	elif not s.offer.is_empty():
		add_child(Kit.item(Kit.icon("dokumen"), Db.t("Kirim %s dalam %d hari") % [Fmt.kg(s.offer.kg), int(s.offer.hari)], Db.t("Harga %s, plus bonus penutup %s. Terlambat berarti reputasi turun 5.") % [Fmt.times(s.offer.bonus), Fmt.rp(s.offer.kg * Db.bal.pasar.harga_dasar * 0.12)], [Kit.button(Db.t("Terima"), func(): coba("" if Business.accept_offer(s) else Db.t("Kontrak lain masih berjalan"), Db.t("Kontrak ditandatangani"), "dokumen", "stempel"), "Emas")]))
	else:
		add_child(Kit.label(Db.t("Belum ada tawaran. Pak Budi biasanya punya yang baru dalam beberapa hari."), 12, Kit.SOFT, true))


## Nota timbang: bruto, tara, netto, lalu nilai uangnya.
static func tiket(t: Dictionary) -> Control:
	var c := Kit.card("kartu_pilih", 8)
	var h := Kit.row(10)
	c.add_child(h)
	h.add_child(Kit.icon("timbang"))
	var v := Kit.col(1)
	h.add_child(v)
	v.add_child(Kit.strong(Db.t("Nota timbang nomor %03d") % int(t.no), 12, Kit.INK, true))
	v.add_child(Kit.label(Db.t("Hari %d, pukul %s, %s") % [int(t.h), Fmt.clock(t.j), Db.bal.pembeli[t.b].nama], 10, Kit.SOFT, true))
	v.add_child(Kit.label(Db.t("Bruto %s, tara %s, netto %s") % [Fmt.kg(t.bruto), Fmt.kg(t.tara), Fmt.kg(t.netto)], 11, Kit.INK, true))
	v.add_child(Kit.label(Db.t("Ditimbang bersama %s") % Db.get_def("vehicle", t.k).nama if t.get("k", "") != "" else Db.t("Ditimbang dengan keranjang"), 10, Kit.SOFT, true))
	h.add_child(Kit.strong(Fmt.rp(t.uang), 15, Kit.GOLD))
	return c


func _line(a: String, b: String, strong := false) -> Control:
	var h := Kit.row()
	h.add_child(Kit.strong(a, 12, Kit.INK, true) if strong else Kit.label(a, 12, Kit.INK, true))
	h.add_child(Kit.strong(b, 12, Kit.GOLD if strong else Kit.INK))
	return h


func _src(v: bool) -> void:
	from_store = v
	open_row = -1
	ulang()


func _row(i: int) -> void:
	open_row = -1 if open_row == i else i
	ulang()


func _sell(i: int) -> void:
	var r := sim.sell(s.store if from_store else s.bag, i, buyer)
	open_row = -1
	nota = r.get("tiket", nota)
	coba("" if not r.is_empty() else Db.t("Tidak bisa dijual"), "+%s" % Fmt.rp(r.get("uang", 0)), "koin")


func _all(mut: bool) -> void:
	var r := sim.sell_all(s.store if from_store else s.bag, buyer, mut)
	open_row = -1
	if r.uang > 0: nota = r.tiket
	coba("" if r.uang > 0 else Db.t("Tidak ada yang bisa dijual"), Db.t("%s terjual, +%s") % [Fmt.kg(r.kg), Fmt.rp(r.uang)], "koin")
