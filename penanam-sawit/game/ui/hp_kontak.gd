class_name HpKontak
extends Halaman
## Kontak: nomor yang tersimpan, keadaan orangnya sekarang, dan panggilan telepon. Ada juga nomor layanan.

var hp: Ponsel
var orang := ""                    ## yang sedang dilihat
var telepon := false               ## sedang tersambung
var kata := ""                     ## yang terakhir diucapkan lawan bicara
var ajakan: Array = []             ## usulan janji bertemu yang sedang dipilih
var _tanya := {}


func _init() -> void:
	super()
	judul = Db.t("Kontak")
	ikon = "kontak"


func mundur() -> bool:
	if telepon:
		_tutup()
	elif orang != "":
		orang = ""
	else:
		return false
	ulang()
	return true


func lihat(id: String) -> void:
	orang = id
	telepon = false
	ulang()


func isi() -> void:
	if telepon: _panggilan()
	elif orang != "": _rinci()
	else: _daftar()


func _daftar() -> void:
	add_child(Kit.head(Db.t("Layanan")))
	var k := Kejadian.di_dekat(s, s.player_pos)
	var lapor: bool = not k.is_empty() and not Kejadian.umum(k) and not k.has("usai")
	add_child(Kit.item(Kit.icon("lapor"), Db.t("Nomor darurat"), Db.t("Ada kejadian di dekatmu yang belum dilaporkan: %s.") % Kejadian.nama(k) if lapor else Db.t("Polisi 110, pemadam 113, ambulans 118. Tidak ada yang perlu dilaporkan di dekatmu."), [Kit.button(Db.t("Lapor"), _lapor.bind(k), "Merah", "", "" if lapor else "x")], "kartu_pilih" if lapor else "kartu"))
	var v := _mogok()
	add_child(Kit.item(Kit.icon("kit_servis"), Db.t("Bengkel Andi"), Db.t("%s mogok. Andi bisa datang membawa alat.") % Db.get_def("vehicle", v).nama if v != "" else Db.t("Kendaraanmu tidak ada yang mogok."), [Kit.button(Db.t("Panggil"), func(): ui.window([HalMogok.new(v)], 0, Vector2(430, 210)), "Emas", "", "" if v != "" else "x")]))
	add_child(Kit.item(Kit.icon("kendaraan"), Db.t("Ojek desa"), Db.t("Pilih tujuannya di Peta, ongkosnya tampil sebelum berangkat."), [Kit.button(Db.t("Peta"), func(): hp.buka("peta"), "Krem")]))
	add_child(Kit.head(Db.t("Nomor tersimpan")))
	var l: Array = Hp.siap(s).k.duplicate()
	l.sort_custom(func(a, b): return Hp.nama(a) < Hp.nama(b))
	for id in l:
		var st := Hp.status(s, id)
		var n := Hp.belum_dibaca(s, id)
		var kanan := []
		if n > 0: kanan.append(Ponsel.Lencana.new(n))
		kanan.append(Kit.button("", lihat.bind(id), "Hijau", "telepon"))
		add_child(Kit.item(Kit.framed(Db.rupa(id), Sapaan.raut(s, id), 32), Hp.nama(id), st[1], kanan, "kartu" if st[0] else "kartu_mati"))
	add_child(Kit.label(Db.t("Nomor baru didapat dengan memintanya langsung saat mengobrol. Makin akrab, makin mudah."), 11, Kit.SOFT, true))


func _mogok() -> String:
	for id in s.vehicles:
		if s.vehicles[id].get("mogok", false): return id
	return ""


func _lapor(k: Dictionary) -> void:
	ui.world.gawat.telepon(k)
	Sfx.play("betul", 0.7)
	ulang()


func _rinci() -> void:
	var d := Db.orang(orang)
	var st := Hp.status(s, orang)
	var h := Kit.row(8)
	add_child(h)
	h.add_child(Kit.framed(Db.rupa(orang), Sapaan.raut(s, orang), 64))
	var v := Kit.col(1)
	h.add_child(v)
	v.add_child(Kit.title(d.nama, 16, Kit.GREEN))
	v.add_child(Kit.label(NpcLogic.jabatan(d), 11, Kit.SOFT, true))
	v.add_child(Kit.label(Hp.nomor(orang), 11, Kit.INK))
	v.add_child(Kit.strong(st[1], 11, Kit.GREEN if st[0] else Kit.RED, true))
	var b := Kit.flow(5)
	add_child(b)
	b.add_child(Kit.button(Db.t("Telepon"), _panggil, "Hijau", "telepon"))
	b.add_child(Kit.button(Db.t("Pesan"), func():
		var id := orang
		hp.buka("pesan")
		hp.halaman().lihat(id), "Krem", "pesan"))
	add_child(Kit.pair(Db.t("Kedekatan"), NpcLogic.bond_name(Hubungan.teman(s, orang))))
	add_child(Kit.pair(Db.t("Kepercayaan"), Hubungan.sebut_percaya(Hubungan.percaya(s, orang))))
	for x in Hp.janji(s, "temu", orang) + Hp.janji(s, "bawa", orang) + Hp.janji(s, "acara", orang):
		add_child(Kit.item(Kit.icon("kalender"), Db.t("Ada janji"), Hp.janji_teks(s, x), [], "kartu_pilih"))
	add_child(Kit.button(Db.t("Hapus nomor"), func(): ui.confirm(Db.t("Hapus nomor %s? Kamu bisa memintanya lagi lain kali.") % d.nama, Db.t("Hapus"), func():
		s.hp.k.erase(orang)
		orang = ""
		ulang()), "Merah", "tutup"))


# ---------------------------------------------------------------- panggilan
func _panggil() -> void:
	var st := Hp.status(s, orang)
	Sfx.play("bel", 0.6)
	if not st[0]:
		puas(Db.t("%s tidak mengangkat. %s.") % [Hp.nama(orang), st[1]], "telepon")
		return
	telepon = true
	_tanya = {}
	ajakan = []
	kata = Hp.sapaan(s, orang)
	ulang()


func _tutup() -> void:
	telepon = false
	Sfx.play("klik", 0.6)


func _panggilan() -> void:
	var nama := Hp.nama(orang)
	var h := Kit.row(8)
	add_child(h)
	h.add_child(Kit.framed(Db.rupa(orang), Sapaan.raut(s, orang), 64))
	var v := Kit.col(1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Kit.title(nama, 16, Kit.GREEN))
	v.add_child(Kit.label(Db.t("Tersambung"), 11, Kit.SOFT))
	var c := Kit.card("kartu_pilih", 8)
	add_child(c)
	c.add_child(Kit.label(kata, 12, Kit.INK, true))
	if not ajakan.is_empty():
		add_child(Kit.strong(Db.t("Bertemu di mana?"), 12))
		for u in ajakan.slice(0, 4):
			add_child(_tombol("%s, %s %s" % [Tempat.nama(u[0]), HalAgenda.nama_hari(s, u[1]).to_lower(), Fmt.clock(u[2])], _ajak.bind(u), "jabat"))
		add_child(_tombol(Db.t("Tidak jadi"), func(): ajakan = []; ulang(), "tutup"))
		return
	if not _tanya.has("kabar"): add_child(_tombol(Db.t("Apa kabar?"), _kabar, "bicara"))
	if not _tanya.has("mana"): add_child(_tombol(Db.t("Kamu di mana sekarang?"), _di_mana, "peta"))
	if not _tanya.has("gosip"): add_child(_tombol(Db.t("Ada berita apa?"), _gosip, "gosip"))
	if Batin.bisa_dihibur(s, orang): add_child(_tombol(Db.t("Kenapa? Cerita saja, saya dengarkan."), _hibur, "hati"))
	if not _tanya.has("ajak"): add_child(_tombol(Db.t("Kita bertemu, yuk."), _usul, "jabat"))
	var t := Kit.button(Db.t("Tutup telepon"), func(): _tutup(); ulang(), "Merah", "telepon")
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(t)


func _tombol(teks: String, cb: Callable, ico: String) -> Button:
	var b := Kit.button(teks, cb, "Krem", ico)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _kabar() -> void:
	_tanya["kabar"] = true
	kata = Hp.obrol(sim, orang)
	ulang()


func _di_mana() -> void:
	_tanya["mana"] = true
	var n: Warga = ui.world.penduduk.per_id.get(orang)
	kata = Db.t("Di rumah.") if n == null or n.inside and n.di == n.rumah else Db.t("Di %s. %s.") % [n.nama_tempat(), Batin.alasan(s, orang)]
	if n != null:
		s.penanda = "orang:" + orang
		puas(Db.t("%s ditandai di peta") % Hp.nama(orang), "peta")
	ulang()


func _gosip() -> void:
	_tanya["gosip"] = true
	var l := Sosial.terbaru(s).filter(func(x): return x.t.has(orang) and not x.a.has("@" + orang) and not x.t.has(Sosial.PEMAIN))
	if l.is_empty():
		kata = Db.t("Belum ada yang baru. Desa lagi tenang, atau saya yang kurang jalan-jalan.")
	else:
		l[0].t.append(Sosial.PEMAIN)
		kata = Batin.cerita(s, orang, l[0])
	ulang()


func _hibur() -> void:
	Batin.hibur(s, orang)
	Sfx.play("hati")
	kata = Db.batin.terima_hibur[s.day % Db.batin.terima_hibur.size()]
	sim.after()
	ulang()


func _usul() -> void:
	ajakan = Hp.usul_temu(s, orang)
	if ajakan.is_empty():
		_tanya["ajak"] = true
		kata = Db.hp.temu.penuh
	ulang()


func _ajak(u: Array) -> void:
	_tanya["ajak"] = true
	ajakan = []
	var r := Hp.ajak(sim, orang, u)
	kata = r.teks
	Sfx.play("hati" if r.ok else "tolak", 0.7)
	if r.ok: puas(Db.t("Janji masuk kalender"), "kalender")
	ulang()
