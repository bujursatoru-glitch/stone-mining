class_name HalMbg
extends HalTempat
## Dapur Makan Bergizi Sotek. Tiga lembar: dapur hari ini, bahan dari warga, dan kotak saran murid.

var bagian := ""


func _init(b: String) -> void:
	super("dapur_mbg")
	bagian = b
	judul = Db.t("Dapur MBG Sotek")
	tab = {"hari": Db.t("Hari ini"), "bahan": Db.t("Bahan"), "saran": Db.t("Kotak saran")}[b]
	ikon = {"hari": "mbg", "bahan": "sayur", "saran": "bicara"}[b]


func isi() -> void:
	Mbg.siapkan(s)
	call("_" + bagian)


# ---------------------------------------------------------------- hari ini
func _hari() -> void:
	var kini := Mbg.tahap(s)
	var masak := Mbg.masak(s.day)
	if masak:
		var f := HBoxContainer.new()
		f.add_theme_constant_override("separation", 4)
		add_child(f)
		for i in Db.mbg.tahap.size():
			var t: Dictionary = Db.mbg.tahap[i]
			var c := Kit.card("kartu_pilih" if i == kini else ("kartu" if i > kini and kini >= 0 or s.hour < t.jam[0] else "kartu_mati"), 4)
			c.size_flags_horizontal = SIZE_EXPAND_FILL
			var v := Kit.col(0)
			c.add_child(v)
			var ic := Kit.icon(t.ikon, 0.8)
			ic.size_flags_horizontal = SIZE_SHRINK_CENTER
			v.add_child(ic)
			for l: Label in [Kit.label(t.nama if not Kit.sempit else "", 10, Kit.INK), Kit.label(Fmt.clock(t.jam[0]), 10, Kit.SOFT)]:
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.clip_text = true
				v.add_child(l)
			f.add_child(c)
		add_child(Kit.label(Db.mbg.tahap[kini].teks if kini >= 0 else (Db.t("Kompornya belum dinyalakan. Tim pertama datang pukul 04.00.") if s.hour < 4.0 else Db.t("Dapur sudah dicuci. Besok mulai lagi pukul 04.00.")), 12, Kit.INK, true))
	else:
		add_child(Kit.item(Kit.icon("kunci"), Db.t("Dapur libur akhir pekan"), Db.t("Memasak lagi hari Senin. Bahan untuk hari itu sudah boleh diantar."), [], "kartu_mati"))
	var hari := s.day if masak else Mbg.berikut(s)
	_menu(hari)
	if masak:
		add_child(Kit.head(Db.t("Pengantaran, %d porsi") % Mbg.porsi(s)))
		for t in Mbg.tujuan(s):
			var h := Kit.row(6)
			add_child(h)
			h.add_child(Kit.icon("sekolah" if t in Mbg.SEKOLAH else ("kantor" if t == "balai" else "kesehatan"), 0.7))
			var nm := Kit.label(Sekolah.def(t).nama if t in Mbg.SEKOLAH else Tempat.nama(t), 12, Kit.INK, true)
			h.add_child(nm)
			h.add_child(Kit.label(Db.t("%d porsi") % int(Db.mbg.porsi[t]), 11, Kit.SOFT))
			var st := Kit.strong(Mbg.status(s, t), 11, Kit.GREEN if Mbg.jam_tiba(s, t) >= 0.0 else Kit.GOLD)
			st.custom_minimum_size.x = 112
			st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			h.add_child(st)
		if not s.flags.get("jembatan", false):
			add_child(Kit.label(Db.t("SMP dan SMA di seberang ikut diantar setelah jembatan selesai."), 11, Kit.SOFT, true))
	_kerja()
	_orang()
	add_child(Kit.label(Db.mbg.catatan, 10, Kit.SOFT, true))


func _menu(hari: int) -> void:
	var m := Mbg.menu(hari)
	add_child(Kit.head(Db.t("Menu hari ini") if hari == s.day else Db.t("Menu hari ke-%d") % hari))
	var c := Kit.card("kartu")
	add_child(c)
	var v := Kit.col(3)
	c.add_child(v)
	v.add_child(Kit.strong(m.nama, 13, Kit.INK, true))
	var f := Kit.flow(8)
	v.add_child(f)
	for e in m.isi:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 3)
		h.add_child(Kit.icon(e[0] if Art.has("ikon/" + e[0]) else "makan", 0.8))
		h.add_child(Kit.label(e[1], 11, Kit.INK))
		f.add_child(h)
	var al: Array = m.alergen.map(func(x): return (Db.mbg.nama_alergen[x] as String).to_lower())
	v.add_child(Kit.label(Db.t("%d kkal, protein %d g, serat %d g.") % [int(m.gizi[0]), int(m.gizi[1]), int(m.gizi[2])] + " " + (Db.t("Mengandung %s, pengganti disiapkan.") % ", ".join(al) if not al.is_empty() else Db.t("Tanpa bahan alergen umum.")), 11, Kit.SOFT, true))
	v.add_child(Kit.label(m.teks, 11, Kit.SOFT, true))


# ---------------------------------------------------------------- bahan dari warga
func _bahan() -> void:
	var hari := Mbg.berikut(s)
	var m := Mbg.menu(hari)
	var tutup := Tempat.tutup(s, id)
	add_child(Kit.label(Db.t("Dapur membeli bahan dari pekarangan warga lebih dulu. Untuk hari ke-%d: %s.") % [hari, (m.nama as String).to_lower()], 12, Kit.INK, true))
	if tutup != "":
		add_child(Kit.item(Kit.icon("kunci"), tutup, "", [], "kartu_mati"))
	for b in Mbg.butuh(s):
		var punya := int(s.bag.count(b.item))
		var kurang := int(b.perlu) - int(b.ada)
		var n := mini(punya, kurang)
		var kanan := [Kit.bar(b.ada, b.perlu, "hijau" if kurang <= 0 else "kuning", 54, 8)]
		if kurang > 0:
			kanan.append(Kit.button(Db.t("Jual %d: %s") % [maxi(1, n), Fmt.rp(int(b.harga) * maxi(1, n))], _setor.bind(b.item, n), "Emas", "", tutup if tutup != "" else (Db.t("Belum punya %s.") % (Db.items[b.item].nama as String).to_lower() if punya <= 0 else "")))
		else:
			kanan.append(Kit.strong(Db.t("Lengkap"), 12, Kit.GREEN))
		add_child(Kit.item(HalTas._icon(b.item), Db.items[b.item].nama, Db.t("Terkumpul %d dari %d. Harga %s. Punyamu %d.") % [int(b.ada), int(b.perlu), Fmt.rp(b.harga), punya], kanan))
	add_child(Kit.label(Db.t("Yang melengkapi satu bahan mendapat tambahan %s per buah. Kekurangannya dibeli dapur di pasar.") % Fmt.rp(Db.mbg.bonus), 11, Kit.SOFT, true))
	if int(s.mbg.warga) > 0:
		add_child(Kit.label(Db.t("Sejauh ini %d bahan datang dari warga.") % int(s.mbg.warga), 11, Kit.GREEN, true))


func _setor(item: String, n: int) -> void:
	var r := Mbg.setor(sim, item, n)
	coba("" if r > 0 else Db.t("Tidak bisa dijual"), "+%s" % Fmt.rp(r), "koin")


# ---------------------------------------------------------------- kotak saran
func _saran() -> void:
	add_child(Kit.head(Db.t("Kepuasan makan siang")))
	for t in Mbg.SEKOLAH:
		var h := Kit.row(6)
		add_child(h)
		var ada: bool = t in Mbg.tujuan(s)
		var nm := Kit.label(Sekolah.def(t).nama, 12, Kit.INK if ada else Kit.SOFT, true)
		h.add_child(nm)
		if ada:
			h.add_child(Kit.bar(Mbg.puas(s, t), 100, Kit.bar_color(Mbg.puas(s, t)), 110, 9))
			h.add_child(Kit.strong("%d" % int(Mbg.puas(s, t)), 12, Kit.INK))
		else:
			h.add_child(Kit.label(Db.t("Menunggu jembatan"), 11, Kit.SOFT))
	add_child(Kit.label(Db.t("Naik kalau makanannya sampai sebelum bel, bahannya segar dari warga, dan sarannya didengar."), 11, Kit.SOFT, true))
	add_child(Kit.head(Db.t("Isi kotak saran")))
	var e := Mbg.saran(s)
	if e.is_empty():
		var p: Dictionary = s.mbg.saran
		add_child(Kit.label(Db.t("Saranmu dicatat Mbak Fitri dan dicoba mulai besok.") if p.has("jawab") else Db.t("Kotaknya sedang kosong. Mbak Fitri membukanya beberapa hari sekali."), 12, Kit.INK, true))
		return
	var c := Kit.card("kartu_pilih")
	add_child(c)
	var v := Kit.col(4)
	c.add_child(v)
	var h := Kit.row(7)
	v.add_child(h)
	h.add_child(Kit.icon(e.ikon if Art.has("ikon/" + e.ikon) else "bicara"))
	var t := Kit.col(0)
	h.add_child(t)
	t.add_child(Kit.label(e.teks, 13, Kit.INK, true))
	t.add_child(Kit.label(Db.t("Dari murid %s. Menurutmu dapur sebaiknya bagaimana?") % Sekolah.def(e.dari).nama, 11, Kit.SOFT, true))
	for i in e.pilihan.size():
		var p: Dictionary = e.pilihan[i]
		var biaya := int(p.get("biaya", 0))
		var b := Kit.button(p.teks + ("  " + Fmt.rp(biaya) if biaya > 0 else ""), func(): coba(Mbg.jawab(sim, i), Db.t("Dicatat. Hasilnya terlihat besok."), "stempel", "stempel"), "Pilihan", "bicara", "x" if s.money < biaya else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		v.add_child(b)
