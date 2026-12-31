class_name HalDramok
extends Halaman
## Daftar dramok Reza dan Ladesh yang sudah pernah ditonton. Yang belum hanya berupa petunjuk kapan dan di mana ia bisa muncul.

const DI := {"halaman": "halaman mereka", "kafe": "Kopi Senja", "warung": "warung", "jalan": "jalan desa", "rumah": "dekat rumah mereka"}


func _init() -> void:
	super()
	judul = Db.t("Dramok Reza & Ladesh")
	ikon = "tawa"


func isi() -> void:
	var p := Dramok.siap(s)
	var semua: Array = Db.dramok.adegan
	var h := Kit.row(8)
	h.add_child(Kit.framed("auditore", "senang", 48))
	h.add_child(Kit.framed("ladesh", "senang", 48))
	var v := Kit.col(3)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_child(Kit.strong(Db.t("Ditonton %d dari %d adegan") % [Dramok.ditonton(s), semua.size()], 13, Kit.INK, true))
	v.add_child(Kit.label({"akur": Db.t("Hari ini mereka akur. Mencurigakan."), "biasa": Db.t("Hari ini mereka seperti biasa: ribut, tapi sayang."), "ngambek": Db.t("Mereka sedang saling mendiamkan. Coba datangi, lalu lerai atau hibur.")}[Dramok.suasana(s)], 12, Kit.SOFT, true))
	v.add_child(Kit.label(Db.t("Skor debat: Reza %d, Ladesh %d") % [p.skor.r, p.skor.l], 12, Kit.SOFT))
	h.add_child(v)
	add_child(h)
	if FilmDramok.ada():
		var c := Kit.item(Kit.icon("video"), "DRAMOK", Db.t("Dari awal sampai akhir, suaranya utuh"), [Kit.button(Db.t("Tonton"), func(): ui.world.minta.emit("film", ""), "Emas", "video")])
		add_child(c)
	for g in [["gimmick", Db.t("Dramok")], ["harian", Db.t("Keseharian")], ["rahasia", Db.t("Rahasia dan langka")]]:
		add_child(Kit.head(g[1]))
		var f := Kit.col(3)
		for d in semua:
			if d.jenis != g[0]: continue
			var n := int(p.lihat.get(d.id, 0))
			f.add_child(Kit.pair(d.judul if n > 0 else "???", Db.t("%d kali") % n if n > 0 else petunjuk(d), Kit.INK if n > 0 else Kit.SOFT))
		add_child(f)


## Petunjuk singkat untuk adegan yang belum pernah terlihat.
static func petunjuk(d: Dictionary) -> String:
	var di: Array = d.get("di", [])
	var t := Db.t(DI[di[0]]) if di.size() == 1 else Db.t("di mana saja")
	var y: Dictionary = d.get("syarat", {})
	if y.has("jam"): t += ", " + "%s-%s" % [Fmt.clock(y.jam[0]), Fmt.clock(y.jam[1])]
	if d.has("sendiri"): t = Db.t("saat ia sendirian")
	elif y.has("saksi"): t += Db.t(", ramai orang")
	return t
