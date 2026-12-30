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
		if n.di == id and Batin.sakit(s, n.id):
			var sudah := Layanan.sudah(s, "jenguk_" + n.id)
			add_child(Kit.item(muka, d.nama, Db.t("Sedang sakit dan beristirahat. Sup hangat atau buah pasti menghiburnya."), [Kit.button(Db.t("Jenguk"), _jenguk.bind(n), "Emas", "kesehatan", "x" if sudah or _oleh() == "" else "")]))
		elif n.di == id:
			add_child(Kit.item(muka, d.nama, "%s. %s" % [NpcLogic.jabatan(d), Db.t("Sedang tidur.") if s.hour >= 22.0 or s.hour < 5.0 else Db.t("Sedang di rumah.")], [Kit.button(Db.t("Sapa"), _sapa.bind(n), "Hijau", "bicara", "x" if s.hour >= 22.0 or s.hour < 5.0 else "")]))
		else:
			add_child(Kit.item(muka, d.nama, "%s. %s" % [NpcLogic.jabatan(d), Db.t("Kata tetangga sedang di %s.") % n.nama_tempat()]))
	if not ada:
		add_child(Kit.label([Db.t("Tidak ada jawaban. Dari dalam tercium ikan goreng."), Db.t("Terdengar suara radio, lalu pura-pura sepi."), Db.t("Pintunya dikunci. Sandalnya ada tiga pasang.")][absi(id.hash()) % 3], 13, Kit.INK, true))


## Oleh-oleh yang ada di tas untuk orang sakit.
func _oleh() -> String:
	for i in ["buah", "pisang", "madu", "roti", "susu", "nasi", "pepes"]:
		if s.bag.count(i) >= 1.0: return i
	return ""


func _jenguk(n: Warga) -> void:
	var o := _oleh()
	if o == "":
		return
	s.bag.take(o, 1)
	Layanan.tandai(s, "jenguk_" + n.id)
	Batin.jenguk(s, n.id)
	Reputasi.add(s, "warga", 1.0)
	s.bump("tolong_warga")
	sim.gain_xp(10)
	sim.after()
	ui.stack[-1].close()
	var g := Dialog.new(ui, n.id, [Db.t("Kamu repot-repot datang. Kepala masih berat, tapi hati sudah enteng."), Db.t("%s ini kumakan pelan-pelan, ya. Besok mungkin sudah bisa keluar.") % Db.items[o].nama])
	g.raut = "sakit" if Art.has("potret/%s/sakit" % n.who) else "senang"
	Sfx.play("hati")
	ui.open(g)


func _sapa(n: Warga) -> void:
	ui.stack[-1].close()
	ui.world.sapa(n)
