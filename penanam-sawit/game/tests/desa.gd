extends DasarUji
## Uji tempat-tempat desa yang hidup: koperasi, dapur MBG, sekolah, kebun sayur, dan acara warga.


func _anggota(uang := 3000000) -> Sim:
	var g := game(5)
	g.s.money = uang
	eq(Kopdes.gabung(g), "", "bisa mendaftar")
	return g


func _hari(g: Sim, n: int) -> void:
	for i in n:
		g._new_day()


func _kas_cocok(g: Sim, awal: int, cat: String) -> void:
	var t := awal
	for l in g.s.ledger:
		t += int(l.n)
	eq(g.s.money, t, cat + ": buku kas cocok")


func uji_kopdes_anggota() -> bool:
	var g := game(5)
	Kopdes.siapkan(g.s)
	yes(not Kopdes.anggota(g.s) and Kopdes.bonus(g.s) == 1.0, "bukan anggota tidak dapat harga anggota")
	var umum := Kopdes.harga(g.s, "beras")
	yes(Kopdes.setor(g, 1000) != "" and Kopdes.pinjam(g, 100000, 2) != "", "simpanan dan pinjaman hanya untuk anggota")
	g.s.money = 50000
	yes(Kopdes.gabung(g) != "", "uang pokok harus cukup")
	g.s.money = 400000
	g.s.ledger.clear()
	eq(Kopdes.gabung(g), "", "bisa mendaftar")
	eq(g.s.money, 300000, "simpanan pokok dibayar")
	yes(Kopdes.gabung(g) != "", "tidak bisa mendaftar dua kali")
	yes(Kopdes.harga(g.s, "beras") < umum, "anggota belanja lebih murah")
	var lot := {"m": [], "q": "B", "kg": 100.0, "n": 5}
	var q := Economy.quote(g.s, "kopdes", lot)
	yes(q.faktor.any(func(f): return is_equal_approx(f[1], 1.03)), "harga anggota tampil di rincian")
	var n := Kopdes.stok(g.s, "beras")
	yes(n > 0, "rak terisi")
	eq(Kopdes.beli(g, "beras", 5), "", "bisa membeli")
	eq(Kopdes.stok(g.s, "beras"), n - 5, "stok berkurang")
	yes(Kopdes.beli(g, "beras", 500) != "", "tidak bisa membeli melebihi stok")
	yes(Kopdes.shu(g.s) >= 0 and int(g.s.kopdes.belanja) > 0, "belanja dihitung untuk bagi hasil")
	_kas_cocok(g, 400000, "anggota")
	eq(Kopdes.setor(g, 100000), "", "setor sukarela")
	eq(Kopdes.simpanan(g.s), 200000, "jumlah simpanan")
	var uang := g.s.money
	eq(Kopdes.keluar(g), "", "keluar baik-baik")
	eq(g.s.money, uang + 200000, "seluruh simpanan kembali")
	yes(Kopdes.gabung(g) != "", "tidak bisa langsung mendaftar lagi")
	return true


func uji_kopdes_sebulan() -> bool:
	var g := _anggota()
	eq(Kopdes.setor(g, 1000000), "", "setor sukarela")
	g.s.kopdes.belanja = 1000000
	g.s.kopdes.jual = 5000000
	while g.s.date() != 10:
		g._new_day()
	var v: Dictionary = g.s.kopdes.suara
	yes(v.has("hasil"), "hasil rapat keluar tanggal 10")
	eq(int((v.hasil as Dictionary).values().reduce(func(a, b): return a + b)), Kopdes.HADIR, "jumlah suara sama dengan yang hadir")
	yes(Kopdes.putusan(g.s).is_empty(), "keputusan belum berlaku bulan ini")
	var suka := int(g.s.kopdes.suka)
	g._new_day()
	eq(g.s.date(), 1, "bulan baru")
	yes(not Kopdes.putusan(g.s).is_empty(), "keputusan berlaku bulan depannya")
	var harap := int(round((1000000 * 0.03 + 5000000 * 0.012) / 100.0)) * 100 + 10000 - 20000
	eq(int(g.s.kopdes.suka), suka + harap, "bagi hasil dan jasa simpanan masuk, simpanan wajib terpotong")
	eq(int(g.s.kopdes.belanja), 0, "hitungan bulan baru mulai dari nol")
	eq(Kopdes.daftar_usul(g.s).size(), 3, "ada tiga usul baru")
	yes(not Kopdes.daftar_usul(g.s).any(func(u): return u.id == Kopdes.putusan(g.s).id), "usul yang sedang berlaku tidak diulang")
	g.s.kopdes.suka = 0
	g.s.money = 0
	_hari(g, 10)
	eq(int(g.s.kopdes.tunggak), 1, "simpanan wajib tertunggak kalau uang habis")
	g.s.money = 0
	g.s.kopdes.suka = 0
	_hari(g, 10)
	yes(not Kopdes.aktif(g.s) and Kopdes.bonus(g.s) == 1.0, "dua bulan menunggak: potongan berhenti")
	g.s.money = 100000
	eq(Kopdes.bayar_tunggak(g), "", "tunggakan bisa dilunasi")
	yes(Kopdes.aktif(g.s), "potongan kembali")
	return true


func uji_kopdes_rapat() -> bool:
	var g := _anggota()
	Kopdes.siapkan(g.s)
	var u: Array = Kopdes.daftar_usul(g.s)
	# usul yang paling lemah bisa menang kalau pemain berbicara dan disukai warga
	var h := Kopdes.hitung(g.s)
	var lemah: String = u[0].id
	for e in u:
		if h[e.id] < h[lemah]: lemah = e.id
	eq(Kopdes.pilih(g, lemah), "", "bisa memilih")
	eq(Kopdes.hitung(g.s)[lemah], h[lemah] + 1, "satu anggota satu suara")
	yes(Kopdes.bicara(g) != "", "berbicara hanya saat rapat")
	while g.s.date() != Kopdes.tanggal_rapat(g.s):
		g._new_day()
	yes(g.s.weekday() != 6, "rapat tidak jatuh pada hari Minggu")
	g.s.hour = 15.7
	g.s.rep.warga = 90.0
	eq(Kopdes.bicara(g), "", "bisa berbicara")
	yes(Kopdes.hitung(g.s)[lemah] >= h[lemah] + 6, "yang ragu ikut")
	yes(Kopdes.bicara(g) != "", "hanya sekali")
	# setiap keputusan benar-benar mengubah sesuatu
	for e in Db.kopdes.usul:
		g.s.kopdes["putus"] = []
		var a := [Kopdes.harga(g.s, "pupuk"), Economy.kuota(g.s, "kopdes"), Kopdes.maks_stok(g.s, "beras"), Kopdes.harga_pangan(g.s, "sayur"), Kopdes.efek(g.s, "darurat", 0.0), Kopdes.efek(g.s, "aus", 1.0)]
		g.s.kopdes["putus"] = [[Kopdes.bulan(g.s), e.id]]
		var b := [Kopdes.harga(g.s, "pupuk"), Economy.kuota(g.s, "kopdes"), Kopdes.maks_stok(g.s, "beras"), Kopdes.harga_pangan(g.s, "sayur"), Kopdes.efek(g.s, "darurat", 0.0), Kopdes.efek(g.s, "aus", 1.0)]
		yes(a != b, "keputusan %s berpengaruh" % e.id)
	g.s.kopdes["putus"] = [[Kopdes.bulan(g.s), "darurat"]]
	var uang := g.s.money
	g.jatuh_sakit("demam", 3)
	eq(g.s.money, uang + 250000, "dana darurat turun saat sakit")
	eq(Kopdes.darurat(g.s), 0, "hanya sekali sebulan")
	return true


func uji_kopdes_pinjaman() -> bool:
	var g := _anggota(1000000)
	yes(Kopdes.pinjam(g, 200000, 2) != "", "anggota baru belum bisa meminjam")
	eq(Kopdes.setor(g, 300000), "", "setor")
	_hari(g, 5)
	var maks := Kopdes.plafon(g.s)
	yes(maks >= 2000000 and maks % 50000 == 0, "batas lima kali simpanan (%d)" % maks)
	yes(Kopdes.pinjam(g, maks + 50000, 2) != "" and Kopdes.pinjam(g, 500000, 3) != "", "di luar batas ditolak")
	var r := Kopdes.rencana(g.s, 1000000, 4)
	eq(int(r.total), 1020000, "jasa 1% per sepuluh hari")
	g.s.money = 1000000
	g.s.ledger.clear()
	eq(Kopdes.pinjam(g, 1000000, 4), "", "pinjaman cair")
	yes(Kopdes.bisa_tarik(g.s) < int(g.s.kopdes.suka), "sebagian simpanan ditahan selama meminjam")
	g.s.kopdes.suka = 0
	eq(g.s.money, 2000000, "uang masuk penuh tanpa potongan")
	yes(Kopdes.keluar(g) != "", "tidak bisa keluar selama meminjam")
	for i in 4:
		_hari(g, 1)
		eq(Kopdes.angsur(g), "", "angsuran %d" % (i + 1))
	yes(Kopdes.pinjaman(g.s).is_empty(), "lunas sesudah empat angsuran")
	var keluar_ := 0
	for l in g.s.ledger:
		if l.k in ["Pinjaman koperasi", "Jasa pinjaman"]: keluar_ += int(l.n)
	eq(keluar_, -20000, "biaya seluruhnya sama dengan jasanya")
	# lebih awal: jasa sisa tidak ditagih
	g.s.kopdes.pokok = 1000000
	g.s.money = 5000000
	eq(Kopdes.pinjam(g, 400000, 4), "", "meminjam lagi")
	eq(Kopdes.pelunasan(g.s), 408000 - 6000, "tiga dari empat jasa dihapus")
	var uang := g.s.money
	eq(Kopdes.lunasi(g), "", "lunas lebih awal")
	eq(g.s.money, uang - 402000, "bayar sesuai hitungan")
	yes(Kopdes.pinjaman(g.s).is_empty(), "pinjaman selesai")
	# terlambat: denda tetap, lalu dimusyawarahkan. Tidak pernah membengkak tanpa akhir
	eq(Kopdes.pinjam(g, 400000, 2), "", "meminjam lagi")
	g.s.money = 0
	g.s.kopdes.suka = 0
	_hari(g, 5)
	eq(int(g.s.kopdes.pinjam.denda), 0, "belum ada denda pada hari jatuh tempo")
	_hari(g, 4)
	eq(int(g.s.kopdes.pinjam.denda), 15000, "denda tetap per hari sesudah masa tenggang")
	_hari(g, 9)
	var p := Kopdes.pinjaman(g.s)
	yes(g.s.kopdes.macet and int(p.kali) == 6 and int(p.denda) == 0, "dibagi ulang lewat musyawarah")
	yes(int(p.sisa) <= 404000 + 45000, "denda berhenti (%d)" % int(p.sisa))
	# potong otomatis dari simpanan sukarela
	g.s.kopdes.suka = 5000000
	var sisa := int(p.sisa)
	_hari(g, 5)
	yes(Kopdes.pinjaman(g.s).is_empty() or int(g.s.kopdes.pinjam.sisa) < sisa, "angsuran terpotong otomatis")
	return true


func uji_kopdes_program() -> bool:
	var g := _anggota()
	eq(Kopdes.pesan_pupuk(g, 10), "", "pesan pupuk bersama")
	yes(Kopdes.harga_bersama(g.s) < Kopdes.harga(g.s, "pupuk"), "lebih murah daripada eceran")
	yes(Kopdes.ambil_pupuk(g) != "", "belum datang")
	for i in 8:
		if g.s.kopdes.pesan.tiba: break
		g._new_day()
	var n := g.s.bag.count("pupuk")
	eq(Kopdes.ambil_pupuk(g), "", "bisa diambil")
	eq(g.s.bag.count("pupuk"), n + 10, "pupuk masuk tas")
	yes(Kopdes.syarat_bibit(g.s) != "", "bibit perlu keanggotaan sepuluh hari dan buku usaha")
	_hari(g, 10)
	g.s.docs["buku_usaha"] = 0
	for i in 5:
		eq(Kopdes.ambil_bibit(g), "", "bibit ke-%d" % (i + 1))
	yes(Kopdes.ambil_bibit(g) != "", "jatah lima sebulan")
	yes(Kopdes.jemput(g) != "", "perlu gudang")
	g.s.facilities["gudang"] = {"lv": 1, "kondisi": 100.0, "mogok": false}
	g.s.settings_work.jual_ke = ""
	eq(Kopdes.jemput(g), "", "truk dipanggil")
	g.s.store.add_lot({"m": [], "q": "B", "kg": 300.0, "n": 12})
	var uang := g.s.money
	g._new_day()
	yes(g.s.money > uang + 300000 and g.s.store.lots.is_empty(), "tandan dijemput dan dibayar")
	# hasil pekarangan tidak bisa diputar: di mana pun membelinya selalu lebih mahal
	for i in Db.kopdes.pangan:
		var murah := INF
		for t in Db.places:
			if Layanan.dagangan(t).has(i): murah = minf(murah, Layanan.harga(g.s, t, i))
		if Db.kopdes.stok.has(i): murah = minf(murah, Kopdes.harga(g.s, i))
		g.s.kopdes["putus"] = [[Kopdes.bulan(g.s), "pangan"]]
		yes(Kopdes.harga_pangan(g.s, i) < murah, "%s: %d harus di bawah harga toko %d" % [i, Kopdes.harga_pangan(g.s, i), int(murah)])
	g.s.bag.add("sayur", 3)
	yes(Kopdes.jual_pangan(g, "sayur", 3) > 0 and g.s.bag.count("sayur") == 0, "sayur terjual")
	return true


func uji_kopdes_simpan_muat() -> bool:
	var g := _anggota()
	Kopdes.setor(g, 200000)
	Kopdes.pesan_pupuk(g, 20)
	_hari(g, 12)
	var r := SaveCodec.decode(SaveCodec.encode(g.s))
	yes(r.ok, "tersimpan")
	eq(JSON.stringify(JSON.parse_string(JSON.stringify(r.state.kopdes))), JSON.stringify(JSON.parse_string(JSON.stringify(g.s.kopdes))), "keadaan koperasi utuh")
	var h := Sim.new(r.state)
	eq(Kopdes.harga(h.s, "beras"), Kopdes.harga(g.s, "beras"), "harga sama sesudah dimuat")
	for i in 15: h._new_day()
	yes(Kopdes.anggota(h.s), "tetap anggota")
	return true


# ---------------------------------------------------------------- bedengan sayur
func uji_bedengan() -> bool:
	var g := game(5)
	var s := g.s
	for i in 4:
		yes(Bedeng.ada(s, "sd%d" % i), "kebun sekolah sudah ditanami murid saat permainan dimulai")
		yes(not Bedeng.ada(s, "rumah%d" % i), "bedengan rumah masih kosong")
	s.weather = "cerah"
	eq(Bedeng.aksi(s, "rumah0"), "tanam", "yang kosong bisa ditanami")
	yes(Bedeng.tanam(g, "rumah0", "bayam") != "", "perlu benih")
	eq(g.buy("benih_bayam", 1), "", "benih dijual di pembibitan")
	eq(Bedeng.tanam(g, "rumah0", "bayam"), "", "ditanam")
	eq(s.bag.count("benih_bayam"), 0, "benihnya terpakai")
	yes(Bedeng.tanam(g, "rumah0", "bayam") != "", "satu bedengan satu tanaman")
	eq(Bedeng.aksi(s, "rumah0"), "siram", "perlu disiram")
	eq(Bedeng.siram(g, "rumah0"), "", "disiram")
	eq(Bedeng.aksi(s, "rumah0"), "lihat", "cukup sekali sehari")
	yes(Bedeng.siram(g, "rumah0") != "", "tidak disiram dua kali")
	for i in int(Bedeng.tanaman("bayam").hari):
		eq(Bedeng.matang(s, "rumah0"), false, "belum matang hari ke-%d" % i)
		s.bedeng.rumah0.air = s.day
		s.day += 1
		Bedeng.hari(s, false)
	yes(Bedeng.matang(s, "rumah0"), "matang sesudah %d hari" % int(Bedeng.tanaman("bayam").hari))
	var d := Bedeng.panen(g, "rumah0")
	eq([d.item, int(d.n), d.sekolah], [Bedeng.tanaman("bayam").hasil[0], int(Bedeng.tanaman("bayam").hasil[1]), false], "panen penuh")
	yes(not Bedeng.ada(s, "rumah0"), "bedengannya kosong lagi")
	eq(Bedeng.panen(g, "rumah0"), {}, "tidak bisa panen dua kali")
	# hujan ikut menyiram, dan yang dibiarkan kering akan layu
	s.bag.add("benih_cabai", 2)
	eq(Bedeng.tanam(g, "rumah1", "cabai"), "", "tanam cabai")
	eq(Bedeng.tanam(g, "rumah2", "cabai"), "", "tanam cabai lagi")
	s.day += 1
	Bedeng.hari(s, true)
	eq(int(s.bedeng.rumah1.umur), 1, "hujan membuatnya tumbuh")
	var layu := []
	for i in int(Db.kebun_sayur.kering_mati):
		s.bedeng.rumah2.air = s.day
		s.day += 1
		layu += Bedeng.hari(s, false)
	yes(not Bedeng.ada(s, "rumah1") and Bedeng.ada(s, "rumah2"), "hanya yang kering yang layu")
	yes(layu.size() > 0, "kabarnya sampai di laporan pagi")
	# kebun sekolah: hasilnya untuk dapur
	var ada := int(s.mbg.get("bahan", {}).get(Bedeng.tanaman(s.bedeng.sd0.jenis).hasil[0], 0))
	s.bedeng.sd0.umur = 20
	var dekat := Sekolah.dekat(s, "sd")
	d = Bedeng.panen(g, "sd0")
	yes(d.sekolah and int(d.n) == 1, "dari kebun sekolah hanya membawa seikat")
	yes(int(s.mbg.bahan[d.item]) > ada and Sekolah.dekat(s, "sd") > dekat, "sisanya untuk Dapur MBG, dan sekolahnya makin mengenal")
	for id in Db.kebun_sayur.tanaman:
		var t := Bedeng.tanaman(id)
		var modal := float(Db.items[t.benih].harga)
		var terima := float(t.hasil[1]) * Layanan.lantai(s, t.hasil[0]) / 1.04
		yes(terima > modal * 1.3 and terima < modal * 14.0, "%s: modal %d, hasil paling tinggi %d" % [id, modal, terima])
	return true


# ---------------------------------------------------------------- dapur MBG
func uji_mbg_menu() -> bool:
	for m in Db.mbg.menu:
		yes(m.bahan.size() >= 2 and int(m.gizi[0]) >= 450 and int(m.gizi[0]) <= 750, "%s: porsi anak sekolah, %d kkal" % [m.nama, int(m.gizi[0])])
		for i in m.bahan:
			yes(Db.items.has(i) and Db.mbg.harga.has(i), "%s: bahan %s dibeli dapur" % [m.nama, i])
	for h in range(1, 40):
		eq(Mbg.masak(h), (h - 1) % 7 < 5, "masak Senin sampai Jumat, hari %d" % h)
		if Mbg.masak(h):
			yes(Mbg.menu(h).has("nama"), "ada menu hari %d" % h)
	var g := game(5)
	var s := g.s
	s.hour = 3.0
	eq(Mbg.tahap(s), -1, "pukul tiga dapur masih gelap")
	var lama := -1
	for i in 100:
		s.hour = 4.0 + i * 0.1
		var t := Mbg.tahap(s)
		if t >= 0:
			yes(t >= lama, "tahapnya berurutan pukul %.1f" % s.hour)
			lama = t
	eq(lama, Db.mbg.tahap.size() - 1, "semua tahap terlewati dalam sehari")
	return true


func uji_mbg_bahan() -> bool:
	var g := game(5)
	var s := g.s
	s.money = 0
	s.ledger.clear()
	s.bag.items.clear()
	var b: Dictionary = Mbg.butuh(s)[0]
	eq(Mbg.setor(g, b.item, 3), 0, "tidak bisa menjual yang tidak dibawa")
	s.bag.add(b.item, int(b.perlu) + 5)
	var uang := Mbg.setor(g, b.item, 1)
	eq(uang, int(b.harga), "dibayar per buah")
	uang += Mbg.setor(g, b.item, 999)
	eq(uang, int(b.perlu) * (int(b.harga) + int(Db.mbg.bonus)), "tambahan saat satu bahan lengkap")
	eq(s.bag.count(b.item), 5, "dapur hanya membeli secukupnya")
	eq(Mbg.setor(g, b.item, 1), 0, "yang sudah lengkap tidak dibeli lagi")
	eq(s.money, uang, "uangnya masuk")
	_kas_cocok(g, 0, "dapur")
	# bahan dari warga dimasak pada hari berikutnya dan terasa di sekolah
	for x in Mbg.butuh(s):
		s.bag.add(x.item, int(x.perlu))
		Mbg.setor(g, x.item, int(x.perlu))
	var puas := Mbg.puas(s, "sd")
	s.day += 1
	var kabar := Mbg.hari(s)
	near_eq(Mbg.lokal(s.mbg.pakai, Mbg.menu(s.day)), 1.0, "semua bahan hari ini dari warga")
	yes(kabar.size() >= 1 and s.mbg.bahan.is_empty(), "ada kabarnya, dan daftar bahan mulai dari awal")
	s.day += 1
	Mbg.hari(s)
	yes(Mbg.puas(s, "sd") > puas, "murid lebih puas")
	return true


func uji_mbg_antar() -> bool:
	var g := game(5)
	var s := g.s
	s.day = 2
	Mbg.hari(s)
	eq(Mbg.tujuan(s), ["sd", "balai", "puskesmas"], "sebelum jembatan selesai hanya sisi barat")
	s.flags["jembatan"] = true
	eq(Mbg.tujuan(s), Mbg.SEKOLAH, "sesudahnya tiga sekolah")
	s.hour = 8.0
	eq(Mbg.benda(s).size(), 0, "kotaknya belum ada")
	s.hour = 10.0
	Mbg.tiba(s, "sd_gerbang")
	eq(Mbg.jam_tiba(s, "sd"), 10.0, "jam tibanya dicatat")
	eq(Mbg.benda(s).size(), 2, "kotaknya terlihat di SD saja")
	Mbg.terlambat(s)
	eq(Mbg.jam_tiba(s, "smp"), -1.0, "yang lain belum sampai")
	s.hour = 12.5
	yes(Mbg.jam_tiba(s, "smp") > Mbg.MAKAN, "terlambat tetap sampai")
	eq(Mbg.benda(s).size(), 6, "tiga sekolah makan")
	s.hour = 13.0
	eq(Mbg.benda(s).size(), 0, "sesudah makan dibereskan")
	s.mbg.puas = {"sd": 60.0, "smp": 60.0, "sma": 60.0}
	s.day += 1
	Mbg.hari(s)
	yes(Mbg.puas(s, "smp") < Mbg.puas(s, "sd"), "yang terlambat kurang puas")
	# kotak saran
	var dijawab := 0
	s.money = 5000000
	for i in 60:
		if not Mbg.saran(s).is_empty():
			var e := Mbg.saran(s)
			eq(Mbg.jawab(g, i % e.pilihan.size()), "", "saran %s bisa dijawab" % e.id)
			yes(Mbg.jawab(g, 0) != "", "sekali saja")
			dijawab += 1
		s.day += 1
		Mbg.hari(s)
	yes(dijawab >= 10, "saran terus datang, %d dalam 60 hari" % dijawab)
	for t in Mbg.SEKOLAH:
		yes(Mbg.puas(s, t) > 35.0 and Mbg.puas(s, t) <= 100.0, "%s: kepuasan wajar, %.0f" % [t, Mbg.puas(s, t)])
	return true


# ---------------------------------------------------------------- sekolah
func uji_sekolah_bantuan() -> bool:
	var g := game(5)
	var s := g.s
	var pernah := {}
	for h in 28:
		for d in Db.sekolah.sekolah:
			var l := Sekolah.minta(s, d.id)
			eq(l.size(), 0 if s.weekday() >= 5 else Sekolah.MINTA, "%s hari %d: jumlah permintaan" % [d.id, s.day])
			for u in l:
				pernah[d.id + u.id] = true
				s.sekolah.beres["%s:%s" % [d.id, u.id]] = s.day
			eq(l.map(func(u): return u.id), Sekolah.minta(s, d.id).map(func(u): return u.id), "tidak berubah di tengah hari")
			yes(not Sekolah.jadwal(s, d.id).is_empty() or s.weekday() == 6, "%s: jadwal hari %d" % [d.id, s.day])
		s.day += 1
		Sekolah.hari(s)
	var semua := 0
	for d in Db.sekolah.sekolah:
		semua += d.urusan.filter(func(u): return not u.get("pojok", false)).size()
		for u in d.urusan:
			yes(not Db.orang(u.dari).is_empty() and u.kesan.size() == 3 and u.jam[0] < u.jam[1], "%s/%s lengkap" % [d.id, u.id])
	eq(pernah.size(), semua, "dalam empat minggu semua bantuan pernah diminta")
	return true


func uji_sekolah_dekat() -> bool:
	var g := game(5)
	var s := g.s
	s.day = 2
	Sekolah.siapkan(s)
	yes(Sekolah.sumbang(g, "sd", 1) != "", "perlu buku")
	s.bag.add("buku", 40)
	eq(Sekolah.benda(s).size(), 0, "belum ada pojok baca")
	eq(Sekolah.sumbang(g, "sd", int(Db.sekolah.buku[0].n)), "", "menyumbang buku")
	eq(Sekolah.benda(s).size(), 1, "pojok baca berdiri")
	eq(Sekolah.buku(s, "sd"), int(Db.sekolah.buku[0].n), "jumlahnya dicatat")
	Sekolah.dekati(s, "sd", 100.0)
	s.day += 1
	var uang := s.money
	var kabar := Sekolah.hari(s)
	eq(kabar.size(), 3, "tiga tahap kedekatan sekaligus")
	eq(s.money, uang + 150000, "uang pembinaan sekali saja")
	s.day += 1
	eq(Sekolah.hari(s).size(), 0, "tidak berulang")
	var h := int(s.agenda.filter(func(a): return a.id == "kunjungan_kebun")[0].hari)
	yes(h > s.day - 1 and (h - 1) % 7 < 5, "kunjungan ke kebun jatuh di hari sekolah")
	while s.day < h:
		s.day += 1
	yes("kunjungan_kebun" in Acara.hari_ini(s), "kunjungan ada di daftar acara hari itu")
	return true


# ---------------------------------------------------------------- acara
func uji_acara_data() -> bool:
	var g := game(5)
	for a in Db.acara:
		yes(Tempat.titik(a.tempat) != Vector2.ZERO, a.id + ": tempatnya ada")
		yes(Art.has("ikon/" + a.ikon) and Art.has("ikon_k/" + a.ikon), a.id + ": ikon " + a.ikon)
		yes(a.jam[0] < a.jam[1], a.id + ": jam")
		if a.has("pemimpin"):
			yes(not Db.orang(a.pemimpin).is_empty(), a.id + ": pemimpin")
		for b in a.get("benda", []):
			yes(Art.has("obj/" + b[0]) or Art.frames("obj/" + b[0]) > 0, "%s: benda %s" % [a.id, b[0]])
		for p in a.get("peran", []):
			for x: String in p.siapa:
				yes(not Acara._cari(x).is_empty(), "%s: peserta %s" % [a.id, x])
		for t in ([a] if not a.has("topik") else a.topik):
			for e in t.get("naskah", []):
				yes((e[0] == "#" or not Db.orang(e[0]).is_empty()) and (e[1] == "*" or str(e[1]).length() > 6), "%s: naskah %s" % [a.id, e])
			if a.has("topik"):
				yes(t.putus.size() >= 2 and not t.langkah.is_empty(), "%s: pilihan" % t.id)
		if a.has("ikut"):
			yes(a.ikut.kesan.size() == 3, a.id + ": tanggapan")
	# dalam dua bulan semua acara bertanggal tetap pernah berlangsung. Yang hanya lewat agenda: karyawisata, aksi damai, dan kunjungan tamu
	g.s.flags["jembatan"] = true
	var pernah := {}
	for h in range(1, 71):
		for a in Acara.pada(g.s, h):
			pernah[a.id] = int(pernah.get(a.id, 0)) + 1
	for a in Db.acara:
		yes(pernah.has(a.id) == (a.has("pekan") or a.has("tanggal") or a.has("jadwal")), a.id + " pernah berlangsung")
	return true


func uji_acara_peserta() -> bool:
	var g := game(5)
	var s := g.s
	for jembatan in [false, true]:
		s.flags["jembatan"] = jembatan
		for h in range(1, 41):
			s.day = h
			var sibuk := {}
			for id in Acara.hari_ini(s):
				var a := Acara.lengkap(s, id)
				var p := Acara.peserta(s, a)
				if not a.get("peran", []).is_empty():            # upacara memakai jadwal harian murid
					yes(p.size() >= 4, "%s hari %d: ada yang datang, %d orang" % [id, h, p.size()])
				for o in p:
					var peran: Dictionary = a.peran[p[o][0]]
					var jam: Array = peran.get("jam", a.jam)
					yes(jembatan or Tempat.timur(Tempat.titik(Acara.rumah(o))) == Acara.di_timur(a), "%s: %s tidak menyeberang tanpa jembatan" % [id, o])
					for lain in sibuk.get(o, []):
						yes(jam[0] >= lain[1] or jam[1] <= lain[0], "%s dan %s: %s tidak di dua tempat, hari %d" % [id, lain[2], o, h])
					(sibuk.get_or_add(o, []) as Array).append([jam[0], jam[1], id])
				# yang membawakan naskah memang hadir
				for e in a.get("naskah", []):
					yes(p.has(e[0]) or e.size() > 2 and not p.has(e[2]), "%s hari %d: %s hadir untuk naskahnya" % [id, h, e[0]])
	return true


func uji_musyawarah() -> bool:
	var g := game(5)
	var s := g.s
	var a := Acara.def("musyawarah")
	for t in a.topik:
		for pilih in t.putus:
			s.acara = {}
			s.flags.erase("lampu_gang")
			s.day = 12
			s.hour = 10.0
			Acara.putuskan(s, t.id, pilih)
			eq(Acara.putusan(s, t.id), "", "%s/%s belum berlaku malam itu" % [t.id, pilih])
			s.day = 13
			eq(Acara.putusan(s, t.id), pilih, "%s/%s berlaku besoknya" % [t.id, pilih])
			eq(Acara.berlaku(s).size(), 1, "tampil di papan")
			yes(Acara.hari(s).size() >= 1, "menjadi kabar pagi")
			for o in t.get("atur", {}).get(pilih, {}):
				var e: Array = t.atur[pilih][o]
				yes(not Db.orang(o).is_empty(), "%s/%s: %s ada" % [t.id, pilih, o])
				while e.size() > 4 and not Acara._cocok(e[4], s.weekday()):
					s.day += 1
				if t.id != "lampu":
					eq(Acara._titah(s, o, (float(e[0]) + float(e[1])) * 0.5), [e[2], e[3]], "%s/%s: %s menjalankannya" % [t.id, pilih, o])
				s.day = 13
			s.day = 24
			eq(Acara.putusan(s, t.id), "", "%s/%s berakhir sesudah sebulan" % [t.id, pilih])
	s.acara = {}
	s.day = 12
	Acara.putuskan(s, "lampu", "lampu")
	eq(Acara.benda(s).filter(func(b): return b.gbr == "lampu").size(), 4, "empat lampu gang berdiri")
	Acara.putuskan(s, "truk", "henti")
	s.day = 15
	s.hour = 6.5
	yes(Acara.truk_menunggu(s), "truk menunggu di jam sekolah")
	s.hour = 10.0
	yes(not Acara.truk_menunggu(s), "sesudahnya jalan lagi")
	# tidak ada pemain pun desa tetap memutuskan
	s.acara = {}
	while not "musyawarah" in Acara.hari_ini(s):
		s.day += 1
	s.hour = 21.0
	s.weather = "cerah"
	Acara.jam(g)
	eq(s.acara.putus.size(), 1, "desa memutuskan sendiri")
	return true


func uji_mancing() -> bool:
	var g := game(5)
	var s := g.s
	s.weather = "cerah"
	yes(Mancing.bisa(s, "kolam") != "", "perlu pancing")
	s.money = 200000
	eq(g.buy("pancing", 1), "", "pancing dijual di toko")
	yes(g.buy("pancing", 1) != "", "cukup satu")
	eq(Mancing.bisa(s, "kolam"), "", "boleh memancing")
	var dapat := 0
	for i in 40:
		s.day = 2 + i
		s.energy = 100.0
		for k in Mancing.KAIL:
			s.hour = 7.0
			dapat += int(Mancing.tarik(g, "dermaga_nelayan", 95.0).ikan)
		s.hour = 7.0
		yes(Mancing.bisa(s, "dermaga_nelayan") != "", "ikannya jera sesudah enam kali")
	yes(dapat > 200 and dapat < 400, "hasilnya wajar: %d ekor dari 240 lemparan" % dapat)
	eq(int(Mancing.tarik(g, "kolam", 10.0).ikan), 0, "terlalu cepat ditarik, ikannya lepas")
	s.weather = "petir"
	yes(Mancing.bisa(s, "kolam") != "", "tidak memancing saat petir")
	return true


## Tidak ada barang yang bisa dibeli di satu tempat lalu langsung dijual lebih mahal di tempat lain.
func uji_tidak_ada_putaran_uang() -> bool:
	var g := game(5)
	var s := g.s
	s.flags["jembatan"] = true
	s.level = 20
	for n in Db.vendors:                                     # langganan akrab mendapat potongan terbesar
		Hubungan.tambah(s, n, 100.0, 100.0)
	var usul: Array = [""] + Kopdes.d().usul.filter(func(u): return u.efek.has("pangan") or u.efek.has("pupuk")).map(func(u): return u.id)
	yes(usul.size() >= 2, "ada keputusan koperasi yang mengubah harga pangan")
	var pasangan := 0
	for h in range(1, 100, 7):
		s.day = h
		for u in usul:
			s.kopdes = {}
			Kopdes.siapkan(s)
			s.money = 5000000
			Kopdes.gabung(g)
			if u != "":
				s.kopdes["putus"] = [[Kopdes.bulan(s), u]]
			for item in Db.items:
				var laku := _jual_terbaik(s, item)
				if laku[0] <= 0.0:
					continue
				for b in _beli_di(g, item):
					pasangan += 1
					yes(b[0] >= laku[0], "%s: beli di %s Rp%d, laku di %s Rp%d (hari %d, %s)" % [item, b[1], b[0], laku[1], laku[0], h, u])
	yes(pasangan > 300, "banyak pasangan harga diperiksa: %d" % pasangan)
	return true


## [harga, tempat] penjualan terbaik untuk satu barang.
func _jual_terbaik(s: GameState, item: String) -> Array:
	var out := [0.0, ""]
	var calon := [[float(Db.items[item].get("jual", 0)), "pengepul"]]
	for t in Db.places:
		for l in Db.places[t].get("layanan", []):
			if l[0] == "jual_barang" and item in l[1]:
				calon.append([roundf(float(Db.items[item].get("jual", 0)) * float(l[2]) / 100.0) * 100.0, t])
	if Kopdes.d().pangan.has(item):
		calon.append([float(Kopdes.harga_pangan(s, item)), "kopdes"])
	if Db.mbg.harga.has(item):
		calon.append([float(Mbg.harga(s, item)) + float(Db.mbg.bonus), "dapur MBG"])
	for c in calon:
		if c[0] > out[0]:
			out = c
	return out


## Semua tempat yang menjual barang itu ke pemain: [[harga, tempat], ...].
func _beli_di(g: Sim, item: String) -> Array:
	var s := g.s
	var out := []
	if Db.items[item].get("toko", "") != "":
		out.append([float(g.price_of(item)), "toko " + Db.items[item].toko])
	for t in Db.places:
		if Layanan.dagangan(t).has(item):
			out.append([float(Layanan.harga(s, t, item)), t])
	if Kopdes.d().stok.has(item):
		out.append([float(Kopdes.harga(s, item)), "kopdes"])
	for v in Db.vendors:
		for b in Dagang.isi(s, v):
			if b.item == item:
				out.append([float(b.harga), v])
	for a in Db.acara:
		for j in a.get("jajan", []):
			if j[0] == item:
				out.append([float(j[1]), a.id])
	return out
