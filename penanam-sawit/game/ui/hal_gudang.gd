class_name HalGudang
extends Halaman
## Pindahkan tandan dan barang antara tas dan gudang.


func _init() -> void:
	super()
	judul = "Isi gudang"
	ikon = "simpan"


func isi() -> void:
	for side in [true, false]:
		var inv := s.bag if side else s.store
		var cap := s.capacity() if side else s.store_capacity()
		var h: Container = Kit.flow(8) if Kit.sempit else Kit.row(8)
		h.add_child(Kit.head("Tas dan kendaraan" if side else "Gudang"))
		h.add_child(Kit.label("%s dari %s" % [Fmt.kg(inv.total_kg()), Fmt.kg(cap)], 11, Kit.SOFT))
		if not Kit.sempit:
			h.add_child(Kit.spacer())
		h.add_child(Kit.button("Simpan semua" if side else "Ambil semua", _all.bind(side), "Hijau", "", "" if not inv.lots.is_empty() else "x"))
		add_child(h)
		if inv.lots.is_empty() and inv.items.is_empty():
			add_child(Kit.label("Kosong.", 12, Kit.SOFT))
		for i in inv.lots.size():
			var l: Dictionary = inv.lots[i]
			add_child(Kit.item(HalTas._lot_icon(l), Mutation.label(l.m), "Mutu %s, %s" % [l.q, Fmt.kg(l.kg)], [Kit.button("Simpan" if side else "Ambil", _lot.bind(side, i), "Krem")]))
		for id in inv.items.keys():
			if side and not (id in ["pupuk", "pupuk_super", "kompos", "pestisida", "bbm"]):
				continue
			var n := inv.count(id)
			var fixed: bool = id in ["cpo", "kernel"]
			add_child(Kit.item(HalTas._icon(id), Db.items[id].nama, Fmt.kg(n) + ", dijual di pelabuhan" if fixed else "%s buah" % Fmt.num(n), [] if fixed else [Kit.button("Simpan" if side else "Ambil", _item.bind(side, id, n), "Krem")]))


func _lot(side: bool, i: int) -> void:
	coba("" if sim.move_lot(side, i) > 0.0 else ("Gudang penuh" if side else "Muatanmu penuh"), "", "", "angkat")


func _all(side: bool) -> void:
	var inv := s.bag if side else s.store
	var kg := 0.0
	for i in range(inv.lots.size() - 1, -1, -1):
		kg += sim.move_lot(side, i)
	coba("" if kg > 0.0 else ("Gudang penuh" if side else "Muatanmu penuh"), "%s dipindahkan" % Fmt.kg(kg), "simpan", "angkat")


func _item(side: bool, id: String, n: float) -> void:
	coba("" if sim.move_item(side, id, int(n)) else "Tidak bisa dipindahkan", "", "", "angkat")
