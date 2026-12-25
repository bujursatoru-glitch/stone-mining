class_name HalKalender
extends Halaman
## Kalender bulan berjalan, musim, sungai, bahaya api, dan jam buka tempat-tempat penting.

const TEMPAT := ["toko", "lapak", "pembibitan", "bengkel", "balai", "warung", "kopdes", "puskesmas", "los_desa", "dapur_mbg", "kantor_riski", "pabrik", "bank", "swalayan", "pelelangan", "kantor_bian", "graha_iky", "showroom"]
const WARNA := {"hujan": Color("4f86a8"), "peralihan": Color("8a9a5b"), "kemarau": Color("d39a3a")}


func _init() -> void:
	super()
	judul = Db.t("Kalender")
	ikon = "kalender"


func isi() -> void:
	add_child(Kit.item(Kit.icon(WeatherLogic.ikon(s)), "%s, %s" % [s.long_date(), Fmt.clock(s.hour)], Db.t("Hari ini %s. Besok %s.") % [(Db.weather.jenis[s.weather].nama as String).to_lower(), (Db.weather.jenis[s.weather_next].nama as String).to_lower()]))
	_bulan()
	var l := Acara.mendatang(s, 7).filter(func(e): return e[0] > s.day or s.hour < e[1].jam[1])
	if not l.is_empty():
		add_child(Kit.head(Db.t("Kegiatan terdekat")))
		for e in l.slice(0, 5):
			var a: Dictionary = (e[1] as Dictionary).duplicate()
			a["nama"] = "%s: %s" % [HalAgenda.nama_hari(s, e[0]), a.nama]
			add_child(HalAgenda.baris(self, e[0], a))
	add_child(Kit.head(Musim.nama(s)))
	add_child(Kit.label(Musim.teks(s), 12, Kit.INK, true))
	_pita_musim()
	_ukur("air", Db.t("Sungai Sotek"), s.sungai, "biru" if s.sungai < 0.85 else "merah", Musim.sungai_nama(s))
	_ukur("w_kemarau", Db.t("Kekeringan lahan"), s.gersang, "kuning" if s.gersang < 0.7 else "merah", "%d%%" % int(s.gersang * 100.0))
	var api := Musim.bahaya_api(s)
	_ukur("pemadam", Db.t("Bahaya kebakaran"), (api + 1) / 4.0, ["hijau", "kuning", "merah", "merah"][api], Musim.bahaya_nama(api))
	add_child(Kit.head(Db.t("Badanmu")))
	_ukur("tidur", Istirahat.utang_teks(s), s.utang / 3.0, "ungu", Db.t("%d jam terjaga") % int(s.jaga))
	add_child(Kit.head(Db.t("Jam buka")))
	var g := GridContainer.new()
	g.columns = 1 if Kit.sempit else 2
	g.add_theme_constant_override("h_separation", 12)
	add_child(g)
	for e in jam_buka(s):
		var h := Kit.row(5)
		h.size_flags_horizontal = SIZE_EXPAND_FILL
		g.add_child(h)
		var on: bool = e[2]
		var nm := Kit.label(e[0], 12, Kit.INK)
		nm.clip_text = true
		nm.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(nm)
		h.add_child(Kit.label(e[1], 11, Kit.SOFT))
		h.add_child(Kit.strong(Db.t("Buka") if on else Db.t("Tutup"), 11, Kit.GREEN if on else Kit.RED))


## [nama, jam, sedang buka]
static func jam_buka(st: GameState) -> Array:
	return TEMPAT.map(func(id): return [Tempat.nama(id), Tempat.jam_teks(id, st), Tempat.buka(st, id)])


func _bulan() -> void:
	var g := GridContainer.new()
	g.columns = 5 if Kit.sempit else 10
	g.add_theme_constant_override("h_separation", 3)
	g.add_theme_constant_override("v_separation", 3)
	add_child(g)
	var first := s.day - s.date() + 1
	var acara := {}
	for e in Db.events:
		if e.has("tanggal") and int(e.tanggal[1]) - 1 == s.month():
			acara[int(e.tanggal[0])] = e.nama
	acara[int(Db.bal.waktu.hari_purnama)] = acara.get(int(Db.bal.waktu.hari_purnama), Db.t("Purnama"))
	var ramai := {}                                      # kegiatan warga hanya diberi tanda, daftarnya ada di bawah
	for i in int(Db.bal.waktu.hari_per_bulan):
		if Acara.pada(s, first + i).any(func(a): return not a.get("rutin", false)):
			ramai[i + 1] = true
	if int(s.tax.tagihan) > 0 and int(s.tax.tenggat) >= first and int(s.tax.tenggat) < first + 10:
		acara[int(s.tax.tenggat) - first + 1] = Db.t("Tenggat pajak")
	for i in int(Db.bal.waktu.hari_per_bulan):
		var d := first + i
		var kini := d == s.day
		var c := Kit.card("kartu_pilih" if kini else "kartu", 3)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		c.custom_minimum_size = Vector2(38, 44)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -3)
		c.add_child(v)
		var nama := Kit.label(Db.t(["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"][(d - 1) % 7]).left(3), 9, Kit.RED if (d - 1) % 7 == 6 else Kit.SOFT)
		nama.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nama)
		var n := Kit.strong(str(i + 1), 14, Kit.INK if d >= s.day else Kit.SOFT)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		var t := HBoxContainer.new()
		t.add_theme_constant_override("separation", 2)
		t.size_flags_horizontal = SIZE_SHRINK_CENTER
		t.custom_minimum_size = Vector2(6, 3)
		v.add_child(t)
		for w in [[acara, Kit.GOLD], [ramai, Kit.GREEN]]:
			if w[0].has(i + 1):
				var r := ColorRect.new()
				r.custom_minimum_size = Vector2(6, 3)
				r.color = w[1]
				t.add_child(r)
		g.add_child(c)
	var tanda := []
	var urut := acara.keys()
	urut.sort()
	for i in urut:
		tanda.append("%d: %s" % [i, acara[i]])
	add_child(Kit.label(", ".join(tanda), 11, Kit.SOFT, true))


## Dua belas bulan berjajar menurut musimnya, bulan ini ditandai.
func _pita_musim() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	add_child(h)
	for i in 12:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		v.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(v)
		var r := ColorRect.new()
		r.color = WARNA[Musim.PER_BULAN[i]] if i != s.month() else (WARNA[Musim.PER_BULAN[i]] as Color).lightened(0.35)
		r.custom_minimum_size = Vector2(0, 10 if i == s.month() else 6)
		r.size_flags_vertical = SIZE_SHRINK_END
		v.add_child(r)
		var l := Kit.label((Db.weather.bulan[i] as String).left(3), 9, Kit.INK if i == s.month() else Kit.SOFT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		v.add_child(l)


func _ukur(ic: String, nama: String, v: float, warna: String, nilai: String) -> void:
	var h := Kit.row(7)
	add_child(h)
	h.add_child(Kit.icon(ic, 0.7))
	var n := Kit.label(nama, 12, Kit.INK, true)
	n.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(n)
	h.add_child(Kit.bar(v, 1.0, warna, 46 if Kit.sempit else 90, 9))
	var l := Kit.strong(nilai, 11, Kit.INK)
	l.custom_minimum_size.x = 74
	h.add_child(l)
