extends LapanganUji
## Uji tutorial: empat belas langkah bisa diselesaikan dengan perbuatan sungguhan, petunjuknya sesuai perangkat, bisa dilewati dan diulang,
## dan tidak mengganggu misi maupun simpanan lama.

const URUT := ["gerak", "bicara", "tas", "tanam", "rawat", "panen", "jual", "hp", "uang", "misi", "tidur", "angkut", "kendaraan", "usaha"]


func _baru() -> Sim:
	var g := game(4)
	Latihan.mulai(g.s)
	return g


func uji_data() -> bool:
	eq(Latihan.langkah().map(func(l): return l.id), URUT, "empat belas langkah menurut urutan")
	var nama := func(a): return "[%s]" % a
	for l in Latihan.langkah():
		var pc := Latihan.cara(l, false, nama)
		var hp := Latihan.cara(l, true, nama)
		yes(not pc.contains("{") and not hp.contains("{") and pc != "" and hp != "", l.id + ": petunjuk PC dan sentuh lengkap")
		yes(not hp.contains("[") and not hp.contains("Tekan ") and not hp.contains("WASD"), l.id + ": petunjuk sentuh tidak menyebut papan ketik")
		yes(not pc.contains("Ketuk ") and not pc.contains("analog"), l.id + ": petunjuk PC tidak menyebut layar sentuh")
		yes(Art.has("ikon/" + l.ikon), l.id + ": ikonnya ada")
		if not l.tuju in ["", "tanam", "rawat", "panen"] and not (l.tuju as String).begins_with("orang:"): yes(Tempat.titik(l.tuju).is_finite(), l.id + ": tujuannya ada")
	return true


## Seluruh latihan dikerjakan di dunia sungguhan lewat tombol dan halaman yang sama dengan pemain.
func uji_dari_awal_sampai_akhir() -> bool:
	await _dunia(6.2, false, 1)
	var s := w.sim.s
	Latihan.mulai(s)
	eq(s.tracked, "latihan", "papan misi menampilkan latihan")
	var didapat := []
	w.sim.kabar.connect(func(j, d): if j == "latihan": didapat.append(d.get("judul", d.apa)))
	var kini := func() -> String:
		Latihan.detak(w.sim)
		return Latihan.kini(s).get("id", "tamat")
	var ke := func(q: Vector2):
		w.player.pos = w.grid.unstuck(q, Pemain.HALF)
		s.player_pos = w.player.pos
	eq(kini.call(), "gerak", "mulai dari berjalan")
	_maju(25.0, 0.1)
	var tani: Warga = w.penduduk.per_id.get("pak_tani")
	yes(tani != null and tani.pos.distance_to(Latihan.DEPAN) < 40.0, "Pak Tani menunggu di depan rumah: %s %s" % [tani.pos if tani != null else "tidak ada", tani.mode if tani != null else ""])
	ke.call(w.player.pos + Vector2(130, 40))
	eq(kini.call(), "bicara", "berjalan selesai")
	yes(Tujuan.titik(w, Latihan.pelacak(s).tuju).distance_to(tani.pos) < 2.0, "panahnya menunjuk Pak Tani")
	w.sim.talk("pak_tani")
	eq(kini.call(), "tas", "bicara selesai")
	Latihan.tanda(s, "menu:tas")
	eq(kini.call(), "tanam", "tas selesai")
	var t := Latihan.tuju(s, Latihan.kini(s))
	yes(t.begins_with("@"), "panahnya menunjuk tanah yang siap ditanami: " + t)
	yes(w.sim.act("pemula:2", "tanam").ok, "bibit awal bisa langsung ditanam")
	eq(kini.call(), "rawat", "tanam selesai")
	yes(Latihan.tuju(s, Latihan.kini(s)).begins_with("@"), "panahnya menunjuk pohon yang haus")
	yes(w.sim.act("pemula:7", "siram").ok, "pohonnya disiram")
	eq(kini.call(), "rawat", "menyiram saja belum cukup")
	yes(Latihan.pelacak(s).papan[0][1] and not Latihan.pelacak(s).papan[1][1], "papannya menandai yang sudah")
	yes(w.sim.act("pemula:7", "sabit").ok, "gulmanya dibersihkan")
	eq(kini.call(), "panen", "rawat selesai")
	yes(Latihan.tuju(s, Latihan.kini(s)).begins_with("@"), "panahnya menunjuk pohon matang")
	yes(w.sim.act("pemula:7", "panen").ok, "tandan matang dipanen")
	eq(kini.call(), "jual", "panen selesai")
	yes(w.sim.sell_all(s.bag, "joko").get("uang", 0) > 0, "tandannya laku di lapak")
	eq(kini.call(), "hp", "jual selesai")
	Latihan.tanda(s, "hp")
	eq(kini.call(), "uang", "HP selesai")
	Latihan.tanda(s, "hp:uang")
	eq(kini.call(), "misi", "uang selesai")
	Latihan.tanda(s, "menu:misi")
	eq(kini.call(), "tidur", "misi selesai")
	w.sim.sleep()
	eq(kini.call(), "angkut", "tidur selesai")
	s.bump("angkutan")
	eq(kini.call(), "kendaraan", "angkutan selesai")
	s.level = 2
	yes(s.money >= Db.get_def("vehicle", "sepeda").harga, "uang awal dan panen pertama cukup untuk sepeda: %d" % s.money)
	eq(Business.buy_vehicle(s, "sepeda"), "", "sepeda dibeli")
	eq(kini.call(), "usaha", "kendaraan selesai")
	var uang := s.money
	s.parcels.append("barat")
	eq(kini.call(), "tamat", "tamat")
	eq(s.money - uang, int(Db.latihan.hadiah.uang), "hadiahnya diterima")
	eq(s.tracked, "u1", "papan misi kembali ke misi utama")
	eq(didapat.size(), 14, "setiap langkah diumumkan")
	uang = s.money
	Latihan.mulai(s)
	for l in URUT: _tuntas(s, l)
	for i in 20: Latihan.detak(w.sim)
	yes(s.latihan.get("tamat", false) and s.money == uang, "mengulang latihan tidak memberi hadiah lagi")
	return true


func _tuntas(s: GameState, id: String) -> void:
	for l in Latihan.langkah():
		if l.id == id:
			for c in l.cek:
				if c.has("tanda"): Latihan.tanda(s, c.tanda)
				elif c.has("stat"): s.bump(c.stat)


## Yang dikerjakan lebih dulu tidak diminta dua kali, bibit pengganti hanya sekali, dan melewati latihan mengembalikan misi.
func uji_bebas_urutan() -> bool:
	var g := _baru()
	g.s.bump("panen")
	g.s.bump("jual_kg", 5)
	g.s.bag.items.erase("bibit_rakyat")
	for id in ["gerak", "bicara", "tas"]: _tuntas(g.s, id)
	g.s.player_pos += Vector2(200, 0)
	for i in 5: Latihan.detak(g)
	eq(Latihan.kini(g.s).id, "tanam", "berhenti di langkah yang belum")
	eq(int(g.s.bag.items.get("bibit_rakyat", 0)), 1, "Pak Tani menitipkan bibit")
	g.s.bag.items.erase("bibit_rakyat")
	for i in 5: Latihan.detak(g)
	eq(int(g.s.bag.items.get("bibit_rakyat", 0)), 0, "hanya sekali")
	for id in ["tanam", "rawat"]: _tuntas(g.s, id)
	for i in 5: Latihan.detak(g)
	eq(Latihan.kini(g.s).id, "hp", "panen dan jual yang sudah dikerjakan dilewati")
	Latihan.lewati(g.s)
	yes(not Latihan.aktif(g.s) and g.s.tracked == "u1", "dilewati, misi kembali")
	eq(Latihan.panggil(g.s, "pak_tani"), [], "Pak Tani kembali ke kegiatannya")
	return true


func uji_simpan() -> bool:
	var g := _baru()
	_tuntas(g.s, "tas")
	g.s.latihan.i = 3
	var h: GameState = SaveCodec.decode(SaveCodec.encode(g.s)).state
	eq(Latihan.kini(h).id, "tanam", "kemajuannya tersimpan")
	h.latihan = {"i": 99, "tanda": 5}
	Latihan.rapikan(h)
	yes(Latihan.kini(h).id == "usaha" and h.latihan.tanda == [], "isi yang rusak dirapikan")
	var lama := game(4)
	yes(not Latihan.aktif(lama.s) and not "latihan" in Lacak.daftar(lama.s), "simpanan tanpa latihan tidak dipaksa mengulang")
	return true
