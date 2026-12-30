class_name HalRumah
extends Halaman


func _init() -> void:
	super()
	judul = Db.t("Rumah")
	ikon = "rumah"


func isi() -> void:
	var why := Istirahat.tolak(s)
	var lama := fposmod(Istirahat.bangun(s) - s.hour, 24.0)
	add_child(Kit.item(Kit.icon("tidur"), Db.t("Tidur sampai pukul %s") % Fmt.clock(Istirahat.bangun(s)), why if why != "" else (Db.t("Energi pulih penuh, hari berganti, dan permainan tersimpan.") if lama >= Istirahat.BUTUH - 0.1 else Db.t("Tinggal %d jam tidur. Energi besok tidak akan penuh.") % int(lama)), [Kit.button(Db.t("Tidur"), _sleep, "Emas", "", "x" if why != "" else "")]))
	var siang := Istirahat.tolak_siang(s)
	add_child(Kit.item(Kit.icon("bantal" if Art.has("ikon/bantal") else "energi"), Db.t("Istirahat siang"), siang if siang != "" else Db.t("Satu setengah jam, energi +28. Hanya sekali sehari."), [Kit.button(Db.t("Rebahan"), _rehat, "Hijau", "", "x" if siang != "" else "")]))
	_lemari()
	var b := Badan.isi(s)
	add_child(Kit.item(Kit.icon("mandi"), Db.t("Air dan bilik mandi"), Db.t("Kenyang %d, air %d, badan bersih %d dari 100.") % [int(b.k), int(b.a), int(b.b)],
		[Kit.button(Db.t("Minum air putih"), _dunia.bind("minum_air"), "Krem", "", "x" if float(b.a) > 96.0 else ""), Kit.button(Db.t("Mandi"), _dunia.bind("mandi"), "Hijau", "", "x" if float(b.b) > 96.0 else "")]))
	if s.utang >= 0.5:
		add_child(Kit.label(Db.t("%s: energi terbanyakmu turun %d%%. Tidur 7 jam atau lebih untuk memulihkannya.") % [Istirahat.utang_teks(s), int(round(s.utang * 9.0))], 12, Kit.RED, true))
	var ripe := 0
	var dry := 0
	for p: Palm in s.palms.values():
		ripe += int(p.is_ripe())
		dry += int(p.water < 40.0)
	var note := []
	if ripe > 0: note.append(Db.t("%d pohon matang belum dipanen") % ripe)
	if dry > 0: note.append(Db.t("%d pohon haus") % dry)
	if s.bag.total_kg() > 0.0: note.append(Db.t("%s tandan masih di tas") % Fmt.kg(s.bag.total_kg()))
	if not note.is_empty():
		add_child(Kit.label(Db.t("Sebelum tidur: %s.") % ", ".join(note), 12, Kit.SOFT, true))
	add_child(Kit.label(Db.t("Besok: %s.") % (Db.weather.jenis[s.weather_next].nama as String).to_lower(), 12, Kit.SOFT, true))
	var u := HalUsaha.new()
	u.pasang_diam(ui)
	u.induk = self
	add_child(u.kartu("rumah"))
	add_child(Kit.item(Kit.icon("simpan"), Db.t("Simpan permainan"), Db.t("Slot %d. Permainan juga tersimpan sendiri setiap tidur, setiap 90 detik, dan saat ditutup.") % Game.slot, [Kit.button(Db.t("Simpan"), func(): coba(Game.save_now(), Db.t("Tersimpan di slot %d") % Game.slot, "simpan", "stempel"), "Krem")]))
	tree_exited.connect(func(): if is_instance_valid(u): u.queue_free(), CONNECT_ONE_SHOT)


## Baju: yang dipakai, yang bersih di lemari, yang kotor, dan yang masih di jemuran.
func _lemari() -> void:
	var x := Badan.isi(s)
	var jemur := 0
	for e in x.jemur: jemur += int(e.n)
	var di := 0
	for e in x.cuci: di += int(e.n)
	var t := [Db.t("%d bersih di lemari") % int(x.siap), Db.t("%d kotor") % int(x.kotor)]
	if jemur > 0: t.append(Db.t("%d di jemuran") % jemur)
	if di > 0: t.append(Db.t("%d di laundry") % di)
	var kanan := [Kit.button(Db.t("Ganti baju"), _ganti, "Hijau", "", "x" if int(x.siap) < 1 or float(x.j) > 92.0 else "")]
	if int(x.kotor) > 0:
		kanan.append(Kit.button(Db.t("Cuci sendiri"), _cuci, "Krem", "", "x" if s.energy < 12.0 else ""))
	add_child(Kit.item(Kit.icon("lemari"), Db.t("Baju yang dipakai %s") % (Db.t("bersih") if float(x.j) > 70.0 else (Db.t("mulai kotor") if float(x.j) > 35.0 else Db.t("penuh lumpur"))), ", ".join(t) + ".", kanan))


## Tutup jendela lalu lakukan geraknya di dunia.
func _dunia(apa: String) -> void:
	tutup()
	ui.world.raga.call(apa)


func _ganti() -> void:
	var why := Badan.ganti(s)
	coba(why, Db.t("Baju bersih, siap jalan. Yang kotor bisa dicuci sendiri atau dititip di laundry."), "baju", "ambil")
	if why == "":
		tutup()
		ui.world.raga.ganti_baju()


func _cuci() -> void:
	coba(Badan.cuci_sendiri(sim), Db.t("Cucian sudah dijemur. Kering besok pagi, kalau tidak hujan."), "cucian", "cipak")


func _sleep() -> void:
	ui.tidur.emit("rumah")


func _rehat() -> void:
	var r := Istirahat.siang(sim)
	coba(r.pesan if not r.ok else "", r.pesan, "tidur", "tidur")
	ui.world.refresh_all_palms()
