class_name HalKerja
extends Halaman
## Papan kerja sampingan: giliran yang sedang berjalan, lalu semua pekerjaan yang bisa diambil beserta syaratnya.

var tempat := ""                    ## hanya pekerjaan di tempat ini, kosong berarti semua


func _init(tempat_ := "") -> void:
	super()
	tempat = tempat_
	judul = Db.t("Kerja sampingan")
	tab = Db.t("Kerja")
	ikon = "kerja"


func isi() -> void:
	var kini := Tugas.dari(s, "kerja")
	if Tugas.ada(s):
		_berjalan()
	var l := Db.jobs.filter(func(d): return (tempat == "" or d.tempat == tempat) and d.id != kini)
	if tempat == "":
		var h := Kit.flow(5)
		add_child(h)
		h.add_child(Kit.tile(Db.t("Giliran kerja"), str(int(s.stat("kerja"))), "kerja"))
		h.add_child(Kit.tile(Db.t("Nilai terbaik"), str(int(s.stat("kerja_hebat"))), "bintang"))
		h.add_child(Kit.tile(Db.t("Profesi dicoba"), "%d/%d" % [s.kerja.keys().filter(func(k): return int(s.kerja[k].n) > 0).size(), Db.jobs.size()], "helm"))
	# yang bisa dikerjakan sekarang di atas, yang masih terkunci di bawah
	var urut := {}
	for d in l:
		urut[d.id] = 0 if Kerja.tutup(s, d.id) == "" else (1 if Kerja.syarat(s, d.id) == "" else 2)
	for k in 3:
		var bagian := l.filter(func(d): return urut[d.id] == k)
		if bagian.is_empty():
			continue
		if tempat == "":
			add_child(Kit.head([Db.t("Bisa sekarang"), Db.t("Lain waktu"), Db.t("Belum terbuka")][k]))
		bagian.sort_custom(func(a, b): return _jauh(a) < _jauh(b))
		for d in bagian:
			add_child(kartu(d, k))


func _jauh(d: Dictionary) -> float:
	return Tempat.titik(d.tempat).distance_squared_to(s.player_pos)


## Yang sedang dikerjakan: giliran kerja, bagian di acara, atau bantuan untuk sekolah.
func _berjalan() -> void:
	var c := Kit.card("kartu_pilih")
	add_child(c)
	var v := Kit.col(2)
	c.add_child(v)
	var h := Kit.row()
	v.add_child(h)
	h.add_child(Kit.icon(s.tugas.ikon))
	h.add_child(Kit.strong((Db.t("Sedang bekerja: %s") if Tugas.dari(s, "kerja") != "" else Db.t("Sedang dikerjakan: %s")) % s.tugas.judul, 13, Kit.INK, true))
	h.add_child(Kit.button(Db.t("Berhenti"), _berhenti, "Merah"))
	for l in Tugas.papan(s):
		var r := Kit.row(5)
		r.add_child(Kit.icon("cek" if l[1] else "seru", 0.55))
		r.add_child(Kit.label(l[0], 12, Kit.SOFT if l[1] else Kit.INK, true))
		v.add_child(r)


func _berhenti() -> void:
	var id := Tugas.dari(s, "kerja")
	ui.confirm(Db.t("Berhenti bekerja sekarang? Giliran hari ini hangus tanpa upah, dan %s akan kecewa.") % Db.orang(Kerja.def(id).bos).nama if id != "" else Db.t("Tinggalkan yang sedang dikerjakan? Kamu bisa mulai lagi dari awal selama waktunya belum lewat."), Db.t("Berhenti"), func():
		Tugas.batal(sim)
		ulang())


func kartu(d: Dictionary, urut: int) -> Control:
	var why := Kerja.tutup(s, d.id)
	var c := Kit.card("kartu" if urut < 2 else "kartu_mati")
	var v := Kit.col(2)
	c.add_child(v)
	var h := Kit.row(7)
	v.add_child(h)
	h.add_child(Kit.icon(d.ikon))
	var t := Kit.col(0)
	h.add_child(t)
	t.add_child(Kit.strong(d.nama, 13, Kit.INK, true))
	var di := Tempat.nama(d.tempat)
	t.add_child(Kit.label("%s, %s. %s" % [di.left(1).to_upper() + di.substr(1), Db.orang(d.bos).nama, jam(d)], 11, Kit.SOFT, true))
	var kanan := VBoxContainer.new()
	kanan.add_theme_constant_override("separation", -1)
	h.add_child(kanan)
	var up := Kit.strong(Fmt.rp(Kerja.upah(s, d.id)), 13, Kit.GREEN)
	up.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kanan.add_child(up)
	var ti := Kit.label(Db.t(Kerja.TINGKAT[Kerja.tingkat(s, d.id)].nama), 11, Kit.SOFT)
	ti.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kanan.add_child(ti)
	if tempat != "":
		v.add_child(Kit.label(d.teks, 12, Kit.INK, true))
	var ket := Kit.label(why if why != "" else Db.t("Energi %d. Upah penuh kalau hasilnya rapi.") % int(d.energi), 11, Kit.RED if why != "" and urut < 2 else Kit.SOFT, true)
	var b := Kit.row(6)
	v.add_child(b)
	b.add_child(ket)
	if urut < 2:
		if not Kerja.dekat(s, d.id):
			b.add_child(Kit.button(Db.t("Tandai"), _tandai.bind(d), "Krem", "seru"))
		elif why == "":
			b.add_child(Kit.button(Db.t("Mulai kerja"), mulai.bind(d.id), "Emas", "cek"))
	return c


static func jam(d: Dictionary) -> String:
	var t := "%s-%s" % [Fmt.clock(d.jam[0]), Fmt.clock(d.jam[1])]
	return t if not d.has("hari") else t + ", " + (Db.t("Senin sampai Jumat") if d.hari.size() == 5 else Db.t("Senin sampai Sabtu"))


func _tandai(d: Dictionary) -> void:
	s.penanda = d.tempat
	puas(Db.t("Tempat kerja ditandai di peta"), "seru")
	ulang()


func mulai(id: String) -> void:
	var why := Kerja.mulai(sim, id)
	if why != "":
		coba(why, "")
		return
	Sfx.play("misi", 0.7)
	while ui.busy():
		ui.closed(ui.stack[-1])
