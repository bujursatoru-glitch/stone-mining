class_name HalPohon
extends Halaman
## Buku catatan satu pohon: rupa, umur, kebutuhan, riwayat perawatan, dan riwayat panen.

const RAWAT := {"tanam": ["subur", "Ditanam"], "sabit": ["sabit", "Piringan dibersihkan"], "siram": ["gembor", "Disiram"], "semprot": ["semprot", "Hama ditangani"], "pupuk": ["pupuk", "Dipupuk"], "panen": ["egrek", "Dipanen"], "remaja": ["remaja", "Diremajakan"], "pekerja": ["pekerja", "Dirawat pekerja"], "curi": ["seru", "Tandannya dicuri"]}

var key := ""


func _init(k: String) -> void:
	super()
	key = k
	judul = Db.t("Pohon")
	ikon = "periksa"


func isi() -> void:
	var p: Palm = s.palms.get(key)
	if p == null:
		return
	judul = Db.t("Pohon nomor %d") % p.unique_id
	var h: BoxContainer = Kit.col(6) if Kit.sempit else Kit.row(10)
	add_child(h)
	h.add_child(_view(p))
	var v := Kit.col(3)
	h.add_child(v)
	v.add_child(Kit.title(Db.bal.tumbuh.nama[p.growth_stage], 17, Kit.GREEN))
	v.add_child(Kit.label("%s%s" % [Db.get_def("seed", p.seed_type).nama, Db.t(", hasil peremajaan") if p.heritage else ""], 11, Kit.SOFT, true))
	v.add_child(_fact("karier", Db.t("Umur %s") % umur(p.years())))
	v.add_child(_fact("statistik", Db.t("Produktivitas %d%%") % int(p.productivity * 100) + (Db.t(", dipanen %d kali") % p.harvest_count if p.harvest_count > 0 else "")))
	if p.elder:
		v.add_child(_fact("bintang", Db.t("Pohon sesepuh: hasilnya 10% lebih banyak selamanya.")))
	if p.bears():
		v.add_child(_bar("tbs_normal", Db.t("Buah"), p.fruit * 100, Db.t("matang") if p.is_ripe() else Db.t("%s jam lagi") % Fmt.num(Growth.jam_buah(p)), "kuning"))
		if not p.mutation_ids.is_empty():
			v.add_child(Kit.strong(Db.t("%s, nilai %s") % [Mutation.label(p.mutation_ids), Fmt.times(Mutation.multiplier(p.mutation_ids))], 13, Kit.GOLD, true))
	elif p.growth_stage != Palm.TUA:
		var n := Growth.stage_progress(p) * 100
		v.add_child(_bar("naik", Db.t("Tumbuh"), n, "%d%%, %s" % [int(n), Db.t("%s jam lagi") % Fmt.num(Growth.jam_tahap(p, Growth.laju(p, _env(p))))], "kuning"))
		v.add_child(Kit.label(Db.t("Berikutnya: %s") % Db.bal.tumbuh.nama[Palm.BIBIT if p.growth_stage == Palm.PEREMAJAAN else p.growth_stage + 1], 11, Kit.SOFT))
	var note := Kit.card("kartu_pilih", 6)
	var nh := Kit.row(6)
	note.add_child(nh)
	nh.add_child(Kit.icon("tanya" if advice(p) != Db.t("Pohon ini terawat.") else "cek", 0.7))
	nh.add_child(Kit.strong(advice(p), 12, Kit.INK, true))
	add_child(note)
	if not p.is_ripe() and advice(p) == Db.t("Pohon ini terawat."):
		for e in Dunia.selagi(s).slice(0, 1):
			add_child(Kit.item(Kit.icon(e[0]), Db.t("Selagi menunggu: %s") % e[1], e[2], [Kit.button(Db.t("Tandai"), _tandai.bind(e[1], e[3]), "Emas", "peta")]))
	add_child(Kit.head(Db.t("Keadaan")))
	var g := GridContainer.new()
	g.columns = 1 if Kit.sempit else 2
	g.add_theme_constant_override("h_separation", 14)
	g.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(g)
	g.add_child(_bar("hati", Db.t("Kesehatan"), p.health, "", Kit.bar_color(p.health)))
	g.add_child(_bar("air", Db.t("Air"), p.water, "", "biru"))
	g.add_child(_bar("pupuk", Db.t("Kesuburan"), p.fertility, "", Kit.bar_color(p.fertility)))
	g.add_child(_bar("gulma_i", Db.t("Gulma"), p.weeds, "", "merah" if p.weeds > 45 else "hijau"))
	var tanah := Tanah.mutu(s, p.parcel)
	g.add_child(_bar("tanah", Db.t("Tanah"), tanah, Tanah.sebut(tanah), Kit.bar_color(tanah)))
	if p.pests > 0.0:
		g.add_child(_bar("hama_i", Db.t("Hama"), p.pests, "", "merah"))
	if p.bears():
		g.add_child(_bar("timbang", Db.t("Mutu buah"), p.fruit_quality, Db.t("mutu ") + Mutation.grade(p.fruit_quality), Kit.bar_color(p.fruit_quality)))
	if p.growth_stage != Palm.TUA or p.bears():
		add_child(Kit.head(Db.t("Laju tumbuh %s") % Fmt.times(snappedf(Growth.laju(p, _env(p)), 0.01))))
		var fl := Kit.flow(4)
		add_child(fl)
		for f in Growth.faktor(p, _env(p)):
			var c := Kit.card("kartu", 4)
			c.size_flags_horizontal = SIZE_SHRINK_BEGIN
			var ch := Kit.row(4)
			c.add_child(ch)
			ch.add_child(Kit.icon(f[0], 0.7))
			ch.add_child(Kit.label("%s %s" % [f[1], Fmt.times(snappedf(f[2], 0.01))], 11, Kit.GREEN if f[2] > 1.005 else (Kit.RED if f[2] < 0.97 else Kit.INK)))
			fl.add_child(c)
	_care(p)
	if not p.harvest_history.is_empty():
		add_child(Kit.head(Db.t("Riwayat panen")))
		var c := Kit.card()
		add_child(c)
		var hv := Kit.col(1)
		c.add_child(hv)
		var hist: Array = p.harvest_history.slice(-5)
		hist.reverse()
		for e in hist:
			hv.add_child(Kit.pair(Db.t("Hari %d, mutu %s%s") % [int(e.d), e.q, ", " + Mutation.label(e.m) if not e.m.is_empty() else ""], Fmt.kg(e.kg)))


func _tandai(nama: String, q: Vector2) -> void:
	s.penanda = "@%d,%d" % [int(q.x), int(q.y)]
	ui.toast(Db.t("%s ditandai. Ikuti panah biru.") % nama, "peta")


func _env(p: Palm) -> Dictionary:
	return WeatherLogic.env(s).merged({"tanah": Tanah.laju(s, p.parcel)}, true)


## Umur tanaman dalam tahun dan bulan permainan.
static func umur(y: float) -> String:
	var th := int(y)
	var bl := int((y - th) * 12.0)
	if th == 0:
		return Db.t("%d bulan") % bl
	return Db.t("%d tahun") % th if bl == 0 else Db.t("%d tahun %d bulan") % [th, bl]


## Pohon di atas sepetak tanah, dengan langit di belakangnya.
func _view(p: Palm) -> Control:
	var f := PanelContainer.new()
	f.add_theme_stylebox_override("panel", Kit.box("bingkai", [4], [3]))
	f.size_flags_vertical = SIZE_SHRINK_BEGIN
	f.mouse_filter = MOUSE_FILTER_IGNORE
	var n := Art.palm_name(p)
	var r := Art.rect(n)
	var bg := Control.new()
	bg.custom_minimum_size = Vector2(maxf(120.0, r.size.x + 8.0), maxf(112.0, r.size.y + 10.0))
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	bg.clip_contents = true
	bg.draw.connect(func():
		var z := bg.size
		var line := z.y - 22.0
		bg.draw_rect(Rect2(0, 0, z.x, line), Color("a9cdd0"))
		bg.draw_rect(Rect2(0, line * 0.55, z.x, line * 0.45), Color("c3dccf"))
		for i in 12:
			bg.draw_rect(Rect2(i * z.x / 11.0 - 9, line - 12 - (i * 7) % 6, 18, 20), Color("6f9a72"))
		bg.draw_rect(Rect2(0, line, z.x, 22), Color("7a8f47"))
		var weed := Color("4f7d35")
		var bare := Color("9a6b3f")
		bg.draw_rect(Rect2(z.x * 0.5 - 34, line + 7, 68, 8), bare)
		bg.draw_rect(Rect2(z.x * 0.5 - 28, line + 5, 56, 12), bare)
		for i in int(p.weeds / 5.0):
			bg.draw_rect(Rect2(z.x * 0.5 - 32 + (i * 23) % 64, line + 4 + (i * 5) % 9, 2, 4), weed)
		var tex := Art.tex(n)
		var o := Art.offset(n)
		bg.draw_texture(tex, Vector2(z.x * 0.5 + o.x, line + 11.0 + o.y).round()))
	f.add_child(bg)
	return f


func _care(p: Palm) -> void:
	add_child(Kit.head(Db.t("Catatan perawatan")))
	if p.log.is_empty():
		add_child(Kit.label(Db.t("Belum ada catatan. Setiap kali kamu merawatnya, harinya tercatat di sini."), 11, Kit.SOFT, true))
		return
	var f := Kit.flow(4)
	add_child(f)
	var rows: Array = p.log.duplicate()
	rows.reverse()
	for line in rows:
		var e: Array = RAWAT.get((line as String).get_slice(" ", 1), ["cek", "Dirawat"])
		var c := Kit.card("kartu", 4)
		c.size_flags_horizontal = SIZE_SHRINK_BEGIN
		var h := Kit.row(4)
		c.add_child(h)
		h.add_child(Kit.icon(e[0], 0.7))
		h.add_child(Kit.label(Db.t("Hari %d: %s") % [int((line as String).get_slice(" ", 0)), Db.t(e[1]).to_lower()], 10, Kit.INK))
		f.add_child(c)


func _fact(ico: String, text: String) -> Control:
	var h := Kit.row(5)
	h.add_child(Kit.icon(ico, 0.7))
	h.add_child(Kit.label(text, 12, Kit.INK, true))
	return h


static func advice(p: Palm) -> String:
	if p.pests > 0.0: return Db.t("Ada hama. Semprot secepatnya.")
	if p.water < 45.0: return Db.t("Pohon ini haus.")
	if p.weeds > 45.0: return Db.t("Gulma mulai merebut makanannya.")
	if p.fertility < 45.0: return Db.t("Tanahnya butuh pupuk.")
	if p.growth_stage == Palm.TUA: return Db.t("Buahnya makin sedikit. Pakai cangkul untuk meremajakannya.")
	return Db.t("Pohon ini terawat.")


func _bar(ico: String, name_: String, v: float, note: String, color: String) -> Control:
	var h := Kit.row(5)
	h.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(Kit.icon(ico, 0.7))
	var l := Kit.label(name_, 12)
	l.custom_minimum_size.x = 66
	h.add_child(l)
	h.add_child(Kit.bar(v, 100, color, 84 if Kit.sempit else 96))
	h.add_child(Kit.label(note if note != "" else "%d%%" % int(v), 11, Kit.SOFT))
	return h
