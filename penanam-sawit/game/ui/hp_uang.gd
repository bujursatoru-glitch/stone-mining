class_name HpUang
extends Halaman
## Keuangan: saldo, uang masuk dan keluar, tagihan yang bisa langsung dibayar, utang, pajak, dan transaksi terakhir.

var hp: Ponsel


func _init() -> void:
	super()
	judul = Db.t("Keuangan")
	ikon = "uang"


func isi() -> void:
	var u := Buku.untung(s.ledger_month)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	add_child(g)
	for e in [[Db.t("Saldo"), s.money, "koin", Kit.GOLD], [Db.t("Tabungan bank"), int(s.tabungan), "uang", Kit.INK], [Db.t("Masuk bulan ini"), u[0], "naik", Kit.GREEN], [Db.t("Keluar bulan ini"), u[1], "turun", Kit.RED if u[1] > 0 else Kit.INK], [Db.t("Seluruh utang"), Kredit.utang(s), "pinjam", Kit.RED if Kredit.utang(s) > 0 else Kit.INK], [Db.t("Perkiraan pajak"), Buku.perkiraan(s), "pajak", Kit.INK]]:
		var t := Kit.tile(e[0], Fmt.rp(e[1]), e[2], e[3])
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		g.add_child(t)
	add_child(Kit.head(Db.t("Tagihan")))
	_tagihan()
	var b := Kit.flow(5)
	add_child(b)
	b.add_child(Kit.button(Db.t("Pinjaman"), func(): hp.tambah(HalModal.new("kredit")), "Emas", "pinjam"))
	b.add_child(Kit.button(Db.t("Buku kas"), func(): hp.tambah(HalKas.new()), "Krem", "pajak"))
	add_child(Kit.head(Db.t("Transaksi terakhir")))
	if s.ledger.is_empty():
		add_child(Kit.label(Db.t("Belum ada catatan bulan ini."), 12, Kit.SOFT, true))
	for i in range(s.ledger.size() - 1, maxi(-1, s.ledger.size() - 13), -1):
		var e: Dictionary = s.ledger[i]
		var h := Kit.row(5)
		var n := int(e.n)
		h.add_child(Kit.icon("naik" if n > 0 else "turun", 0.7))
		var t := Kit.label(Db.t(e.k), 12, Kit.INK)
		t.clip_text = true
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(t)
		h.add_child(Kit.label(Db.t("hr %d") % int(e.h), 10, Kit.SOFT))
		h.add_child(Kit.strong(Fmt.rp_sign(n), 12, Kit.GREEN if n > 0 else Kit.RED))
		add_child(h)


func _tagihan() -> void:
	var ada := false
	for p in Kredit.aktif(s):
		ada = true
		var j := Kredit.jenis(p.jenis)
		var n := Kredit.tagihan(p)
		add_child(Kit.item(Kit.icon("seru" if s.day > int(p.jatuh) else j.ikon), j.nama, _tempo(int(p.jatuh)) + Db.t(" Sisa utang %s.") % Fmt.rp(p.sisa), [Kit.button(Db.t("Bayar %s") % Fmt.rp_short(n), func(): coba(Kredit.angsur(sim, p.jenis), Db.t("Angsuran diterima"), "uang"), "Emas", "", "x" if s.money < n else "")], "kartu_pilih"))
	var k := Kopdes.pinjaman(s)
	if not k.is_empty():
		ada = true
		var n := Kopdes.tagihan(s)
		add_child(Kit.item(Kit.icon("kopdes"), Db.t("Pinjaman koperasi"), Db.t("Sisa utang %s.") % Fmt.rp(int(k.sisa)), [Kit.button(Db.t("Bayar %s") % Fmt.rp_short(n), func(): coba(Kopdes.angsur(sim), Db.t("Angsuran diterima"), "uang"), "Emas", "", "x" if s.money < n else "")], "kartu_pilih"))
	if int(Buku.siap(s).tagihan) > 0:
		ada = true
		add_child(HalKas.kewajiban(self))
	if not ada:
		add_child(Kit.item(Kit.icon("cek"), Db.t("Tidak ada tagihan"), Db.t("Semua kewajibanmu lunas.")))


func _tempo(h: int) -> String:
	var n := h - s.day
	return Db.t("Jatuh tempo hari ini.") if n == 0 else (Db.t("Jatuh tempo %d hari lagi.") % n if n > 0 else Db.t("Terlambat %d hari.") % -n)
