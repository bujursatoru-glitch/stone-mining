class_name HalCapaian
extends Halaman


func _init() -> void:
	super()
	judul = "Capaian"
	ikon = "piala"


func isi() -> void:
	for a in Db.achievements:
		var got: bool = s.achievements.has(a.id)
		var v: float = s.stat(a.syarat.stat) if a.syarat.has("stat") else Quests.check(s, a.syarat.cek)
		var right := [Kit.icon("cek")] if got else [Kit.bar(minf(v, a.syarat.n), a.syarat.n, "kuning", 60)]
		add_child(Kit.item(Kit.icon("piala" if got else "kunci"), a.nama, a.teks + (" Hadiah %s." % Fmt.rp(a.hadiah) if int(a.hadiah) > 0 and not got else "") + (" Diraih hari ke-%d." % int(s.achievements[a.id]) if got else ""), right, "kartu" if got else "kartu_mati"))
	add_child(Kit.head("Catatan perjalanan"))
	var c := Kit.card()
	add_child(c)
	var v := Kit.col(1)
	c.add_child(v)
	for e in [["Hari bertani", s.day], ["Pohon ditanam", s.stat("tanam")], ["Panen sendiri", s.stat("panen")], ["Panen pekerja", s.stat("panen_pekerja")], ["Tandan terjual (kg)", s.stat("jual_kg")], ["Sampah sungai dipungut", s.stat("sampah")], ["Pohon sempadan", s.bank.size()], ["Sawit tua diremajakan", s.stat("remaja")], ["Kontrak selesai", s.stat("kontrak")], ["Misi selesai", s.stat("misi")]]:
		var h := Kit.row()
		h.add_child(Kit.label(e[0], 12, Kit.INK, true))
		h.add_child(Kit.strong(Fmt.num(e[1])))
		v.add_child(h)
	var hrs := int(s.play_seconds / 3600.0)
	add_child(Kit.label("Waktu bermain %d jam %d menit." % [hrs, int(s.play_seconds / 60.0) % 60], 11, Kit.SOFT))
