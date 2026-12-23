class_name HalDex
extends Halaman
## SAWITDEX: album mutasi dengan peluang yang ditampilkan apa adanya, ditambah kombinasi bernama.

const LANGKA := {"Common": "8a7f6a", "Uncommon": "5f9a4a", "Rare": "c2932a", "Epic": "8a5fc0", "Legendary": "3a88bd", "Mythical": "cf7a2a", "Divine": "c75b93", "Secret": "4d5bb0", "Ultimate": "a03f30"}

var pick := "normal"
var contoh: Sim                    ## dipakai saat dibuka dari layar judul


func _init() -> void:
	super()
	judul = "SAWITDEX"
	tab = Db.t("Mutasi")
	ikon = "dex"


func isi() -> void:
	if s == null:
		sim = contoh
		s = contoh.s
	var h := Kit.row(8)
	add_child(h)
	h.add_child(Kit.strong(Db.t("Ditemukan %d dari %d jenis") % [s.dex.size(), Db.muts.size()], 12, Kit.INK, true))
	h.add_child(Kit.bar(s.dex.size(), Db.muts.size(), "ungu", 110))
	var side: BoxContainer = Kit.col(6) if Kit.sempit else Kit.row(8)
	add_child(side)
	var g := GridContainer.new()
	g.columns = 4 if Kit.sempit else 3
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 4)
	side.add_child(g)
	for m in Db.muts:
		g.add_child(_slot(m))
	side.add_child(_detail(Db.get_def("mut", pick)))
	_pairs()
	_found()
	add_child(Kit.label(Db.t("Mutasi adalah unsur fantasi permainan, bukan keterangan ilmiah tentang kelapa sawit. Harga = harga dasar × semua pengali mutasi, paling tinggi %s. Peluangnya berlaku setiap siklus buah dan tidak bisa dibeli dengan uang sungguhan.") % Fmt.times(Db.bal.mutasi.batas_pengali), 11, Kit.SOFT, true))


func _slot(m: Dictionary) -> Button:
	var known: bool = s.dex.has(m.id)
	var b := Kit.button("", _show.bind(m.id), "KartuPilih" if m.id == pick else "Kartu")
	b.custom_minimum_size = Vector2(60, 60)
	b.tooltip_text = m.nama if known else Db.t("Belum ditemukan")
	var t := Kit.icon("tbs_" + m.id, 2.0)
	t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	t.offset_bottom = -8
	t.modulate = Color.WHITE if known else Color(0.1, 0.09, 0.08, 0.8)
	b.add_child(t)
	var line := ColorRect.new()
	line.color = Color(LANGKA[m.rarity]) if known else Color("a48d66")
	line.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	line.offset_left = 6
	line.offset_right = -6
	line.offset_top = -9
	line.offset_bottom = -5
	line.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(line)
	return b


func _detail(m: Dictionary) -> Control:
	var known: bool = s.dex.has(m.id)
	var c := Kit.card("kartu", 8)
	c.custom_minimum_size.x = 200
	var v := Kit.col(3)
	c.add_child(v)
	var h := Kit.row(10)
	v.add_child(h)
	var pic := Kit.picture("sawit/produktif/%s/2" % m.id, 1.0)
	if not known:
		pic.modulate = Color(0.08, 0.1, 0.09, 0.85)
	h.add_child(pic)
	var w := Kit.col(2)
	h.add_child(w)
	w.add_child(Kit.title(m.nama if known else "???", 20, Color(m.warna).darkened(0.4) if known else Kit.SOFT))
	var r := Kit.row(5)
	w.add_child(r)
	var dot := ColorRect.new()
	dot.color = Color(LANGKA[m.rarity])
	dot.custom_minimum_size = Vector2(9, 9)
	dot.size_flags_vertical = SIZE_SHRINK_CENTER
	r.add_child(dot)
	r.add_child(Kit.strong(m.rarity, 11, Kit.SOFT))
	r.add_child(Kit.spacer())
	r.add_child(Kit.strong(Fmt.times(m.kali), 16, Kit.GOLD))
	w.add_child(Kit.label(m.teks if known else Db.t("Belum pernah kamu panen."), 12, Kit.INK, true))
	if m.id != "normal":
		if known and m.get("khas", "") != "":
			v.add_child(_fact("bintang", m.khas))
		var now := Mutation.chance(m, null, WeatherLogic.env(s))
		v.add_child(_fact("periksa", Db.t("Syarat: %s.") % m.syarat))
		v.add_child(_fact("statistik", Db.t("Peluang dasar %s, saat ini %s per siklus buah") % [Fmt.pct(m.peluang), Fmt.pct(now)], Kit.GREEN if now > m.peluang else Kit.INK))
	if known:
		var d: Dictionary = s.dex[m.id]
		v.add_child(Kit.label(Db.t("Pertama ditemukan hari ke-%d. Dipanen %s kali, total %s.") % [int(d.hari), Fmt.num(d.n), Fmt.kg(d.kg)], 11, Kit.SOFT, true))
	return c


func _fact(ico: String, text: String, color := Kit.INK) -> Control:
	var h := Kit.row(5)
	h.add_child(Kit.icon(ico, 0.7))
	h.add_child(Kit.label(text, 11, color, true))
	return h


## Pasangan bernama. Yang belum ditemukan hanya menampilkan bayangan kedua bahannya.
func _pairs() -> void:
	var have := {}
	for k in s.combos:
		for p in Mutation.pairs(Array((k as String).split("+"))):
			have[p.id] = true
	add_child(Kit.head(Db.t("Kombinasi bernama (%d dari %d)") % [have.size(), Db.pairs.size()]))
	add_child(Kit.label(Db.t("Satu pohon bisa membawa sampai tiga mutasi. Pengalinya dikalikan, dan pasangan tertentu mendapat bonus tambahan."), 11, Kit.SOFT, true))
	var f := Kit.flow(5)
	add_child(f)
	for p in Db.pairs:
		var known := have.has(p.id)
		var c := Kit.card("kartu" if known else "kartu_mati", 6)
		c.custom_minimum_size.x = 208
		var h := Kit.row(4)
		c.add_child(h)
		for m in p.isi:
			var t := Kit.icon("tbs_" + m)
			if not s.dex.has(m): t.modulate = Color(0.1, 0.09, 0.08, 0.8)
			h.add_child(t)
		var v := Kit.col(0)
		h.add_child(v)
		v.add_child(Kit.strong(p.nama if known else "???", 12, Kit.INK, true))
		v.add_child(Kit.label(p.teks if known else Db.t("Panen pohon yang membawa keduanya sekaligus."), 10, Kit.SOFT, true))
		h.add_child(Kit.strong("+%d%%" % int(round((p.kali - 1.0) * 100.0)), 12, Kit.GOLD))
		f.add_child(c)


func _found() -> void:
	if s.combos.is_empty():
		return
	add_child(Kit.head(Db.t("Kombinasi yang pernah dipanen (%d)") % s.combos.size()))
	for k in s.combos:
		var ids: Array = Array((k as String).split("+"))
		add_child(Kit.item(Kit.icon("tbs_" + Mutation.top(ids)), Mutation.label(ids), Db.t("Hari ke-%d") % int(s.combos[k]), [Kit.strong(Fmt.times(Mutation.multiplier(ids)), 13, Kit.GOLD)]))


func _show(id: String) -> void:
	pick = id
	ulang()
