class_name HalStatistik
extends Halaman
## Perkembangan usaha 30 hari terakhir: kas, uang masuk dan keluar, panen, reputasi.

var _charts: Array = []
var _read: Label
var _rows: Array = []


func _init() -> void:
	super()
	judul = Db.t("Statistik")
	ikon = "statistik"


func isi() -> void:
	_charts = []
	_rows = s.harian.slice(-30)
	var f := Kit.flow(5)
	add_child(f)
	var week: Array = s.harian.slice(-7)
	var masuk := 0.0
	var keluar := 0.0
	var kg := 0.0
	for r in week:
		masuk += r.m
		keluar += r.k
		kg += r.p
	f.add_child(Kit.tile(Db.t("Kas"), Fmt.rp(s.money), "koin", Kit.GOLD))
	f.add_child(Kit.tile(Db.t("Laba 7 hari"), Fmt.rp_sign(int(masuk - keluar)), "naik" if masuk >= keluar else "turun", Kit.GREEN if masuk >= keluar else Kit.RED))
	f.add_child(Kit.tile(Db.t("Panen 7 hari"), Fmt.kg(kg), "tbs_normal"))
	if _rows.size() < 2:
		add_child(Kit.label(Db.t("Grafik muncul setelah dua malam. Angkanya dicatat setiap kali kamu tidur."), 12, Kit.SOFT, true))
		return
	_read = Kit.strong("", 11, Kit.INK, true)
	var c := Kit.card("kartu_pilih", 5)
	c.add_child(_read)
	add_child(c)
	var days: Array = _rows.map(func(r): return r.h)
	var g := GridContainer.new()
	g.columns = 1 if Kit.sempit else 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	g.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(g)
	g.add_child(_panel(Db.t("Uang harian"), Bagan.new(_col("m"), _col("k"), days, _short), true))
	g.add_child(_panel(Db.t("Kas"), Bagan.new(_col("u"), [], days, _short, true)))
	g.add_child(_panel(Db.t("Panen per hari"), Bagan.new(_col("p"), [], days, Fmt.kg)))
	g.add_child(_panel(Db.t("Reputasi"), Bagan.new(_col("r"), [], days, func(v): return "%d" % int(round(v)), true)))
	_choose(_rows.size() - 1)


func _col(k: String) -> Array:
	return _rows.map(func(r): return float(r.get(k, 0.0)))


func _panel(name_: String, b: Bagan, legend := false) -> Control:
	var c := Kit.card("kartu", 6)
	var v := Kit.col(1)
	c.add_child(v)
	var h := Kit.row(6)
	v.add_child(h)
	h.add_child(Kit.strong(name_, 11, Kit.INK, true))
	if legend:
		for e in [[Bagan.NAIK, Db.t("Uang masuk")], [Bagan.TURUN, Db.t("Uang keluar")]]:
			var sw := ColorRect.new()
			sw.color = e[0]
			sw.custom_minimum_size = Vector2(8, 8)
			sw.size_flags_vertical = SIZE_SHRINK_CENTER
			sw.mouse_filter = MOUSE_FILTER_IGNORE
			h.add_child(sw)
			h.add_child(Kit.label(e[1], 10, Kit.SOFT))
	v.add_child(b)
	b.dipilih.connect(_choose)
	_charts.append(b)
	return c


func _choose(i: int) -> void:
	for b in _charts:
		b.pilih(i)
	var r: Dictionary = _rows[i]
	_read.text = Db.t("Hari %d: masuk %s, keluar %s, kas %s, panen %s, reputasi %d") % [int(r.h), Fmt.rp(r.m), Fmt.rp(r.k), Fmt.rp(r.u), Fmt.kg(r.p), int(round(r.get("r", 0.0)))]


## Angka uang yang muat di lajur sumbu: 6,4 jt atau 442 rb.
static func _short(v: float) -> String:
	if absf(v) >= 1000000.0:
		return Fmt.dec(v / 1000000.0) + ("m" if Fmt.en else " jt")
	return "%d" % int(v) if absf(v) < 1000.0 else "%d%s" % [int(v / 1000.0), "k" if Fmt.en else " rb"]
