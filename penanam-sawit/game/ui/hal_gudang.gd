class_name HalGudang
extends Halaman
## Pindahkan tandan dan barang antara tas dan gudang.


func _init() -> void:
	super()
	judul = Db.t("Isi gudang")
	ikon = "simpan"


func isi() -> void:
	for side in [true, false]:
		var inv := s.bag if side else s.store
		var cap := s.capacity() if side else s.store_capacity()
		var h: Container = Kit.flow(8) if Kit.sempit else Kit.row(8)
		h.add_child(Kit.head(Db.t("Tas dan kendaraan") if side else Db.t("Gudang")))
		h.add_child(Kit.label(Db.t("%s dari %s") % [Fmt.kg(inv.total_kg()), Fmt.kg(cap)], 11, Kit.SOFT))
		if not Kit.sempit:
			h.add_child(Kit.spacer())
		h.add_child(Kit.button(Db.t("Simpan semua") if side else Db.t("Ambil semua"), _all.bind(side), "Hijau", "", "" if not inv.lots.is_empty() else "x"))
		add_child(h)
		if inv.lots.is_empty() and inv.items.is_empty():
			add_child(Kit.label(Db.t("Kosong."), 12, Kit.SOFT))
		for i in inv.lots.size():
			var l: Dictionary = inv.lots[i]
			add_child(Kit.item(HalTas._lot_icon(l), Mutation.label(l.m), Db.t("Mutu %s, %s") % [l.q, Fmt.kg(l.kg)], [Kit.button(Db.t("Simpan") if side else Db.t("Ambil"), _lot.bind(side, i), "Krem")]))
		for id in inv.items.keys():
			if side and not (id in ["pupuk", "pupuk_super", "kompos", "pestisida", "bbm"]):
				continue
			var n := inv.count(id)
			var fixed: bool = id in ["cpo", "kernel"]
			add_child(Kit.item(HalTas._icon(id), Db.items[id].nama, Fmt.kg(n) + Db.t(", dijual di pelabuhan") if fixed else Db.t("%s buah") % Fmt.num(n), [] if fixed else [Kit.button(Db.t("Simpan") if side else Db.t("Ambil"), _item.bind(side, id, n), "Krem")]))


func _lot(side: bool, i: int) -> void:
	coba("" if sim.move_lot(side, i) > 0.0 else (Db.t("Gudang penuh") if side else Db.t("Muatanmu penuh")), "", "", "angkat")


func _all(side: bool) -> void:
	var inv := s.bag if side else s.store
	var kg := 0.0
	for i in range(inv.lots.size() - 1, -1, -1):
		kg += sim.move_lot(side, i)
	coba("" if kg > 0.0 else (Db.t("Gudang penuh") if side else Db.t("Muatanmu penuh")), Db.t("%s dipindahkan") % Fmt.kg(kg), "simpan", "angkat")


func _item(side: bool, id: String, n: float) -> void:
	coba("" if sim.move_item(side, id, int(n)) else Db.t("Tidak bisa dipindahkan"), "", "", "angkat")
