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
