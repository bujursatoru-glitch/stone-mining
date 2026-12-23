class_name HalPohon
extends Halaman
## Keterangan lengkap satu pohon.

var key := ""


func _init(k: String) -> void:
	super()
	key = k
	judul = Db.t("Pohon")
	ikon = "periksa"


func isi() -> void:
	var p: Palm = s.palms.get(key)
	if p == null:
		return
	judul = Db.t("Pohon nomor %d") % p.unique_id
	var h := Kit.row(10)
	add_child(h)
	h.add_child(Kit.picture(Art.palm_name(p)))
	var v := Kit.col(2)
	h.add_child(v)
	v.add_child(Kit.strong(Db.bal.tumbuh.nama[p.growth_stage], 14, Kit.GREEN, true))
	v.add_child(Kit.label(Db.t("%s%s, umur %d hari") % [Db.get_def("seed", p.seed_type).nama, Db.t(", hasil peremajaan") if p.heritage else "", int(p.age / 24.0)], 12, Kit.SOFT, true))
	if p.bears():
		v.add_child(_bar(Db.t("Buah"), p.fruit * 100, Db.t("matang") if p.is_ripe() else Db.t("%s jam lagi") % Fmt.num(_hours(p)), "kuning"))
		if not p.mutation_ids.is_empty():
			v.add_child(Kit.strong(Db.t("%s, nilai %s") % [Mutation.label(p.mutation_ids), Fmt.times(Mutation.multiplier(p.mutation_ids))], 13, Kit.GOLD, true))
	elif p.growth_stage != Palm.TUA:
		v.add_child(_bar(Db.t("Tumbuh"), Growth.stage_progress(p) * 100, "", "kuning"))
	var g := Kit.col(2)
	add_child(g)
	g.add_child(_bar(Db.t("Kesehatan"), p.health, "", Kit.bar_color(p.health)))
	g.add_child(_bar(Db.t("Air"), p.water, "", "biru"))
	g.add_child(_bar(Db.t("Kesuburan"), p.fertility, "", Kit.bar_color(p.fertility)))
	g.add_child(_bar(Db.t("Gulma"), p.weeds, "", "merah" if p.weeds > 45 else "hijau"))
	if p.pests > 0.0:
		g.add_child(_bar(Db.t("Hama"), p.pests, "", "merah"))
	if p.bears():
		g.add_child(_bar(Db.t("Mutu buah"), p.fruit_quality, Db.t("mutu ") + Mutation.grade(p.fruit_quality), Kit.bar_color(p.fruit_quality)))
	add_child(Kit.label(Db.t("Produktivitas %d%%. %s") % [int(p.productivity * 100), advice(p)], 12, Kit.INK, true))
	if not p.harvest_history.is_empty():
		var t := []
		for e in p.harvest_history.slice(-4):
			t.append(Db.t("hari %d: %s mutu %s%s") % [int(e.d), Fmt.kg(e.kg), e.q, " " + Mutation.label(e.m) if not e.m.is_empty() else ""])
		add_child(Kit.label(Db.t("Sudah dipanen %d kali. Terakhir: %s.") % [p.harvest_count, "; ".join(t)], 11, Kit.SOFT, true))


static func _hours(p: Palm) -> float:
	var b: Dictionary = Db.bal.tumbuh
	var rate: float = lerpf(b.laju_min, b.laju_maks, Growth.care(p)) * Db.get_def("seed", p.seed_type).tumbuh
	return ceilf((1.0 - p.fruit) * b.siklus_buah_jam[b.tahap[p.growth_stage]] / rate)


static func advice(p: Palm) -> String:
	if p.pests > 0.0: return Db.t("Ada hama. Semprot secepatnya.")
	if p.water < 45.0: return Db.t("Pohon ini haus.")
	if p.weeds > 45.0: return Db.t("Gulma mulai merebut makanannya.")
	if p.fertility < 45.0: return Db.t("Tanahnya butuh pupuk.")
	if p.growth_stage == Palm.TUA: return Db.t("Buahnya makin sedikit. Pakai cangkul untuk meremajakannya.")
	return Db.t("Pohon ini terawat.")


func _bar(name_: String, v: float, note: String, color: String) -> Control:
	var h := Kit.row(6)
	var l := Kit.label(name_, 12)
	l.custom_minimum_size.x = 70
	h.add_child(l)
	h.add_child(Kit.bar(v, 100, color, 110))
	h.add_child(Kit.label(note if note != "" else "%d%%" % int(v), 12, Kit.SOFT))
	return h
