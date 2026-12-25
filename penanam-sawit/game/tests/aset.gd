extends DasarUji
## Pinjaman bank, properti, modal, armada, ternak, mutu tanah, dan simpanan versi 5.


## Permainan yang usahanya sudah cukup besar untuk semua layanan.
func _mapan(sd := 7) -> Sim:
	var g := game(sd)
	g.s.level = 20
	g.s.money = 40000000
	g.s.karier = 5
	g.s.docs = {}
	for d in Db.docs: g.s.docs[d.id] = 0
	return g


func _pinjam(g: Sim, n := 1000000, kali := 4) -> Dictionary:
	eq(Kredit.pinjam(g, "usaha", n, kali), "", "pinjaman usaha disetujui")
	return Kredit.ambil(g.s, "usaha")


# ---------------------------------------------------------------- bank
func uji_kredit_syarat() -> bool:
	var g := game()
	yes(Kredit.syarat(g.s, "usaha") != "", "petani baru tanpa surat ditolak dengan alasan")
	yes(Kredit.syarat(g.s, "kebun") != "", "kredit kebun perlu level")
	g = _mapan()
	eq(Kredit.syarat(g.s, "usaha"), "", "usaha mapan boleh meminjam")
	var uang := g.s.money
	yes(Kredit.pinjam(g, "usaha", Kredit.maks(g.s, "usaha") + 50000, 4) != "", "di atas batas ditolak")
	yes(Kredit.pinjam(g, "usaha", 1000000, 5) != "", "jumlah angsuran yang tidak ditawarkan ditolak")
	yes(Kredit.pinjam(g, "usaha", 1000, 4) != "", "terlalu kecil ditolak")
	eq(g.s.money, uang, "yang ditolak tidak mengubah uang")
	return true


func uji_kredit_terbuka() -> bool:
	var g := _mapan()
	var r := Kredit.rencana(g.s, "usaha", 1000000, 4)
	var uang := g.s.money
	var p := _pinjam(g)
	eq(g.s.money - uang, int(r.terima), "uang yang diterima sama dengan yang ditunjukkan")
	eq(int(p.total), int(r.total), "total sama dengan yang ditunjukkan")
	eq(int(p.jatuh), g.s.day + int(Kredit.d().selang), "jatuh tempo pertama")
	yes(Kredit.syarat(g.s, "usaha") != "", "tidak bisa meminjam dua kali")
	uang = g.s.money
	for i in 4: eq(Kredit.angsur(g, "usaha"), "", "angsuran %d" % (i + 1))
	eq(uang - g.s.money, int(r.total), "yang dibayar persis totalnya")
	yes(Kredit.ambil(g.s, "usaha").is_empty() and int(g.s.kredit.lunas) == 1, "lunas")
	yes(Kredit.angsur(g, "usaha") != "", "tidak bisa mengangsur yang sudah lunas")
	return true


func uji_kredit_lunas_awal() -> bool:
	var g := _mapan()
	var p := _pinjam(g, 2000000, 12)
	var n := Kredit.pelunasan(p)
	yes(n < int(p.sisa) and n >= 2000000, "lunas lebih awal lebih murah, tetapi tidak di bawah pokok (%d)" % n)
	var uang := g.s.money
	eq(Kredit.lunasi(g, "usaha"), "", "dilunasi")
	eq(uang - g.s.money, n, "yang dibayar sama dengan yang ditunjukkan")
	return true


## Utang tidak boleh tumbuh tanpa batas, seburuk apa pun pemainnya.
func uji_kredit_batas() -> bool:
	var g := _mapan()
	g.s.money = 100000
	for id in ["usaha", "kebun"]:
		if Kredit.syarat(g.s, id) == "": Kredit.pinjam(g, id, Kredit.maks(g.s, id), 12 if id == "usaha" else 20)
	yes(Kredit.utang(g.s) <= Kredit.batas(g.s) * 1.3, "utang seluruhnya mengikuti batas")
	var awal := Kredit.utang(g.s)
	var skor := float(g.s.kredit.skor)
	g.s.money = 0
	for i in 60:
		g.s.day += 1
		Kredit.hari(g.s)
	yes(Kredit.utang(g.s) < awal * 1.6, "denda berhenti bertambah setelah macet (%d dari %d)" % [Kredit.utang(g.s), awal])
	yes(float(g.s.kredit.skor) < skor, "riwayat bayar memburuk")
	yes(Kredit.syarat(g.s, "usaha") != "", "yang macet tidak diberi pinjaman lagi")
	yes(g.s.money >= 0, "uang tidak pernah minus")
	g.s.money = 9000000
	Kredit.hari(g.s)
	yes(g.s.money >= 5000000 and g.s.money < 9000000, "bank memotong sebagian, tidak menghabiskan dompet")
	return true


func uji_kredit_kendaraan() -> bool:
	var g := _mapan()
	for i in 10: g.s.harian.append({"m": 1500000, "k": 400000})
	for id in ["pickup", "truk", "mobil"]:
		if Kredit.kendaraan_block(g.s, id) != "": continue
		var uang := g.s.money
		var harga := int(Db.get_def("vehicle", id).harga)
		eq(Kredit.kendaraan(g, id, 6), "", id + " dibeli dengan cicilan")
		yes(g.s.vehicles.has(id), "kendaraannya langsung ada")
		yes(uang - g.s.money >= Kredit.muka(id) and uang - g.s.money < harga * 0.3, "yang keluar hanya uang muka dan biaya")
		g.s.money = 0
		if g.s.active_vehicle == id: g.s.active_vehicle = ""
		for i in 20:
			g.s.day += 1
			Kredit.hari(g.s)
		yes(not g.s.vehicles.has(id) and Kredit.ambil(g.s, "kendaraan").is_empty(), "angsuran macet: kendaraannya ditarik dan utangnya selesai")
		return true
	yes(false, "ada kendaraan yang bisa dicicil")
	return true


# ---------------------------------------------------------------- properti, modal, armada
func uji_properti() -> bool:
	var g := _mapan()
	for d in Db.modal.properti:
		var uang := g.s.money
		eq(Properti.beli(g, d.id), "", d.id + " dibeli")
		eq(uang - g.s.money, int(d.harga), "harganya sesuai")
		yes(Properti.beli(g, d.id) != "", "tidak bisa dibeli dua kali")
		var masuk := 0
		for i in 20:
			g.s.day += 1
			g.s.weather = "cerah"
			uang = g.s.money
			Properti.hari(g.s, g.rng)
			masuk += g.s.money - uang
		yes(masuk > 0 and masuk < int(d.harga) * 0.6, "%s: sewa 20 hari %d, wajar terhadap harganya" % [d.id, masuk])
		yes(float(g.s.aset.properti[d.id].kondisi) < 95.0, "bangunan menua")
		eq(Properti.rawat(g, d.id), "", "dirawat")
		eq(float(g.s.aset.properti[d.id].kondisi), 100.0, "kembali bagus")
		yes(Properti.harga_jual(g.s, d.id) < int(d.harga), "beli lalu jual tidak menguntungkan")
		eq(Properti.jual(g, d.id), "", "dijual")
		yes(not Properti.punya(g.s, d.id), "bukan miliknya lagi")
		g.s.money = 40000000
	return true


## Modal boleh untung rata-rata, tetapi risikonya nyata dan tidak menjadi mesin uang.
func uji_modal() -> bool:
	for u in Db.modal.modal:
		var g := _mapan(3)
		var untung := 0
		var rugi := 0
		var total := 0.0
		for i in 300:
			g.s.money = 40000000
			eq(Properti.tanam(g, u.id, int(u.min)), "", u.id + " diterima") if i == 0 else Properti.tanam(g, u.id, int(u.min))
			var uang := g.s.money
			g.s.day += int(u.hari)
			Properti.hari(g.s, g.rng)
			var k := float(g.s.money - uang) / float(u.min) - 1.0
			total += k
			if k < 0.0: rugi += 1
			else: untung += 1
		yes(rugi > 0 and untung > rugi, "%s: %d untung, %d rugi" % [u.id, untung, rugi])
		var harian := total / 300.0 / float(u.hari)
		yes(harian > 0.0 and harian < 0.03, "%s: hasil rata-rata %.2f%% sehari" % [u.id, harian * 100.0])
	return true


func uji_armada() -> bool:
	var g := _mapan()
	yes(Properti.sewakan(g, "truk") != "", "tidak punya truk, tidak bisa disewakan")
	eq(Business.buy_vehicle(g.s, "pickup"), "", "beli pikap")
	if g.s.active_vehicle == "pickup": g.s.active_vehicle = ""
	eq(Properti.sewakan(g, "pickup"), "", "disewakan")
	yes(Properti.disewa(g.s, "pickup") and Properti.sewakan(g, "pickup") != "", "tidak bisa disewakan dua kali sehari")
	var uang := g.s.money
	Properti.hari(g.s, g.rng)
	yes(g.s.money > uang and not Properti.disewa(g.s, "pickup"), "pulang dan dibayar")
	return true


# ---------------------------------------------------------------- ternak
func _peternak() -> Sim:
	var g := _mapan()
	g.s.facilities["kandang"] = {"lv": 2, "kondisi": 100.0, "mogok": false}
	return g


func uji_ternak() -> bool:
	var g := game()
	yes(Ternak.beli(g, "ayam") != "", "tanpa kandang tidak bisa")
	g = _peternak()
	for j in Db.ternak.jenis:
		eq(Ternak.beli(g, j.id), "", j.id + " dibeli")
		for r in j.sprite: yes(Art.has("hewan/" + r + "/diam") or Art.rec.keys().any(func(k): return k.contains(r)), "gambar " + r)
	eq(Ternak.beli_pakan(g, 200), "", "pakan dibeli")
	var dapat := {}
	for i in 14:
		for h in range(6, 30):
			g.s.hour = h % 24
			Ternak.jam(g.s)
		g.s.day += 1
		Ternak.beri_makan(g)
		g.s.energy = 100.0
		Ternak.isi_air(g)
		Ternak.bersihkan(g)
		for h in g.s.ternak.hewan:
			Ternak.elus(g, int(h.no))
			h.sakit = 0
		Ternak.hari(g.s, g.rng)
		for k in Ternak.ambil_semua(g): dapat[k] = true
	for j in Db.ternak.jenis:
		if j.has("hasil"): yes(dapat.has(j.hasil.item), "%s memberi %s" % [j.id, j.hasil.item])
	yes(g.s.ternak.hewan.all(func(h): return float(h.senang) > 60.0), "yang dirawat senang")
	yes(Ternak.jasa(g.s, "hama") < 1.0 and Ternak.jasa(g.s, "jaga") < 1.0, "kucing dan anjing berguna")
	var n: int = g.s.ternak.hewan.size()
	for i in 200:
		if Ternak.beli(g, "ayam") != "": break
	yes(Ternak.terisi(g.s) <= Ternak.ruang(g.s) and g.s.ternak.hewan.size() >= n, "isi kandang tidak melewati ruangnya")
	var a: Dictionary = g.s.ternak.hewan.filter(func(h): return h.j == "ayam")[0]
	var uang := g.s.money
	eq(Ternak.jual(g, int(a.no)), "", "ayam dijual")
	yes(g.s.money > uang, "ada uangnya")
	var k: Dictionary = g.s.ternak.hewan.filter(func(h): return h.j == "kucing")[0]
	yes(Ternak.jual(g, int(k.no)) != "", "kucing tidak dijual")
	return true


func uji_ternak_telantar() -> bool:
	var g := _peternak()
	Ternak.beli(g, "kambing")
	g.s.ternak.air = 0.0
	for i in 25:
		for h in 24:
			g.s.hour = h
			g.s.weather = "cerah"
			Ternak.jam(g.s)
		Ternak.hari(g.s, g.rng)
	yes(g.s.ternak.hewan.is_empty() or float(g.s.ternak.hewan[0].senang) <= 0.0, "yang ditelantarkan sakit atau dibawa petugas")
	return true


# ---------------------------------------------------------------- tanah
func uji_tanah() -> bool:
	var g := game()
	var a := Tanah.mutu(g.s, "pemula")
	for i in 10: Tanah.garap(g.s, "pemula", "kompos")
	yes(Tanah.mutu(g.s, "pemula") > a + 10.0, "kompos memperbaiki tanah")
	var baik := Tanah.laju(g.s, "pemula")
	for i in 200: Tanah.garap(g.s, "pemula", "pupuk_super")
	yes(Tanah.mutu(g.s, "pemula") >= 5.0 and Tanah.laju(g.s, "pemula") < baik, "pupuk berlebihan menguruskan tanah sampai batasnya")
	for i in 400: Tanah.hari(g.s)
	yes(absf(Tanah.mutu(g.s, "pemula") - Tanah.AWAL.pemula) < 1.0, "dibiarkan lama, tanah pulih")
	return true


# ---------------------------------------------------------------- simpanan
func uji_simpan_semua() -> bool:
	var g := _peternak()
	_pinjam(g)
	Properti.beli(g, "kontrakan")
	Properti.tanam(g, "kios", 200000)
	Ternak.beli(g, "ayam")
	Tanah.garap(g.s, "pemula", "kompos")
	var r := SaveCodec.decode(SaveCodec.encode(g.s))
	yes(r.ok, "terbaca")
	var b := Sim.new(r.state)
	eq(Kredit.utang(b.s), Kredit.utang(g.s), "utang")
	yes(Properti.punya(b.s, "kontrakan") and b.s.aset.modal.size() == 1, "aset")
	eq(b.s.ternak.hewan[0].nama, g.s.ternak.hewan[0].nama, "ternak")
	eq(Tanah.mutu(b.s, "pemula"), Tanah.mutu(g.s, "pemula"), "tanah")
	for i in 12: b._new_day()
	yes(not Kredit.ambil(b.s, "usaha").is_empty(), "pinjaman tetap berjalan setelah dimuat")
	return true


## Simpanan yang dibuat oleh versi 3.0.0 yang sungguhan.
func uji_simpanan_v5() -> bool:
	var teks := FileAccess.get_file_as_string("res://tests/bahan/simpanan_v5.json")
	var lama: Dictionary = JSON.parse_string(JSON.parse_string(teks).body)
	eq(int(lama.v), 5, "bahan uji memang versi 5")
	var r := SaveCodec.decode(teks)
	yes(r.ok and r.migrasi, "terbuka dan ditandai pindah versi: " + r.pesan)
	var s: GameState = r.state
	for f in ["money", "day", "level", "xp", "karier", "farm_name"]: eq(s.get(f), lama[f] if lama[f] is String else int(lama[f]), f)
	for f in ["palms", "vehicles", "relations", "quests", "facilities", "dex", "parcels", "docs"]: eq(s.get(f).size(), lama[f].size(), f)
	yes(s.latihan.get("lewat", false), "pemain lama tidak diajari dari awal")
	var sim := Sim.new(s)
	for i in 5:
		for h in 24: sim.advance(Db.bal.waktu.detik_per_jam if Db.bal.waktu.has("detik_per_jam") else 10.0)
	yes(s.day >= int(lama.day) + 1, "permainan berlanjut sampai hari %d" % s.day)
	yes(Hp.punya(s, Hp.AWAL[0]) and Kredit.utang(s) >= 0, "sistem baru langsung berjalan")
	return true
