extends DasarUji
## Uji dunia yang diperluas: tempat, pintu, jalan, layanan, dan simpanan. godot --headless --path . res://tests/dunia.tscn


# ---------------------------------------------------------------- peta dan tempat
func uji_tempat_punya_isi() -> bool:
	var hal := HalTempat.new("kopdes")
	var pintu := {}
	for b in Db.map.bangunan:
		if b.has("toko"):
			for k in b.toko: pintu[k[0]] = true
		elif b.nama != "":
			pintu[b.id] = true
	yes(pintu.size() >= 140, "pintu di peta: %d" % pintu.size())
	for b in Db.map.benda:
		if World.PAPAN.has(b[0]): pintu[World.PAPAN[b[0]]] = true
	for id in pintu:
		if Tempat.hunian(id) or id == "rumah":
			continue
		var d := Tempat.def(id)
		yes(not d.is_empty(), id + " punya data")
		yes(Art.has("ikon/" + Tempat.ikon(id)), "%s ikon %s" % [id, Tempat.ikon(id)])
		for l in d.get("layanan", []):
			yes(hal.has_method("_l_" + str(l[0])), "%s layanan %s" % [id, l[0]])
			if l[0] in ["beli", "grosir"]:
				for b in l[1]:
					yes(Db.items.has(b) and Db.items[b].get("harga", 0) > 0, "%s menjual %s" % [id, b])
			elif l[0] == "jual_barang":
				for b in l[1]: yes(Db.items[b].get("jual", 0) > 0, "%s membeli %s" % [id, b])
			elif l[0] == "makan":
				for m in l[1]: yes(Art.has("ikon/" + m[3]) and m[1] > 0 and m[2] > 0, "%s hidangan %s" % [id, m[0]])
			elif l[0] == "jual_tbs": yes(Db.bal.pembeli.has(l[1]), "%s pembeli %s" % [id, l[1]])
	hal.free()
	for id in Db.places: yes(pintu.has(id), "data tempat %s ada di peta" % id)
	for e in HalPeta.STOPS: yes(Tempat.titik(e[0]) != Vector2.INF and Art.has("ikon_k/" + e[2]), "tempat di halaman peta: " + e[0])
	for e in Layanan.TUJUAN_ANGKUTAN: yes(Tempat.titik(e[0]) != Vector2.INF, "tujuan angkutan " + e[0])
	for id in HalKalender.TEMPAT: yes(not Tempat.jam(id).is_empty() or Tempat.def(id).has("ikon"), "jam buka " + id)
	return true


## Dari rumah pemain (barat) dan dari kota (timur), setiap pintu dan tempat bisa didatangi dengan berjalan.
func uji_semua_tempat_terjangkau() -> bool:
	var g := WorldGrid.new()
	var asal := {false: Tempat.titik("rumah"), true: Tempat.titik("polisi")}
	var sasaran := {}
	for id in Db.map.tempat: sasaran[id] = Tempat.titik(id)
	for b in Db.map.bangunan:
		if b.nama != "": sasaran["pintu " + b.id] = Vector2(b.pintu[0], b.pintu[1])
		for k in b.get("toko", []): sasaran["toko " + k[0]] = Vector2(k[2], k[3])
	for id in sasaran:
		if id in ["sungai", "jembatan", "tambang_lubang", "dermaga_nelayan"]:
			continue
		var q := g.unstuck(sasaran[id], Vector2(8, 6))
		yes(q.distance_to(sasaran[id]) < 40.0, "%s bisa dipijak: %d px" % [id, int(q.distance_to(sasaran[id]))])
		var p := g.path(asal[Tempat.timur(q)], q)
		yes(not p.is_empty() and p[-1].distance_to(q) < 40.0, "%s bisa didatangi" % id)
	# jembatan tertutup memisahkan barat dan timur, terbuka menyatukannya
	yes(g.path(asal[false], asal[true])[-1].distance_to(asal[true]) > 2000.0, "sebelum diperbaiki, jembatan menutup jalan ke kota")
	g.open_bridge()
	yes(g.path(asal[false], asal[true])[-1].distance_to(asal[true]) < 40.0, "sesudah diperbaiki, kota bisa didatangi")
	return true


func uji_titik_parkir_dan_dermaga() -> bool:
	var g := WorldGrid.new()
	for k in Db.map.parkir:
		var p := Vector2(Db.map.parkir[k][0], Db.map.parkir[k][1])
		if k.begins_with("perahu"): yes(g.is_water(p), k + " di air")
		else: yes(not g.is_water(p) and g.surface(p) != "x", k + " di darat")
	for t in Db.map.tambat: yes(not g.blocked(g.unstuck(Vector2(t[0], t[1]), Vector2(15, 12), true), Vector2(15, 12), true), "tambatan perahu %s" % str(t))
	return true


func uji_jaringan_jalan() -> bool:
	var j := Jaringan.new()
	var barat := Tempat.titik("rumah")
	var kota := Tempat.titik("polisi")
	yes(j.rute(barat, kota).is_empty() and j.rute(barat, kota, true).is_empty(), "jembatan rusak memutus jalan ke kota")
	for id in ["sd", "masjid", "kantor_riski", "pos_hutan", "menara", "saung", "ladang", "konservasi", "pembalakan"]:
		yes(not j.rute(barat, Tempat.titik(id)).is_empty(), "jalan kaki ke " + id)
	j.buka_jembatan()
	var t0 := Time.get_ticks_usec()
	var n := 0
	for a in Db.map.tempat:
		var l := j.rute(barat, Tempat.titik(a))
		n += 1
		yes(l.size() >= 2 or Tempat.titik(a).distance_to(barat) < 400.0, "ada jalan ke " + a)
		if l.size() >= 2:
			yes(l[-1].distance_to(Tempat.titik(a)) < 900.0, "%s dekat jalan: %d px" % [a, int(l[-1].distance_to(Tempat.titik(a)))])
			for i in range(1, l.size()):
				if l[i].distance_to(l[i - 1]) > 1000.0:
					yes(false, "rute ke %s melompat di %s" % [a, l[i]])
					break
	print("  rata-rata satu rute: %d mikrodetik" % int((Time.get_ticks_usec() - t0) / float(n)))
	for a in ["kopdes", "sd_gerbang", "smp_gerbang", "sma_gerbang", "polisi", "rumah_sakit", "pabrik", "gudang_riski", "gudang_bian", "tambang", "terminal", "dapur_mbg", "swalayan", "pelabuhan"]:
		var l := j.rute(Tempat.titik("dapur_mbg"), Tempat.titik(a), true)
		yes(l.size() >= 2 or a == "dapur_mbg", "kendaraan bisa ke " + a)
		if not l.is_empty(): yes(l[-1].distance_to(Tempat.titik(a)) < 400.0, "%s dekat jalan kendaraan: %d px" % [a, int(l[-1].distance_to(Tempat.titik(a)))])
	var lurus := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(200, 0)])
	eq(Jaringan.geser(lurus, 10.0)[1], Vector2(100, -10), "lajur kiri ke arah timur ada di utara")
	return true


func uji_nama_daerah() -> bool:
	for id in ["kopdes", "sd", "smp", "sma", "polisi", "tambang", "kebun_riski", "kebun_bian", "konservasi", "terminal"]:
		var p := Tempat.titik(id)
		var ada: Array = Db.map.wilayah.filter(func(w): return Rect2(w.rect[0], w.rect[1], w.rect[2], w.rect[3]).has_point(p))
		yes(not ada.is_empty() and ada[0].suasana in ["desa", "kota", "hutan", "kebun"], id + " punya nama daerah")
	return true


# ---------------------------------------------------------------- layanan
func uji_belanja_dan_masak() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 1000000
	s.hour = 9.0
	var harga := Layanan.harga(s, "los_desa", "beras")
	var kas := s.money
	eq(Layanan.beli(sim, "los_desa", "beras", 5), "", "beli beras")
	eq(kas - s.money, harga * 5, "uang sesuai harga")
	eq(int(s.bag.count("beras")), 5, "beras masuk tas")
	yes(Layanan.beli(sim, "los_desa", "bbm", 1) != "", "yang tidak dijual ditolak")
	yes(Layanan.beli(sim, "los_desa", "beras", -3) != "", "jumlah negatif ditolak")
	s.money = 0
	yes(Layanan.beli(sim, "los_desa", "beras", 1) != "", "uang kurang ditolak")
	yes(Layanan.masak(sim, 0) != "", "bahan kurang ditolak")
	for b in ["telur", "bumbu"]: s.bag.add(b, 4)
	var jam := s.hour
	eq(Layanan.masak(sim, 0), "", "masak")
	eq(int(s.bag.count("bekal")), 3, "tiga bekal jadi")
	near_eq(s.hour, jam + 0.75, "memasak memakan 45 menit")
	s.energy = 20.0
	yes(sim.eat("bekal"), "bekal bisa dimakan")
	near_eq(s.energy, 62.0, "energi bekal")
	s.money = 500000
	for tempat in Db.places:
		for id in Layanan.dagangan(tempat):
			yes(Layanan.harga(s, tempat, id) >= 100, "%s di %s berharga" % [id, tempat])
			yes(Layanan.harga(s, tempat, id) > float(Db.items[id].get("jual", 0)), "%s di %s tidak bisa dibeli murah lalu dijual lagi" % [id, tempat])
	return true


func uji_barang_sekali_beli() -> bool:
	var sim := game()
	sim.s.money = 5000000
	for t in Db.places:
		for id in Layanan.dagangan(t):
			if id in Layanan.MILIK and sim.s.stat(id) == 0:
				eq(Layanan.beli(sim, t, id, 10), "", "beli " + id)
				eq(int(sim.s.stat(id)), 1, id + " hanya satu")
				yes(Layanan.beli(sim, t, id, 1) != "", id + " tidak dibeli dua kali")
	for id in Layanan.MILIK: yes(sim.s.stat(id) == 1, "%s dijual di suatu tempat" % id)
	return true


func uji_bank_dan_emas() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 5000000
	var masuk := s.stat("pemasukan")
	eq(Layanan.nabung(sim, 2000000), "", "menabung")
	eq(s.money, 3000000, "dompet berkurang")
	eq(s.tabungan, 2000000, "tabungan bertambah")
	eq(Layanan.tarik(sim, 500000), "", "menarik")
	eq(s.stat("pemasukan"), masuk, "menarik tabungan bukan pemasukan")
	yes(Layanan.nabung(sim, 99000000) != "", "tidak bisa menabung lebih dari uang yang ada")
	yes(Layanan.nabung(sim, -5) != "", "jumlah negatif ditolak")
	s.day = 10
	sim._new_day()
	eq(s.tabungan, 1500000 + int(1500000 * 0.008), "bunga tanggal 1")
	var kas := s.money
	eq(Layanan.emas(sim, 1), "", "beli emas")
	eq(Layanan.emas(sim, -1), "", "jual emas")
	yes(s.money < kas, "beli lalu langsung jual emas selalu rugi")
	yes(Layanan.emas(sim, -1) != "", "emas tidak bisa minus")
	return true


func uji_sakit_dan_obat() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 1000000
	var penuh := s.max_energy()
	sim.jatuh_sakit("demam", 3)
	yes(s.max_energy() < penuh * 0.8, "sakit menurunkan energi terbanyak")
	eq(s.condition(), "sakit", "keadaan badan")
	s.bag.add("obat", 1)
	eq(Layanan.minum_obat(sim, "obat"), "", "minum obat")
	eq(int(s.sakit.sisa), 2, "sembuh sehari lebih cepat")
	eq(Layanan.berobat(sim, 120000, 0), "", "berobat di rumah sakit")
	yes(s.sakit.is_empty() and is_equal_approx(s.max_energy(), penuh), "langsung pulih")
	sim.jatuh_sakit("demam", 3)
	for i in 3: sim._new_day()
	yes(s.sakit.is_empty(), "sembuh sendiri setelah tiga hari")
	s.bag.add("vitamin", 1)
	eq(Layanan.minum_obat(sim, "vitamin"), "", "minum vitamin")
	s.weather = "deras"
	s.day = 20
	s.vitamin = 25
	for i in 400: sim._kesehatan()
	yes(s.sakit.is_empty(), "vitamin mencegah demam")
	s.vitamin = 0
	s.stats["jas_hujan"] = 0
	for i in 900: sim._kesehatan()
	yes(not s.sakit.is_empty(), "kehujanan berjam-jam tanpa jas hujan bisa membuat demam")
	return true


func uji_sasana_salon_baju() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 3000000
	var penuh := s.max_energy()
	for i in 25:
		s.day += 1
		s.energy = 90.0
		s.utang = 0.0
		s.vitamin = s.day + 3
		Layanan.latih(sim)
	s.utang = 0.0
	near_eq(s.tenaga, 20.0, "stamina berhenti di puncak")
	near_eq(s.max_energy(), penuh + 15.0, "energi terbanyak naik")
	yes(Layanan.latih(sim) != "", "tidak bisa lewat puncak")
	eq(Layanan.pangkas(sim, 20000), "", "potong rambut")
	var a := sim.s.relations.get("rina", 0.0) as float
	sim.talk("rina", 0)
	yes(s.relations.rina - a > 3.0, "rapi membuat orang lebih ramah: %s" % (s.relations.rina - a))
	eq(Layanan.ganti_baju(sim, 3), "", "beli baju")
	var kas := s.money
	eq(Layanan.ganti_baju(sim, 0), "", "ganti ke baju lama")
	eq(Layanan.ganti_baju(sim, 3), "", "pakai lagi")
	eq(s.money, kas, "baju yang sudah dimiliki gratis dipakai")
	yes(Pemain.kain(0) == null and Pemain.kain(3) is ShaderMaterial, "warna baju")
	return true


func uji_angkutan_dan_ojek() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 200000
	s.hour = 9.2
	s.player_pos = Tempat.titik("halte_desa")
	var kota: Array = Layanan.TUJUAN_ANGKUTAN[2]
	yes(Layanan.angkutan(sim, "halte_desa", kota) != "", "kota tertutup sebelum jembatan diperbaiki")
	s.flags["jembatan"] = true
	eq(Layanan.angkutan(sim, "halte_desa", kota), "", "naik angkutan")
	yes(s.player_pos.distance_to(Tempat.titik("halte")) < 1.0, "sampai di halte kota")
	yes(s.hour > 9.5 and s.hour < 10.8, "tiba pukul %s" % s.hour)
	s.hour = 23.0
	yes(Layanan.angkutan(sim, "halte", Layanan.TUJUAN_ANGKUTAN[0]) != "", "malam tidak ada angkutan")
	s.hour = 10.0
	yes(sim.ojek_harga("halte_desa") > int(Db.bal.ojek.harga), "ojek jauh lebih mahal")
	s.player_pos = Tempat.titik("rumah")
	eq(sim.ojek_harga("balai"), int(Db.bal.ojek.harga), "ojek dekat memakai tarif lama")
	yes(sim.ojek("sma"), "ojek ke sekolah")
	yes(s.player_pos.distance_to(Tempat.titik("sma")) < 1.0, "sampai di sekolah")
	return true


func uji_mitra() -> bool:
	var sim := game()
	var s := sim.s
	s.level = 4
	s.money = 0
	eq(Layanan.mitra_terima(sim, "riski"), "", "sepakat")
	yes(Layanan.mitra_terima(sim, "bian") != "", "satu kesepakatan pada satu waktu")
	var kg: float = s.mitra.kg
	s.bag.add_lot({"m": [], "q": "B", "kg": kg * 0.5, "n": 3})
	sim.sell_all(s.bag, "joko")
	near_eq(s.mitra.sisa, kg, "menjual ke orang lain tidak dihitung")
	s.bag.add_lot({"m": [], "q": "B", "kg": kg + 5.0, "n": 9})
	var bian: float = s.relations.get("bian", 0.0)
	sim.sell_all(s.bag, "riski")
	yes(s.mitra.is_empty() and s.relations.get("riski", 0.0) >= 8.0, "tuntas menaikkan hubungan")
	yes(s.relations.get("bian", 0.0) <= bian, "juragan saingan tidak ikut senang")
	s.flags["mitra_jeda"] = 0
	eq(Layanan.mitra_terima(sim, "bian"), "", "sepakat dengan Bian")
	s.bag.add_lot({"m": [], "q": "C", "kg": 50.0, "n": 3})
	var sisa: float = s.mitra.sisa
	sim.sell_all(s.bag, "bian")
	near_eq(s.mitra.sisa, sisa, "mutu C tidak dihitung Bian")
	s.day = int(s.mitra.tenggat) + 1
	yes(Layanan.mitra_cek(s) != "" and s.mitra.is_empty(), "lewat tenggat berakhir")
	return true


func uji_lingkungan_dan_berkas() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 100000
	s.stats["sampah"] = 6
	eq(Layanan.setor_sampah(sim), 21000, "setor enam kantong")
	eq(Layanan.setor_sampah(sim), 0, "tidak dibayar dua kali")
	s.bag.add("bibit_pohon", 50)
	for i in 45:
		s.energy = 90.0
		Layanan.restorasi(sim)
	near_eq(s.pulih_hutan, 100.0, "hutan pulih penuh")
	eq(int(s.bag.count("bibit_pohon")), 10, "berhenti memakai bibit setelah penuh")
	s.energy = 90.0
	s.day = 5
	eq(Layanan.reklamasi(sim), "", "ikut reklamasi")
	yes(Layanan.reklamasi(sim) != "", "tidak bisa dua kali sehari")
	s.docs["izin"] = 3
	eq(Layanan.legalisir(sim), "", "berkas dilengkapi")
	eq(int(s.docs.izin), 2, "sehari lebih cepat")
	yes(Layanan.legalisir(sim) != "", "sekali sehari")
	s.bag.add("buku", 1)
	var xp := s.xp
	eq(Layanan.baca(sim), "", "membaca")
	yes(s.xp > xp or s.level > 1, "dapat pengalaman")
	return true


# ---------------------------------------------------------------- simpanan
func uji_keadaan_baru_tersimpan() -> bool:
	var sim := game()
	var s := sim.s
	s.tabungan = 750000
	s.emas = 3
	s.asuransi = 14
	s.sewa = 21
	s.tenaga = 7.0
	s.warna = 4
	s.lemari = [0, 4]
	s.sakit = {"jenis": "demam", "sisa": 2, "ringan": true}
	s.pulih_hutan = 42.5
	s.penanda = "kopdes"
	s.mitra = Layanan.mitra_tawaran(s, "bian").merged({"tenggat": 9})
	s.sekali["baca"] = 1
	var r := SaveCodec.decode(SaveCodec.encode(s))
	yes(r.ok and not r.migrasi, "terbaca")
	var t: GameState = r.state
	for f in ["tabungan", "emas", "asuransi", "sewa", "tenaga", "warna", "pulih_hutan", "penanda"]: eq(t.get(f), s.get(f), f)
	eq(t.lemari, [0, 4], "lemari")
	yes(t.mitra.siapa == "bian" and int(t.sakit.sisa) == 2 and Layanan.sudah(t, "baca"), "kesepakatan, sakit, dan kegiatan harian")
	return true


## Simpanan dari versi 3 yang sungguhan harus terbuka tanpa kehilangan apa pun.
func uji_simpanan_v3() -> bool:
	var teks := FileAccess.get_file_as_string("res://tests/bahan/simpanan_v3.json")
	var lama: Dictionary = JSON.parse_string(JSON.parse_string(teks).body)
	eq(int(lama.v), 3, "bahan uji memang versi 3")
	var r := SaveCodec.decode(teks)
	yes(r.ok and r.migrasi, "terbuka dan ditandai pindah versi: " + r.pesan)
	var s: GameState = r.state
	for f in ["money", "day", "level", "xp", "karier", "farm_name"]: eq(s.get(f), lama[f] if lama[f] is String else int(lama[f]), f)
	eq(s.palms.size(), lama.palms.size(), "jumlah pohon")
	eq(s.vehicles.size(), lama.vehicles.size(), "jumlah kendaraan")
	eq(s.tabungan, 0, "nilai awal tabungan")
	eq(s.lemari, [0], "baju pertama")
	var sim := Sim.new(s)
	for i in 3: sim._new_day()
	yes(s.day == int(lama.day) + 3, "permainan berlanjut")
	var w := WorldGrid.new()
	yes(not w.blocked(w.unstuck(s.player_pos, Pemain.HALF), Pemain.HALF), "pemain berdiri di tempat yang bisa dipijak")
	return true
