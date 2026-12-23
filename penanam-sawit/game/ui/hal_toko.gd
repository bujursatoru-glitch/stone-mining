class_name HalToko
extends Halaman
## Toko satu penjual: sari, rina, atau andi.

var seller := ""
var qty := 1


func _init(id: String) -> void:
	super()
	seller = id
	judul = {"sari": "Toko Bu Sari", "rina": "Pembibitan Rina", "andi": "Bahan bakar"}[id]
	ikon = {"sari": "pasar", "rina": "bibit_rakyat", "andi": "bbm"}[id]


func isi() -> void:
	var h := Kit.flow(4)
	add_child(h)
	var l := Kit.label("Beli sekaligus", 12, Kit.SOFT)
	l.custom_minimum_size.y = 30
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	for n in [1, 5, 10, 25]:
		h.add_child(Kit.button("×%d" % n, _qty.bind(n), "Emas" if n == qty else "Krem"))
	var npc: String = {"sari": "bu_sari", "rina": "rina", "andi": "andi"}[seller]
	var disc := NpcLogic.discount(s, npc)
	if disc < 0.995:
		h.add_child(Kit.label("Harga teman: potongan %d%%" % int(round((1.0 - disc) * 100)), 12, Kit.GREEN))
	for id in Db.items:
		var it: Dictionary = Db.items[id]
		if it.get("toko", "") != seller:
			continue
		var locked: bool = s.level < int(it.level)
		var price := sim.price_of(id) * qty
		var sub: String = it.teks + (" Butuh level %d." % int(it.level) if locked else " Punya %s." % Fmt.num(s.bag.count(id) + s.store.count(id)))
		var right := [Kit.button(Fmt.rp(price), _buy.bind(id, false), "Emas", "", "x" if locked or s.money < price else "")]
		if s.has_fac("gudang") and id in ["pupuk", "pupuk_super", "pestisida"]:
			right.append(Kit.button("Kirim ke gudang", _buy.bind(id, true), "Krem", "", "x" if locked or s.money < price else ""))
		add_child(Kit.item(HalTas._icon(id), it.nama, sub, right, "kartu_mati" if locked else "kartu"))
	if seller == "sari":
		var mine: Array = s.bag.items.keys().filter(func(i): return Db.items[i].has("jual"))
		if not mine.is_empty():
			add_child(Kit.head("Jual hasil hutan"))
		for id in mine:
			var n := int(s.bag.count(id))
			add_child(Kit.item(HalTas._icon(id), "%s, punya %d" % [Db.items[id].nama, n], Db.items[id].teks, [Kit.button("Jual 1: %s" % Fmt.rp(Db.items[id].jual), _sell.bind(id, 1), "Hijau"), Kit.button("Semua", _sell.bind(id, n), "Krem")]))
	if seller == "andi" and s.active_vehicle != "" and Db.get_def("vehicle", s.active_vehicle).tangki > 0:
		add_child(Kit.button("Tuang satu jeriken ke kendaraan", func(): coba("" if sim.refuel() else "Tangki penuh atau jeriken habis", "Bahan bakar terisi", "bbm", "siram"), "Hijau"))


func _qty(n: int) -> void:
	qty = n
	ulang()


func _buy(id: String, store: bool) -> void:
	coba(sim.buy(id, qty, store), "%d %s %s" % [qty, Db.items[id].nama, "dikirim ke gudang" if store else "masuk tas"], id if Art.has("ikon/" + id) else "tas")


func _sell(id: String, n: int) -> void:
	var r := sim.sell_item(id, n)
	coba("" if r > 0 else "Tidak bisa dijual", "+%s" % Fmt.rp(r), "koin")
