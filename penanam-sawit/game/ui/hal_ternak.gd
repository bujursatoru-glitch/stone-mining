class_name HalTernak
extends Halaman
## Kandang: perawatan harian, isi kandang, dan pasar ternak.

var pilih := -1


func _init() -> void:
	super()
	judul = Db.t("Kandang")
	ikon = "kandang"


func isi() -> void:
	var t := Ternak.siap(s)
	var f := Kit.flow(5)
	add_child(f)
	f.add_child(Kit.tile(Db.t("Isi kandang"), "%d/%d" % [Ternak.terisi(s), Ternak.ruang(s)], "kandang"))
	f.add_child(Kit.tile(Db.t("Pakan"), Db.t("%d, butuh %d sehari") % [int(t.pakan), Ternak.butuh(s)], "jerami", Kit.RED if int(t.pakan) < Ternak.butuh(s) else Kit.INK))
	var h := Kit.flow(4)
	add_child(h)
	h.add_child(Kit.button(Db.t("Beri makan"), func(): coba(Ternak.beri_makan(sim), Db.t("Palung langsung ramai"), "jerami", "tabur"), "Hijau", "jerami"))
	h.add_child(Kit.button(Db.t("Isi air (%d%%)") % int(t.air), func(): coba(Ternak.isi_air(sim), Db.t("Palung airnya penuh"), "air", "siram"), "Hijau", "air"))
	h.add_child(Kit.button(Db.t("Bersihkan (%d%%)") % int(t.bersih), func(): coba(Ternak.bersihkan(sim), Db.t("Kandang bersih, komposnya masuk tas"), "sapu", "sapu"), "Hijau", "sapu"))
	var siap := 0
	for e in t.hewan: siap += int(e.siap)
	h.add_child(Kit.button(Db.t("Ambil hasil (%d)") % siap, _ambil, "Emas", "telur", "" if siap > 0 else "x"))
	for n in [5, 20]:
		h.add_child(Kit.button(Db.t("Beli %d pakan %s") % [n, Fmt.rp_short(n * int(Db.ternak.pakan))], func(): coba(Ternak.beli_pakan(sim, n), Db.t("Pakan bertambah %d") % n, "jerami"), "Krem", "", "x" if s.money < n * int(Db.ternak.pakan) else ""))
	add_child(Kit.head(Db.t("Penghuni kandang")))
	if t.hewan.is_empty():
		add_child(Kit.label(Db.t("Kandangnya masih kosong. Hewan pertama biasanya ayam, karena paling sabar mengajari pemula."), 12, Kit.SOFT, true))
	for e in t.hewan:
		add_child(_kartu(e))
	add_child(Kit.head(Db.t("Pasar ternak")))
	for j in Db.ternak.jenis:
		var why := Ternak.alasan(s, j.id)
		add_child(Kit.item(Kit.icon(j.ikon), j.nama, "%s %s" % [j.teks, Db.t("Dewasa %d hari, makan %d pakan sehari, tempat %d.") % [int(j.dewasa), int(j.pakan), int(j.ruang)]] + ("\n" + why if why != "" else ""), [Kit.button(Fmt.rp_short(j.harga), func(): coba(Ternak.beli(sim, j.id), Db.t("%s masuk kandang") % j.nama, j.ikon, "naik_level"), "Emas", "", why)], "kartu" if why == "" else "kartu_mati"))


func _kartu(e: Dictionary) -> Control:
	var j := Ternak.jenis(e.j)
	var buka := pilih == int(e.no)
	var keadaan := Db.t("Umur %d hari") % int(e.umur) + (Db.t(", dewasa") if Ternak.dewasa(e) else Db.t(", masih kecil"))
	if int(e.sakit) > 0: keadaan += Db.t(". Sedang sakit")
	elif float(e.lapar) > 60.0: keadaan += Db.t(". Lapar")
	elif float(e.haus) > 60.0: keadaan += Db.t(". Haus")
	if int(e.siap) > 0: keadaan += ". " + Db.t("%d %s siap diambil") % [int(e.siap), (Db.items[j.hasil.item].nama as String).to_lower()]
	var kanan := [Kit.bar(float(e.senang), 100.0, Kit.bar_color(float(e.senang)), 46)]
	if buka:
		kanan.append(Kit.button(Db.t("Elus"), func(): coba(Ternak.elus(sim, int(e.no)), Db.t("%s senang") % e.nama, "hati", "hati"), "Hijau", "", "x" if int(e.elus) == s.day else ""))
		if int(e.sakit) > 0:
			kanan.append(Kit.button(Db.t("Obati"), func(): coba(Ternak.obati(sim, int(e.no)), Db.t("%s sembuh") % e.nama, "obat"), "Emas"))
		if Ternak.harga(e) > 0:
			kanan.append(Kit.button(Db.t("Jual %s") % Fmt.rp_short(Ternak.harga(e)), func(): ui.confirm(Db.t("Jual %s seharga %s?") % [e.nama, Fmt.rp(Ternak.harga(e))], Db.t("Jual"), func(): coba(Ternak.jual(sim, int(e.no)), Db.t("Terjual"), "uang")), "Merah"))
	else:
		kanan.append(Kit.button(Db.t("Rincian"), func(): pilih = int(e.no); ulang(), "Krem"))
	return Kit.item(Kit.icon(j.ikon), "%s, %s" % [e.nama, (j.nama as String).to_lower()], keadaan, kanan, "kartu_pilih" if buka else "kartu")


func _ambil() -> void:
	var r := Ternak.ambil_semua(sim)
	var l := []
	for k in r:
		l.append("%d %s" % [int(r[k]), (Db.items[k].nama as String).to_lower()])
	coba("" if not r.is_empty() else Db.t("Belum ada hasil"), Db.t("Masuk tas: %s") % ", ".join(l), "telur", "ambil")
