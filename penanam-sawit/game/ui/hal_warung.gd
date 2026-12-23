class_name HalWarung
extends Halaman
## Warung Mak Ijah: makan di tempat dan dengar kabar.

const MENU := [["nasi_kuning", "Nasi kuning ikan haruan", 22000, 65, "nasi"], ["soto", "Soto Banjar", 18000, 50, "nasi"], ["gorengan", "Pisang goreng sepiring", 8000, 22, "pisang"], ["kopi_tubruk", "Kopi tubruk", 5000, 16, "kopi"]]


func _init() -> void:
	super()
	judul = Db.t("Warung Mak Ijah")
	ikon = "kopi"


func isi() -> void:
	for m in MENU:
		var full := s.energy >= s.max_energy() - 0.5
		add_child(Kit.item(Kit.icon(m[4]), Db.t(m[1]), Db.t("Dimakan di sini. Energi +%d.") % int(m[3]), [Kit.button(Fmt.rp(m[2]), _eat.bind(m), "Emas", "", "x" if full or s.money < int(m[2]) else "")]))
	add_child(Kit.head(Db.t("Kabar warung")))
	for t in kabar():
		add_child(Kit.label("• " + t, 12, Kit.INK, true))


func kabar() -> Array:
	var out := [Db.t("Kata sopir truk, besok %s.") % (Db.weather.jenis[s.weather_next].nama as String).to_lower()]
	var i := Economy.price_index(s)
	out.append(Db.t("Harga tandan sedang bagus. Joko sampai mentraktir kopi.") if i > 1.08 else (Db.t("Harga tandan lesu. Yang punya gudang memilih menunggu.") if i < 0.92 else Db.t("Harga tandan biasa-biasa saja minggu ini.")))
	if s.date() == int(Db.bal.waktu.hari_purnama) - 1:
		out.append(Db.t("Besok purnama. Rina pasti begadang di kebun."))
	for e in s.events:
		out.append(Db.get_def("event", e.id).teks)
	return out


func _eat(m: Array) -> void:
	coba(sim.eat_out(m[0], int(m[2]), float(m[3])), Db.t("%s, energi +%d") % [Db.t(m[1]), int(m[3])], m[4], "makan")
