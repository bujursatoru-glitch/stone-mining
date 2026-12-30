extends DasarUji
## Uji tubuh pemain, laundry, kafe, dan geraknya di dunia.

var w: World


func dunia(sim: Sim, di: Vector2) -> void:
	Game.sim = sim
	Game.paused = false
	w = World.new()
	add_child(w)
	w.setup(sim)
	w.set_process(false)
	w.control = true
	w.player.pos = w.grid.unstuck(di, w.player.half)


func tutup() -> void:
	w.free()
	Game.sim = null


## Jalankan dunia dengan jam tetap berjalan, tanpa menunggu waktu sebenarnya.
func jalan(detik: float, tiap := Callable(), langkah := 0.05) -> bool:
	var t := 0.0
	while t < detik:
		w._process(langkah)
		t += langkah
		if tiap.is_valid() and tiap.call(): return true
	return not tiap.is_valid()


func uji_data() -> bool:
	for id in Db.badan.makanan:
		yes(float(Db.items[id].get("energi", 0)) > 0.0, id + " memang makanan")
	for id in Db.items:
		if float(Db.items[id].get("energi", 0)) > 0.0: yes(Db.badan.makanan.has(id), id + " punya gerak dan nilai gizi")
	for l in Db.badan.makanan.values() + Db.badan.warung.values() + Db.badan.kafe.map(func(m): return m.isi):
		yes(l.size() == 3 and Art.has("petani/%s/d/0" % l[2]), "gerak %s ada" % l[2])
	for m in Db.badan.kafe:
		yes(Art.has("ikon_k/" + m.ikon) and Art.has("ikon/" + m.ikon), "gambar " + m.id)
	for m in HalWarung.MENU: yes(Db.badan.warung.has(m[0]), "gizi " + m[0])
	for k in Raga.KURSI + ["kafe", "laundry", "mandi", "bilik", "wastafel"]: yes(Tempat.titik(k) != Vector2.ZERO, "titik " + k)
	return true


## Sehari tanpa mengurus diri membuat lapar dan haus, tetapi akibatnya ringan dan tidak menghentikan permainan.
func uji_kebutuhan() -> bool:
	var g := game()
	var s := g.s
	s.weather = "berawan"
	var laju := g.foot_speed("a")
	for h in 14: Badan.jam(s)
	yes(Badan.nilai(s, "k") > 20.0 and Badan.nilai(s, "k") < 60.0, "sesudah 14 jam mulai lapar: %d" % int(Badan.nilai(s, "k")))
	yes(Badan.nilai(s, "a") < 45.0, "dan haus: %d" % int(Badan.nilai(s, "a")))
	for h in 30: Badan.jam(s)
	eq(Badan.nilai(s, "a"), 0.0, "tidak pernah di bawah nol")
	eq(Badan.butuh(s), "haus", "haus didahulukan")
	eq(s.condition(), "haus", "terlihat di papan keadaan")
	yes(g.foot_speed("a") >= laju * 0.89, "langkah hanya sedikit melambat")
	yes(Badan.boros(s) < 1.2, "kerja hanya sedikit lebih boros")
	s.badan.k = 90.0
	s.badan.a = 90.0
	Badan.malam(s, 8.0)
	yes(Badan.nilai(s, "k") > 60.0, "bangun tidak kelaparan")
	s.badan.k = 40.0
	Badan.malam(s, 10.0)
	yes(Badan.nilai(s, "k") >= 34.0, "tidur tidak menghukum")
	return true


func uji_makan() -> bool:
	var g := game()
	var s := g.s
	s.energy = s.max_energy()
	s.badan = {}
	Badan.isi(s)
	s.bag.take("nasi", s.bag.count("nasi"))
	s.bag.add("nasi", 3)
	s.badan.k = 95.0
	s.badan.a = 95.0
	yes(g.makan_ditolak("nasi") != "", "kenyang tidak mau makan lagi")
	s.badan.k = 30.0
	eq(g.makan_ditolak("nasi"), "", "lapar boleh makan walau energi penuh")
	yes(g.eat("nasi"), "makan")
	yes(Badan.nilai(s, "k") > 70.0, "kenyang bertambah")
	eq(int(s.bag.count("nasi")), 2, "nasi berkurang satu")
	yes(g.makan_ditolak("pupuk") != "", "pupuk bukan makanan")
	return true


func uji_baju() -> bool:
	var g := game()
	var s := g.s
	Badan.isi(s)
	var total := func(): return int(s.badan.siap) + int(s.badan.kotor) + s.badan.jemur.reduce(func(a, e): return a + int(e.n), 0) + s.badan.cuci.reduce(func(a, e): return a + int(e.n), 0)
	eq(total.call(), 2, "dua setelan cadangan")
	yes(Badan.ganti(s) != "", "baju bersih tidak perlu diganti")
	s.badan.j = 20.0
	eq(Badan.ganti(s), "", "ganti")
	eq(Badan.noda(s), 0.0, "bersih lagi")
	eq(int(s.badan.kotor), 1, "satu setelan kotor")
	s.badan.j = 20.0
	eq(Badan.ganti(s), "", "ganti lagi")
	s.badan.j = 20.0
	yes(Badan.ganti(s) != "", "lemari kosong")
	eq(Badan.cuci_sendiri(g), "", "mencuci sendiri")
	eq(int(s.badan.kotor), 0, "tidak ada yang kotor")
	eq(total.call(), 2, "jumlahnya tetap")
	g.advance(float(Db.bal.waktu.detik_per_hari) * 1.05, 1 << 30)
	eq(int(s.badan.siap), 2, "kering dan kembali ke lemari")
	# simpanan yang aneh dirapikan
	s.badan = {"k": "x", "a": 400.0, "siap": -3, "kotor": 99, "jemur": 4, "cuci": [{"no": 1}], "kafe": {"no": 2}}
	var h := SaveCodec.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	yes(h != null, "terbaca")
	eq(int(h.badan.siap) + int(h.badan.kotor), 2, "setelan utuh")
	eq(h.badan.a, 100.0, "air dibatasi")
	yes(h.badan.cuci.is_empty() and h.badan.kafe.is_empty(), "pesanan rusak dibuang")
	return true


func uji_laundry() -> bool:
	var g := game()
	var s := g.s
	Badan.isi(s)
	s.hour = 8.0
	s.money = 500000.0
	yes(Cucian.pesan(g, "kilat") != "", "tidak ada yang dicuci")
	s.badan.kotor = 2
	s.badan.siap = 0
	var uang := s.money
	eq(Cucian.pesan(g, "kilat"), "", "dititip")
	yes(s.money < uang, "dibayar")
	var no := int(s.badan.cuci[0].no)
	eq(Cucian.tahap(s, s.badan.cuci[0]), 0, "antre dulu")
	yes(Cucian.ambil(g, no) != "", "belum selesai")
	Layanan.lewat(g, 1.5)
	eq(Cucian.tahap(s, s.badan.cuci[0]), 1, "dicuci")
	Layanan.lewat(g, 3.0)
	eq(Cucian.siap(s).size(), 1, "siap")
	yes(s.badan.cuci[0].kabar, "pemain dikabari")
	eq(Cucian.ambil(g, no), "", "diambil")
	eq(int(s.badan.siap), 2, "kembali ke lemari")
	yes(Cucian.ambil(g, no) != "", "nota hanya berlaku sekali")
	for i in 5:
		s.badan.kotor = 1
		s.badan.siap = 1
		Cucian.pesan(g, "reguler")
		s.badan.cuci = []
	yes(Cucian.harga(s, "reguler", 2) < 16000, "harga langganan lebih murah")
	s.badan.cuci = [{"no": 9, "l": "setrika", "n": 1, "mulai": 0.0, "siap": 1.0, "biaya": 1, "kabar": true}]
	Cucian.ambil(g, 9)
	yes(Badan.wangi(s), "baju setrika wangi")
	return true


func uji_kafe() -> bool:
	var g := game()
	var s := g.s
	Badan.isi(s)
	s.hour = 16.0
	s.money = 200000.0
	eq(Kafe.pesan(g, "mi_goreng"), "", "pesan")
	eq(Kafe.pesan(g, "es_teh"), "", "tambah")
	eq(int(s.money), 200000 - 24000, "dibayar pas")
	Kafe.pesan(g, "es_teh")
	yes(Kafe.pesan(g, "es_teh") != "", "paling banyak tiga")
	s.badan.k = 10.0
	eq(Kafe.santap(g).id, "mi_goreng", "urut sesuai pesanan")
	yes(Badan.nilai(s, "k") > 50.0, "kenyang")
	s.hour = 21.9
	Layanan.lewat(g, 0.5)
	yes(Kafe.pesanan(s).is_empty(), "kedai tutup, pesanan selesai")
	eq(int(s.money), 200000 - 18000, "yang belum diantar dikembalikan")
	eq(Kafe.santap(g), {}, "tidak ada lagi")
	return true


func uji_migrasi() -> bool:
	var g := game()
	var d := g.s.to_dict()
	d.erase("badan")
	d["v"] = 6
	var s := SaveCodec.from_dict(SaveCodec.migrate(JSON.parse_string(JSON.stringify(d))))
	yes(s != null, "simpanan v6 terbuka")
	eq(s.money, g.s.money, "uangnya utuh")
	yes(Badan.nilai(s, "k") > 60.0 and int(s.badan.siap) == 2, "kebutuhan tubuh dimulai dengan nyaman")
	return true


# ---------------------------------------------------------------- di dunia
func uji_gerak() -> bool:
	var g := game()
	var s := g.s
	s.weather = "cerah"
	s.weather_next = "cerah"
	s.hour = 9.0
	dunia(g, Tempat.titik("mandi") + Vector2(0, 30))
	var p := w.player
	jalan(0.3)
	s.bag.take("nasi", s.bag.count("nasi"))
	s.bag.add("nasi", 2)
	s.badan.k = 30.0
	eq(w.raga.makan("nasi"), "", "mulai makan")
	eq(p.anim, "ambil", "diambil dari tas dulu")
	eq(int(s.bag.count("nasi")), 2, "belum berkurang sebelum dimakan")
	yes(jalan(3.0, func(): return p.anim == "makan_s"), "lalu disuap")
	yes(jalan(6.0, func(): return not w.raga.sibuk()), "selesai")
	eq(int(s.bag.count("nasi")), 1, "berkurang satu")
	yes(Badan.nilai(s, "k") > 60.0, "kenyang")
	s.badan.b = 10.0
	w.raga.mandi()
	yes(jalan(3.0, func(): return p.anim == "mandi"), "mengguyur badan")
	yes(jalan(8.0, func(): return not w.raga.sibuk()), "selesai mandi")
	yes(Badan.nilai(s, "b") > 98.0, "bersih")
	yes(not w.grid.blocked(p.pos, p.half), "tidak tersangkut di bilik")
	w.raga.cuci_tangan()
	yes(jalan(1.0, func(): return p.anim == "cuci_tangan"), "cuci tangan")
	jalan(3.0)
	eq(int(s.badan.tangan), s.day, "tercatat")
	yes(Badan.rawan(s) < 1.0, "tangan bersih menjaga dari demam")
	# belanja: gerak mengambil dari rak
	s.money = 100000.0
	eq(g.buy("nasi", 1), "", "beli")
	yes(jalan(1.0, func(): return p.anim == "raih"), "memilih barang di rak")
	jalan(4.0)
	eq(p.anim, "diam", "kembali berdiri")
	tutup()
	return true


func uji_tergelincir() -> bool:
	var g := game()
	var s := g.s
	s.hour = 9.0
	dunia(g, Vector2(400, 1455))
	s.basah = 1.0
	var p := w.player
	w.raga._jeda = 0.0
	var jatuh := false
	p.muka = "t"
	for i in 900:                                   # berjalan biasa di tanah becek: tidak pernah jatuh
		p.anim = "jalan"
		p.speed_now = 80.0
		w.raga._becek(0.05)
		jatuh = jatuh or w.raga.sibuk()
	yes(not jatuh, "berjalan biasa aman")
	for i in 900:
		p.anim = "lari"
		p.speed_now = 150.0
		p.muka = "a"
		w.raga._becek(0.05)
	yes(not w.raga.sibuk(), "berlari di aspal aman")
	var n := 0
	while not w.raga.sibuk() and n < 900:
		p.anim = "lari"
		p.speed_now = 150.0
		p.muka = "t"
		w.raga._becek(0.05)
		n += 1
	yes(w.raga.sibuk() and p.anim == "tergelincir", "berlari di tanah becek akhirnya terpeleset")
	yes(Badan.noda(s) > 0.0 or Badan.nilai(s, "j") < 90.0, "bajunya kotor")
	yes(jalan(5.0, func(): return not w.raga.sibuk()), "bangkit lagi")
	tutup()
	return true


## Pesan, duduk, pelayan mengantar dengan nampan, lalu dimakan sampai habis.
func uji_nongkrong() -> bool:
	var g := game()
	var s := g.s
	s.weather = "cerah"
	s.weather_next = "cerah"
	s.hour = 11.0
	s.money = 300000.0
	dunia(g, Tempat.titik("kafe_pesan"))
	jalan(1.0)
	s.badan.k = 20.0
	eq(Kafe.pesan(g, "mi_goreng"), "", "pesan mi")
	eq(Kafe.pesan(g, "kopi_susu"), "", "dan kopi")
	w.raga.menuju(w.raga.kosong())
	yes(jalan(12.0, func(): return w.raga.kursi != ""), "berjalan sendiri ke kursi")
	yes(w.player.duduk, "duduk")
	var n: Warga = w.penduduk.per_id[Raga.PELAYAN]
	yes(jalan(30.0, func(): return Kafe.pesanan(s).get("meja", false)), "pesanan sampai di meja")
	yes(n.pos.distance_to(w.player.pos) < 120.0 or not n.visible, "pelayan yang mengantar")
	yes(jalan(30.0, func(): return Kafe.pesanan(s).is_empty() and not w.raga.sibuk()), "dihabiskan")
	yes(Badan.nilai(s, "k") > 60.0, "kenyang")
	jalan(0.3)
	yes(w.player.duduk and w.raga._saji.is_empty(), "masih duduk, meja sudah bersih")
	yes(jalan(20.0, func(): return n.tugas.is_empty()), "pelayan kembali bekerja")
	tutup()
	return true
