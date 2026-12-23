class_name HalKebun
extends Halaman
## Ringkasan tiap lahan: jumlah pohon, tahap, dan apa yang perlu dikerjakan.


func _init() -> void:
	super()
	judul = Db.t("Kebun")
	ikon = "kebun"


func isi() -> void:
	for pid in s.parcels:
		var n: int = Db.get_def("petak", pid).titik.size()
		var list: Array = s.palms.values().filter(func(p): return p.parcel == pid)
		var ripe := 0; var dry := 0; var weed := 0; var pest := 0; var old := 0; var mut := 0
		var health := 0.0
		var stages := {}
		for p: Palm in list:
			ripe += int(p.is_ripe())
			dry += int(p.water < 45.0)
			weed += int(p.weeds >= 45.0)
			pest += int(p.pests > 0.0)
			old += int(p.growth_stage == Palm.TUA)
			mut += int(p.bears() and not p.mutation_ids.is_empty())
			health += p.health
			stages[p.growth_stage] = stages.get(p.growth_stage, 0) + 1
		var c := Kit.card()
		add_child(c)
		var v := Kit.col(3)
		c.add_child(v)
		var h := Kit.row(8)
		v.add_child(h)
		h.add_child(Kit.icon("kebun", 0.8))
		h.add_child(Kit.strong(Db.get_def("petak", pid).nama, 13, Kit.INK, true))
		h.add_child(Kit.label((Db.t("%d/%d titik") if Kit.sempit else Db.t("%d dari %d titik terisi")) % [list.size(), n], 11, Kit.SOFT))
		if not list.is_empty():
			h.add_child(Kit.icon("hati", 0.7))
			h.add_child(Kit.bar(health / list.size(), 100, Kit.bar_color(health / list.size()), 56))
		var f := Kit.flow(8)
		v.add_child(f)
		for e in [["tbs_normal", ripe, Db.t("matang")], ["kilau_", mut, Db.t("bermutasi")], ["air", dry, Db.t("haus")], ["gulma_i", weed, Db.t("bergulma")], ["hama_i", pest, Db.t("diserang hama")], ["pohon_", old, Db.t("tua")]]:
			if e[1] > 0:
				var r := Kit.row(3)
				r.add_child(Kit.icon({"kilau_": "bintang", "pohon_": "daun"}.get(e[0], e[0]), 0.65))
				r.add_child(Kit.label("%d %s" % [e[1], e[2]], 12, Kit.RED if e[0] in ["air", "hama_i"] else Kit.INK))
				f.add_child(r)
		var parts := []
		for st in range(8):
			if stages.has(st):
				var nm: String = Db.bal.tumbuh.nama[st]
				parts.append("%s ×%d" % [nm, stages[st]] if Fmt.en else "%d %s" % [stages[st], nm.to_lower()])
		if not parts.is_empty():
			v.add_child(Kit.label(", ".join(parts), 11, Kit.SOFT, true))
	var more := Db.plots.filter(func(p): return not s.parcels.has(p.id))
	if not more.is_empty():
		add_child(Kit.head(Db.t("Lahan yang dijual")))
		for p in more:
			add_child(kartu_lahan(p.id))
	add_child(Kit.label(Db.t("Hutan Lindung di utara tidak dijual dan tidak bisa dibuka. Kebun tumbuh di lahan yang memang sudah untuk kebun."), 11, Kit.SOFT, true))


func kartu_lahan(id: String) -> Control:
	var p := Db.get_def("plot", id)
	var why := Business.plot_block(s, id)
	var b := Kit.button(Fmt.rp(p.harga), _buy.bind(id), "Emas", "", why)
	var pt := Db.get_def("petak", id)
	return Kit.item(Kit.icon("kebun"), Db.t("%s, %d titik tanam") % [pt.nama, pt.titik.size()], p.teks + ("" if why == "" else "\n" + why), [b], "kartu" if why == "" else "kartu_mati")


func _buy(id: String) -> void:
	var ok := sim.buy_plot(id)
	coba("" if ok else Business.plot_block(s, id), Db.t("%s sekarang milikmu") % Db.get_def("petak", id).nama, "kebun", "naik_level")
	if ok:
		ui.world.refresh_everything()
