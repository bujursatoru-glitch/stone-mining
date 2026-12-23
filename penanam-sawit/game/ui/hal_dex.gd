class_name HalDex
extends Halaman
## SAWITDEX: katalog mutasi dengan peluang yang ditampilkan apa adanya.

var pick := "normal"
var contoh: Sim                    ## dipakai saat dibuka dari layar judul


func _init() -> void:
	super()
	judul = "SAWITDEX"
	ikon = "dex"


func isi() -> void:
	if s == null:
		sim = contoh
		s = contoh.s
	var h := Kit.row(8)
	add_child(h)
	h.add_child(Kit.strong(Db.t("Ditemukan %d dari %d jenis") % [s.dex.size(), Db.muts.size()], 12, Kit.INK, true))
	h.add_child(Kit.bar(s.dex.size(), Db.muts.size(), "ungu", 110))
	var g := Kit.flow(4)
	add_child(g)
	for m in Db.muts:
		var known: bool = s.dex.has(m.id)
		var b := Kit.button("", _show.bind(m.id), "KartuPilih" if m.id == pick else "Kartu")
		b.custom_minimum_size = Vector2(45, 46)
		b.tooltip_text = m.nama if known else Db.t("Belum ditemukan")
		var t := Kit.icon("tbs_" + m.id, 1.4)
		t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		t.modulate = Color.WHITE if known else Color(0.08, 0.1, 0.1, 0.75)
		b.add_child(t)
		g.add_child(b)
	_detail(Db.get_def("mut", pick))
	add_child(Kit.head(Db.t("Kombinasi yang pernah dipanen (%d)") % s.combos.size()))
	if s.combos.is_empty():
		add_child(Kit.label(Db.t("Satu pohon bisa membawa sampai tiga mutasi. Pengalinya dikalikan: Golden + Electric = 3 × 20 = 60 kali."), 12, Kit.SOFT, true))
	for k in s.combos:
		var ids: Array = Array(k.split("+"))
		add_child(Kit.item(Kit.icon("tbs_" + Mutation.top(ids)), Mutation.label(ids), Db.t("Hari ke-%d") % int(s.combos[k]), [Kit.strong(Fmt.times(Mutation.multiplier(ids)), 13, Kit.GOLD)]))
	add_child(Kit.label(Db.t("Batas pengali satu pohon %s. Peluang di atas berlaku untuk setiap siklus buah dan tidak bisa dibeli dengan uang sungguhan.") % Fmt.times(Db.bal.mutasi.batas_pengali), 11, Kit.SOFT, true))


func _detail(m: Dictionary) -> void:
	var known: bool = s.dex.has(m.id)
	var c := Kit.card()
	add_child(c)
	var h := Kit.row(10)
	c.add_child(h)
	var img := "sawit/produktif/%s/2" % m.id
	var pic := Kit.picture(img, 1.0)
	if not known:
		pic.modulate = Color(0.06, 0.1, 0.1, 0.8)
	h.add_child(pic)
	var v := Kit.col(2)
	h.add_child(v)
	var t := Kit.row(8)
	v.add_child(t)
	t.add_child(Kit.title(m.nama if known else "???", 18, Color(m.warna).darkened(0.35) if known else Kit.SOFT))
	var r := Kit.label(m.rarity, 11, Kit.SOFT)
	r.size_flags_vertical = SIZE_SHRINK_CENTER
	t.add_child(r)
	t.add_child(Kit.spacer())
	t.add_child(Kit.strong(Fmt.times(m.kali), 15, Kit.GOLD))
	v.add_child(Kit.label(m.teks if known else Db.t("Belum pernah kamu panen."), 12, Kit.INK, true))
	if m.id != "normal":
		var env := WeatherLogic.env(s)
		var now := Mutation.chance(m, null, env)
		v.add_child(Kit.label(Db.t("Syarat: %s.") % m.syarat, 12, Kit.INK, true))
		v.add_child(Kit.strong(Db.t("Peluang dasar %s, saat ini %s per siklus buah") % [Fmt.pct(m.peluang), Fmt.pct(now)], 12, Kit.GREEN if now > m.peluang else Kit.INK, true))
	if known:
		var d: Dictionary = s.dex[m.id]
		v.add_child(Kit.label(Db.t("Pertama ditemukan hari ke-%d. Dipanen %s kali, total %s.") % [int(d.hari), Fmt.num(d.n), Fmt.kg(d.kg)], 11, Kit.SOFT, true))


func _show(id: String) -> void:
	pick = id
	ulang()
