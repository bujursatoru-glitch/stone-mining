class_name HalTas
extends Halaman
## Isi tas: tandan, barang, kendaraan yang dipakai.


func _init() -> void:
	super()
	judul = Db.t("Tas")
	ikon = "tas"


func isi() -> void:
	var h := Kit.flow(8)
	h.add_child(Kit.strong(Db.t("Muatan %s dari %s") % [Fmt.kg(s.bag.total_kg()), Fmt.kg(s.capacity())]))
	h.add_child(Kit.bar(s.bag.total_kg(), s.capacity(), "merah" if s.bag.total_kg() > s.capacity() * 0.95 else "hijau", 90))
	var e := Kit.row(6)
	h.add_child(e)
	e.add_child(Kit.icon("energi", 0.8))
	e.add_child(Kit.bar(s.energy, s.max_energy(), Kit.bar_color(s.energy), 70))
	e.add_child(Kit.label("%d/%d" % [int(s.energy), int(s.max_energy())], 11, Kit.SOFT))
	add_child(h)
	add_child(Kit.head(Db.t("Tandan")))
	if s.bag.lots.is_empty():
		add_child(Kit.label(Db.t("Belum ada tandan. Panen sawit yang buahnya merah."), 12, Kit.SOFT, true))
	for l in s.bag.lots:
		var q := Economy.quote(s, "joko", l)
		add_child(Kit.item(_lot_icon(l), Mutation.label(l.m), Db.t("Mutu %s, %s, sekitar %s") % [l.q, Fmt.kg(l.kg), Fmt.rp(q.total)]))
	add_child(Kit.head(Db.t("Barang")))
	var g := Kit.flow(5)
	add_child(g)
	for id in s.bag.items:
		var it: Dictionary = Db.items[id]
		var right := [Kit.strong("×%s" % Fmt.num(s.bag.count(id)), 13, Kit.GREEN)]
		if it.has("energi"):
			right.append(Kit.button(Db.t("Minum") if id in ["kopi", "susu"] else Db.t("Makan"), _eat.bind(id), "Hijau", "", "penuh" if not Badan.muat(s, Badan.makanan(id)) else ""))
		if id in ["obat", "vitamin"]:
			right.append(Kit.button(Db.t("Minum"), _obat.bind(id), "Hijau", "", "x" if id == "obat" and s.sakit.is_empty() or id == "vitamin" and s.vitamin >= s.day + 4 else ""))
		if id == "buku":
			right.append(Kit.button(Db.t("Baca"), _baca, "Hijau", "", "x" if Layanan.sudah(s, "baca") else ""))
		if id == "bbm" and s.active_vehicle != "":
			right.append(Kit.button(Db.t("Isi"), _fuel, "Hijau"))
		if it.has("bibit"):
			right.append(Kit.button(Db.t("Dipakai") if sim.selected_seed == it.bibit else Db.t("Pakai"), _seed.bind(it.bibit), "Emas" if sim.selected_seed == it.bibit else "Krem"))
		var c := Kit.item(_icon(id), it.nama, it.get("teks", ""), right)
		c.custom_minimum_size.x = 228
		g.add_child(c)
	if s.bag.items.is_empty():
		g.add_child(Kit.label(Db.t("Tas kosong."), 12, Kit.SOFT))
	var milik := Layanan.MILIK.filter(func(i): return s.stat(i) > 0)
	if not milik.is_empty():
		add_child(Kit.head(Db.t("Perlengkapan")))
		var mg := Kit.flow(5)
		add_child(mg)
		for i in milik:
			var mc := Kit.item(_icon(i), Db.items[i].nama, Db.items[i].teks, [])
			mc.custom_minimum_size.x = 228
			mg.add_child(mc)
	if s.active_vehicle != "":
		var def := Db.get_def("vehicle", s.active_vehicle)
		var v: Dictionary = s.vehicles[s.active_vehicle]
		add_child(Kit.head(Db.t("Kendaraan")))
		add_child(Kit.item(Kit.icon("kendaraan"), def.nama, Db.t("Bahan bakar %s dari %d liter, kondisi %d%%") % [Fmt.dec(v.bbm), int(def.tangki), int(v.kondisi)] if def.tangki > 0 else Db.t("Kondisi %d%%") % int(v.kondisi)))


static func _icon(id: String) -> TextureRect:
	return Kit.icon(id if Art.has("ikon/" + id) else "tas")


static func _lot_icon(l: Dictionary) -> TextureRect:
	return Kit.icon("tbs_" + Mutation.top(l.m))


func _eat(id: String) -> void:
	var why := ui.world.raga.makan(id)
	if why != "":
		Sfx.play("tolak", 0.6)
		puas(why, "kunci")
		ulang()
	else:
		tutup()                                              # geraknya terlihat di dunia


func _obat(id: String) -> void:
	coba(Layanan.minum_obat(sim, id), Db.t("Terlindung dari demam sampai hari ke-%d") % s.vitamin if id == "vitamin" else Db.t("Badan terasa lebih ringan"), id, "makan")


func _baca() -> void:
	coba(Layanan.baca(sim), Db.t("Ilmu bertambah, +70 XP"), "buku")


func _fuel() -> void:
	coba("" if sim.refuel() else Db.t("Tangki masih penuh"), Db.t("Bahan bakar terisi"), "bbm", "siram")


func _seed(id: String) -> void:
	sim.selected_seed = id
	ulang()
