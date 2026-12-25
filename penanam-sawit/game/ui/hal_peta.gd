class_name HalPeta
extends Halaman
## Peta besar: geser, perbesar, ketuk tempat untuk melihat jam bukanya, menandainya, atau naik ojek ke sana.

const STOPS := [["rumah", "Rumah", "rumah"], ["balai", "Balai Desa", "kantor"], ["lapak", "Lapak Pak Joko", "timbang"], ["pembibitan", "Pembibitan", "bibit_rakyat"], ["bengkel", "Bengkel Andi", "kunci"], ["toko", "Toko Bu Sari", "pasar"], ["kebun_barat", "Perkebunan", "kebun"], ["hutan", "Hutan Lindung", "pohon"],
	["kopdes", "Kopdes", "kopdes"], ["puskesmas", "Puskesmas", "kesehatan"], ["sd", "SDN 005 Penajam", "sekolah"], ["dapur_mbg", "Dapur MBG", "mbg"], ["pasar_baru", "Pasar Desa", "pasar"], ["lapangan_desa", "Lapangan Desa", "bintang"], ["masjid", "Masjid", "hati"], ["kantor_riski", "Kebun Riski", "usaha"], ["konservasi", "Pos Konservasi", "daun"], ["kolam", "Kolam ikan", "ikan"], ["halte_desa", "Halte Desa", "bus"],
	["kantor_kab", "Kantor Kabupaten", "kantor"], ["pasar_kab", "Pasar Kabupaten", "pasar"], ["pabrik", "Pabrik", "pabrik"], ["pelabuhan", "Pelabuhan", "cpo"], ["lahan_timur", "Lahan Timur", "kebun"], ["smp", "SMPN 7 Penajam", "sekolah"], ["sma", "SMAN 10 Penajam", "sekolah"], ["spbu", "SPBU", "bbm"], ["polisi", "Kantor Polisi", "polisi"], ["damkar", "Pemadam", "pemadam"], ["rumah_sakit", "Rumah Sakit", "kesehatan"],
	["swalayan", "Pasar Modern", "pasar"], ["terminal", "Terminal", "bus"], ["apartemen", "Apartemen", "apartemen"], ["losmen", "Losmen", "tidur"], ["bank", "Bank", "uang"], ["sasana", "Sasana Tinju", "tinju"], ["alun_alun", "Alun-alun", "bintang"], ["kantor_bian", "Bian Agro", "usaha"], ["kebun_bian", "Kebun Bian", "kebun"], ["tambang", "Tambang", "tambang"], ["pelelangan", "Pelelangan Ikan", "ikan"],
	["pantai", "Pantai Etam", "ombak"], ["mercusuar", "Mercusuar", "lampu"], ["showroom", "Etam Motor", "kendaraan"], ["graha_iky", "Graha Iky", "usaha"], ["vila_iky", "Vila Iky", "vila"], ["kantor_bayu", "Bayu Energi", "minyak"], ["ladang_minyak", "Ladang Minyak", "minyak"], ["pos_mangrove", "Wisata Bakau", "daun"], ["pondok_haqi", "Pondok Haqi", "rumah"]]

var peta: Peta
var pilih := ""
var _info: VBoxContainer


func _init() -> void:
	super()
	judul = Db.t("Peta")
	ikon = "peta"


func isi() -> void:
	var lebar := ui.root.size.x > ui.root.size.y
	var h := BoxContainer.new()
	h.vertical = not lebar or Kit.sempit
	h.add_theme_constant_override("separation", 7)
	add_child(h)
	var kiri := Kit.col(4)
	kiri.size_flags_horizontal = SIZE_EXPAND_FILL
	kiri.size_flags_stretch_ratio = 2.1
	h.add_child(kiri)
	var lama := peta
	peta = Peta.new(ui, false)
	peta.custom_minimum_size = Vector2(200, clampf(ui.root.size.y - 162.0, 140.0, 300.0) if lebar else 230.0)
	peta.size_flags_horizontal = SIZE_EXPAND_FILL
	peta.tanda = STOPS.map(func(e): return [e[0], e[1], e[2]])
	peta.pilih = pilih
	peta.pusat = Peta.ke_peta(ui.world.player.pos)
	peta.zum = 1
	if is_instance_valid(lama):
		peta.pusat = lama.pusat
		peta.zum = lama.zum
	peta.dipilih.connect(_pilih)
	kiri.add_child(peta)
	var alat := Kit.col(3)                                  # tombol menempel di sudut peta, selalu terlihat
	peta.add_child(alat)
	for e in [["+", Db.t("Perbesar"), func(): peta.perbesar(1)], ["-", Db.t("Perkecil"), func(): peta.perbesar(-1)], ["", Db.t("Posisiku"), func(): peta.pusat = Peta.ke_peta(ui.world.player.pos)]]:
		var b := Kit.button(e[0], e[2], "Krem", "petunjuk" if e[0] == "" else "")
		b.tooltip_text = e[1]
		b.custom_minimum_size = Vector2(28, 28)
		alat.add_child(b)
	alat.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 4)
	kiri.add_child(Kit.label(Db.t("Geser untuk melihat, ketuk tempat untuk memilih."), 10, Kit.SOFT))
	_info = Kit.col(4)
	_info.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(_info)
	_rinci()


func _rinci() -> void:
	for c in _info.get_children():
		_info.remove_child(c)
		c.queue_free()
	if pilih == "":
		_info.add_child(Kit.strong(Db.t("Pilih tempat"), 13, Kit.GREEN))
		var g := Kit.flow(3)
		_info.add_child(g)
		for st in STOPS:
			var b := Kit.button("", _pilih.bind(st[0]), "Krem", st[2])
			b.tooltip_text = Db.t(st[1])
			b.custom_minimum_size = Vector2(33, 30)
			g.add_child(b)
		_info.add_child(Kit.label(Db.t("Merah: kamu. Kuning: misi. Biru: tempat yang kamu tandai."), 10, Kit.SOFT, true))
		return
	var p := Tujuan.titik(ui.world, pilih)
	if p == Vector2.INF:                                    # kejadiannya sudah selesai selagi peta terbuka
		_pilih("")
		return
	var nama := _nama(pilih)
	_info.add_child(Kit.title(nama, 15, Kit.GREEN))
	var jauh := p.distance_to(ui.world.player.pos) / 12.0
	_info.add_child(Kit.label(Db.t("Jarak lurus %s m") % Fmt.num(int(jauh / 10.0) * 10), 11, Kit.SOFT))
	if not Tempat.def(pilih).is_empty():
		var why := Tempat.tutup(s, pilih)
		_info.add_child(Kit.label(Db.t("Buka %s") % Tempat.jam_teks(pilih, s), 11, Kit.SOFT, true))
		_info.add_child(Kit.strong(Db.t("Sedang buka") if why == "" else why, 11, Kit.GREEN if why == "" else Kit.RED, true))
	var bisa := Tempat.terjangkau(s, p)
	if pilih.begins_with("kejadian:"):
		_info.add_child(Kit.label(Kejadian.teks(Kejadian.ambil(s, pilih.substr(9))), 11, Kit.INK, true))
		_info.add_child(Kit.button(Db.t("Keadaan di sana"), func(): ui.window([HalKejadian.new(pilih.substr(9))], 0, Vector2(500, 300)), "Emas", "petunjuk"))
	_info.add_child(Kit.button(Db.t("Hapus tanda") if s.penanda == pilih else Db.t("Tandai"), _tandai, "Hijau", "peta"))
	if STOPS.any(func(e): return e[0] == pilih):
		var n := sim.ojek_harga(pilih)
		_info.add_child(Kit.button(Db.t("Ojek %s") % Fmt.rp_short(n), _go.bind(pilih, nama), "Emas", "kendaraan", "" if bisa and s.money >= n else "x"))
	if not bisa:
		_info.add_child(Kit.label(Db.t("Seberang sungai terbuka setelah jembatan diperbaiki."), 11, Kit.SOFT, true))
	_info.add_child(Kit.button(Db.t("Semua tempat"), _pilih.bind(""), "Krem"))


func _nama(id: String) -> String:
	for e in STOPS:
		if e[0] == id: return Db.t(e[1])
	if id.begins_with("orang:"): return Db.orang(id.substr(6)).nama
	if id.begins_with("kejadian:"): return Kejadian.nama(Kejadian.ambil(s, id.substr(9)))
	return Db.t("Titik pilihanmu") if id.begins_with("@") else Tempat.nama(id)


func _pilih(id: String) -> void:
	Sfx.play("klik", 0.5)
	pilih = id
	peta.pilih = id
	if id != "" and not id.begins_with("@"):
		var r := peta._lihat()
		var p := Tujuan.titik(ui.world, id)
		if p != Vector2.INF and not r.grow(-14).has_point(Peta.ke_peta(p)):
			peta.pusat = Peta.ke_peta(p)
	_rinci()


func _tandai() -> void:
	s.penanda = "" if s.penanda == pilih else pilih
	Sfx.play("klik")
	if s.penanda != "":
		puas(Db.t("%s ditandai. Ikuti panah biru.") % _nama(pilih), "seru")
	_rinci()


func _go(id: String, name_: String) -> void:
	if not sim.ojek(id):
		coba(Db.t("Uang belum cukup"), "")
		return
	Sfx.play("mesin")
	ui.world.pindah(s.player_pos)
	ui.stack[-1].close()
	ui.toast(Db.t("Sampai di %s") % name_, "peta")
