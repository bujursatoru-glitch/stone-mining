class_name HalPeristiwa
extends Halaman
## Peristiwa sehari-hari yang sedang berlangsung: sebabnya, siapa yang terlibat, akibatnya, dan bagian yang bisa dikerjakan pemain.

var id := ""


func _init(id_: String) -> void:
	super()
	id = id_
	judul = Dunia.def(id).nama
	ikon = Dunia.def(id).ikon


func isi() -> void:
	var k := Dunia.ambil(s, id)
	var d := Dunia.def(id)
	kaki = []
	if k.is_empty():
		add_child(Kit.item(Kit.icon("cek"), Db.t("Sudah selesai"), Db.t("Keadaan di sana sudah kembali normal.")))
		return
	var h := Kit.row(9)
	add_child(h)
	if not k.orang.is_empty():
		h.add_child(Kit.framed(Db.rupa(k.orang[0]), "cemas" if d.buruk or d.get("rasa", "") in ["sedih", "takut", "bingung"] else "senang", 56))
	var v := Kit.col(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Kit.label(Dunia.teks(s, k), 12, Kit.INK, true))
	v.add_child(Kit.label("%s. %s" % [Dunia.di(k), Dunia.sampai(s, k)] if Dunia.di(k) != "" else Dunia.sampai(s, k), 11, Kit.SOFT, true))
	if id == "cekcok":
		v.add_child(Kit.label(Dunia.penyebab(s, k), 11, Kit.SOFT, true))
		_lerai(k)
		return
	add_child(Kit.item(Kit.icon("petunjuk"), Db.t("Sebabnya"), Dunia.penyebab(s, k)))
	if d.has("efek"):
		var e := Db.get_def("event", d.efek)
		add_child(Kit.item(Kit.icon("seru"), Db.t("Akibatnya"), e.teks + (" " + e.saran if e.has("saran") else "")))
	if not d.has("bantu"):
		return
	add_child(Kit.head(Db.t("Bagianmu")))
	for l in d.bantu.langkah:
		var b := Kit.row(6)
		b.add_child(Kit.icon(l.ikon, 0.7))
		b.add_child(Kit.label(l.teks, 12, Kit.INK, true))
		add_child(b)
	var why := Dunia.bisa_bantu(s, id)
	add_child(Kit.label(why if why != "" else Db.t("Energi %d.") % int(d.bantu.energi), 11, Kit.RED if why != "" else Kit.SOFT, true))
	if why == "":
		kaki = [[Db.t("Bantu"), _bantu, "Emas", "cek"]]


func _bantu() -> void:
	var why := Dunia.bantu(sim, id)
	if why != "":
		coba(why, "")
		return
	Sfx.play("misi", 0.7)
	while ui.busy():
		ui.closed(ui.stack[-1])


## Tiga cara melerai. Watak keduanya tertulis, jadi cara yang cocok bisa ditebak.
func _lerai(k: Dictionary) -> void:
	var dua: BoxContainer = Kit.col(4) if Kit.sempit else Kit.row(6)
	add_child(dua)
	for o in k.orang.slice(0, 2):
		var kartu := Kit.item(Kit.framed(Db.rupa(o), "marah", 28), Db.orang(o).nama, Db.t("Wataknya: %s.") % ", ".join(Batin.watak(o)))
		kartu.size_flags_horizontal = SIZE_EXPAND_FILL
		dua.add_child(kartu)
	add_child(Kit.head(Db.t("Lerai mereka")))
	for i in Db.dunia.lerai.size():
		add_child(Kit.button(Db.dunia.lerai[i].teks, _pilih.bind(i, k.orang[0]), "Emas", "jabat"))


func _pilih(i: int, orang: String) -> void:
	var r := Dunia.lerai(sim, i)
	while ui.busy():
		ui.closed(ui.stack[-1])
	var g := Dialog.new(ui, orang, [r[1]])
	g.raut = "senang" if r[0] else "marah"
	Sfx.play("hati" if r[0] else "tolak", 0.8)
	ui.open(g)
