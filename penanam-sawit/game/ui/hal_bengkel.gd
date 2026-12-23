class_name HalBengkel
extends Halaman
## Bengkel Andi: kendaraan atau peningkatan alat.

var mode := "kendaraan"


func _init(m: String) -> void:
	super()
	mode = m
	judul = Db.t("Kendaraan") if m == "kendaraan" else Db.t("Alat")
	ikon = "kendaraan" if m == "kendaraan" else "cangkul"


func isi() -> void:
	if mode == "kendaraan":
		for v in Db.vehicles:
			if s.vehicles.has(v.id):
				add_child(_mine(v))
				continue
			var why := ""
			if s.level < int(v.level): why = Db.t("Butuh level %d") % int(v.level)
			elif v.has("perlu") and not s.has_fac(v.perlu): why = Db.t("Butuh ") + Db.get_def("fac", v.perlu).nama
			elif s.money < int(v.harga): why = Db.t("Uang belum cukup")
			var pic := Kit.picture("k/%s/4/0" % Pemain.varian_of(v.id, 0.0, false), 0.7)
			add_child(Kit.item(pic, v.nama, Db.t("%s Muatan %s, laju %d%s.%s") % [v.teks, Fmt.kg(v.muatan), int(v.laju / 4.0), Db.t(" km/jam"), "\n" + why if why != "" else ""], [Kit.button(Fmt.rp(v.harga), _buy.bind(v.id), "Emas", "", why)], "kartu" if why == "" else "kartu_mati"))
		return
	for t in Db.tools:
		var d: Dictionary = Db.tools[t]
		var lv := int(s.tools[t])
		var why := sim.upgrade_block(t)
		var top := why == Db.t("Sudah maksimal")
		var right := []
		if not top:
			right.append(Kit.button(Fmt.rp(d.tingkat[lv + 1].harga), _up.bind(t), "Emas", "", why))
		add_child(Kit.item(Kit.icon(d.ikon), Db.t("%s tingkat %d") % [d.nama, lv + 1], d.teks + ("\n" + _gain(d.tingkat[lv], d.tingkat[lv + 1]) if not top else Db.t(" Sudah tingkat tertinggi.")) + ("\n" + why if why != "" and not top else ""), right, "kartu" if why == "" or top else "kartu_mati"))


static func _gain(a: Dictionary, b: Dictionary) -> String:
	var out := []
	if b.has("kapasitas"): out.append(Db.t("muatan +%d kg") % int(b.kapasitas - a.kapasitas))
	if b.get("hemat", 1.0) < a.get("hemat", 1.0): out.append(Db.t("energi %d%% lebih hemat") % int(round((1.0 - b.hemat / a.hemat) * 100)))
	if b.get("luas", 0) > a.get("luas", 0): out.append(Db.t("menjangkau pohon di sekitarnya"))
	if b.get("nilai", 0) > a.get("nilai", 0): out.append(Db.t("air %d per siram") % int(b.nilai))
	if b.get("bonus", 1.0) > a.get("bonus", 1.0): out.append(Db.t("pupuk %d%% lebih kuat") % int(round((b.bonus / a.bonus - 1.0) * 100)))
	if b.get("mutu", 0) > a.get("mutu", 0): out.append(Db.t("mutu panen +%d") % int(b.mutu - a.mutu))
	return Db.t("Berikutnya: ") + ", ".join(out) + "."


func _mine(v: Dictionary) -> Control:
	var st: Dictionary = s.vehicles[v.id]
	var right := []
	if st.kondisi < 98.5:
		right.append(Kit.button(Db.t("Servis %s") % Fmt.rp_short(Business.service_cost(s, v.id)), func(): coba("" if Business.service(s, v.id) else Db.t("Uang belum cukup"), Db.t("%s selesai diservis") % v.nama, "kendaraan", "bangun"), "Krem"))
	if st.get("mogok", false):
		right.push_front(Kit.strong(Db.t("Mogok"), 12, Kit.RED))
	elif s.active_vehicle == v.id:
		right.append(Kit.strong(Db.t("Dipakai"), 12, Kit.GREEN))
	return Kit.item(Kit.picture("k/%s/4/0" % Pemain.varian_of(v.id, 0.0, false), 0.7), v.nama, Db.t("Milikmu. Kondisi %d%%.") % int(st.kondisi), right)


func _buy(id: String) -> void:
	var why := Business.buy_vehicle(s, id)
	if why == "":
		sim.after()
		ui.world.refresh_parked()
	var air: bool = Db.get_def("vehicle", id).get("air", false)
	coba(why, (Db.t("%s menunggu di dermaga desa") if air else Db.t("%s menunggu di depan bengkel")) % Db.get_def("vehicle", id).nama, "kendaraan", "naik_level")


func _up(t: String) -> void:
	coba("" if sim.upgrade_tool(t) else sim.upgrade_block(t), Db.t("%s naik tingkat") % Db.tools[t].nama, Db.tools[t].ikon, "bangun")
