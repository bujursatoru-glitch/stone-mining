class_name HalKas
extends Halaman
## Buku kas: untung rugi bulan ini, nota yang digolongkan pemain, kewajiban pajak, dan arsip laporan bulanan.


func _init() -> void:
	super()
	judul = Db.t("Buku kas")
	ikon = "pajak"


func isi() -> void:
	var u := Buku.untung(s.ledger_month)
	var laba: int = u[0] - u[1]
	var f := Kit.flow(5)
	add_child(f)
	f.add_child(Kit.tile(Db.t("Uang masuk"), Fmt.rp(u[0]), "naik", Kit.GREEN))
	f.add_child(Kit.tile(Db.t("Uang keluar"), Fmt.rp(u[1]), "turun", Kit.RED if u[1] > 0 else Kit.INK))
	f.add_child(Kit.tile(Db.t("Untung bulan ini") if laba >= 0 else Db.t("Rugi bulan ini"), Fmt.rp(absi(laba)), "koin", Kit.GREEN if laba >= 0 else Kit.RED))
	add_child(Kit.head(Db.t("Kewajiban pajak")))
	add_child(kewajiban(self))
	_nota()
	_hitungan()
	_pindahan()
	_arsip()
	add_child(Kit.label(Db.t("Tarif, batas bebas, dan denda di sini rekaan untuk permainan, bukan aturan pajak Indonesia yang sebenarnya."), 11, Kit.SOFT, true))


## Tagihan yang berjalan beserta tombol bayarnya. Dipakai juga di meja Pak Rahmat.
static func kewajiban(h: Halaman) -> Control:
	var s := h.s
	var t := Buku.siap(s)
	var due := int(t.tagihan)
	if due <= 0:
		return Kit.item(Kit.icon("cek"), Db.t("Tidak ada tagihan"), Db.t("Buku ditutup setiap tanggal 1. Perkiraan pajak bulan ini %s.") % Fmt.rp(Buku.perkiraan(s)))
	var telat := Buku.menunggak(s)
	var teks: String
	if telat:
		teks = Db.t("Lewat %d hari dari tenggat. Denda permainan sudah %s dan bertambah 2%% per hari, paling banyak separuh tagihan.") % [maxi(1, s.day - int(t.telat)), Fmt.rp(int(t.denda))]
	else:
		teks = Db.t("Bayar paling lambat hari ke-%d, %d hari lagi. Setoran tepat waktu ikut dipakai menambal jalan.") % [int(t.tenggat), maxi(0, int(t.tenggat) - s.day)]
	var kurang := "" if s.money >= due else Db.t("Uang belum cukup")
	var separuh := int(ceilf(due / 2.0))
	return Kit.item(Kit.icon("seru" if telat else "pajak"), Db.t("Tagihan %s") % Fmt.rp(due), teks, [
		Kit.button(Db.t("Cicil separuh"), _bayar.bind(h, separuh), "Krem", "", "" if s.money >= separuh else "x"),
		Kit.button(Db.t("Bayar"), _bayar.bind(h, 0), "Emas", "", kurang)], "kartu_pilih")


static func _bayar(h: Halaman, n: int) -> void:
	var why := Buku.bayar(h.s, n)
	h.coba(why, "" if why != "" else (Db.t("Pajak lunas") if int(h.s.tax.tagihan) <= 0 else Db.t("Sisa tagihan %s") % Fmt.rp(int(h.s.tax.tagihan))), "dokumen", "stempel")


## Asal angka pajaknya: tagihan bulan lalu kalau masih terbuka, atau perkiraan bulan ini.
func _hitungan() -> void:
	var l: Dictionary = s.tax.lalu
	var terbuka := not l.is_empty()
	var kas: Dictionary = l.k if terbuka else s.ledger_month
	var omzet := int(l.o) if terbuka else int(s.tax.omzet)
	if omzet <= 0:
		return
	var a := Buku.aturan()
	var potong := Buku.biaya(s, kas)
	add_child(Kit.head(Db.t("Hitungan bulan lalu") if terbuka else Db.t("Hitungan sementara bulan ini")))
	var c := Kit.card("kartu", 7)
	add_child(c)
	var v := Kit.col(1)
	c.add_child(v)
	v.add_child(Kit.pair(Db.t("Omzet usaha"), Fmt.rp(omzet)))
	v.add_child(Kit.pair(Db.t("Bagian bebas pajak"), "-" + Fmt.rp(int(a.bebas))))
	v.add_child(Kit.pair(Db.t("Biaya usaha yang tercatat"), "-" + Fmt.rp(potong) if potong > 0 else Fmt.rp(0)))
	v.add_child(Kit.pair(Db.t("Tarif permainan"), "%d%%" % int(round(float(a.tarif) * 100.0))))
	v.add_child(Kit.pair(Db.t("Pajak"), Fmt.rp(Buku.pajak(omzet, potong)), Kit.INK, true))
	if terbuka and int(l.get("bayar", 0)) > 0:
		v.add_child(Kit.pair(Db.t("Sudah dicicil"), "-" + Fmt.rp(int(l.bayar)), Kit.GREEN))
	var hemat := Buku.pajak(omzet, potong) - Buku.pajak(omzet, Buku.biaya(s, kas, true))
	if hemat > 0:
		v.add_child(Kit.label(Db.t("Ada biaya usaha yang belum dicatat. Kalau dicatat, pajaknya turun %s.") % Fmt.rp(hemat), 11, Kit.SOFT, true))


func _nota() -> void:
	var l: Dictionary = s.tax.lalu
	if not l.is_empty():
		var sisa := Buku.nota(s, l.k).filter(func(e): return not s.ledger_month.has(e[0]) or signi(int(s.ledger_month[e[0]])) != signi(int(e[1])))
		sisa = sisa.filter(func(e): return e[2] != Buku.benar(e[0], e[1]) or e[2] == "")
		if not sisa.is_empty():
			add_child(Kit.head(Db.t("Nota bulan lalu")))
			for e in sisa:
				_baris(e)
	add_child(Kit.head(Db.t("Nota bulan %s") % Db.weather.bulan[s.month()]))
	var n := Buku.nota(s, s.ledger_month)
	if n.is_empty():
		add_child(Kit.label(Db.t("Belum ada catatan bulan ini."), 12, Kit.SOFT, true))
		return
	var belum := Buku.belum(s, s.ledger_month)
	add_child(Kit.label(Db.t("Mana uang usaha, mana uang pribadi? Pilihanmu diingat untuk bulan depan.") if belum > 0 else Db.t("Semua nota sudah tercatat."), 12, Kit.INK if belum > 0 else Kit.SOFT, true))
	for urutan in 3:                                   # yang belum dicatat dulu, lalu yang keliru, lalu yang sudah benar
		for e in n:
			if urutan == (0 if e[2] == "" else (2 if e[2] == Buku.benar(e[0], e[1]) else 1)):
				_baris(e)


## Satu nota: jenis uang, jumlahnya, dan dua pilihan golongan.
func _baris(e: Array) -> void:
	var k: String = e[0]
	var n: int = e[1]
	var g: String = e[2]
	var cocok := g == Buku.benar(k, n)
	var teks := Db.t("Belum dicatat")
	if g != "":
		teks = Buku.alasan(k, n) if cocok else Db.t("Akan dibetulkan Pak Rahmat. %s") % Buku.alasan(k, n)
	var kanan := [Kit.strong(Fmt.rp_sign(n), 12, Kit.GREEN if n > 0 else Kit.RED)]
	for p in [["u", Db.t("Usaha")], ["r", Db.t("Pribadi")]]:
		var b := Kit.button(p[1], _pilih.bind(k, n, p[0]), "Krem" if g != p[0] else ("Hijau" if cocok else "Merah"))
		b.custom_minimum_size.x = 58
		kanan.append(b)
	add_child(Kit.item(Kit.icon(("cek" if cocok else "seru") if g != "" else "tanya"), Db.t(k), teks, kanan, "kartu" if g != "" else "kartu_pilih"))


func _pilih(k: String, n: int, g: String) -> void:
	Buku.catat(s, k, n, g)
	Sfx.play("ketik" if g != Buku.benar(k, n) else "stempel", 0.7)
	ulang()


## Uang yang hanya berpindah tempat, pajak, dan denda: tercatat, tetapi tidak perlu digolongkan.
func _pindahan() -> void:
	var l := []
	for k: String in s.ledger_month:
		var n := int(s.ledger_month[k])
		if n != 0 and Buku.benar(k, n) in ["", "-"]:
			l.append([k, n])
	if l.is_empty():
		return
	add_child(Kit.head(Db.t("Tidak perlu digolongkan")))
	var c := Kit.card("kartu", 7)
	add_child(c)
	var v := Kit.col(1)
	c.add_child(v)
	for e in l:
		v.add_child(Kit.pair(Db.t(e[0]), Fmt.rp_sign(e[1])))
	if l.any(func(e): return Buku.benar(e[0], e[1]) == "-"):
		v.add_child(Kit.label(Db.t("Tabungan, simpanan, dan pinjaman hanya berpindah tempat, bukan untung atau rugi."), 11, Kit.SOFT, true))


func _arsip() -> void:
	var a: Array = s.tax.arsip.duplicate()
	if a.is_empty():
		return
	add_child(Kit.head(Db.t("Arsip laporan")))
	a.reverse()
	for e in a:
		var bulan: String = Db.weather.bulan[int(e.b) % 12]
		var teks := Db.t("Masuk %s, keluar %s, biaya usaha tercatat %s.") % [Fmt.rp(int(e.m)), Fmt.rp(int(e.k)), Fmt.rp(int(e.c))]
		if int(e.p) <= 0:
			teks += " " + Db.t("Omzetnya di bawah batas, jadi tidak kena pajak.")
		elif int(e.h) == 0:
			teks += " " + Db.t("Belum lunas.")
		elif int(e.t) > 0:
			teks += " " + Db.t("Lunas hari ke-%d, telat %d hari, denda %s.") % [int(e.h), int(e.t), Fmt.rp(int(e.d))]
		else:
			teks += " " + Db.t("Lunas tepat waktu, hari ke-%d.") % int(e.h)
		add_child(Kit.item(Kit.icon("dokumen"), Db.t("%s, pajak %s") % [bulan, Fmt.rp(int(e.p))], teks, [Kit.icon("stempel")] if int(e.r) > 0 else []))
