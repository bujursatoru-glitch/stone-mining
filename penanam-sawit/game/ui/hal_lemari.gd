class_name HalLemari
extends Halaman
## Lemari: memilih setelan, warna baju, aksesori, dan gaya dengan peraga yang bergerak. Yang belum dipakai hanya dicoba di peraga;
## baru berlaku sesudah tombolnya ditekan. Di toko baju halaman yang sama menjual isinya.

const BAGIAN := [["setelan", "baju"], ["warna", "skin"], ["aksesori", "kacamata"], ["tokoh", "bintang"], ["gaya", "tawa"]]

var bagian := "setelan"
var coba_ := ""                   ## setelan yang sedang dicoba di peraga
var _peraga: Peraga
var _arah := 0
var _nama: LineEdit


func _init(b := "setelan") -> void:
	super()
	bagian = b
	judul = Db.t("Lemari")
	tab = Db.t("Lemari")
	ikon = "lemari"


func isi() -> void:
	Art.muat("pratinjau")
	var x := Setelan.isi(s)
	if coba_ == "": coba_ = x.pakai
	if not tree_exiting.is_connected(_beres): tree_exiting.connect(_beres)
	var h := Kit.row(8)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(h)
	h.add_child(_panggung(x))
	var v := Kit.col(5)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(v)
	var t := Kit.flow(3)
	v.add_child(t)
	for b in BAGIAN:
		var k := Kit.button(_nama_bagian(b[0]), _pilih_bagian.bind(b[0]), "Emas" if bagian == b[0] else "Krem", b[1])
		k.add_theme_font_size_override("font_size", 12)
		k.icon = Art.tex("ikon_k/" + b[1])
		k.add_theme_constant_override("h_separation", 3)
		t.add_child(k)
	match bagian:
		"setelan": _daftar(v, Setelan.semua().filter(func(d): return not d.has("tokoh")))
		"warna": _warna(v)
		"aksesori": _aksesori(v, x)
		"tokoh": _tokoh(v)
		"gaya": _gaya(v)


func _beres() -> void:
	Art.sisakan(Setelan.kini(s))


static func _nama_bagian(b: String) -> String:
	return {"setelan": Db.t("Setelan"), "warna": Db.t("Warna"), "aksesori": Db.t("Aksesori"), "tokoh": Db.t("Presiden"), "gaya": Db.t("Gaya")}[b]


func _pilih_bagian(b: String) -> void:
	bagian = b
	coba_ = Setelan.kini(s)
	ulang()


# ---------------------------------------------------------------- panggung
func _panggung(x: Dictionary) -> Control:
	var c := Kit.card("kartu", 6)
	c.size_flags_vertical = SIZE_SHRINK_BEGIN
	c.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var v := Kit.col(4)
	c.add_child(v)
	_peraga = Peraga.new(coba_, s.warna, x.aks, 134.0)
	_peraga.arah = _arah
	v.add_child(_peraga)
	var p := Kit.row(4)
	p.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(p)
	p.add_child(Kit.button("<", _putar.bind(-1), "Krem"))
	p.add_child(Kit.button(Db.t("Peragakan"), _peragakan, "Krem"))
	p.add_child(Kit.button(">", _putar.bind(1), "Krem"))
	var d := Setelan.def(coba_)
	var n := Kit.strong(d.nama, 13, Kit.GREEN, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.custom_minimum_size.x = 132
	v.add_child(n)
	if coba_ != x.pakai:
		var punya := Setelan.punya(s, coba_)
		var b := Kit.button(Db.t("Pakai") if punya else (Db.t("Terkunci") if d.has("tokoh") else Fmt.rp(int(d.harga))), _pakai, "Hijau" if punya else "Emas", "cek" if punya else ("kunci" if d.has("tokoh") else "koin"), "x" if not punya and (d.has("tokoh") or s.money < int(d.harga)) else "")
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		v.add_child(b)
	else:
		var l := Kit.label(Db.t("Sedang dipakai"), 11, Kit.SOFT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	return c


func _putar(n: int) -> void:
	_peraga.putar(n)
	_arah = _peraga.arah


func _peragakan() -> void:
	var d := Setelan.def(coba_)
	if d.has("gaya"): _peraga.peragakan(d.gaya.anim, d.gaya.detik)
	else: _peraga.peragakan(["lambai", "jalan", "joget", "tawa"][int(Time.get_ticks_msec() / 700.0) % 4])


func _coba(id: String) -> void:
	coba_ = id
	ulang()


func _pakai() -> void:
	var baru := not Setelan.punya(s, coba_)
	var why := Setelan.beli(s, coba_)
	coba(why, Db.t("%s dibeli dan dipakai") % Setelan.def(coba_).nama if baru else Db.t("%s dipakai") % Setelan.def(coba_).nama, "baju", "ambil")
	if why == "": _terapkan()


func _terapkan() -> void:
	sim.after()
	if ui.world != null: ui.world.player.pakai_skin()
	if ui.hud != null: ui.hud.wajah()


# ---------------------------------------------------------------- isi tiap bagian
func _daftar(v: Control, l: Array) -> void:
	v.add_child(Kit.label(Setelan.def(coba_).teks, 12, Kit.SOFT, true))
	var g := Kit.flow(5)
	v.add_child(g)
	for d in l: g.add_child(_kartu(d))


func _kartu(d: Dictionary) -> Button:
	var punya := Setelan.punya(s, d.id)
	var b := Kit.button("", _coba.bind(d.id), "KartuPilih" if coba_ == d.id else "Kartu")
	b.custom_minimum_size = Vector2(76, 84)
	b.tooltip_text = d.nama
	var k := Kit.col(1)
	k.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 4)
	k.alignment = BoxContainer.ALIGNMENT_CENTER
	k.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(k)
	var m := muka(d.id, "potret", 48)
	m.size_flags_horizontal = SIZE_SHRINK_CENTER
	if not punya: m.modulate = Color(1, 1, 1, 0.5) if d.has("tokoh") else Color(1, 1, 1, 0.82)
	k.add_child(m)
	var t := Kit.label(Db.t("Dipakai") if Setelan.kini(s) == d.id else (Db.t("Punya") if punya else (Db.t("Terkunci") if d.has("tokoh") else Fmt.rp_short(int(d.harga)))), 10, Kit.GREEN if punya else Kit.SOFT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.add_child(t)
	return b


## Wajah dari lembar pratinjau yang kecil.
static func muka(id: String, raut := "potret", px := 48) -> TextureRect:
	var r := Kit.picture("lemari/%s/%s" % [id, raut])
	var t := AtlasTexture.new()
	t.atlas = Art.sheet("lemari/%s/%s" % [id, raut])
	t.region = Rect2(Art.rect("lemari/%s/%s" % [id, raut]).position + Vector2(48 - px / 2, clampf(44 - px / 2, 0, 96 - px)), Vector2(px, px))
	r.texture = t
	r.custom_minimum_size = Vector2(px, px)
	return r


func _warna(v: Control) -> void:
	if not Setelan.def(Setelan.kini(s)).get("kain", false):
		v.add_child(Kit.label(Db.t("Setelan ini warnanya tetap. Yang bisa diganti warnanya: Caping Warisan, Kerudung Kebun, dan Santai Akhir Pekan."), 12, Kit.SOFT, true))
		return
	var g := Kit.flow(5)
	v.add_child(g)
	for i in Layanan.WARNA.size():
		var punya: bool = s.lemari.has(i)
		var b := Kit.button("", _pilih_warna.bind(i), "KartuPilih" if s.warna == i else "Kartu", "", "x" if not punya and s.money < Layanan.HARGA_BAJU else "")
		b.custom_minimum_size = Vector2(76, 70)
		b.tooltip_text = Db.t(Layanan.WARNA[i])
		var k := Kit.col(1)
		k.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 4)
		k.alignment = BoxContainer.ALIGNMENT_CENTER
		k.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(k)
		var ic := Kit.icon("baju")
		ic.material = Pemain.kain(i, true)
		ic.size_flags_horizontal = SIZE_SHRINK_CENTER
		k.add_child(ic)
		var t := Kit.label(Db.t("Dipakai") if s.warna == i else (Db.t("Punya") if punya else Fmt.rp_short(Layanan.HARGA_BAJU)), 10, Kit.GREEN if punya else Kit.SOFT)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k.add_child(t)
		g.add_child(b)
	v.add_child(Kit.label(Db.t("Sekarang: %s.") % Db.t(Layanan.WARNA[s.warna]), 12, Kit.SOFT, true))


func _pilih_warna(i: int) -> void:
	if s.warna == i:
		return
	coba(Layanan.ganti_baju(sim, i), Db.t(Layanan.WARNA[i]), "baju", "ambil")
	if ui.world != null: ui.world.player.pakai_baju()


func _aksesori(v: Control, x: Dictionary) -> void:
	for d in Db.skin.aksesori:
		var on := Setelan.dipakai(s, d.id)
		var punya: bool = x.aks_punya.has(d.id)
		v.add_child(Kit.item(Kit.icon(d.ikon), d.nama, d.teks, [Kit.button(Db.t("Lepas") if on else (Db.t("Pasang") if punya else Fmt.rp(int(d.harga))), _pasang.bind(d.id), "Krem" if on else ("Hijau" if punya else "Emas"), "", "x" if not punya and s.money < int(d.harga) else "")], "kartu_pilih" if on else "kartu"))


func _pasang(id: String) -> void:
	var lepas := Setelan.dipakai(s, id)
	var why := Setelan.pasang(s, id)
	coba(why, "" if lepas else Db.t("%s dipasang") % Setelan.aks(id).nama, Setelan.aks(id).ikon, "ambil")
	if why == "": _terapkan()


func _tokoh(v: Control) -> void:
	var l := Setelan.semua().filter(func(d): return d.has("tokoh"))
	var g := Kit.flow(5)
	v.add_child(g)
	for d in l: g.add_child(_kartu(d))
	var d := Setelan.def(coba_)
	if d.has("tokoh"):
		v.add_child(Kit.strong(d.tokoh, 12, Kit.INK, true))
		v.add_child(Kit.label(Db.t("Yang dikenal: %s") % d.dikenal, 12, Kit.INK, true))
		v.add_child(Kit.label(d.teks, 12, Kit.SOFT, true))
	else:
		v.add_child(Kit.label(Db.t("Beri nama petanimu seperti nama seorang presiden, lalu setelannya terbuka sesudah kamu setujui."), 12, Kit.INK, true))
	var r := Kit.row(5)
	v.add_child(r)
	_nama = LineEdit.new()
	_nama.text = s.player_name
	_nama.max_length = 20
	_nama.custom_minimum_size = Vector2(150, 32)
	_nama.size_flags_horizontal = SIZE_EXPAND_FILL
	_nama.text_submitted.connect(func(_t): _ganti_nama())
	r.add_child(_nama)
	r.add_child(Kit.button(Db.t("Ganti nama"), _ganti_nama, "Hijau", "dokumen"))
	v.add_child(Kit.label(Db.skin.catatan, 11, Kit.SOFT, true))


func _ganti_nama() -> void:
	ui.tutup_ketik()
	var why := Setelan.ganti_nama(s, _nama.text)
	coba(why, Db.t("Mulai sekarang kamu dipanggil %s") % s.player_name, "dokumen", "stempel")
	if why == "":
		sim.after()
		HalTawaran.tawarkan(ui, _sesudah_tawaran)


func _sesudah_tawaran() -> void:
	coba_ = Setelan.kini(s)
	if is_inside_tree(): ulang()


func _gaya(v: Control) -> void:
	v.add_child(Kit.label(Db.t("Pilih gaya, lalu lihat siapa yang menanggapi. Tekan foto wajahmu di layar untuk kembali ke sini."), 12, Kit.SOFT, true))
	var g := Kit.flow(5)
	v.add_child(g)
	for d in Setelan.daftar_gaya(s):
		var b := Kit.button(d.nama, _bergaya.bind(d.id), "Emas" if d.id == "khas" else "Krem", d.ikon)
		b.custom_minimum_size = Vector2(134, 34)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		g.add_child(b)


func _bergaya(id: String) -> void:
	if ui.world == null:
		return
	while ui.busy(): ui.closed(ui.stack[-1])
	var why := ui.world.raga.gaya(id)
	if why != "": ui.toast(why, "seru")
