extends DasarUji
## Uji aturan main. Jalankan: godot --headless --path . res://tests/uji.tscn


# ---------------------------------------------------------------- data
func uji_data_saling_cocok() -> bool:
	for q in Db.quests:
		yes(Db.has_def("npc", q.pemberi), q.id + " pemberi")
		if q.has("setelah"): yes(Db.has_def("quest", q.setelah), q.id + " setelah")
		for st in q.langkah:
			yes(Db.map.tempat.has(st.tuju), "%s tujuan %s" % [q.id, st.tuju])
			if st.has("cek"): Quests.check(GameState.new(), st.cek)
			if st.has("serah"): yes(Db.items.has(st.serah), q.id + " barang")
		for it in q.hadiah.get("item", {}): yes(Db.items.has(it), q.id + " hadiah " + it)
	for n in Db.npcs:
		for plan in [n.jadwal, n.get("jadwal_jembatan", [])]:
			for e in plan:
				if e[1] in ["rumah", "@rumah", "peron_desa"] or e[1].get_slice(":", 0) in ["patroli", "keliling", "kendara"]:
					continue
				yes(Penduduk.titik(e[1]) != Vector2.INF, "%s tempat %s" % [n.id, e[1]])
		yes(Db.items.has(n.suka), n.id + " kesukaan")
		yes(n.dialog.any(func(d): return not d.has("jika")), n.id + " punya dialog umum")
		for d in n.dialog: NpcLogic.matches(GameState.new(), d.get("jika", {}), n.id)
		yes(Art.has("potret/%s/biasa" % n.id) and Art.has("potret/%s/senang" % n.id) and Art.has("potret/%s/cemas" % n.id) and Art.has(n.id + "/jalan/s/0"), n.id + " gambar")
	for id in Db.items: yes(Art.has("ikon/" + id), "ikon " + id)
	for m in Db.muts:
		yes(Art.has("ikon/tbs_" + m.id), "ikon mutasi " + m.id)
		for st in ["dewasa", "produktif", "tua"]:
			for f in [1, 2]: yes(Art.has("sawit/%s/%s/%d" % [st, m.id, f]), "gambar %s %s" % [st, m.id])
	for m in 12:
		var t := 0.0
		for k in Db.weather.peluang[m]: t += Db.weather.peluang[m][k]
		eq(t, 100.0, "cuaca bulan %d" % m)
	for p in Db.plots: yes(Db.has_def("petak", p.id), "petak " + p.id)
	return true


func uji_tabel_pengali_prd() -> bool:
	var want := {"normal": 1.0, "fresh": 1.5, "mossy": 2.0, "golden": 3.0, "ember": 4.0, "honey": 7.0, "giant": 5.0, "crystal": 10.0, "electric": 20.0, "rainbow": 50.0, "celestial": 100.0, "ancient": 250.0}
	eq(Db.muts.size(), want.size(), "jumlah mutasi")
	for id in want: eq(float(Db.get_def("mut", id).kali), want[id], id)
	eq(Mutation.multiplier(["golden", "electric"]), 60.0, "Golden + Electric")
	eq(Mutation.multiplier(["rainbow", "celestial"]), 5000.0, "Rainbow + Celestial")
	eq(Mutation.multiplier(["ancient", "celestial", "rainbow"]), 5000.0, "dibatasi 5.000")
	yes(Mutation.is_capped(["ancient", "celestial"]), "tanda batas")
	return true


# ---------------------------------------------------------------- kebun
func uji_mulai_baru() -> bool:
	var s := game().s
	eq(s.money, 500000, "modal")
	eq(s.palms.size(), 5, "pohon awal")
	var ids := {}
	for p in s.palms.values(): ids[p.unique_id] = 1
	eq(ids.size(), 5, "id unik")
	eq(s.quests.keys(), ["u1"], "misi awal")
	return true


func uji_tanam_sampai_panen() -> bool:
	var sim := game()
	eq(sim.suggest("pemula:0"), "bersihkan", "titik liar")
	yes(sim.act("pemula:0", "bersihkan").ok, "bersihkan")
	yes(sim.act("pemula:0", "tanam").ok, "tanam")
	yes(not sim.act("pemula:0", "tanam").ok, "tidak bisa tanam dua kali")
	var p: Palm = sim.s.palms["pemula:0"]
	eq(p.growth_stage, Palm.BIBIT, "tahap awal")
	var seen := [p.growth_stage]
	for d in 160:
		p.water = 90.0; p.fertility = 90.0; p.weeds = 0.0; p.pests = 0.0
		sim.advance(float(Db.bal.waktu.detik_per_hari) / 8.0, 1 << 30)
		if seen[-1] != p.growth_stage: seen.append(p.growth_stage)
		if p.is_ripe(): break
	eq(seen, [0, 1, 2, 3, 4], "urutan tahap")
	yes(p.is_ripe(), "berbuah")
	yes(p.age / 24 <= 4, "dirawat baik, panen pertama paling lama 4 hari: %d" % (p.age / 24))
	var kg := sim.s.bag.total_kg()
	var r := sim.act("pemula:0", "panen")
	yes(r.ok and sim.s.bag.total_kg() > kg, "panen masuk tas")
	yes(not sim.act("pemula:0", "panen").ok, "tidak bisa panen dua kali")
	eq(p.harvest_history.size(), 1, "riwayat panen")
	return true


func uji_perawatan_berpengaruh_dan_terbatas() -> bool:
	var a := Palm.new()
	var b := Palm.new()
	for p in [a, b]:
		p.growth_stage = Palm.PRODUKTIF
	var env := {"air": 0.0, "kering": 1.0, "cuaca": "cerah", "setelah_hujan": false, "malam": false, "purnama": false}
	var rng := RandomNumberGenerator.new()
	var na := 0
	var nb := 0
	for h in 24 * 20:
		a.water = 90.0; a.fertility = 90.0; a.weeds = 0.0
		for p in [a, b]:
			Growth.tick_hour(p, env, rng)
			if p.is_ripe():
				Growth.harvest(p, 1, 0, rng)
				if p == a: na += 1
				else: nb += 1
	yes(na > nb and nb > 0, "dirawat %d, dibiarkan %d" % [na, nb])
	yes(a.productivity <= 1.21 and b.productivity >= 0.64, "produktivitas dalam batas")
	yes(b.health > 5.0, "pohon terbengkalai tidak mati")
	return true


func uji_peremajaan() -> bool:
	var sim := game()
	var p: Palm = sim.s.palms["pemula:7"]
	yes(not sim.act("pemula:7", "remaja").ok, "pohon produktif ditolak")
	p.growth_stage = Palm.TUA
	yes(sim.act("pemula:7", "remaja").ok, "pohon tua diremajakan")
	eq(p.growth_stage, Palm.PEREMAJAAN, "tahap peremajaan")
	sim.sleep()
	yes(p.heritage and p.growth_stage < Palm.DEWASA, "kembali jadi bibit warisan")
	return true


func uji_alat_luas() -> bool:
	var sim := game()
	for p in sim.s.palms.values(): p.weeds = 50.0
	sim.s.tools.sabit = 2
	var r := sim.act("pemula:7", "sabit")
	yes(r.juga.size() >= 2, "menjangkau tetangga: %d" % r.juga.size())
	yes(sim.s.palms["pemula:7"].weeds == 0.0, "bersih")
	return true


func uji_energi() -> bool:
	var sim := game()
	sim.s.energy = 1.0
	var k := ripe(sim)
	yes(not sim.act(k, "panen").ok, "energi habis menolak")
	yes(sim.s.palms[k].is_ripe(), "pohon tidak berubah")
	yes(sim.eat("nasi"), "makan")
	yes(sim.act(k, "panen").ok, "bisa lagi")
	return true


# ---------------------------------------------------------------- mutasi
func uji_peluang_mutasi_cocok() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var p := Palm.new()
	p.growth_stage = Palm.PRODUKTIF
	p.water = 80.0; p.fertility = 50.0
	var env := {"cuaca": "hujan", "setelah_hujan": false, "malam": false, "purnama": false}
	var n := 0
	var g := 0
	for i in 20000:
		var got := Mutation.roll(p, env, rng)
		if got.has("fresh"): n += 1
		if got.has("golden"): g += 1
	var kali: float = Db.bal.mutasi.kali
	yes(absf(n / 20000.0 - 0.14 * kali) < 0.012, "Fresh saat hujan: %.3f" % (n / 20000.0))
	yes(absf(g / 20000.0 - 0.028 * kali) < 0.005, "Golden dasar: %.3f" % (g / 20000.0))
	yes(is_equal_approx(Mutation.chance(Db.get_def("mut", "electric"), p, {"cuaca": "petir", "setelah_hujan": false, "malam": false, "purnama": false}), 0.016 * Db.bal.mutasi.kali), "Electric saat petir")
	return true


func uji_dex_dan_kombinasi() -> bool:
	var sim := game()
	var k := ripe(sim)
	sim.s.palms[k].mutation_ids = ["golden", "electric"]
	var r := sim.act(k, "panen")
	eq(r.baru.jenis.size(), 2, "dua temuan baru")
	yes(r.baru.kombinasi, "kombinasi baru")
	eq(sim.s.dex_count(), 2, "dex")
	yes(sim.s.achievements.has("golden_palm"), "pencapaian Golden Palm")
	return true


# ---------------------------------------------------------------- ekonomi
func uji_harga_dan_transaksi() -> bool:
	var sim := game()
	var s := sim.s
	s.market.d = 1.0
	s.day = 2
	s.events = []
	s.bag.lots = []
	s.bag.add_lot({"m": ["golden", "electric"], "q": "B", "kg": 10.0, "n": 1})
	var q := Economy.quote(s, "joko", s.bag.lots[0])
	eq(q.total, int(round(10 * 2000 * 0.95 * 60)), "harga = dasar x pembeli x 60")
	var prod := 1.0
	for f in q.faktor: prod *= f[1]
	yes(absf(prod * q.dasar - q.unit) < 0.01, "daftar faktor menjelaskan seluruh harga")
	var before := s.money
	var r := sim.sell(s.bag, 0, "joko")
	eq(s.money - before, r.uang, "uang masuk sesuai")
	eq(s.bag.lots.size(), 0, "barang keluar")
	eq(sim.sell(s.bag, 0, "joko"), {}, "tidak bisa jual dua kali")
	eq(s.money - before, r.uang, "saldo tidak berubah lagi")
	return true


func uji_tidak_ada_duplikasi() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var sim := game()
	var s := sim.s
	s.facilities.gudang = {"lv": 0, "kondisi": 100.0, "mogok": false}
	s.bag.lots = []
	for i in 6: s.bag.add_lot({"m": [["golden"], [], ["fresh"]][i % 3], "q": "ABC"[i % 3], "kg": 20.0 + i, "n": 2})
	var total := s.bag.total_kg()
	for i in 400:
		var from_bag := rng.randf() < 0.5
		sim.move_lot(from_bag, rng.randi() % 4, rng.randf_range(0.1, 30.0))
		if absf(s.bag.total_kg() + s.store.total_kg() - total) > 0.15:
			yes(false, "berat berubah pada langkah %d" % i)
			return true
	yes(true, "berat tetap setelah 400 pemindahan")
	yes(sim.buy("pupuk", -5) != "", "jumlah negatif ditolak")
	yes(sim.buy("bibit_langit", 1) != "", "level kurang ditolak")
	var m := s.money
	yes(sim.buy("pupuk", 1000000) != "", "uang kurang ditolak")
	eq(s.money, m, "uang tidak berubah")
	return true


func uji_buku_kas_cocok() -> bool:
	var sim := game(11)
	Bot.new(sim).play(25)
	eq(int(500000 + sim.s.stat("pemasukan") - sim.s.stat("pengeluaran")), sim.s.money, "modal + masuk - keluar = saldo")
	return true


func uji_kejenuhan_dan_kuota() -> bool:
	var sim := game()
	var s := sim.s
	s.market.jenuh = {}
	var lot := {"m": ["golden"], "q": "B", "kg": 30.0, "n": 2}
	var a: float = Economy.quote(s, "joko", lot).unit
	for i in 5:
		s.bag.add_lot(lot.duplicate(true))
		sim.sell_all(s.bag, "joko")
	var b: float = Economy.quote(s, "joko", lot).unit
	yes(b < a * 0.5, "jual mutasi sama berulang menurunkan harga")
	yes(b >= a * 0.34, "tetapi ada batas bawah")
	for i in 6: Economy.new_day(s, sim.rng)
	yes(Economy.saturation(s, ["golden"]) > 0.99, "pulih setelah beberapa hari")
	var big := {"m": [], "q": "B", "kg": 5000.0, "n": 100}
	yes(Economy.quote(s, "joko", big).unit < Economy.quote(s, "joko", {"m": [], "q": "B", "kg": 100.0, "n": 5}).unit, "lewat kuota lebih murah")
	return true


func uji_pajak() -> bool:
	var sim := game()
	var s := sim.s
	s.day = 10
	s.tax.omzet = 3000000
	s.day = 11
	Buku.hari(s)
	eq(int(s.tax.tagihan), 100000, "5% di atas batas bebas")
	eq(Buku.bayar(s), "", "bayar")
	eq(int(s.tax.tagihan), 0, "lunas")
	return true


## Semua jenis uang yang dipakai kode dan data punya golongan, alasan, dan terjemahan.
## Warga yang ikut menanam di tepi sungai tidak boleh menghabiskan titik yang diperlukan misi utama.
func uji_sempadan_tidak_macet() -> bool:
	var s := game().s
	for i in 30: Acara._tanam(s)
	yes(Db.map.sempadan.size() - s.bank.size() >= 8, "sisa %d titik untuk pemain" % (Db.map.sempadan.size() - s.bank.size()))
	s.quests["u9"] = {"st": "aktif", "dasar": {}, "temui": []}
	s.bump("sempadan", 5)
	eq(Quests.progress(s, "u9", 0), [5.0, 8.0], "yang dihitung tanaman pemain")
	for i in Db.map.sempadan.size(): s.bank[str(i)] = 1           # simpanan lama yang terlanjur penuh
	eq(Quests.progress(s, "u9", 0), [8.0, 8.0], "tepi sungai penuh: langkahnya selesai")
	return true


func uji_golongan_uang() -> bool:
	var ada := {}
	var cari := RegEx.create_from_string("Economy\\.(pay|earn|pindah)\\(.*?, (.*)\\)")
	var kata := RegEx.create_from_string("\"([A-Z][^\"]*)\"")
	for map: String in ["sim", "ui", "world"]:
		for f in DirAccess.get_files_at("res://" + map):
			if not f.ends_with(".gd"):
				continue
			for m in cari.search_all(FileAccess.get_file_as_string("res://%s/%s" % [map, f])):
				for k in kata.search_all(m.get_string(2)):
					ada[k.get_string(1)] = m.get_string(1)
	for id: String in Db.items:
		ada[Buku.barang(id)] = "pay"
	for d in Db.decisions:
		for p in d.pilihan + [d.get("diam", {})]:
			if p.has("kas"): ada[p.kas] = "pay"
			var a: Dictionary = p.get("akibat", {})
			if a.has("kas"): ada[a.kas] = "earn" if int(a.uang) > 0 else "pay"
	yes(ada.size() > 35, "%d jenis uang ditemukan" % ada.size())
	var en: Dictionary = Db.load_json("en")
	for k in ada:
		if k == "Uang belum cukup": continue
		var arah := 1 if ada[k] == "earn" else -1
		yes(Db.kas.has(k) and Db.kas[k].has("m" if arah > 0 else "k"), "%s (%s) ada di data/kas.json" % [k, ada[k]])
		yes(en.has(k), k + " punya terjemahan")
		yes(Buku.benar(k, arah) in ["", "-"] or Buku.alasan(k, arah) != "", k + " punya alasan")
	return true


func uji_buku_kas() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 9000000
	var bebas := int(Db.bal.pajak.bebas)
	Economy.earn(s, bebas + 2000000, "Penjualan TBS")
	Economy.earn(s, 90000, "Kerja sampingan")
	eq(int(s.tax.omzet), bebas + 2000000, "upah sampingan bukan omzet usaha")
	sim.buy("pupuk", 10)
	sim.buy("nasi", 4)
	Economy.pindah(s, -300000, "Tabungan")
	var pupuk := -int(s.ledger_month["Sarana kebun"])
	yes(pupuk > 0 and s.ledger_month.has("Belanja"), "pupuk dan nasi dicatat terpisah")
	eq(Buku.untung(s.ledger_month)[1], pupuk - int(s.ledger_month["Belanja"]), "tabungan bukan pengeluaran")
	eq(Buku.belum(s, s.ledger_month), 4, "empat nota menunggu")
	eq(Buku.perkiraan(s), 100000, "belum ada potongan")
	Buku.catat(s, "Sarana kebun", -1, "u")
	eq(Buku.perkiraan(s), 100000 - int(pupuk * 0.05), "biaya usaha mengurangi pajak")
	Buku.catat(s, "Belanja", -1, "u")
	eq(Buku.perkiraan(s), 100000 - int(pupuk * 0.05), "nasi bungkus bukan biaya usaha")
	Buku.catat(s, "Penjualan TBS", 1, "r")
	eq(Buku.perkiraan(s), 100000 - int(pupuk * 0.05), "menyembunyikan penjualan tidak mengurangi pajak")
	yes(not Buku.rapi(s, s.ledger_month), "belum rapi")
	eq(int(s.stat("nota")), 3, "tiga nota dicatat")
	# tanggal 1: yang salah dibetulkan dan mengurangi kepatuhan
	var patuh := float(s.rep.patuh)
	s.day = 11
	var kabar := Buku.hari(s)
	eq(float(s.rep.patuh), patuh - 2.0, "dua catatan yang salah")
	yes(kabar.size() >= 2, "ada kabar tagihan dan koreksi")
	eq(int(s.tax.tagihan), 100000 - int(pupuk * 0.05), "tagihannya sesuai perkiraan")
	eq(s.tax.arsip.size(), 1, "laporannya masuk arsip")
	eq(Buku.nota(s, s.ledger_month).size(), 0, "bulan baru dimulai kosong")
	yes(int(s.tax.tenggat) == 16 and not Buku.menunggak(s), "lima hari untuk membayar")
	# dicicil separuh, sisanya lunas sebelum tenggat
	var due := int(s.tax.tagihan)
	eq(Buku.bayar(s, 40000), "", "mencicil")
	eq(int(s.tax.tagihan), due - 40000, "sisanya berkurang")
	eq(int(s.stat("pajak_dibayar")), 0, "belum dihitung lunas")
	s.day = 14
	eq(Buku.bayar(s), "", "melunasi")
	eq([int(s.tax.tagihan), int(s.tax.arsip[0].h), int(s.tax.arsip[0].t)], [0, 14, 0], "lunas tepat waktu")
	near_eq(Cerita.pengali(s, "rusak"), 0.8, "setorannya ikut menambal jalan")
	eq(Buku.bayar(s), Db.t("Tidak ada tagihan"), "tidak bisa membayar dua kali")
	# bulan kedua: semua benar, jadi dicap rapi
	Economy.earn(s, 500000, "Penjualan TBS")
	sim.buy("nasi", 1)
	Buku.catat(s, "Penjualan TBS", 1, "u")
	Buku.catat(s, "Belanja", -1, "r")
	yes(Buku.rapi(s, s.ledger_month), "semua nota benar")
	s.day = 21
	Buku.hari(s)
	eq([int(s.stat("buku_rapi")), int(s.tax.tagihan), int(s.tax.arsip[1].r)], [1, 0, 1], "rapi dan di bawah batas pajak")
	yes(Reputasi.alasan(s, "patuh").any(func(e): return e[0] == Db.t("Buku kas rapi")), "terlihat pada rincian kepatuhan")
	return true


func uji_pajak_telat() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 5000000
	Economy.earn(s, int(Db.bal.pajak.bebas) + 4000000, "Penjualan TBS")
	Economy.pay(s, 1000000, "Gaji")
	s.day = 11
	Buku.hari(s)
	eq(int(s.tax.tagihan), 200000, "gaji belum dicatat")
	Buku.catat(s, "Gaji", -1, "u")
	eq(int(s.tax.tagihan), 150000, "nota susulan masih diterima sebelum tenggat")
	for h in range(12, 17):
		s.day = h
		Buku.hari(s)
	eq([int(s.tax.tagihan), Buku.menunggak(s)], [150000, false], "hari terakhir masih tepat waktu")
	s.day = 17
	var kabar := Buku.hari(s)
	yes(Buku.menunggak(s) and int(s.tax.tagihan) == 153001 and kabar.size() == 1, "besoknya denda berjalan: %d" % int(s.tax.tagihan))
	Buku.catat(s, "Gaji", -1, "r")
	eq(int(s.tax.tagihan), 153001, "laporan yang lewat tenggat sudah terkunci")
	eq(int(s.tax.arsip[0].p), 150000, "arsipnya memuat nota susulan")
	for h in range(18, 21):
		s.day = h
		Buku.hari(s)
	# bulan berikutnya menambah tagihan baru tanpa menghentikan denda yang lama
	Economy.earn(s, int(Db.bal.pajak.bebas) + 1000000, "Penjualan TBS")
	var lama := int(s.tax.tunggakan)
	s.day = 21
	Buku.hari(s)
	yes(int(s.tax.tunggakan) > lama and int(s.tax.tagihan) == int(s.tax.tunggakan) + 50000, "tunggakan dan tagihan baru berdampingan")
	# simpan di tengah tunggakan
	var r := SaveCodec.decode(SaveCodec.encode(s))
	yes(r.ok, "bisa disimpan")
	eq([int(r.state.tax.tagihan), int(r.state.tax.arsip.size())], [int(s.tax.tagihan), 2], "pajak dan arsip ikut tersimpan")
	s = r.state
	for h in range(22, 90):
		s.day = h
		if s.date() != 1: Buku.hari(s)
	yes(int(s.tax.denda) <= int(int(s.tax.pokok) * 0.5), "dendanya berhenti di separuh pokok: %d dari %d" % [int(s.tax.denda), int(s.tax.pokok)])
	var due := int(s.tax.tagihan)
	eq(due, 200000 + int(s.tax.denda), "dua bulan pokok ditambah denda")
	s.money = due
	eq([Buku.bayar(s), s.money, int(s.tax.tagihan)], ["", 0, 0], "lunas semuanya")
	yes(int(s.tax.arsip[0].t) > 0 and int(s.tax.arsip[0].d) > 0 and int(s.tax.arsip[1].h) == s.day, "arsipnya mencatat telat dan denda")
	near_eq(Cerita.pengali(s, "rusak"), 1.0, "yang telat tidak ikut menambal jalan")
	return true


## Simpanan lama hanya punya satu angka tagihan.
func uji_pajak_simpanan_lama() -> bool:
	var s := game().s
	s.money = 1000000
	s.tax = {"bulan": 0, "tagihan": 80000.0, "tenggat": 16.0, "omzet": 250000.0, "tunggakan": 0}
	s.day = 15
	Buku.hari(s)
	eq(int(s.tax.tagihan), 80000, "tagihan lama tetap berlaku")
	s.day = 17
	Buku.hari(s)
	eq(int(s.tax.tagihan), 81601, "denda berjalan sesudah tenggat")
	eq([Buku.bayar(s), int(s.tax.tagihan), int(s.tax.omzet)], ["", 0, 250000], "bisa dilunasi, omzet bulan ini utuh")
	# staf administrasi mencatat dan membayar sendiri
	Economy.earn(s, 3000000, "Penjualan TBS")
	Economy.pay(s, 200000, "Bahan bakar")
	Economy.pay(s, 20000, "Makan")
	Buku.catat_semua(s)
	yes(Buku.rapi(s, s.ledger_month), "staf administrasi mencatat semuanya dengan benar")
	# potongan yang lebih kuat tidak ditimpa setoran pajak
	Cerita.sementara(s, "rusak", 0.4, 20)
	Cerita.sementara(s, "rusak", 0.8, 10)
	near_eq(Cerita.pengali(s, "rusak"), 0.4, "kerikil Tio lebih kuat")
	return true


# ---------------------------------------------------------------- usaha
func uji_pekerja_dan_pabrik() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 90000000
	s.level = 12
	s.karier = 7
	s.docs = {"buku_usaha": 0, "izin_usaha": 0, "kajian_lingkungan": 0, "izin_olah": 0}
	for id in ["gudang", "kantor", "mess", "pabrik_mini"]: yes(sim.build(id), "bangun " + id)
	for r in ["kebun", "panen", "mekanik"]:
		s.candidates = [{"nama": r, "peran": r, "skill": 2, "gaji": Business.wage(r, 2)}]
		eq(Business.hire(s, 0), "", "rekrut " + r)
	s.store.add_lot({"m": [], "q": "B", "kg": 1000.0, "n": 80})
	s.store.add_lot({"m": ["golden"], "q": "A", "kg": 30.0, "n": 2})
	var rep := sim.sleep()
	yes(rep.pekerja.panen >= 1, "pemanen bekerja")
	yes(rep.bangunan.cpo > 180.0, "CPO jadi: %s" % rep.bangunan.cpo)
	yes(s.store.lots.any(func(l): return l.m == ["golden"]), "mutasi tidak ikut diolah")
	yes(Economy.sell_product(s, "cpo", 1e9) > 0, "jual CPO")
	eq(s.store.count("cpo"), 0, "CPO habis")
	var lelah := 0
	for i in 60:
		sim.sleep()
		lelah += int(s.workers.any(func(w): return w.libur or w.tenaga < 100.0))
	yes(lelah > 5, "pekerja lelah dan libur: %d dari 60 pagi" % lelah)
	return true


func uji_kontrak() -> bool:
	var sim := game()
	var s := sim.s
	s.offer = {"kg": 50, "hari": 4, "bonus": 1.2}
	yes(Business.accept_offer(s), "terima")
	yes(not Business.accept_offer(s), "tidak bisa dua kontrak")
	s.bag.lots = []
	s.bag.add_lot({"m": [], "q": "B", "kg": 60.0, "n": 4})
	sim.sell_all(s.bag, "pabrik")
	eq(int(s.stat("kontrak")), 1, "selesai")
	s.offer = {"kg": 50, "hari": 2, "bonus": 1.2}
	Business.accept_offer(s)
	var rep := s.reputation
	for i in 4: sim.sleep()
	yes(s.contract.is_empty() and s.reputation < rep, "terlambat: kontrak batal, reputasi turun")
	return true


func uji_kendaraan_dan_muatan() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 5000000
	s.level = 4
	yes(Business.buy_vehicle(s, "motor") != "", "motor menunggu jenjang")
	s.karier = 1
	eq(Business.buy_vehicle(s, "motor"), "", "beli motor")
	yes(Business.buy_vehicle(s, "truk") != "", "truk butuh syarat")
	s.bag.lots = []
	s.bag.add_lot({"m": [], "q": "B", "kg": 380.0, "n": 30})
	eq(sim.set_vehicle("motor"), "", "naik motor")
	eq(sim.set_vehicle(""), "", "turun: kelebihan muatan tinggal di motor")
	yes(sim.s.bag.total_kg() <= s.capacity() and s.vehicles.motor.lots.size() == 1, "muatan terbagi: %s" % s.bag.total_kg())
	eq(sim.set_vehicle("motor"), "", "naik lagi")
	eq(s.bag.total_kg(), 380.0, "muatan utuh saat naik lagi")
	sim.drive(12.0 * 1000 * 40, "t")
	eq(s.vehicles.motor.bbm, 0.0, "bensin habis")
	yes(sim.vehicle_speed("t") > 0.0, "tetap bisa didorong, tidak terjebak")
	s.bag.add("bbm", 1)
	yes(sim.refuel(), "isi bensin")
	return true


func uji_banjir_dan_sempadan() -> bool:
	var hurt := []
	for n in [0, 12]:
		var sim := game(3)
		var s := sim.s
		s.money = 9000000; s.level = 9
		sim.buy_plot("tua")
		for i in n: s.bank[str(i)] = 1
		sim.report = {"kabar": []}
		var h := 0.0
		for p in s.palms.values(): h += p.health
		sim._start_event(Db.get_def("event", "banjir"))
		for p in s.palms.values(): h -= p.health
		hurt.append(h)
	yes(hurt[1] < hurt[0] * 0.3, "sempadan menahan banjir: %d menjadi %d" % [hurt[0], hurt[1]])
	return true


# ---------------------------------------------------------------- misi
func uji_misi_pertama() -> bool:
	var sim := game()
	var s := sim.s
	yes(not sim.finish_quest("u1"), "belum selesai")
	sim.act(ripe(sim), "panen")
	for k in ["pemula:7", "pemula:11"]:
		s.palms[k].weeds = 40.0; s.palms[k].water = 20.0
		sim.act(k, "sabit"); sim.act(k, "siram")
	yes(Quests.ready_to_finish(s, "u1"), "siap")
	eq(sim.talk("pak_tani").misi[0], ["u1", "selesai"], "Pak Tani menerima")
	var m := s.money
	yes(sim.finish_quest("u1"), "serahkan")
	eq(s.money - m, 40000, "hadiah")
	yes(not sim.finish_quest("u1"), "hadiah hanya sekali")
	return true


func uji_semua_syarat_misi_terpenuhi_level() -> bool:
	# setiap misi utama harus bisa dicapai: level barang yang diminta tidak melebihi level misi + 2
	var lv := {"dok:buku_usaha": 2, "dok:izin_usaha": 5, "dok:ispo": 10, "bangunan:gudang": 3, "bangunan:kantor": 6, "bangunan:pabrik_mini": 9}
	for q in Db.quests:
		for st in q.langkah:
			if lv.has(st.get("cek", "")): yes(lv[st.cek] <= int(q.get("level", 1)) + 2, "%s %s" % [q.id, st.cek])
	return true


# ---------------------------------------------------------------- simpanan
## Letak perbedaan pertama antara dua data, atau "". Bilangan dibandingkan nilainya, bukan jenisnya.
func _beda(a: Variant, b: Variant, at: String) -> String:
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return at + " jumlah kunci"
		for k in a:
			var other: Variant = b.get(k, b.get(int(k)) if (k as String).is_valid_int() else null) if k is String else b.get(k, b.get(str(k)))
			var d := _beda(a[k], other, "%s/%s" % [at, k])
			if d != "":
				return d
		return ""
	if a is Array and b is Array:
		if a.size() != b.size():
			return at + " panjang"
		for i in a.size():
			var d := _beda(a[i], b[i], "%s/%d" % [at, i])
			if d != "":
				return d
		return ""
	if (a is int or a is float) and (b is int or b is float):
		# pembaca angka JSON Godot bisa meleset satu digit di posisi ke-16
		return "" if absf(float(a) - float(b)) <= maxf(1.0, absf(float(a))) * 1e-12 else "%s %s lawan %s" % [at, a, b]
	return "" if a == b else "%s %s lawan %s" % [at, a, b]


func uji_simpan_muat_utuh() -> bool:
	var sim := game(21)
	Bot.new(sim).play(30)
	eq(SaveStore.write(1, sim.s), "", "tulis")
	var r := SaveStore.read(1)
	yes(r.ok, "baca")
	eq(_beda(r.state.to_dict(), sim.s.to_dict(), ""), "", "isi sama")
	eq(r.state.palms.size(), sim.s.palms.size(), "pohon")
	eq(r.state.money, sim.s.money, "uang")
	eq(r.state.rng_state, sim.rng.state, "RNG")
	# lanjutan dari simpanan harus identik dengan yang tidak dimuat ulang
	var b := Sim.new(r.state)
	for i in 5: sim.sleep(); b.sleep()
	eq(b.s.money, sim.s.money, "lima hari berikutnya sama")
	eq(b.s.weather_next, sim.s.weather_next, "cuaca berikutnya sama")
	return true


func uji_mutu_gambar_otomatis() -> bool:
	var had := [Settings.values.mutu, Settings.auto_tier, Settings.auto_cap, Engine.max_fps]
	Settings.values.mutu = "otomatis"
	Settings.auto_tier = 2
	Settings.auto_cap = Settings.BEBAS
	Settings.apply_cap()
	Settings.judge(58.0)
	eq(Settings.tier(), 2, "lancar: mutu tetap")
	Settings.judge(33.0)
	Settings.judge(33.0)
	eq([Settings.tier(), Engine.max_fps], [0, 60], "berat: turun dua tingkat")
	Settings.judge(33.0)
	eq(Engine.max_fps, 30, "masih berat: dikunci 30 FPS")
	Settings.judge(29.0)
	eq(Engine.max_fps, 30, "sudah 30 FPS: tidak berubah lagi")
	Settings.values.mutu = "tinggi"
	eq(Settings.tier(), 2, "pilihan pemain didahulukan")
	# mutu awal menurut memori ponsel, dan batas laju menurut layar
	var gb := func(x: float) -> int: return int(x * 1073741824.0)
	eq([Settings.mutu_awal(true, gb.call(2.8)), Settings.mutu_awal(true, gb.call(3.7)), Settings.mutu_awal(true, gb.call(5.6)), Settings.mutu_awal(true, gb.call(7.5))], [0, 1, 1, 2], "ponsel 3, 4, 6, dan 8 GB")
	eq([Settings.mutu_awal(true, 0), Settings.mutu_awal(true, -1), Settings.mutu_awal(false, gb.call(3.7))], [1, 1, 2], "memori tidak diketahui: sedang, komputer: penuh")
	eq([Settings.laju_pas(-1.0), Settings.laju_pas(59.94), Settings.laju_pas(60.0), Settings.laju_pas(120.0), Settings.laju_pas(90.0), Settings.laju_pas(144.0)], [60, 60, 60, 60, 90, 144], "laju yang membagi rata laju layar")
	Settings.values.mutu = had[0]
	Settings.auto_tier = had[1]
	Settings.auto_cap = had[2]
	Engine.max_fps = had[3]
	return true


func uji_sampah_bisa_dipungut_sesudah_muat() -> bool:
	var sim := game(5)
	sim.s.trash = [1, 3]
	SaveStore.write(1, sim.s)
	var b := Sim.new(SaveStore.read(1).state)
	eq(b.s.trash, [1, 3], "indeks tetap bilangan bulat")
	yes(b.pick_trash(3).get("ok", false), "sampah dipungut")
	eq(b.s.trash, [1], "sampah hilang dari daftar")
	return true


func uji_berkas_rusak() -> bool:
	var sim := game()
	SaveStore.write(2, sim.s)
	sim.sleep()
	SaveStore.write(2, sim.s)
	var p := SaveStore.path(2)
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string("{\"game\": \"aku-sang")
	f.close()
	var r := SaveStore.read(2)
	yes(r.ok and r.get("cadangan", false), "cadangan dipakai")
	eq(r.state.day, 1, "cadangan hari 1")
	f = FileAccess.open(p + ".bak", FileAccess.WRITE)
	f.store_string("")
	f.close()
	yes(not SaveStore.read(2).ok, "keduanya rusak: pesan, bukan crash")
	yes(SaveStore.read(2).pesan != "", "ada pesan")
	yes(SaveStore.write(3, GameState.new()) != "", "data kosong tidak menimpa simpanan")
	return true


func uji_simpanan_diubah_tangan() -> bool:
	var text := SaveCodec.encode(game().s)
	yes(not SaveCodec.decode(text.replace("500000", "900000")).ok, "isi diubah ketahuan")
	var d := game().s.to_dict()
	d.money = -50; d.energy = 9999; d.hour = 99
	d.bag = {"items": {"pupuk": -3, "tidak_ada": 5, "nasi": 2}, "lots": [{"m": ["palsu"], "q": "Z", "kg": 1e400, "n": 1}]}
	d.palms.append(d.palms[0])
	var s := SaveCodec.from_dict(d)
	eq(s.money, 0, "uang negatif")
	eq(s.energy, 100.0, "energi")
	eq(s.bag.items, {"nasi": 2}, "barang aneh dibuang")
	eq(s.bag.lots.size(), 0, "lot tak hingga dibuang")
	eq(s.palms.size(), 5, "pohon ganda dibuang")
	return true


func uji_migrasi_v1() -> bool:
	var d := game().s.to_dict()
	d.v = 1
	d["inventory"] = d.bag
	d.erase("bag")
	d.bank = [0, 3]
	var body := JSON.stringify(d)
	var text := JSON.stringify({"game": "aku-sang-penanam-sawit", "v": 1, "sum": body.sha256_text(), "body": body})
	var r := SaveCodec.decode(text)
	yes(r.ok and r.migrasi, "terbaca")
	eq(r.state.bag.count("pupuk"), 4, "tas pindah")
	eq(r.state.bank.size(), 2, "sempadan pindah")
	var newer := text.replace("\\\"v\\\":1", "\\\"v\\\":99")
	yes(not SaveCodec.decode(newer).ok, "versi lebih baru ditolak")
	return true


## Simpan otomatis di utas lain: isinya keadaan saat dipotret, bukan saat selesai ditulis.
func uji_simpan_di_latar() -> bool:
	var sim := game(12)
	var s := sim.s
	s.money = 111_000
	eq(SaveStore.write(1, s), "", "tulisan pertama")
	s.money = 222_000
	SaveStore.latar(1, s)
	yes(SaveStore.sibuk(), "sedang menulis")
	s.money = 333_000                                  # permainan jalan terus selama menulis
	s.palms.clear()
	var r := SaveStore.read(1)                         # membaca menunggu tulisan selesai
	yes(not SaveStore.sibuk(), "selesai menulis")
	eq(SaveStore.pesan_latar(), "", "tanpa galat")
	yes(r.ok, "terbaca")
	eq(r.state.money, 222_000, "isinya potret saat simpan dimulai")
	yes(not r.state.palms.is_empty(), "pohonnya ikut")
	eq(SaveCodec.decode(FileAccess.get_file_as_string(SaveStore.path(1) + ".bak")).state.money, 111_000, "simpanan sebelumnya menjadi cadangan")
	yes(not FileAccess.file_exists(SaveStore.path(1) + ".tmp"), "tidak ada sisa berkas sementara")
	# simpan biasa tepat sesudah simpan latar: yang terakhir yang menang
	var t := game(12).s
	t.money = 444_000
	SaveStore.latar(1, t)
	t.money = 555_000
	eq(SaveStore.write(1, t), "", "simpan biasa menyusul")
	eq(SaveStore.read(1).state.money, 555_000, "yang terakhir yang tersimpan")
	# berkas utama yang rusak tidak menimpa cadangan yang baik
	var f := FileAccess.open(SaveStore.path(1), FileAccess.WRITE)
	f.store_string("{rusak")
	f.close()
	t.money = 666_000
	SaveStore.latar(1, t)
	while not SaveStore.usai(): OS.delay_msec(1)
	eq(SaveStore.read(1).state.money, 666_000, "tersimpan lagi")
	eq(SaveCodec.decode(FileAccess.get_file_as_string(SaveStore.path(1) + ".bak")).state.money, 444_000, "cadangan yang baik tidak tertimpa berkas rusak")
	# lewat Game, seperti waktu bermain
	Game.sim = Sim.new(t)
	Game.slot = 1
	Game.paused = false
	var kabar := []
	var cb := func(p: String): kabar.append(p)
	Game.tersimpan.connect(cb)
	Game._auto = 91.0
	Game._process(0.016)
	for i in 400:
		if not kabar.is_empty(): break
		OS.delay_msec(1)
		Game._process(0.0)
	eq(kabar, [""], "simpan otomatis memberi kabar satu kali")
	yes(Game._auto < 1.0, "penghitung mulai lagi")
	Game.tersimpan.disconnect(cb)
	Game.paused = true
	Game.sim = null
	return true


## Pertemuan tiap jam yang dicicil hasilnya sama dengan yang dihitung sekaligus.
func uji_sosial_dicicil() -> bool:
	var a := game(12)
	var b := game(12)
	for x: Sim in [a, b]: x.s.hour = 9.0
	for i in 6:
		a.s.hour = 9.0 + i
		b.s.hour = 9.0 + i
		Sosial.jam(a.s)
		var k := Sosial.siapkan(b.s)
		var kali := 0
		while not Sosial.cicil(b.s, k, 10): kali += 1
		yes(kali > 10, "benar-benar dicicil: %d kali" % kali)
	eq(JSON.stringify(b.s.akrab), JSON.stringify(a.s.akrab), "keakraban sama")
	eq(JSON.stringify(b.s.gosip), JSON.stringify(a.s.gosip), "kabar yang beredar sama")
	# menyimpan di tengah cicilan tidak menghilangkan pertemuan
	b.s.hour = 15.999
	b.advance(0.2)
	yes(not b._kumpul.is_empty(), "cicilan sedang berjalan")
	b.settle()
	yes(b._kumpul.is_empty(), "diselesaikan sebelum disimpan")
	return true


func uji_simpan_berulang() -> bool:
	var sim := game()
	for i in 25: eq(SaveStore.write(1, sim.s), "", "tulis %d" % i)
	yes(not FileAccess.file_exists(SaveStore.path(1) + ".tmp"), "tidak ada sisa berkas sementara")
	return true


# ---------------------------------------------------------------- bahasa
func uji_terjemahan() -> bool:
	var words: Dictionary = Db.load_json("en")
	var code := RegEx.create_from_string("%[0-9.+]*[a-z%]")
	yes(words.size() > 850, "%d teks" % words.size())
	for k: String in words:
		var a := code.search_all(k).map(func(m): return m.get_string())
		var b := code.search_all(words[k]).map(func(m): return m.get_string())
		if a != b: eq(b, a, "kode format: " + k)
		if (words[k] as String).strip_edges() == "" and k.strip_edges() != "": yes(false, "kosong: " + k)
	# semua teks data dan semua Db.t("...") di kode punya terjemahan, kecuali nama diri yang memang sama
	var lit := RegEx.create_from_string("Db\\.t\\(\"((?:[^\"\\\\]|\\\\.)*)\"\\)")
	var lost := []
	for dir in ["res://ui", "res://sim", "res://core", "res://world"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				for m in lit.search_all(FileAccess.get_file_as_string(dir + "/" + f)):
					if not words.has(m.get_string(1).c_unescape()): lost.append(m.get_string(1))
	eq(lost, [], "teks kode tanpa terjemahan")
	return true


func uji_angka_dan_data_dua_bahasa() -> bool:
	Db.set_language("id")
	eq([Fmt.num(1234567), Fmt.rp_short(2500000), Fmt.dec(1.5), Fmt.clock(9.5)], ["1.234.567", "Rp2,5 jt", "1,5", "09.30"], "Indonesia")
	var a := JSON.stringify([Db.muts.map(func(m): return [m.id, m.get("kondisi", m.get("jika", ""))]), Db.get_def("npc", "rina").id, Db.items.keys()])
	var w: String = Db.get_def("quest", Db.quests[0].id).judul
	Db.set_language("en")
	eq([Fmt.num(1234567), Fmt.rp_short(2500000), Fmt.dec(1.5), Fmt.clock(9.5)], ["1,234,567", "Rp2.5M", "1.5", "09:30"], "Inggris")
	yes(Db.quests[0].judul != w, "judul misi berganti")
	eq(JSON.stringify([Db.muts.map(func(m): return [m.id, m.get("kondisi", m.get("jika", ""))]), Db.get_def("npc", "rina").id, Db.items.keys()]), a, "penanda data tetap")
	var g := game()
	for i in 6: g.sleep()
	eq(g.s.day, 7, "simulasi berjalan dalam bahasa Inggris")
	Db.set_language("id")
	eq(Db.quests[0].judul, w, "kembali ke bahasa Indonesia")
	return true


# ---------------------------------------------------------------- performa
func uji_banyak_pohon() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 900000000; s.level = 20; s.karier = 7; s.docs = {"izin_usaha": 0}; s.flags.jembatan = true
	for id in ["barat", "selatan", "tua", "timur"]: yes(sim.buy_plot(id), "beli " + id)
	for k in s.spots:
		if not s.palms.has(k): sim._new_palm(k.get_slice(":", 0), int(k.get_slice(":", 1)), "rakyat").growth_stage = Palm.PRODUKTIF
	eq(s.palms.size(), 118, "semua titik terisi")
	var t := Time.get_ticks_usec()
	for i in 10: sim.sleep()
	var ms := (Time.get_ticks_usec() - t) / 10000.0
	print("  118 pohon: %.1f ms untuk satu malam" % ms)
	yes(ms < 250.0, "satu malam di bawah 250 ms")
	return true


# ---------------------------------------------------------------- aturan versi 2.0
func uji_jenjang_karier() -> bool:
	var sim := game()
	var s := sim.s
	eq(s.karier, 0, "mulai sebagai petani pemula")
	s.money = 90000000
	s.level = 20
	s.flags.jembatan = true
	yes(Business.plot_block(s, "selatan") != "", "lahan selatan terkunci jenjang")
	yes(Karier.gate("vehicle", "truk") > Karier.gate("vehicle", "motor"), "truk terbuka sesudah motor")
	for i in range(1, Db.career.size()):
		yes(not Db.career[i].syarat.is_empty(), "%s punya syarat" % Db.career[i].id)
		for c in Db.career[i].syarat:
			yes(Quests.check(s, c.cek) >= 0.0, "syarat %s bisa dihitung" % c.cek)
	s.stats["panen"] = 10
	for k in ["pemula:0", "pemula:1", "pemula:2", "pemula:3", "pemula:4"]:
		if not s.palms.has(k): sim._new_palm("pemula", int(k.get_slice(":", 1)), "rakyat")
	var before := s.money
	var got := Karier.advance(s)
	yes(got.size() >= 1 and s.karier >= 1, "naik jenjang saat syarat terpenuhi")
	yes(s.money > before, "hadiah jenjang diterima")
	eq(Karier.advance(s).size(), 0, "tidak naik dua kali tanpa syarat baru")
	return true


func uji_setiap_keputusan() -> bool:
	for d in Db.decisions:
		yes(d.pilihan.size() >= 2 and d.diam.kabar != "", d.id + " lengkap")
		yes(Db.has_def("npc", d.dari), d.id + " tokoh")
		for i in d.pilihan.size():
			var sim := game(3)
			var s := sim.s
			s.money = 50000000
			s.energy = 100.0
			for f in Db.facilities: s.facilities[f.id] = {"lv": 0, "kondisi": 90.0, "mogok": false}
			for x in Db.docs: s.docs[x.id] = 0
			for b in d.pilihan[i].get("barang", {}): s.bag.add(b, int(d.pilihan[i].barang[b]))
			s.putusan = [{"id": d.id, "sisa": 2}]
			var day := s.day
			var r := sim.decide(d.id, i)
			yes(r.ok, "%s pilihan %d bisa diambil" % [d.id, i])
			yes(s.putusan.is_empty() and s.jejak[-1].id == d.id, "%s tercatat" % d.id)
			yes(not sim.decide(d.id, i).ok, "%s tidak bisa dipilih dua kali" % d.id)
			while s.day < day + 6: sim.sleep()
			yes(s.money >= 0 and s.tunda.filter(func(x): return x.id == d.id).is_empty(), "%s akibatnya tuntas" % d.id)
		# dibiarkan sampai lewat tenggat
		var sim2 := game(4)
		sim2.s.putusan = [{"id": d.id, "sisa": 0}]
		var news := Putusan.day(sim2.s, sim2.rng)
		yes(not news.is_empty() and sim2.s.putusan.is_empty(), d.id + " lewat tenggat memberi akibat")
	return true


## Jalan yang melanggar hukum tidak pernah menghasilkan uang.
func uji_melanggar_tidak_menguntungkan() -> bool:
	for d in Db.decisions:
		for p in d.pilihan + [d.diam]:
			var bad_rep: float = (p.get("akibat", {}).get("rep", {}) as Dictionary).get("patuh", 0.0) + p.get("akibat", {}).get("lestari", 0.0)
			if bad_rep >= -2.0:
				continue
			var gain: float = p.get("akibat", {}).get("uang", 0.0) - p.get("biaya", 0.0)
			var t: Dictionary = p.get("tunda", {})
			var later := maxf(t.get("akibat", {}).get("uang", 0.0), t.get("lain", {}).get("akibat", {}).get("uang", 0.0))
			yes(gain + later <= 0.0, "%s: %s tidak untung" % [d.id, p.get("teks", "diam")])
	yes(not Db.plots.any(func(p): return "hutan" in p.id), "hutan lindung tidak dijual")
	return true


func uji_umur_dan_catatan_sawit() -> bool:
	var sim := game()
	var s := sim.s
	s.bag.add("bibit_rakyat", 1)
	var key := ""
	for k in s.spots:
		if not s.palms.has(k):
			s.spots[k] = 1
			key = k
			break
	yes(sim.act(key, "tanam").ok, "tanam")
	var p: Palm = s.palms[key]
	eq(p.log.size(), 1, "tanam tercatat")
	var last := p.years()
	var first_fruit := -1.0
	for d in 40:
		p.water = 90.0; p.fertility = 90.0; p.weeds = 0.0; p.pests = 0.0; p.health = 95.0
		sim.sleep()
		yes(p.years() >= last - 0.001, "umur tidak pernah mundur")
		last = p.years()
		if first_fruit < 0.0 and p.is_ripe(): first_fruit = last
	yes(first_fruit >= 2.5, "panen pertama paling cepat umur 2,5 tahun, dapat %s" % first_fruit)
	for i in 30: p.note(i, "siram")
	eq(p.log.size(), 14, "catatan dibatasi 14 baris")
	return true


func uji_muatan_dan_nota() -> bool:
	var sim := game()
	var s := sim.s
	s.vehicles = {"sepeda": {"bbm": 0.0, "kondisi": 90.0, "mogok": false, "lots": [], "x": s.player_pos.x + 40.0, "y": s.player_pos.y, "arah": 4}}
	s.active_vehicle = ""
	s.bag.add_lot({"m": [], "q": "B", "kg": s.capacity() + 40.0, "n": 4})
	var total := s.bag.total_kg()
	yes(sim.stow(), "kelebihan muatan masuk ke bak sepeda")
	yes(s.bag.total_kg() <= s.capacity() + 0.1, "tas tidak kelebihan")
	var box := 0.0
	for l in s.vehicles.sepeda.lots: box += l.kg
	near_eq(box + s.bag.total_kg(), total, "berat tidak berubah")
	sim.gather()
	near_eq(s.bag.total_kg(), total, "semua terkumpul sebelum ditimbang")
	var money := s.money
	var r := sim.sell_all(s.bag, "joko")
	var t: Dictionary = r.tiket
	near_eq(t.bruto - t.tara, t.netto, "bruto dikurangi tara sama dengan netto")
	near_eq(t.netto, r.kg, "netto sama dengan yang terjual")
	eq(s.money - money, t.uang, "nilai nota sama dengan uang masuk")
	eq(s.tiket.size(), 1, "nota tersimpan")
	return true

func uji_rincian_reputasi() -> bool:
	var sim := game()
	Bot.new(sim).play(12)
	for k in Reputasi.UNSUR:
		var t := 0.0
		for e in Reputasi.alasan(sim.s, k): t += e[1]
		near_eq(clampf(t, 0.0, 100.0), Reputasi.target(sim.s, k), "rincian %s sama dengan sasarannya" % k)
	var sum := 0.0
	for k in Reputasi.UNSUR: sum += sim.s.rep[k]
	near_eq(sim.s.reputation, sum / 5.0, "reputasi rata-rata lima unsur")
	return true


## Simpanan sungguhan dari permainan versi 1.0.
func uji_migrasi_v2() -> bool:
	var text := FileAccess.get_file_as_string("res://tests/bahan/simpanan_v2.json")
	var raw: Dictionary = JSON.parse_string(JSON.parse_string(text).body)
	var r := SaveCodec.decode(text)
	yes(r.ok and r.migrasi, "terbaca dan dimigrasi")
	var s: GameState = r.state
	eq(s.palms.size(), raw.palms.size(), "tidak ada pohon hilang")
	eq(s.money, int(raw.money), "uang tetap")
	eq(s.day, int(raw.day), "hari tetap")
	eq(s.parcels.size(), raw.parcels.size(), "lahan tetap")
	eq(s.vehicles.size(), raw.vehicles.size(), "kendaraan tetap")
	eq(s.dex.size(), raw.dex.size(), "SAWITDEX tetap")
	eq(s.quests.size(), raw.quests.size(), "misi tetap")
	yes(s.karier >= 1, "jenjang disesuaikan dengan usaha")
	near_eq(s.reputation, raw.reputation, "reputasi tetap")
	DirAccess.make_dir_recursive_absolute(SaveStore.dir)
	var f := FileAccess.open(SaveStore.path(2), FileAccess.WRITE)
	f.store_string(text)
	f.close()
	yes(SaveStore.read(2).ok, "dibaca dari slot")
	eq(FileAccess.get_file_as_string(SaveStore.path(2) + ".sebelum_migrasi"), text, "salinan asli disimpan sebelum migrasi")
	var sim := Sim.new(s)
	Bot.new(sim).play(5)
	eq(SaveStore.write(2, sim.s), "", "bisa disimpan lagi")
	yes(not SaveStore.read(2).migrasi, "tersimpan dalam versi baru")
	return true


# ---------------------------------------------------------------- waktu, tidur, dan musim
func uji_ikon_cuaca() -> bool:
	var s := game(4).s
	s.weather = "cerah"
	s.hour = 12.0
	eq(WeatherLogic.ikon(s), "w_cerah", "siang cerah bergambar matahari")
	s.hour = 20.0
	eq(WeatherLogic.ikon(s), "w_bulan", "malam cerah bergambar bulan")
	s.weather = "hujan"
	eq(WeatherLogic.ikon(s), "w_hujan", "hujan tetap hujan di malam hari")
	for w in Db.weather.jenis:
		s.weather = w
		for h: float in [3.0, 9.0, 20.0]:
			s.hour = h
			yes(Art.has("ikon/" + WeatherLogic.ikon(s)) and Art.has("ikon_k/" + WeatherLogic.ikon(s)), "gambar cuaca " + w)
	return true


func uji_tanah_di_penyuluh() -> bool:
	var sim := game(4)
	var s := sim.s
	s.money = 100000
	var pid: String = s.parcels[0]
	var kunci: String = s.palms.keys().filter(func(k): return s.palms[k].parcel == pid)[0]
	var p: Palm = s.palms[kunci]
	var tabur := func() -> float:
		p.fertility = 20.0
		s.bag.add("pupuk", 1)
		s.energy = 100.0
		sim.act(kunci, "pupuk")
		return p.fertility - 20.0
	var biasa: float = tabur.call()
	yes(biasa > 1.0, "pupuk bekerja: %.1f" % biasa)
	eq(Layanan.tanah(s, pid), 0, "belum diuji")
	eq(Layanan.uji_tanah(sim, pid), "", "uji tanah")
	eq(s.money, 100000 - Layanan.TANAH_HARGA, "biaya uji")
	eq(Layanan.tanah(s, pid), Layanan.TANAH_HARI, "berlaku sepuluh hari")
	near_eq(tabur.call(), biasa * Layanan.TANAH_MANJUR, "pupuk lebih manjur sesudah diuji")
	yes(Layanan.uji_tanah(sim, pid) != "", "tidak bisa membayar dua kali untuk hasil yang masih berlaku")
	eq(s.money, 100000 - Layanan.TANAH_HARGA, "uangnya tidak berkurang lagi")
	p.water = 10.0
	p.fertility = 10.0
	yes(Layanan.saran_tanah(s, pid).contains(Db.t("Yang perlu disiram: %d pohon.") % 1) or Layanan.saran_tanah(s, pid).length() > 40, "sarannya menyebut keadaan pohon")
	s.day += Layanan.TANAH_HARI
	near_eq(tabur.call(), biasa, "sesudah sepuluh hari kembali biasa")
	var t := SaveCodec.decode(SaveCodec.encode(s))
	eq(Layanan.tanah(t.state, pid), Layanan.tanah(s, pid), "hasil uji ikut tersimpan")
	s.money = 0
	yes(Layanan.uji_tanah(sim, pid) != "", "tanpa uang tidak bisa")
	return true


## Tidak ada pintu yang cuma berisi tulisan: di setiap tempat ada yang bisa dilakukan.
func uji_setiap_pintu_berguna() -> bool:
	var khusus := ["rumah", "spbu", "gudang_pelabuhan", "pos_hutan", "menara", "warung"]
	var kerja := Db.jobs.map(func(j): return j.tempat)
	for id in Db.places:
		if not Db.places[id] is Dictionary: continue
		var d := Tempat.def(id)
		yes(id in khusus or id in kerja or Tempat.hunian(id) or not d.get("layanan", []).is_empty() or d.has("halaman") or d.has("npc") or d.has("umum") or d.has("sekolah"), "%s ada gunanya" % id)
	for t in HalTempat.ARAH:
		yes(Tempat.titik(t) != Vector2.INF and Tempat.nama(t) != "", "papan arah: " + t)
	eq(HalTempat.mata_angin(Vector2(10, 0)), Db.t("arah timur"), "timur")
	eq(HalTempat.mata_angin(Vector2(0, -10)), Db.t("arah utara"), "utara")
	eq(HalTempat.mata_angin(Vector2(-10, 10)), Db.t("arah barat daya"), "barat daya")
	eq(HalTempat.mata_angin(Vector2(-10, -1)), Db.t("arah barat"), "barat")
	return true


func uji_tidur() -> bool:
	var sim := game()
	var s := sim.s
	s.hour = 8.0
	yes(Istirahat.tolak(s) != "", "pagi belum boleh tidur sampai besok")
	yes(not Istirahat.siang(sim).ok, "rebahan pagi ditolak")
	s.hour = 12.0
	s.energy = 30.0
	var misi := s.quests.duplicate(true)
	var r := Istirahat.siang(sim)
	yes(r.ok and is_equal_approx(s.hour, 13.5) and s.energy > 50.0, "rebahan siang: jam %s energi %s" % [s.hour, s.energy])
	yes(not Istirahat.siang(sim).ok, "rebahan hanya sekali sehari")
	yes(Istirahat.tolak(s) != "", "siang tidak bisa dilompati")
	s.hour = 20.0
	s.jaga = 14.0
	eq(Istirahat.tolak(s), "", "malam boleh tidur")
	var tua := {}
	for k in s.palms: tua[k] = [s.palms[k].growth_stage, s.palms[k].age]
	var rep := sim.sleep()
	eq(s.day, 2, "hari berganti")
	eq(int(s.hour), 6, "bangun pukul enam")
	eq(s.energy, s.max_energy(), "tidur cukup memulihkan penuh")
	eq(s.utang, 0.0, "tanpa utang tidur")
	eq(s.jaga, 0.0, "jam terjaga mulai dari nol")
	yes(rep.tidur.lama >= 9.9, "lama tidur tercatat")
	eq(s.quests.keys(), misi.keys(), "misi tidak hilang saat tidur")
	for k in tua:
		yes(s.palms.has(k) and s.palms[k].growth_stage >= tua[k][0] and s.palms[k].age == tua[k][1] + 10, "pohon %s ikut tumbuh selama tidur" % k)
	# begadang sampai lewat tengah malam
	for i in 19: sim.advance(40.0, 1 << 30)
	yes(s.day == 3 and s.hour < 2.0, "sudah lewat tengah malam, hari %d jam %s" % [s.day, s.hour])
	yes(Istirahat.kantuk(s) == 2 and Istirahat.laju(s) < 0.9, "sangat mengantuk dan langkah melambat")
	rep = sim.sleep()
	yes(s.day == 3 and s.hour >= 7.0, "bangun kesiangan pukul %s" % s.hour)
	yes(s.energy < s.max_energy() - 4.0 and s.utang > 0.0, "tidur pendek tidak memulihkan penuh")
	var penuh := game().s.max_energy()
	for i in 6:
		s.hour = 1.9
		sim.sleep(true)
	yes(s.utang <= 3.0 and s.max_energy() < penuh * 0.8, "begadang terus menurunkan energi terbanyak: %s" % s.max_energy())
	for i in 3:
		s.hour = 21.0
		sim.sleep()
	eq(s.utang, 0.0, "tiga malam tidur cukup melunasinya")
	eq(s.max_energy(), penuh, "energi terbanyak kembali")
	s.hour = 21.0
	sim.sleep(false, "surau")
	yes(s.energy < s.max_energy() * 0.8, "menumpang di serambi tidak sepulih kasur sendiri")
	return true


func uji_musim() -> bool:
	var sim := game()
	var s := sim.s
	var lihat := {}
	var ekstrem := 0
	var air := {"hujan": [], "kemarau": []}
	var kering := {"hujan": [], "kemarau": []}
	var lompat := 0.0
	for d in 240:
		var a := s.sungai
		var g := s.gersang
		for h in 24:
			s.hour = floorf(s.hour) + 1.0
			sim._hour()
			lompat = maxf(lompat, maxf(absf(s.sungai - a), absf(s.gersang - g)))
			a = s.sungai
			g = s.gersang
		sim.settle()
		lihat[Musim.id(s)] = lihat.get(Musim.id(s), 0) + 1
		ekstrem += int(not s.ekstrem.is_empty())
		if s.date() >= 5 and air.has(Musim.id(s)):
			air[Musim.id(s)].append(s.sungai)
			kering[Musim.id(s)].append(s.gersang)
	eq(lihat.size(), 3, "tiga musim lewat dalam dua tahun")
	yes(lompat < 0.05, "sungai dan kekeringan bergerak perlahan, paling cepat %s per jam" % lompat)
	var rata := func(x: Array) -> float: return x.reduce(func(p, q): return p + q, 0.0) / x.size()
	yes(rata.call(air.hujan) > rata.call(air.kemarau) + 0.25, "sungai lebih tinggi di musim hujan: %s dan %s" % [rata.call(air.hujan), rata.call(air.kemarau)])
	yes(rata.call(kering.kemarau) > rata.call(kering.hujan) + 0.2, "lahan lebih kering di musim kemarau: %s dan %s" % [rata.call(kering.kemarau), rata.call(kering.hujan)])
	yes(ekstrem >= 3 and ekstrem < 60, "cuaca ekstrem datang sesekali: %d hari dari 240" % ekstrem)
	var p := Palm.new()
	var q := Palm.new()
	for x in [p, q]:
		x.growth_stage = Palm.MUDA
		x.water = 80.0
		x.fertility = 80.0
	s.weather = "cerah"
	s.ekstrem = {}
	s.day = 5
	var hujan := WeatherLogic.env(s)
	s.day = 65
	var kemarau := WeatherLogic.env(s)
	for i in 10:
		p.water = 80.0
		q.water = 80.0
		Growth.tick_hour(p, hujan, sim.rng)
		Growth.tick_hour(q, kemarau, sim.rng)
	yes(p.stage_hours > q.stage_hours and p.weeds > q.weeds, "musim hujan: tumbuh dan bergulma lebih cepat")
	s.ekstrem = {"id": "kering_panjang", "sisa": 3}
	s.sungai = 0.33
	s.utang = 1.25
	var t := SaveCodec.decode(SaveCodec.encode(s)).state as GameState
	yes(t.ekstrem.id == "kering_panjang" and is_equal_approx(t.sungai, 0.33) and is_equal_approx(t.utang, 1.25), "musim dan utang tidur tersimpan")
	return true


## Hujan yang mulai di tengah hari: jenisnya tetap sesuai prakiraan kemarin, jamnya masuk akal, dan hari yang sama selalu sama.
func uji_hujan_bertahap() -> bool:
	var sim := Sim.new_game("Uji", "Kebun", 11)
	var s := sim.s
	var jumlah := {"mendung": 0, "penuh": 0, "reda": 0}
	for hari in 200:
		s.day = hari + 2
		s.weather = ["hujan", "deras", "petir"][hari % 3]
		var jenis := s.weather
		WeatherLogic.rencana(s)
		var satu := s.langit.duplicate()
		var pagi := s.weather
		s.weather = jenis
		WeatherLogic.rencana(s)
		if s.langit != satu: return _salah("rencana hari yang sama berubah")
		if hari < 30: yes(satu.mulai == 0.0 or satu.mulai >= 9.0 and satu.mulai <= 14.0, "jam mulai masuk akal")
		if satu.reda <= satu.mulai: return _salah("reda sebelum turun")
		jumlah["mendung" if satu.mulai > 0.0 else "penuh"] += 1
		if satu.reda < 24.0: jumlah.reda += 1
		if (pagi == "mendung") != (satu.mulai > 0.0): return _salah("pagi mendung kalau hujannya belum turun")
		var basah := 0
		for h in range(1, 24):
			s.hour = float(h)
			WeatherLogic.jam(s)
			basah += int(WeatherLogic.is_wet(s.weather))
		if basah < 2: return _salah("hari hujan sungguh hujan")
		if WeatherLogic.tadi(s) != jenis: return _salah("dicatat sebagai hari " + jenis)
	yes(jumlah.mendung > 80 and jumlah.penuh > 60 and jumlah.reda > 90, "ragamnya seimbang %s" % jumlah)
	# hari kering dan cuaca yang diatur cerita tidak disentuh
	s.weather = "cerah"
	WeatherLogic.rencana(s)
	eq(s.langit, {}, "hari cerah tanpa rencana hujan")
	s.weather = "cerah"
	s.langit = {"jenis": "deras", "mulai": 10.0, "reda": 15.0, "turun": false}
	s.hour = 10.0
	eq([WeatherLogic.jam(s), s.weather, s.langit], ["", "cerah", {}], "cuaca yang diatur cerita menang")
	# simpanan
	s.weather = "mendung"
	s.langit = {"jenis": "petir", "mulai": 11.0, "reda": 16.0, "turun": false}
	var t: GameState = SaveCodec.decode(SaveCodec.encode(s)).state
	eq([t.langit, t.weather, WeatherLogic.nanti(t)], [s.langit, "mendung", 11.0], "rencana hujan ikut tersimpan")
	for rusak in [[], "x", {"jenis": "salju", "turun": true}, {"jenis": "hujan"}]:
		s.set("langit", rusak if rusak is Dictionary else {})
		WeatherLogic.rapikan(s)
		eq(s.langit, {}, "rencana rusak dibuang")
	return true


func _salah(apa: String) -> bool:
	yes(false, apa)
	return true
