class_name HalMogok
extends Halaman
## Kendaraan mogok di jalan: perbaiki sendiri atau panggil bengkel.

var id := ""


func _init(v: String) -> void:
	super()
	id = v
	judul = Db.t("%s mogok") % Db.get_def("vehicle", v).nama
	ikon = "seru"


func isi() -> void:
	if not s.vehicles[id].get("mogok", false):
		return
	add_child(Kit.label(Db.t("Mesin batuk dua kali, lalu diam. Kondisi tinggal %d%%. Kendaraan yang rutin diservis jarang begini.") % int(s.vehicles[id].kondisi), 12, Kit.INK, true))
	var n := int(s.bag.count("kit_servis"))
	add_child(Kit.item(Kit.icon("kit_servis"), Db.t("Pakai Kit Servis"), Db.t("Setengah jam kerja. Kondisi naik %d%%. Punya %d.") % [int(Db.bal.mogok.kit), n], [Kit.button(Db.t("Perbaiki"), _do.bind("kit"), "Hijau", "", "x" if n < 1 else "")]))
	add_child(Kit.item(Kit.icon("kendaraan"), Db.t("Panggil Andi"), Db.t("Datang dalam satu jam dengan alat lengkap. Kondisi menjadi paling sedikit 60%."), [Kit.button(Fmt.rp(Db.bal.mogok.derek), _do.bind("andi"), "Emas", "", "x" if s.money < int(Db.bal.mogok.derek) else "")]))


func _do(how: String) -> void:
	var why := sim.fix_vehicle(id, how)
	if why != "":
		coba(why, "")
		return
	Sfx.play("bangun")
	ui.toast(Db.t("%s hidup lagi") % Db.get_def("vehicle", id).nama, "kendaraan")
	(ui.stack[-1] as Layar).close()
