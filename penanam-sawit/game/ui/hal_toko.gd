class_name HalToko
extends Halaman
## Toko satu penjual: sari, rina, atau andi.

var seller := ""
var qty := 1


func _init(id: String) -> void:
	super()
	seller = id
	judul = {"sari": Db.t("Toko Bu Sari"), "rina": Db.t("Pembibitan Rina"), "andi": Db.t("Suku cadang")}[id]
	ikon = {"sari": "pasar", "rina": "bibit_rakyat", "andi": "bbm"}[id]


func isi() -> void:
	var h := Kit.flow(4)
	add_child(h)
	var l := Kit.label(Db.t("Beli sekaligus"), 12, Kit.SOFT)
	l.custom_minimum_size.y = 30
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	for n in [1, 5, 10, 25]:
		h.add_child(Kit.button("×%d" % n, _qty.bind(n), "Emas" if n == qty else "Krem"))
	var npc: String = {"sari": "bu_sari", "rina": "rina", "andi": "andi"}[seller]
	var disc := NpcLogic.discount(s, npc)
	if disc < 0.995:
		h.add_child(Kit.label(Db.t("Harga teman: potongan %d%%") % int(round((1.0 - disc) * 100)), 12, Kit.GREEN))
	for id in Db.items:
		var it: Dictionary = Db.items[id]
		if it.get("toko", "") != seller:
			continue
		var locked: bool = s.level < int(it.level)
		var satu: bool = id in Layanan.MILIK
		if satu and s.stat(id) > 0:
			add_child(Kit.item(HalTas._icon(id), it.nama, it.teks, [Kit.strong(Db.t("Sudah punya"), 12, Kit.GREEN)]))
			continue
		var price := sim.price_of(id) * (1 if satu else qty)
		var sub: String = it.teks + (Db.t(" Butuh level %d.") % int(it.level) if locked else ("" if satu else Db.t(" Punya %s.") % Fmt.num(s.bag.count(id) + s.store.count(id))))
		var right := [Kit.button(Fmt.rp(price), _buy.bind(id, false), "Emas", "", "x" if locked or s.money < price else "")]
		if s.has_fac("gudang") and id in ["pupuk", "pupuk_super", "pestisida"]:
			right.append(Kit.button(Db.t("Kirim ke gudang"), _buy.bind(id, true), "Krem", "", "x" if locked or s.money < price else ""))
		add_child(Kit.item(HalTas._icon(id), it.nama, sub, right, "kartu_mati" if locked else "kartu"))
	if seller == "sari":
		var mine: Array = s.bag.items.keys().filter(func(i): return Db.items[i].has("jual"))
		if not mine.is_empty():
			add_child(Kit.head(Db.t("Jual hasil hutan")))
		for id in mine:
			var n := int(s.bag.count(id))
			add_child(Kit.item(HalTas._icon(id), Db.t("%s, punya %d") % [Db.items[id].nama, n], Db.items[id].teks, [Kit.button(Db.t("Jual 1: %s") % Fmt.rp(Db.items[id].jual), _sell.bind(id, 1), "Hijau"), Kit.button(Db.t("Semua"), _sell.bind(id, n), "Krem")]))
	if seller == "andi" and s.active_vehicle != "" and Db.get_def("vehicle", s.active_vehicle).tangki > 0:
		add_child(Kit.button(Db.t("Tuang satu jeriken ke kendaraan"), func(): coba("" if sim.refuel() else Db.t("Tangki penuh atau jeriken habis"), Db.t("Bahan bakar terisi"), "bbm", "siram"), "Hijau"))


func _qty(n: int) -> void:
	qty = n
	ulang()


func _buy(id: String, store: bool) -> void:
	coba(sim.buy(id, qty, store), "%d %s %s" % [1 if id in Layanan.MILIK else qty, Db.items[id].nama, Db.t("dikirim ke gudang") if store else Db.t("masuk tas")], id if Art.has("ikon/" + id) else "tas")


func _sell(id: String, n: int) -> void:
	var r := sim.sell_item(id, n)
	coba("" if r > 0 else Db.t("Tidak bisa dijual"), "+%s" % Fmt.rp(r), "koin")
