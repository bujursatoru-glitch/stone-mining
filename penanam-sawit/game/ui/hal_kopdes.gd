class_name HalKopdes
extends HalTempat
## Kantor Kopdes Merah Putih. Satu halaman per loket: koperasi, toko, simpan pinjam, dan rapat anggota.

const SETOR := [50000, 200000, 1000000]

var bagian := ""
var pinjam := 0                    ## jumlah pinjaman yang sedang dihitung
var kali := 4
var karung := 10


func _init(b: String) -> void:
	super("kopdes")
	bagian = b
	tab = {"koperasi": Db.t("Koperasi"), "toko": Db.t("Toko"), "pinjam": Db.t("Simpan pinjam"), "rapat": Db.t("Rapat")}[b]
	ikon = {"koperasi": "kopdes", "toko": "pasar", "pinjam": "uang", "rapat": "rapat"}[b]


func isi() -> void:
	Kopdes.siapkan(s)
	call("_" + bagian)


# ---------------------------------------------------------------- koperasi
func _koperasi() -> void:
	if Kopdes.anggota(s):
		_kartu_anggota()
	else:
		_ajakan()
	var p := Kopdes.putusan(s)
	if not p.is_empty():
		add_child(Kit.item(Kit.icon(p.ikon), Db.t("Keputusan rapat bulan ini: %s") % p.nama, p.teks, [], "kartu_pilih"))
	add_child(Kit.head(Db.t("Program anggota")))
	_pupuk_bersama()
	var why := Kopdes.syarat_bibit(s)
	add_child(Kit.item(HalTas._icon("bibit_unggul"), Db.t("Bibit peremajaan"), Db.t("Unggul Sotek setengah harga untuk mengganti sawit tua. Sisa jatah bulan ini %d batang.") % Kopdes.sisa_bibit(s) if why == "" else why,
		[Kit.button(Fmt.rp(Kopdes.harga_bibit()), func(): coba(Kopdes.ambil_bibit(sim), Db.t("Bibit masuk tas"), "bibit_unggul"), "Emas", "", "x" if why != "" or s.money < Kopdes.harga_bibit() else "")]))
	var siap := int(s.kopdes.get("jemput", 0)) > s.day
	add_child(Kit.item(Kit.icon("truk"), Db.t("Jemput panen"), Db.t("Truk koperasi mengambil tandan di gudang kebunmu besok pagi dan langsung menimbangnya. Ongkos %s per kg.") % Fmt.rp(Db.kopdes.jemput.ongkos) if s.has_fac("gudang") else Db.t("Perlu gudang di kebun supaya tandan bisa dijemput."),
		[Kit.strong(Db.t("Besok pagi"), 12, Kit.GREEN)] if siap else [Kit.button(Db.t("Panggil truk"), func(): coba(Kopdes.jemput(sim), Db.t("Truk datang besok pagi"), "truk", "buka"), "Emas", "", "x" if not Kopdes.aktif(s) or not s.has_fac("gudang") else "")]))
	_pangan()
	_kerja()
	_orang()


func _ajakan() -> void:
	var k := Db.kopdes
	add_child(Kit.label(Db.t("Kopdes dimiliki %d anggotanya. Siapa saja boleh belanja dan menjual di sini, tetapi keuntungannya kembali ke anggota.") % int(k.anggota), 12, Kit.INK, true))
	var c := Kit.card("kartu_pilih")
	add_child(c)
	var v := Kit.col(3)
	c.add_child(v)
	for e in [["pasar", Db.t("Belanja di toko 5% lebih murah")], ["timbang", Db.t("Tandan dibeli 3% di atas harga umum")], ["koin", Db.t("Bagi hasil setiap tanggal 1 dari belanja dan penjualanmu")], ["uang", Db.t("Boleh meminjam sampai lima kali simpanan")], ["rapat", Db.t("Satu suara di rapat anggota setiap bulan")]]:
		var h := Kit.row(6)
		h.add_child(Kit.icon(e[0], 0.7))
		h.add_child(Kit.label(e[1], 12, Kit.INK, true))
		v.add_child(h)
	v.add_child(Kit.label(Db.t("Simpanan pokok %s sekali, simpanan wajib %s sebulan. Semuanya kembali kalau kamu keluar. Aturan ini khusus permainan.") % [Fmt.rp(k.pokok), Fmt.rp(k.wajib)], 11, Kit.SOFT, true))
	var b := Kit.button(Db.t("Jadi anggota, %s") % Fmt.rp(k.pokok), func(): coba(Kopdes.gabung(sim), Db.t("Selamat datang, anggota baru"), "kopdes", "stempel"), "Emas", "dokumen", "x" if s.money < int(k.pokok) else "")
	b.size_flags_horizontal = SIZE_SHRINK_END
	v.add_child(b)


func _kartu_anggota() -> void:
	var f := Kit.flow(5)
	add_child(f)
	f.add_child(Kit.tile(Db.t("Anggota sejak"), Db.t("Hari %d") % int(s.kopdes.gabung), "kopdes"))
	f.add_child(Kit.tile(Db.t("Simpanan"), Fmt.rp_short(Kopdes.simpanan(s)), "uang", Kit.GREEN))
	f.add_child(Kit.tile(Db.t("Perkiraan bagi hasil"), Fmt.rp_short(Kopdes.shu(s)), "koin", Kit.GOLD))
	f.add_child(Kit.tile(Db.t("Harga anggota"), Fmt.times(Kopdes.bonus(s)), "timbang"))
	if int(s.kopdes.tunggak) > 0:
		var n := int(s.kopdes.tunggak) * int(Db.kopdes.wajib)
		add_child(Kit.item(Kit.icon("seru"), Db.t("Simpanan wajib tertunggak %d bulan") % int(s.kopdes.tunggak), Db.t("Dua bulan menunggak, potongan harga dan bagi hasil berhenti dulu."), [Kit.button(Db.t("Bayar %s") % Fmt.rp(n), func(): coba(Kopdes.bayar_tunggak(sim), Db.t("Tunggakan lunas")), "Emas", "", "x" if s.money < n else "")]))


func _pupuk_bersama() -> void:
	var p: Dictionary = s.kopdes.get("pesan", {})
	var ic := HalTas._icon("pupuk")
	if not p.is_empty():
		add_child(Kit.item(ic, Db.t("Pupuk bersama: %d karung") % int(p.n), Db.t("Sudah datang dan menunggu di gudang.") if p.tiba else Db.t("Datang hari ke-%d, sekarang hari ke-%d.") % [int(p.hari), s.day],
			[Kit.button(Db.t("Ambil"), func(): coba(Kopdes.ambil_pupuk(sim), Db.t("Pupuk masuk tas"), "pupuk", "angkat"), "Emas", "", "" if p.tiba else "x")]))
		return
	var total := Kopdes.harga_bersama(s) * karung
	add_child(Kit.item(ic, Db.t("Pupuk bersama"), Db.t("Pesan ramai-ramai langsung dari pabrik pupuk. %s sekarung, datang %d hari lagi.") % [Fmt.rp(Kopdes.harga_bersama(s)), int(Db.kopdes.pupuk.hari)],
		[Kit.button("×%d" % karung, _karung, "Krem"), Kit.button(Fmt.rp(total), func(): coba(Kopdes.pesan_pupuk(sim, karung), Db.t("Pesananmu dicatat"), "pupuk", "stempel"), "Emas", "", "x" if not Kopdes.aktif(s) or s.money < total else "")]))


func _karung() -> void:
	karung = 10 if karung >= int(Db.kopdes.pupuk.maks) else mini(karung + (10 if karung < 30 else 15), int(Db.kopdes.pupuk.maks))
	ulang()


## Hasil pekarangan: hanya barang yang sedang dibawa yang punya tombol.
func _pangan() -> void:
	var l: Array = Db.kopdes.pangan.keys()
	add_child(Kit.head(Db.t("Titip hasil pekarangan")))
	add_child(Kit.label(Db.t("Sayur, telur, buah, dan ikan segar diteruskan ke Dapur MBG: %s.") % ", ".join(l.map(func(i): return "%s %s" % [(Db.items[i].nama as String).to_lower(), Fmt.rp(Kopdes.harga_pangan(s, i))])), 12, Kit.SOFT, true))
	for i in l:
		var n := int(s.bag.count(i))
		if n > 0:
			var h := Kopdes.harga_pangan(s, i)
			add_child(Kit.item(HalTas._icon(i), Db.t("%s, punya %d") % [Db.items[i].nama, n], "", [Kit.button(Db.t("Jual 1: %s") % Fmt.rp(h), _titip.bind(i, 1), "Hijau"), Kit.button(Db.t("Semua"), _titip.bind(i, n), "Krem")]))


func _titip(i: String, n: int) -> void:
	var r := Kopdes.jual_pangan(sim, i, n)
	coba("" if r > 0 else Db.t("Tidak bisa dijual"), "+%s" % Fmt.rp(r), "koin")


# ---------------------------------------------------------------- toko
func _toko() -> void:
	var h := Kit.flow(4)
	add_child(h)
	for n in [1, 5, 10]:
		h.add_child(Kit.button("×%d" % n, _qty.bind(n), "Emas" if n == qty else "Krem"))
	h.add_child(Kit.label(Db.t("Harga anggota sudah dipotong 5%.") if Kopdes.aktif(s) else Db.t("Anggota membayar 5% lebih murah."), 11, Kit.GREEN if Kopdes.aktif(s) else Kit.SOFT))
	for id in Db.kopdes.stok:
		var n := Kopdes.stok(s, id)
		var it: Dictionary = Db.items[id]
		var harga := Kopdes.harga(s, id) * qty
		var kurang := n < qty
		var b := Kit.button(Fmt.rp(harga), _beli_stok.bind(id), "Emas", "", "x" if kurang or s.money < harga else "")
		b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, 84.0)
		add_child(Kit.item(HalTas._icon(id), it.nama, (Db.t("Stok %d. Kamu punya %s.") % [n, Fmt.num(s.bag.count(id))]) if n > 0 else Db.t("Habis. Kiriman berikutnya hari %s.") % Kopdes.hari_kirim(s),
			[Kit.bar(n, Kopdes.maks_stok(s, id), "hijau" if n > 8 else ("kuning" if n > 0 else "merah"), 40, 7), b], "kartu" if n > 0 else "kartu_mati"))
	add_child(Kit.label(Db.t("Warga lain juga belanja di sini, jadi raknya berubah setiap hari."), 11, Kit.SOFT, true))


func _beli_stok(id: String) -> void:
	coba(Kopdes.beli(sim, id, qty), "%d %s %s" % [qty, Db.items[id].nama, Db.t("masuk tas")], id if Art.has("ikon/" + id) else "tas")


# ---------------------------------------------------------------- simpan pinjam
func _pinjam() -> void:
	if not Kopdes.anggota(s):
		add_child(Kit.item(Kit.icon("kunci"), Db.t("Hanya untuk anggota koperasi"), Db.t("Daftar dulu di loket Koperasi."), [], "kartu_mati"))
		return
	var k := s.kopdes
	add_child(Kit.head(Db.t("Simpanan")))
	add_child(Kit.pair(Db.t("Simpanan pokok"), Fmt.rp(k.pokok)))
	add_child(Kit.pair(Db.t("Simpanan wajib"), Fmt.rp(k.wajib)))
	add_child(Kit.pair(Db.t("Simpanan sukarela, jasa 1% sebulan"), Fmt.rp(k.suka), Kit.GREEN, true))
	var h := Kit.flow(4)
	add_child(h)
	for n in SETOR:
		h.add_child(Kit.button(Db.t("Simpan %s") % Fmt.rp_short(n), _setor.bind(n), "Hijau", "", "x" if s.money < n else ""))
	var bisa := Kopdes.bisa_tarik(s)
	h.add_child(Kit.button(Db.t("Tarik %s") % Fmt.rp_short(mini(bisa, 200000)), _ambil.bind(mini(bisa, 200000)), "Krem", "", "x" if bisa <= 0 else ""))
	h.add_child(Kit.button(Db.t("Tarik semua"), _ambil.bind(bisa), "Krem", "", "x" if bisa <= 0 else ""))
	add_child(Kit.head(Db.t("Pinjaman")))
	if Kopdes.pinjaman(s).is_empty():
		_ajukan()
	else:
		_berjalan()
	if Kopdes.pinjaman(s).is_empty():
		var b := Kit.button(Db.t("Keluar dari koperasi"), func(): ui.confirm(Db.t("Keluar dari koperasi? Semua simpananmu %s kembali, tetapi potongan harga dan bagi hasil berhenti.") % Fmt.rp(Kopdes.simpanan(s)), Db.t("Keluar"), func(): coba(Kopdes.keluar(sim), Db.t("Simpananmu sudah kembali"), "uang")), "Merah")
		b.size_flags_horizontal = SIZE_SHRINK_END
		add_child(b)


func _setor(n: int) -> void:
	coba(Kopdes.setor(sim, n), Db.t("Masuk simpanan %s") % Fmt.rp(n), "uang")


func _ambil(n: int) -> void:
	coba(Kopdes.tarik(sim, n), Db.t("Ditarik %s") % Fmt.rp(n), "uang")


func _ajukan() -> void:
	var why := Kopdes.syarat_pinjam(s)
	if why != "":
		add_child(Kit.item(Kit.icon("kunci"), why, Db.t("Batasnya lima kali simpanan, paling banyak %s.") % Fmt.rp(Db.kopdes.pinjam.maks), [], "kartu_mati"))
		return
	var maks := Kopdes.plafon(s)
	var pilihan := [int(maks / 4.0 / 50000.0) * 50000, int(maks / 2.0 / 50000.0) * 50000, maks].filter(func(n): return n >= int(Db.kopdes.pinjam.min))
	if not pinjam in pilihan:
		pinjam = pilihan[0]
	var h := Kit.flow(4)
	add_child(h)
	for n in pilihan:
		h.add_child(Kit.button(Fmt.rp_short(n), func(): pinjam = n; ulang(), "Emas" if n == pinjam else "Krem"))
	var h2 := Kit.flow(4)
	add_child(h2)
	for t in Db.kopdes.pinjam.tenor:
		h2.add_child(Kit.button(Db.t("%d× angsuran") % int(t), func(): kali = int(t); ulang(), "Emas" if int(t) == kali else "Krem"))
	var r := Kopdes.rencana(s, pinjam, kali)
	var c := Kit.card("kartu_pilih", 8)
	add_child(c)
	var v := Kit.col(1)
	c.add_child(v)
	v.add_child(Kit.pair(Db.t("Yang kamu terima"), Fmt.rp(r.pokok)))
	v.add_child(Kit.pair(Db.t("Jasa %d hari") % (kali * int(Db.kopdes.pinjam.selang)), Fmt.rp(r.jasa)))
	v.add_child(Kit.pair(Db.t("Yang kamu kembalikan"), Fmt.rp(r.total), Kit.GOLD, true))
	v.add_child(Kit.pair(Db.t("Setiap %d hari") % int(Db.kopdes.pinjam.selang), "%d × %s" % [kali, Fmt.rp(r.angsur)]))
	v.add_child(Kit.label(Db.t("Terlambat lebih dari sehari: denda %s per hari, paling lama %d hari. Melunasi lebih awal boleh, jasa yang belum berjalan tidak ditagih. Tidak ada potongan di depan. Aturan ini khusus permainan.") % [Fmt.rp(Db.kopdes.pinjam.denda), int(Db.kopdes.pinjam.denda_hari)], 11, Kit.SOFT, true))
	var b := Kit.button(Db.t("Ajukan pinjaman"), func(): ui.confirm(Db.t("Kamu menerima %s dan mengembalikan %s dalam %d angsuran sampai hari ke-%d. Setuju?") % [Fmt.rp(r.pokok), Fmt.rp(r.total), kali, int(r.akhir)], Db.t("Saya paham dan setuju"), func(): coba(Kopdes.pinjam(sim, pinjam, kali), Db.t("Pinjaman cair %s") % Fmt.rp(r.pokok), "uang", "stempel")), "Emas", "dokumen")
	b.size_flags_horizontal = SIZE_SHRINK_END
	v.add_child(b)


func _berjalan() -> void:
	var p := Kopdes.pinjaman(s)
	var telat := s.day - int(p.jatuh)
	add_child(Kit.item(Kit.icon("dokumen"), Db.t("Sisa %s, angsuran ke-%d dari %d") % [Fmt.rp(p.sisa), int(p.bayar) + 1, int(p.kali)],
		Db.t("Jatuh tempo hari ke-%d, sekarang hari ke-%d.") % [int(p.jatuh), s.day] + (Db.t(" Denda %s.") % Fmt.rp(p.denda) if int(p.denda) > 0 else ""), [Kit.bar(int(p.bayar), int(p.kali), "merah" if telat > 0 else "hijau", 60)]))
	add_child(Kit.label(Db.t("Kalau simpanan sukarela cukup, angsuran dipotong otomatis pada hari jatuh tempo."), 11, Kit.SOFT, true))
	var h := Kit.flow(4)
	h.alignment = FlowContainer.ALIGNMENT_END
	add_child(h)
	var t := Kopdes.tagihan(s)
	h.add_child(Kit.button(Db.t("Bayar angsuran %s") % Fmt.rp(t), func(): coba(Kopdes.angsur(sim), Db.t("Angsuran diterima"), "uang"), "Emas", "", "x" if s.money < t else ""))
	var l := Kopdes.pelunasan(s)
	h.add_child(Kit.button(Db.t("Lunasi %s") % Fmt.rp(l), func(): coba(Kopdes.lunasi(sim), Db.t("Pinjaman lunas"), "medali", "stempel"), "Hijau", "", "x" if s.money < l else ""))


# ---------------------------------------------------------------- rapat
func _rapat() -> void:
	var v: Dictionary = s.kopdes.suara
	var hasil: Dictionary = v.get("hasil", {})
	add_child(Kit.label(Db.t("Setiap bulan anggota memilih satu usul. Suara dihitung tanggal %d malam dan hasilnya berlaku sebulan penuh.") % Kopdes.tanggal_rapat(s) if hasil.is_empty() else Db.t("Suara sudah dihitung. Keputusannya berlaku mulai tanggal 1."), 12, Kit.INK, true))
	var why := Kopdes.boleh_suara(s)
	for u in Kopdes.daftar_usul(s):
		var ini: bool = v.get("pilih", "") == u.id
		var c := Kit.card("kartu_pilih" if ini else "kartu")
		add_child(c)
		var k := Kit.col(3)
		c.add_child(k)
		var h := Kit.row(7)
		k.add_child(h)
		h.add_child(Kit.icon(u.ikon))
		var t := Kit.col(0)
		h.add_child(t)
		t.add_child(Kit.strong(u.nama, 13, Kit.INK, true))
		t.add_child(Kit.label(u.teks, 11, Kit.SOFT, true))
		if not hasil.is_empty():
			h.add_child(Kit.strong(Db.t("%d suara") % int(hasil.get(u.id, 0)), 13, Kit.GREEN if int(hasil.get(u.id, 0)) == int(hasil.values().max()) else Kit.INK))
		elif ini:
			h.add_child(Kit.strong(Db.t("Pilihanmu"), 12, Kit.GREEN))
		else:
			h.add_child(Kit.button(Db.t("Dukung"), func(): coba(Kopdes.pilih(sim, u.id), Db.t("Suaramu tercatat"), "cek", "stempel"), "Emas", "", why))
		for e in u.kata.slice(0, 2):
			var b := Kit.row(5)
			k.add_child(b)
			var orang := Db.orang(e[0])
			b.add_child(Kit.framed(orang.get("sprite", e[0]) if Art.has("potret/%s/biasa" % orang.get("sprite", e[0])) else e[0], "biasa", 36))
			var kata := Kit.label("%s: \"%s\"" % [orang.get("nama", ""), e[1]], 11, Kit.INK, true)
			b.add_child(kata)
	if why != "" and hasil.is_empty():
		add_child(Kit.label(why, 11, Kit.RED, true))
	if Kopdes.sedang_rapat(s) and Kopdes.aktif(s):
		add_child(Kit.item(Kit.icon("mikrofon"), Db.t("Rapat sedang berlangsung"), Db.t("Berbicara di depan anggota bisa membuat yang ragu ikut mendukung pilihanmu."), [Kit.button(Db.t("Berbicara"), func(): coba(Kopdes.bicara(sim), Db.t("Beberapa anggota mengangguk"), "mikrofon", "tepuk"), "Emas", "", "x" if v.get("bicara", false) or v.get("pilih", "") == "" else "")]))
	elif hasil.is_empty():
		add_child(Kit.label(Db.t("Rapat anggota tanggal %d, pukul 15.30 sampai 17.00.") % Kopdes.tanggal_rapat(s), 11, Kit.SOFT, true))
