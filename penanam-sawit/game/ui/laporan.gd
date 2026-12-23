class_name HalLaporan
extends Halaman
## Laporan pagi setelah tidur.

var rep := {}
var before := 0


func _init(r: Dictionary, money_before: int) -> void:
	super()
	rep = r
	before = money_before
	judul = "Selamat pagi"
	ikon = "w_cerah"


func isi() -> void:
	judul = "Hari ke-%d, %s" % [s.day, s.date_text()]
	ikon = Db.weather.jenis[s.weather].ikon
	if rep.get("pingsan", false):
		add_child(Kit.label("Kamu kelelahan dan tertidur di kebun. Pak Tani mengantarmu pulang. Energi hanya pulih separuh.", 13, Kit.RED, true))
	add_child(Kit.item(Kit.icon(ikon), "Hari ini %s" % (Db.weather.jenis[s.weather].nama as String).to_lower(), "Besok %s." % (Db.weather.jenis[s.weather_next].nama as String).to_lower()))
	if int(rep.get("matang", 0)) > 0:
		add_child(Kit.item(Kit.icon("tbs_normal"), "%d pohon matang menunggu" % int(rep.matang), "Tandan yang lewat matang tiga hari mulai turun mutunya."))
	var idx := Economy.price_index(s)
	add_child(Kit.item(Kit.icon("naik" if idx >= 1.0 else "turun"), "Harga TBS %s/kg" % Fmt.rp(Db.bal.pasar.harga_dasar * idx), "Hari pasar: semua harga naik 8%." if s.day % int(Db.bal.pasar.hari_pasar) == 0 else "Rincian alasannya ada di menu Pasar."))
	for k in rep.get("kabar", []):
		add_child(Kit.item(Kit.icon("seru"), k, ""))
	var w: Dictionary = rep.get("pekerja", {})
	if int(w.get("gaji", 0)) > 0 or int(w.get("panen", 0)) > 0:
		add_child(Kit.item(Kit.icon("pekerja"), "Pekerja merawat %d pohon dan memanen %d" % [int(w.rawat), int(w.panen)], "%s masuk gudang, terjual %s, gaji %s.%s" % [Fmt.kg(w.panen_kg), Fmt.rp(w.jual), Fmt.rp(w.gaji), " %s berhenti karena gajinya tertunggak." % w.keluar if w.keluar != "" else ""]))
	var b: Dictionary = rep.get("bangunan", {})
	if float(b.get("olah", 0)) > 0.0:
		add_child(Kit.item(Kit.icon("cpo"), "Pabrik mini mengolah %s" % Fmt.kg(b.olah), "Hasil %s CPO dan %s inti sawit." % [Fmt.kg(b.cpo), Fmt.kg(b.kernel)]))
	for m in b.get("mogok", []):
		add_child(Kit.item(Kit.icon("seru"), "%s mogok" % m, "Rawat dari lahannya atau lewat menu Usaha."))
	var d := s.money - before
	if d != 0:
		add_child(Kit.strong("Kas semalam %s%s" % ["+" if d > 0 else "", Fmt.rp(d)], 12, Kit.GREEN if d > 0 else Kit.RED, true))
	add_child(Kit.button("Mulai hari", func(): ui.stack[-1].close(), "Emas", "cek"))
