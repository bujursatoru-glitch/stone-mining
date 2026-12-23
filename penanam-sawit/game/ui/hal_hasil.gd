class_name HalHasil
extends Halaman
## Hasil satu giliran kerja: bintang, upah, kenaikan tingkat, dan satu pengetahuan dari pekerjaan itu.
## Untuk acara, bantuan sekolah, dan cerita: siapa yang berterima kasih dan apa akibatnya.

var h := {}


func _init(hasil: Dictionary) -> void:
	super()
	h = hasil
	var d := Kerja.def(h.kerja) if h.has("kerja") else {}
	judul = d.nama if h.has("kerja") else h.judul
	ikon = d.ikon if h.has("kerja") else h.ikon


func isi() -> void:
	kaki = [[Db.t("Selesai"), func(): ui.stack[-1].close(), "Emas", "cek"]]
	if not h.has("kerja"):
		_kepala(h.orang)
		if not h.hasil.is_empty():
			add_child(Kit.head(Db.t("Hasilnya")))
		var f := Kit.flow(6)
		add_child(f)
		for e in h.hasil:
			if (e[1] as String).length() > 42:             # kabar yang panjang butuh satu baris penuh
				add_child(Kit.item(Kit.icon(e[0]), e[1], ""))
				continue
			var c := Kit.card("kartu", 5)
			var r := HBoxContainer.new()
			r.add_theme_constant_override("separation", 5)
			c.add_child(r)
			r.add_child(Kit.icon(e[0], 0.8))
			r.add_child(Kit.strong(e[1], 12, Kit.INK))
			f.add_child(c)
		return
	var d := Kerja.def(h.kerja)
	_kepala(d.bos)
	var t := Kit.flow(5)
	add_child(t)
	t.add_child(Kit.tile(Db.t("Upah"), "+" + Fmt.rp(h.upah), "koin", Kit.GREEN))
	t.add_child(Kit.tile(Db.t("Tingkat"), Db.t(Kerja.TINGKAT[Kerja.tingkat(s, h.kerja)].nama), "naik"))
	for i in h.bonus:
		t.add_child(Kit.tile(Db.t("Oleh-oleh"), "%d %s" % [int(h.bonus[i]), Db.items[i].nama], i if Art.has("ikon/" + i) else "tas"))
	if int(h.naik) >= 0:
		add_child(Kit.item(Kit.icon("mahkota"), Db.t("Naik tingkat: %s") % Db.t(Kerja.TINGKAT[int(h.naik)].nama), Db.t("Upah berikutnya mulai %s.") % Fmt.rp(Kerja.upah(s, h.kerja)), [], "kartu_pilih"))
	if h.get("kabar", "") != "":
		add_child(Kit.item(Kit.icon("rumah"), h.kabar, "", [], "kartu_pilih"))
	add_child(Kit.item(Kit.icon("petunjuk"), Db.t("Tahukah kamu?"), h.tahu))


## Wajah yang memberi tugas, bintang nilainya, dan komentarnya.
func _kepala(orang: String) -> void:
	var o := Db.orang(orang)
	var a := Kit.row(9)
	add_child(a)
	var rupa: String = o.get("sprite", orang)
	if Art.has("potret/%s/biasa" % rupa):
		a.add_child(Kit.framed(rupa, ["cemas", "biasa", "senang", "senang"][int(h.bintang)], 64))
	var v := Kit.col(3)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	a.add_child(v)
	var b := Kit.row(3)
	v.add_child(b)
	for i in 3:
		var ic := Kit.icon("bintang")
		ic.modulate = Color.WHITE if i < int(h.bintang) else Color(0.25, 0.2, 0.15, 0.28)
		b.add_child(ic)
	b.add_child(Kit.strong("  " + o.get("nama", ""), 12, Kit.SOFT))
	v.add_child(Kit.label(h.pesan, 13, Kit.INK, true))
