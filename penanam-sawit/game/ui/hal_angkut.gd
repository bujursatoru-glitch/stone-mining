class_name HalAngkut
extends Halaman
## Naik angkutan umum yang sedang berhenti di depan pemain: pilih turun di mana.

var id := ""


func _init(id_: String) -> void:
	super()
	id = id_
	judul = Tumpangan.def(id).nama
	ikon = Tumpangan.def(id).ikon


func isi() -> void:
	var d := Tumpangan.def(id)
	var k: Mobil = ui.world.traffic.per_id[id]
	var o := Db.orang(d.get("orang", ""))
	var h := Kit.row(9)
	add_child(h)
	var rupa: String = o.get("sprite", d.sopir)
	if Art.has("potret/%s/biasa" % rupa):
		h.add_child(Kit.framed(rupa, "senang", 64))
	var v := Kit.col(3)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	if not o.is_empty():
		v.add_child(Kit.strong(o.nama, 12, Kit.SOFT))
	v.add_child(Kit.label(d.ajak, 13, Kit.INK, true))
	add_child(Kit.head(Db.t("Mau turun di mana?")))
	var l := ui.world.tumpang.daftar(k)
	if l.is_empty():
		add_child(Kit.label(Db.t("Trayeknya hampir habis. Tunggu yang berikutnya."), 12, Kit.INK, true))
		return
	var g := Kit.flow(5)
	add_child(g)
	for t in l:
		var b := Kit.button("%s  %s" % [t.nama, Fmt.rp(t.ongkos)], _naik.bind(t.id), "Krem", "", "x" if s.money < t.ongkos else "")
		g.add_child(b)
	add_child(Kit.label(Db.t("Bisa minta berhenti di mana saja sepanjang jalan."), 11, Kit.SOFT, true))


func _naik(ke: String) -> void:
	var k: Mobil = ui.world.traffic.per_id[id]
	var why := ui.world.tumpang.naik(k, ke)
	if why != "":
		coba(why, "")
		return
	ui.stack[-1].close()
	ui.hud.refresh()
	ui.toast(Db.t("Naik %s ke %s") % [judul, Tumpangan.sebut(ke)], ikon)
