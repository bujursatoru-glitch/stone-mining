class_name HalTamu
extends Halaman
## Mengetuk pintu rumah warga: siapa yang tinggal di sini, siapa yang sedang di rumah, dan di mana yang lain.

var id := ""


func _init(id_: String) -> void:
	super()
	id = id_
	judul = Tempat.nama(id)
	ikon = "rumah"


func isi() -> void:
	var ada := false
	for n: Warga in ui.world.penghuni(id):
		ada = true
		var d: Dictionary = n.def
		var muka: Control = Kit.framed(n.who, "biasa", 40) if Art.has("potret/%s/biasa" % n.who) else Kit.icon("bicara")
		if n.di == id:
			add_child(Kit.item(muka, d.nama, "%s. %s" % [d.get("peran", Db.t("Warga")), Db.t("Sedang tidur.") if s.hour >= 22.0 or s.hour < 5.0 else Db.t("Sedang di rumah.")], [Kit.button(Db.t("Sapa"), _sapa.bind(n), "Hijau", "bicara", "x" if s.hour >= 22.0 or s.hour < 5.0 else "")]))
		else:
			add_child(Kit.item(muka, d.nama, "%s. %s" % [d.get("peran", Db.t("Warga")), Db.t("Kata tetangga sedang di %s.") % n.nama_tempat()]))
	if not ada:
		add_child(Kit.label([Db.t("Tidak ada jawaban. Dari dalam tercium ikan goreng."), Db.t("Terdengar suara radio, lalu pura-pura sepi."), Db.t("Pintunya dikunci. Sandalnya ada tiga pasang.")][absi(id.hash()) % 3], 13, Kit.INK, true))


func _sapa(n: Warga) -> void:
	ui.stack[-1].close()
	ui.world.sapa(n)
