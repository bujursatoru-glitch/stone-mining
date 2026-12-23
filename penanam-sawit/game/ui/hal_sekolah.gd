class_name HalSekolah
extends HalTempat
## Sekolah fiksi. Tiga lembar: kegiatan hari ini, bantuan yang diminta, dan persahabatan dengan warga sekolahnya.

const BUKU := [1, 5]

var bagian := ""


func _init(sekolah: String, b: String) -> void:
	super(sekolah)
	bagian = b
	judul = Sekolah.def(sekolah).nama
	tab = {"hari": Db.t("Hari ini"), "bantu": Db.t("Bantu"), "sahabat": Db.t("Sahabat")}[b]
	ikon = {"hari": "sekolah", "bantu": "jabat", "sahabat": "medali"}[b]


func isi() -> void:
	Sekolah.siapkan(s)
	call("_" + bagian)


# ---------------------------------------------------------------- hari ini
func _hari() -> void:
	var d := Sekolah.def(id)
	var kini := Sekolah.kegiatan(s, id)
	var h := Kit.row(8)
	add_child(h)
	h.add_child(_wajah(d.kepsek, 48))
	var v := Kit.col(1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Kit.label(d.teks, 12, Kit.INK, true))
	v.add_child(Kit.label(Db.t("%d murid. Kepala sekolah: %s.") % [int(d.murid), Db.orang(d.kepsek).nama], 11, Kit.SOFT, true))
	add_child(Kit.item(Kit.icon(kini[1]), kini[0], Db.t("Sekarang pukul %s.") % Fmt.clock(s.hour), [], "kartu_pilih"))
	var l := Sekolah.jadwal(s, id)
	if not l.is_empty():
		add_child(Kit.head(Db.t("Jadwal %s") % s.weekday_name()))
		var g := GridContainer.new()
		g.columns = 1 if Kit.sempit else 2
		g.add_theme_constant_override("h_separation", 14)
		g.add_theme_constant_override("v_separation", 3)
		add_child(g)
		for e in l:
			var on: bool = s.hour >= e[0] and s.hour < e[1]
			var r := Kit.row(6)
			r.size_flags_horizontal = SIZE_EXPAND_FILL
			g.add_child(r)
			r.add_child(Kit.icon(e[3], 0.7))
			var jam_ := Kit.label("%s-%s" % [Fmt.clock(e[0]), Fmt.clock(e[1])], 11, Kit.SOFT)
			jam_.custom_minimum_size.x = 76
			r.add_child(jam_)
			r.add_child(Kit.strong(e[2], 12, Kit.GREEN, true) if on else Kit.label(e[2], 12, Kit.INK if s.hour < e[1] else Kit.SOFT, true))
	_makan_siang()
	for a in Acara.hari_ini(s):
		var c := Acara.def(a)
		if Acara.pusat(c).distance_to(Tempat.titik(d.lapangan)) < 700.0:
			add_child(HalAgenda.baris(self, s.day, c))
	var orang := []
	for t in [id, id + "_kelas", id + "_kelas2", id + "_guru"]:
		if ui.world != null:
			orang.append_array(ui.world.di_dalam(t))
	_daftar_orang(orang)
	add_child(Kit.label(Db.sekolah.catatan, 10, Kit.SOFT, true))


## Makan siang dari Dapur MBG dan komentar murid tentang rasanya.
func _makan_siang() -> void:
	if not Mbg.masak(s.day):
		return
	var m := Mbg.menu(s.day)
	add_child(Kit.head(Db.t("Makan siang dari Dapur MBG")))
	if not id in Mbg.tujuan(s):
		add_child(Kit.label(Db.t("Vannya belum bisa menyeberang. Setelah jembatan selesai, sekolah ini ikut diantar."), 12, Kit.INK, true))
		return
	add_child(Kit.item(Kit.icon("ompreng"), m.nama, Mbg.status(s, id), [Kit.bar(Mbg.puas(s, id), 100, "hijau", 60)]))
	var murid: Array = Db.folk.orang.filter(func(o): return NpcLogic.gaya(o) == "murid_" + id)
	if not murid.is_empty():
		var o: Dictionary = murid[(s.day * 3 + s.seed_value) % murid.size()]
		var r := Kit.row(6)
		add_child(r)
		r.add_child(_wajah(o.id, 36))
		r.add_child(Kit.label("%s: \"%s\"" % [o.nama, Mbg.suara(s, id)], 12, Kit.INK, true))


func _wajah(orang: String, px: int) -> Control:
	var rupa: String = Db.orang(orang).get("sprite", orang)
	return Kit.framed(rupa, "biasa", px) if Art.has("potret/%s/biasa" % rupa) else Kit.icon("sekolah")


# ---------------------------------------------------------------- bantuan
func _bantu() -> void:
	var d := Sekolah.def(id)
	if s.weekday() == 5:
		var e: Dictionary = d.ekskul
		var why := Sekolah.bisa(s, id, "ekskul")
		add_child(Kit.label(Db.t("Hari Sabtu tidak ada pelajaran, tetapi lapangannya ramai."), 12, Kit.INK, true))
		add_child(Kit.item(Kit.icon("bola"), e.nama, "%s %s" % [e.teks, _jam(e)], [_tombol("ekskul", why)], "kartu" if why == "" else "kartu_mati"))
	elif s.weekday() == 6:
		add_child(Kit.item(Kit.icon("rumah"), Db.t("Hari Minggu libur"), Db.t("Permintaan bantuan ditempel lagi Senin pagi."), [], "kartu_mati"))
	else:
		add_child(Kit.label(Db.t("Tiga hal yang bisa kamu bantu hari ini. Besok daftarnya berganti."), 12, Kit.INK, true))
		for u in Sekolah.minta(s, id):
			var why := Sekolah.bisa(s, id, u.id)
			var c := Kit.item(_wajah(u.dari, 36), u.nama, "%s %s" % [u.teks, _jam(u)], [_tombol(u.id, why)], "kartu" if why == "" else "kartu_mati")
			add_child(c)
	_kerja()


func _jam(u: Dictionary) -> String:
	return Db.t("Pukul %s sampai %s.") % [Fmt.clock(u.jam[0]), Fmt.clock(u.jam[1])]


func _tombol(u: String, why: String) -> Control:
	if Sekolah.sudah(s, id, u):
		return Kit.strong(Db.t("Sudah dibantu"), 12, Kit.GREEN)
	return Kit.button(Db.t("Bantu"), _mulai.bind(u), "Emas", "cek", why)


func _mulai(u: String) -> void:
	var why := Sekolah.mulai(sim, id, u)
	if why != "":
		coba(why, "")
		return
	Sfx.play("misi", 0.7)
	while ui.busy():
		ui.closed(ui.stack[-1])


# ---------------------------------------------------------------- sahabat sekolah
func _sahabat() -> void:
	var n := Sekolah.dekat(s, id)
	var h := Kit.row(8)
	add_child(h)
	h.add_child(Kit.icon("teman"))
	var v := Kit.col(2)
	h.add_child(v)
	v.add_child(Kit.strong(Db.t("Kedekatan dengan sekolah %d dari 100") % int(n), 12, Kit.INK, true))
	v.add_child(Kit.bar(n, 100, "hijau", 200, 10))
	for i in Db.sekolah.tahap.size():
		var t: Dictionary = Db.sekolah.tahap[i]
		var sampai := n >= float(t.n)
		var r := Kit.row(6)
		add_child(r)
		r.add_child(Kit.icon("cek" if sampai else t.ikon, 0.7))
		r.add_child(Kit.label(t.teks, 12, Kit.GREEN if sampai else Kit.INK, true))
		r.add_child(Kit.label(str(int(t.n)), 11, Kit.SOFT))
	add_child(Kit.head(Db.t("Sumbang buku")))
	var ada := Sekolah.buku(s, id)
	var punya := int(s.bag.count("buku"))
	var tombol := []
	for k in BUKU:
		tombol.append(Kit.button(Db.t("Beri %d") % k, func(): coba(Sekolah.sumbang(sim, id, k), Db.t("Bukunya langsung direbut dibaca"), "buku", "hati"), "Emas" if k == 1 else "Krem", "", "x" if punya < k else ""))
	add_child(Kit.item(Kit.icon("buku"), Db.t("Buku darimu: %d") % ada, Db.t("Di tasmu ada %d.") % punya if punya > 0 else Db.t("Bu Romlah di pasar dan toko buku di kota menjualnya."), tombol))
	for t in Db.sekolah.buku:
		var r := Kit.row(6)
		add_child(r)
		r.add_child(Kit.icon("cek" if ada >= int(t.n) else t.ikon, 0.7))
		r.add_child(Kit.label(t.teks, 12, Kit.GREEN if ada >= int(t.n) else Kit.INK, true))
		r.add_child(Kit.label("%d/%d" % [mini(ada, int(t.n)), int(t.n)], 11, Kit.SOFT))
