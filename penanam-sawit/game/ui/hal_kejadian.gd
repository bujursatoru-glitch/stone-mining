class_name HalKejadian
extends Halaman
## Satu kejadian yang sedang berlangsung: keadaannya sekarang, petugas yang datang, cara aman menyikapinya, dan bagian yang bisa dikerjakan pemain.

const SUMBANG := 50000

var id := ""


func _init(id_: String) -> void:
	super()
	id = id_
	var k := Kejadian.ambil(Game.sim.s, id)
	judul = Kejadian.nama(k)
	ikon = Kejadian.jenis(k).ikon


func isi() -> void:
	var k := Kejadian.ambil(s, id)
	kaki = []
	if k.is_empty() or k.has("usai"):
		add_child(Kit.item(Kit.icon("cek"), Db.t("Sudah selesai"), Db.t("Keadaan di sana sudah kembali normal.")))
		return
	var j := Kejadian.jenis(k)
	add_child(Kit.item(Kit.icon(j.ikon), j.tahap[k.tahap].nama, Kejadian.teks(k), [], "kartu_pilih" if Kejadian.gawat(k) else "kartu"))
	var sebab := Kejadian.penyebab(k)
	if not sebab.is_empty():
		add_child(Kit.item(Kit.icon("petunjuk"), Db.t("Penyebab: %s") % sebab[0], sebab[1] if sebab[1] != "" and not sebab[1] in Kejadian.teks(k) else ""))
	elif k.jenis in ["api", "laka"]:
		add_child(Kit.item(Kit.icon("tanya"), Db.t("Penyebab belum diketahui"), Db.t("Petugas memeriksanya sesudah api padam.") if k.jenis == "api" else Db.t("Saksi masih ditanyai.")))
	_kemajuan(k)
	_petugas(k)
	_bagian(k)
	add_child(Kit.head(Db.t("Supaya semua selamat")))
	for t in j.ingat + ([Kejadian.karena(k).ingat] if not sebab.is_empty() and k.jenis != "api" else []):
		var h := Kit.row(6)
		h.add_child(Kit.icon("cek", 0.7))
		h.add_child(Kit.label(t, 12, Kit.INK, true))
		add_child(h)
	if s.penanda != "kejadian:" + id and ui.world.player.pos.distance_to(Kejadian.pusat(k)) > 260.0:
		kaki.push_front([Db.t("Tandai"), _tandai, "Krem", "peta"])


## Batang pemulihan atau kerusakan, sesuai tahapnya.
func _kemajuan(k: Dictionary) -> void:
	if k.jenis == "api" and k.rusak >= 1.0:
		add_child(_batang(Db.t("Kerusakan"), k.rusak, 100.0, "merah", "%d%%" % int(k.rusak)))
	if k.has("total") and float(k.total) > 0.0:
		var p := clampf(1.0 - float(k.sisa) / float(k.total), 0.0, 1.0) * 100.0
		add_child(_batang(Db.t("Pemulihan"), p, 100.0, "hijau", "%d%%" % int(p)))


func _batang(nama: String, v: float, maks: float, warna: String, teks: String) -> Control:
	var h := Kit.row(7)
	var l := Kit.strong(nama, 11, Kit.SOFT)
	l.custom_minimum_size.x = 76
	h.add_child(l)
	var b := Kit.bar(v, maks, warna, 150, 9)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(b)
	var n := Kit.strong(teks, 11, Kit.INK)
	n.custom_minimum_size.x = 32
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(n)
	return h


func _petugas(k: Dictionary) -> void:
	var f := Kit.flow(5)
	if Kejadian.umum(k):
		f.add_child(Kit.tile(Db.t("Dilaporkan"), Fmt.clock(fmod(float(k.lapor), 24.0)), "lapor"))
	for u: String in k.tim:
		var e: Dictionary = k.tim[u]
		var ik := "pemadam" if u.begins_with("damkar") else ("ambulans" if u.begins_with("ambulans") else "polisi")
		f.add_child(Kit.tile(Db.t(Kejadian.NAMA_TIM[u]), {"siap": Db.t("Bersiap"), "jalan": Db.t("Tiba sekitar %s") % Fmt.clock(fmod(float(e.eta), 24.0)), "tiba": Db.t("Di lokasi"), "pulang": Db.t("Kembali ke pos")}[e.st], ik, Kit.GREEN if e.st == "tiba" else Kit.INK))
	if f.get_child_count() > 0:
		add_child(f)
	else:
		f.free()


func _bagian(k: Dictionary) -> void:
	if not Kejadian.umum(k):
		add_child(Kit.item(Kit.icon("lapor"), Db.t("Belum ada yang melapor"), Db.t("Laporan yang cepat membuat petugas datang lebih awal.")))
		kaki.append([Db.t("Lapor %s") % Kejadian.jenis(k).nomor, _lapor, "Merah", "lapor"])
		return
	if k.jenis == "api" and k.tahap == "api":
		add_child(Kit.head(Db.t("Bagianmu")))
		add_child(Kit.label(Db.t("Isi ember di drum air, lalu siram titik api dari luar. Ajak orang yang panik ke titik kumpul. Jangan masuk ke bangunan yang terbakar."), 12, Kit.INK, true))
		return
	if k.tahap == "pulih":
		kaki.append([Db.t("Sumbang %s") % Fmt.rp(SUMBANG), _sumbang, "Krem", "koin", "x" if s.money < SUMBANG else ""])
	var b := Kejadian.bantuan(k)
	if b.is_empty():
		return
	add_child(Kit.head(Db.t("Bagianmu")))
	add_child(Kit.label(b.judul, 12, Kit.INK, true))
	var why := Kejadian.bisa_bantu(s, k)
	add_child(Kit.label(why if why != "" else Db.t("Energi %d.") % int(b.energi), 11, Kit.SOFT, true))
	if why == "":
		kaki.append([Db.t("Bantu"), _bantu, "Emas", "cek"])


func _tandai() -> void:
	s.penanda = "kejadian:" + id
	puas(Db.t("%s ditandai. Ikuti panah biru.") % judul, "seru")
	ulang()


func _lapor() -> void:
	var k := Kejadian.ambil(s, id)
	if not k.is_empty():
		ui.world.gawat.telepon(k)
	ulang()


func _sumbang() -> void:
	coba(Kejadian.sumbang(sim, Kejadian.ambil(s, id), SUMBANG), Db.t("Terima kasih. Bahannya langsung dibelikan."), "hati", "koin")
	ulang()


func _bantu() -> void:
	var why := Kejadian.bantu(sim, Kejadian.ambil(s, id))
	if why != "":
		coba(why, "")
		return
	Sfx.play("misi", 0.7)
	while ui.busy():
		ui.closed(ui.stack[-1])
