class_name HalSpbu
extends Halaman
## Isi bahan bakar langsung ke tangki. Lebih murah daripada jeriken di bengkel.


func _init() -> void:
	super()
	judul = Db.t("SPBU Sotek")
	ikon = "bbm"


func isi() -> void:
	add_child(Kit.label(Db.t("Harga hari ini %s per liter. Jeriken untuk perjalanan jauh dijual Andi.") % Fmt.rp(sim.fuel_price()), 12, Kit.SOFT, true))
	var any := false
	for id in s.garasi():
		var def := Db.get_def("vehicle", id)
		if def.tangki <= 0 or def.get("air", false):
			continue
		var v: Dictionary = s.vehicles[id]
		var here: bool = s.active_vehicle == id or Vector2(v.get("x", 0.0), v.get("y", 0.0)).distance_to(ui.world.player.pos) < 260.0
		if not here:
			continue
		any = true
		var need: float = def.tangki - v.bbm
		var right := []
		if need >= 1.0:
			right.append(Kit.button("5 L", _fill.bind(id, 5.0), "Krem", "", "x" if s.money < sim.fuel_price() * 5 else ""))
			right.append(Kit.button(Db.t("Penuh %s") % Fmt.rp_short(ceili(need) * sim.fuel_price()), _fill.bind(id, 999.0), "Emas", "", "x" if s.money < ceili(need) * sim.fuel_price() else ""))
		else:
			right.append(Kit.strong(Db.t("Penuh"), 12, Kit.GREEN))
		add_child(Kit.item(HalKendaraan.rupa(id, 0.5), def.nama, Db.t("%s dari %d liter") % [Fmt.dec(v.bbm), int(def.tangki)], right))
	if not any:
		add_child(Kit.label(Db.t("Tidak ada kendaraanmu di dekat pompa. Bawa kendaraannya ke sini dulu."), 12, Kit.INK, true))


func _fill(id: String, liters: float) -> void:
	coba(sim.fill_tank(id, liters), Db.t("Tangki terisi. Mulai dari nol, ya."), "bbm", "siram")
