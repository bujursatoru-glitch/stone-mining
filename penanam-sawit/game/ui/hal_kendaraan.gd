class_name HalKendaraan
extends Halaman
## Garasi: semua kendaraan milik pemain, letaknya, bahan bakar, kondisi, dan layanan antar.


func _init() -> void:
	super()
	judul = Db.t("Kendaraan")
	ikon = "kendaraan"


func isi() -> void:
	if s.garasi().is_empty():
		add_child(Kit.label(Db.t("Belum punya kendaraan. Andi menjual sepeda, motor, sampai truk di bengkel. Perahunya bersandar di dermaga desa."), 12, Kit.SOFT, true))
	for id in s.garasi():
		add_child(kartu(id))
	add_child(Kit.label(Db.t("Kendaraan tetap berada di tempat kamu meninggalkannya. Jalan basah, berlumpur, atau rusak membuatnya lebih lambat dan lebih cepat aus. Di bawah %d%% kendaraan bisa mogok.") % int(Db.bal.mogok.batas), 11, Kit.SOFT, true))


static func rupa(id: String, scale_ := 0.5) -> TextureRect:
	return Kit.picture("k/%s/4/0" % Pemain.varian_of(id, 0.0, false), scale_)


func kartu(id: String) -> Control:
	var def := Db.get_def("vehicle", id)
	var v: Dictionary = s.vehicles[id]
	var c := Kit.card("kartu_pilih" if s.active_vehicle == id else "kartu")
	var outer: BoxContainer = Kit.col(4) if Kit.sempit else Kit.row(10)
	c.add_child(outer)
	var h := Kit.row(10)
	h.size_flags_horizontal = SIZE_EXPAND_FILL
	outer.add_child(h)
	var pic := rupa(id)
	pic.custom_minimum_size = Vector2(92, 50)
	h.add_child(pic)
	var mid := Kit.col(1)
	h.add_child(mid)
	mid.add_child(Kit.strong(def.nama, 13, Kit.INK, true))
	mid.add_child(Kit.label(letak(id), 11, Kit.RED if v.get("mogok", false) else Kit.SOFT, true))
	var b := Kit.flow(10)
	mid.add_child(b)
	var parts := [["kit_servis", v.kondisi, 100.0, Kit.bar_color(v.kondisi)]]
	if def.tangki > 0:
		parts.append(["bbm", v.bbm, float(def.tangki), "biru" if v.bbm > def.tangki * 0.2 else "merah"])
	for e in parts:
		var r := Kit.row(4)
		r.add_child(Kit.icon(e[0], 0.7))
		r.add_child(Kit.bar(e[1], e[2], e[3], 62, 8))
		b.add_child(r)
	var load_kg := 0.0
	for l in v.get("lots", []): load_kg += l.kg
	b.add_child(Kit.label(Db.t("Bak berisi %s dari %s") % [Fmt.kg(load_kg), Fmt.kg(def.muatan)] if load_kg > 0.0 else Db.t("Muatan %s") % Fmt.kg(def.muatan), 11, Kit.SOFT))
	var act: BoxContainer = Kit.row(4) if Kit.sempit else Kit.col(4)
	act.alignment = BoxContainer.ALIGNMENT_CENTER
	act.size_flags_horizontal = SIZE_SHRINK_END
	outer.add_child(act)
	if v.get("mogok", false):
		act.add_child(Kit.button(Db.t("Perbaiki"), func(): ui.window([HalMogok.new(id)], 0, Vector2(430, 210)), "Merah", "kit_servis"))
	elif s.active_vehicle != id:
		act.add_child(Kit.button(Db.t("Antar %s") % Fmt.rp_short(Db.bal.mogok.antar), _fetch.bind(id), "Hijau"))
	if s.has_fac("garasi") and v.kondisi < 98.5:
		act.add_child(Kit.button(Db.t("Servis %s") % Fmt.rp_short(Business.service_cost(s, id)), func(): coba("" if Business.service(s, id) else Db.t("Uang belum cukup"), Db.t("%s selesai diservis") % def.nama, "kendaraan", "bangun"), "Krem"))
	return c


func letak(id: String) -> String:
	var v: Dictionary = s.vehicles[id]
	if Properti.disewa(s, id):
		return Db.t("Disewa Bayu Energi, pulang besok pagi")
	if s.active_vehicle == id:
		return Db.t("Sedang kamu kendarai")
	var p := Vector2(v.get("x", 0.0), v.get("y", 0.0))
	var near := ""
	for w in Db.map.wilayah:
		if Rect2(w.rect[0], w.rect[1], w.rect[2], w.rect[3]).has_point(p):
			near = w.nama
			break
	var m := int(p.distance_to(ui.world.player.pos) / 12.0)
	return (Db.t("Mogok di %s, %d m dari sini") if v.get("mogok", false) else Db.t("Diparkir di %s, %d m dari sini")) % [near, m]


func _fetch(id: String) -> void:
	var why := sim.fetch_vehicle(id, ui.world.player.pos)
	if why == "":
		ui.world.refresh_parked()
	coba(why, Db.t("%s sudah diantar ke dekatmu") % Db.get_def("vehicle", id).nama, "kendaraan", "mesin")
