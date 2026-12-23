class_name HalBengkel
extends Halaman
## Bengkel Andi: kendaraan atau peningkatan alat.

var mode := "kendaraan"


func _init(m: String) -> void:
	super()
	mode = m
	judul = "Kendaraan" if m == "kendaraan" else "Alat"
	ikon = "kendaraan" if m == "kendaraan" else "cangkul"


func isi() -> void:
	if mode == "kendaraan":
		for v in Db.vehicles:
			if s.vehicles.has(v.id):
				add_child(_mine(v))
				continue
			var why := ""
			if s.level < int(v.level): why = "Butuh level %d" % int(v.level)
			elif v.has("perlu") and not s.has_fac(v.perlu): why = "Butuh " + Db.get_def("fac", v.perlu).nama
			elif s.money < int(v.harga): why = "Uang belum cukup"
			var pic := Kit.picture(v.id + "/s", 1.0)
			add_child(Kit.item(pic, v.nama, "%s Muatan %s, laju %d%s.%s" % [v.teks, Fmt.kg(v.muatan), int(v.laju / 4.0), " km/jam", "\n" + why if why != "" else ""], [Kit.button(Fmt.rp(v.harga), _buy.bind(v.id), "Emas", "", why)], "kartu" if why == "" else "kartu_mati"))
		return
	for t in Db.tools:
		var d: Dictionary = Db.tools[t]
		var lv := int(s.tools[t])
		var why := sim.upgrade_block(t)
		var top := why == "Sudah maksimal"
		var right := []
		if not top:
			right.append(Kit.button(Fmt.rp(d.tingkat[lv + 1].harga), _up.bind(t), "Emas", "", why))
		add_child(Kit.item(Kit.icon(d.ikon), "%s tingkat %d" % [d.nama, lv + 1], d.teks + ("\n" + _gain(d.tingkat[lv], d.tingkat[lv + 1]) if not top else " Sudah tingkat tertinggi.") + ("\n" + why if why != "" and not top else ""), right, "kartu" if why == "" or top else "kartu_mati"))


static func _gain(a: Dictionary, b: Dictionary) -> String:
	var out := []
	if b.has("kapasitas"): out.append("muatan +%d kg" % int(b.kapasitas - a.kapasitas))
	if b.get("hemat", 1.0) < a.get("hemat", 1.0): out.append("energi %d%% lebih hemat" % int(round((1.0 - b.hemat / a.hemat) * 100)))
	if b.get("luas", 0) > a.get("luas", 0): out.append("menjangkau pohon di sekitarnya")
	if b.get("nilai", 0) > a.get("nilai", 0): out.append("air %d per siram" % int(b.nilai))
	if b.get("bonus", 1.0) > a.get("bonus", 1.0): out.append("pupuk %d%% lebih kuat" % int(round((b.bonus / a.bonus - 1.0) * 100)))
	if b.get("mutu", 0) > a.get("mutu", 0): out.append("mutu panen +%d" % int(b.mutu - a.mutu))
	return "Berikutnya: " + ", ".join(out) + "."


func _mine(v: Dictionary) -> Control:
	var st: Dictionary = s.vehicles[v.id]
	var right := []
	if st.kondisi < 98.5:
		right.append(Kit.button("Servis %s" % Fmt.rp_short(Business.service_cost(s, v.id)), func(): coba("" if Business.service(s, v.id) else "Uang belum cukup", "%s selesai diservis" % v.nama, "kendaraan", "bangun"), "Krem"))
	if s.active_vehicle != v.id:
		right.append(Kit.button("Pakai", func(): coba(ui.world.player.mount(v.id), "Naik %s" % v.nama, "kendaraan", "naik"), "Hijau"))
	else:
		right.append(Kit.strong("Dipakai", 12, Kit.GREEN))
	return Kit.item(Kit.picture(v.id + "/s"), v.nama, "Milikmu. Kondisi %d%%." % int(st.kondisi), right)


func _buy(id: String) -> void:
	var why := Business.buy_vehicle(s, id)
	if why == "":
		var p := ui.world.player
		p.vehicle = id
		p.half = p._half()
		p.pos = ui.world.grid.unstuck(p.pos, p.half)
		sim.after()
	coba(why, "%s siap jalan" % Db.get_def("vehicle", id).nama, "kendaraan", "naik_level")


func _up(t: String) -> void:
	coba("" if sim.upgrade_tool(t) else sim.upgrade_block(t), "%s naik tingkat" % Db.tools[t].nama, Db.tools[t].ikon, "bangun")
