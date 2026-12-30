extends LapanganUji
## Uji kegiatan bersama di dunia: peserta benar-benar datang ke tempatnya, pemain bisa ikut sampai selesai, van MBG mengantar, dan bantuan sekolah bisa dikerjakan.


## Hari terdekat (mulai hari ini) yang memuat acara itu, atau -1.
func _hari_acara(s: GameState, id: String, dari := 1) -> int:
	for h in range(dari, dari + 140):
		if Acara.pada(s, h).any(func(a): return a.id == id):
			return h
	return -1


## Pindah ke hari dan jam acara, dan tunggu di dekatnya sampai pesertanya selesai berjalan.
func _ke_acara(id: String, jam := -1.0, tunggu := 12.0) -> bool:
	var s := w.sim.s
	var a := Acara.def(id)
	var h := _hari_acara(s, id, s.day)
	if h < 0:
		Acara.jadwalkan(s, id, s.day + 1)
		h = s.day + 1
	s.day = h
	s.hour = a.jam[0] - 0.1 if jam < 0.0 else jam
	_mampu(w.sim)
	w.player.pos = w.grid.unstuck(Acara.pusat(a) + Vector2(0, 40), Pemain.HALF)
	s.player_pos = w.player.pos
	w.dekor.segarkan()
	if jam < 0.0:
		s.hour = maxf(a.jam[0] + 0.15, float(a.get("arak", 0.0)) + 0.35)     # pawainya sudah sampai
	w.atur_ulang()
	_maju(tunggu, 0.1)
	return Acara.berlangsung(s, id)


func uji_peserta_datang() -> bool:
	await _dunia(6.0, true)
	var s := w.sim.s
	for a in Db.acara:
		if a.get("peran", []).is_empty():
			continue
		if not await _ke_acara(a.id):
			yes(false, a.id + ": tidak berlangsung pada harinya")
			continue
		var p := Acara.peserta(s, a)
		var hadir := 0
		var diam_ := 0
		var letak := []
		for id in p:
			var peran: Dictionary = a.peran[p[id][0]]
			if peran.has("jam") and (s.hour < peran.jam[0] or s.hour >= peran.jam[1]):
				continue
			if peran.has("at"):
				continue
			hadir += 1
			var n: Warga = w.penduduk.per_id.get(id)
			var q: Vector2 = Acara.letak("acara:%s:%d:%d" % [a.id, p[id][0], p[id][1]])[0]
			if n == null or n.mode != "hadir" or n.pos.distance_to(q) > 34.0:
				if OS.has_environment("RINCI"):
					print("      %s: %s di %s, seharusnya %s, mode %s jalan %d" % [a.id, id, n.pos.round() if n != null else "?", q, n.mode if n != null else "?", n.path.size() if n != null else 0])
				continue
			diam_ += 1
			for l in letak:
				yes(l[0].distance_to(n.pos) > 9.0, "%s: %s dan %s tidak bertumpuk di %s" % [a.id, id, l[1], n.pos.round()])
			letak.append([n.pos, id])
			yes(not w.grid.blocked(n.pos, Vector2(4, 3)), "%s: %s tidak berdiri di dalam benda" % [a.id, id])
			yes(w.traffic.jalan.luar_lajur(n.pos).distance_to(n.pos) < 6.0, "%s: %s tidak di tengah jalan" % [a.id, id])
		yes(diam_ >= hadir * 0.9, "%s: %d dari %d peserta sudah di tempatnya" % [a.id, diam_, hadir])
		yes(a.get("benda", []).is_empty() or w.dekor.isi.keys().any(func(k): return k.begins_with("acara:" + a.id)), a.id + ": perlengkapannya terpasang")
	return true


func uji_ikut_acara() -> bool:
	await _dunia(6.0, true)
	var s := w.sim.s
	var hasil := []
	w.sim.kabar.connect(func(k: String, d: Dictionary):
		if k == "tugas" and d.get("apa", "") == "selesai":
			hasil.append(d))
	for a in Db.acara:
		if not a.has("ikut"):
			continue
		for t in (a.topik.size() if a.has("topik") else 1):
			if a.has("topik"):                                 # setiap topik musyawarah
				s.day += 10
			if not await _ke_acara(a.id, -1.0, 4.0):
				yes(false, a.id + ": tidak berlangsung")
				continue
			s.money = 1000000
			s.acara["ikut"] = {}
			var tombol := w.ramai.sasaran.any(func(x): return x.id == a.id)
			yes(tombol, a.id + ": ada tombol ikut di dunia")
			eq(Acara.bisa(s, a.id), "", a.id + ": bisa ikut")
			jawab = t
			eq(Acara.ikut(w.sim, a.id), "", a.id + ": ikut")
			var n := hasil.size()
			var energi := s.energy
			if not await _kerjakan({"id": a.id}):
				Tugas.batal(w.sim)
				continue
			yes(hasil.size() == n + 1 and hasil[-1].id == "acara:" + a.id and hasil[-1].has("judul") and hasil[-1].hasil.size() > 0, a.id + ": ada halaman hasil")
			yes(Acara.sudah(s, a.id) and Acara.bisa(s, a.id) != "", a.id + ": sekali sehari")
			yes(s.energy <= energi or hasil[-1].hasil.any(func(x): return x[0] == "energi"), a.id + ": menguras tenaga")
			yes(s.energy > 5.0, "%s: tenaga masih cukup, %d" % [a.id, s.energy])
	jawab = 0
	return true


func uji_bantuan_sekolah() -> bool:
	await _dunia(7.0, true)
	var s := w.sim.s
	for d in Db.sekolah.sekolah:
		for u in d.urusan + [{"id": "ekskul", "jam": d.ekskul.jam}]:
			while (s.weekday() >= 5) if u.id != "ekskul" else (s.weekday() != 5):
				s.day += 1
			_mampu(w.sim)
			s.hour = u.jam[0] + 0.1
			Sekolah.siapkan(s)
			w.penduduk.atur_ulang()
			var dekat := Sekolah.dekat(s, d.id)
			eq(Sekolah.mulai(w.sim, d.id, u.id), "", "%s/%s mulai" % [d.id, u.id])
			if s.tugas.is_empty():
				continue
			w.player.pos = w.grid.unstuck(Tempat.titik(d.id + "_gerbang"), Pemain.HALF)
			s.player_pos = w.player.pos
			_maju(0.5)
			if not await _kerjakan({"id": "%s/%s" % [d.id, u.id]}):
				Tugas.batal(w.sim)
				continue
			yes(Sekolah.sudah(s, d.id, u.id), "%s/%s tercatat" % [d.id, u.id])
			yes(Sekolah.dekat(s, d.id) > dekat or dekat >= 100.0, "%s/%s makin dekat" % [d.id, u.id])
			s.hour = minf(s.hour, 20.0)
			s.day += 1
	return true


## Van dapur berkeliling sungguhan: kotak makan tiba di sekolah sebelum bel.
func uji_van_mbg() -> bool:
	for jembatan in [false, true]:
		await _dunia(7.8, jembatan, 3)
		var s := w.sim.s
		w.player.pos = w.grid.unstuck(Vector2(-1043, 1880), Pemain.HALF)
		s.player_pos = w.player.pos
		var van: Mobil = w.traffic.per_id["mbg"]
		var berangkat := false
		for i in 2600:
			w.sim.s.hour += 0.1 / 40.0
			w._process(0.1)
			berangkat = berangkat or van.st == "jalan"
			if s.hour > 12.3:
				break
		yes(berangkat, "vannya berangkat")
		for t in Mbg.tujuan(s):
			var j := float(s.mbg.tiba.get(t, -1.0))
			yes(j > 8.0 and j <= Mbg.MAKAN - 0.2, "%s: kotaknya sampai pukul %.2f (jembatan %s)" % [t, j, jembatan])
		yes(w.dekor.isi.has("mbg:sd:0"), "kotak makan terlihat di SD")
		w.sim.s.hour = 12.8
		_maju(1.2, 0.1)
		yes(not w.dekor.isi.has("mbg:sd:0"), "sesudah makan dibereskan")
	return true


## Pemain yang mengantar: setiap perhentian tercatat.
func uji_antar_mbg() -> bool:
	for jembatan in [false, true]:
		await _dunia(7.2, jembatan, 3)
		var s := w.sim.s
		eq(Kerja.mulai(w.sim, "mbg_antar"), "", "mulai mengantar")
		eq(w.traffic.per_id["mbg"].st, "pinjam", "vannya dipakai pemain")
		s.hour = 7.6
		if not await _kerjakan(Kerja.def("mbg_antar"), true):
			Tugas.batal(w.sim)
			continue
		for t in Mbg.tujuan(s):
			yes(s.mbg.tiba.has(t), "%s: tercatat sampai (jembatan %s)" % [t, jembatan])
		yes(w.traffic.per_id["mbg"].st != "pinjam", "van kembali ke dapur")
	# ditinggalkan di tengah jalan
	await _dunia(7.2, true, 3)
	eq(Kerja.mulai(w.sim, "mbg_antar"), "", "mulai lagi")
	Tugas.batal(w.sim)
	w.sim.s.hour = 11.9
	eq(Mbg.jam_tiba(w.sim.s, "smp"), -1.0, "yang ditinggalkan belum sampai saat bel")
	return true


func uji_bedengan_dunia() -> bool:
	await _dunia(8.0, true)
	var s := w.sim.s
	var minta := []
	w.minta.connect(func(k: String, id: String): minta.append([k, id]))
	for b in Db.map.bedeng:
		var at := Vector2(b[1], b[2])
		var berdiri := Vector2.INF
		for q in [Vector2(0, 18), Vector2(0, -18), Vector2(-34, 0), Vector2(34, 0)]:
			if not w.grid.blocked(at + q, Pemain.HALF):
				berdiri = at + q
				break
		yes(berdiri != Vector2.INF, "%s: ada tempat berdiri" % b[0])
		var awal := Tempat.titik("rumah") if b[0].begins_with("rumah") else Tempat.titik("sd_gerbang")
		yes(not w.grid.path(awal, berdiri).is_empty(), "%s: terjangkau dari pintu" % b[0])
		s.bedeng.erase(b[0])
		w.player.pos = berdiri
		s.player_pos = berdiri
		w.player.face(at - berdiri, true)
		_maju(0.2)
		minta.clear()
		w.interact()
		_maju(0.3)
		eq(minta, [["bedeng", b[0]]], "%s: membuka pilihan tanam" % b[0])
		s.bag.add("benih_bayam", 1)
		eq(Bedeng.tanam(w.sim, b[0], "bayam"), "", "%s ditanami" % b[0])
		s.weather = "cerah"
		s.bedeng[b[0]].air = 0
		_maju(0.2)
		w.interact()
		_maju(2.5)
		eq(int(s.bedeng[b[0]].air), s.day, "%s: disiram lewat dunia" % b[0])
		s.bedeng[b[0]].umur = 9
		var n := s.bag.count(Bedeng.tanaman("bayam").hasil[0])
		_maju(0.2)
		w.interact()
		_maju(2.5)
		yes(s.bag.count(Bedeng.tanaman("bayam").hasil[0]) > n and not s.bedeng.has(b[0]), "%s: dipanen lewat dunia" % b[0])
	return true


func uji_mancing_dunia() -> bool:
	await _dunia(7.0, true)
	var s := w.sim.s
	var minta := []
	w.minta.connect(func(k: String, id: String): minta.append([k, id]))
	for id in Mancing.TEMPAT:
		var p := Mancing.titik(id)
		yes(not w.grid.blocked(p, Pemain.HALF), "%s: titik berdiri bebas" % id)
		var pintu := Tempat.titik(id)
		yes(not w.grid.path(pintu, p).is_empty() or pintu.distance_to(p) < 30.0, "%s: terjangkau" % id)
		var air := false
		for k in range(12, 60, 6):
			air = air or w.grid.is_water(p + Mancing.arah(id) * k)
		yes(air, "%s: airnya di depan" % id)
		s.stats["pancing"] = 1
		s.weather = "cerah"
		w.player.pos = p
		s.player_pos = p
		_maju(0.2)
		minta.clear()
		w.interact()
		_maju(2.6)
		eq(minta, [["kail", id]], "%s: melempar kail" % id)
	return true


## Seminggu berjalan tanpa pemain berbuat apa-apa: acara datang dan pergi, perlengkapannya tidak tertinggal.
func uji_seminggu() -> bool:
	await _dunia(5.0, true, 1)
	var s := w.sim.s
	w.player.pos = w.grid.unstuck(Vector2(-1203, 1900), Pemain.HALF)
	s.player_pos = w.player.pos
	var pernah := {}
	for i in 7 * 24 * 4:
		w.sim.advance(10.0, 99)
		s.energy = 100.0
		s.weather = "cerah"
		if i % 2 == 0:
			_maju(0.6)
		for id in Acara.kini(s):
			pernah[id] = true
		if s.hour < 1.0:
			eq(w.dekor.isi.keys().filter(func(k): return k.begins_with("acara:")).size(), 0, "malam hari %d: perlengkapan sudah dibereskan" % s.day)
	yes(pernah.size() >= 8, "seminggu penuh kegiatan: %s" % [pernah.keys()])
	return true


func uji_simpan() -> bool:
	await _dunia(6.0, true)
	var s := w.sim.s
	if await _ke_acara("gotong_royong", -1.0, 1.0):
		eq(Acara.ikut(w.sim, "gotong_royong"), "", "ikut")
		Tugas.tandai(w.sim, Tugas.sasaran(s)[0].i)
	s.bag.add("benih_bayam", 1)
	Bedeng.tanam(w.sim, "rumah0", "bayam")
	Mbg.hari(s)
	Sekolah.dekati(s, "smp", 33.0)
	Acara.putuskan(s, "lampu", "lampu")
	var b: GameState = SaveCodec.decode(SaveCodec.encode(s)).state
	eq(b.tugas.get("id", ""), "acara:gotong_royong", "tugas acara ikut tersimpan")
	eq(Tugas.sasaran(b).size(), Tugas.sasaran(s).size(), "sasarannya sama")
	eq(JSON.stringify(b.bedeng), JSON.stringify(SaveCodec.decode(SaveCodec.encode(b)).state.bedeng), "bedengan stabil")
	yes(b.bedeng.has("rumah0") and Bedeng.tahap(b, "rumah0") == 1, "bedengan tersimpan")
	eq(Sekolah.dekat(b, "smp"), 33.0, "kedekatan sekolah tersimpan")
	eq(Mbg.puas(b, "sd"), Mbg.puas(s, "sd"), "kepuasan tersimpan")
	eq(Acara.benda(b).filter(func(x): return x.gbr == "lampu").size(), 4, "lampu gang tersimpan")
	# simpanan lama tanpa kunci baru tetap bisa dibuka
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	for k in ["acara", "bedeng", "sekolah", "mbg", "agenda"]:
		d.erase(k)
	d.tugas = {}
	var c := Sim.new(SaveCodec.from_dict(d))
	c._new_day()
	yes(Bedeng.ada(c.s, "sd0") or c.s.weekday() != 0, "simpanan lama berjalan")
	return true


## Setiap persiapan pemain lewat misi benar-benar menambah orang, barang, atau hadiah, dan hanya untuk satu kali acara.
func uji_bekal() -> bool:
	await _dunia(6.0, true)
	var s := w.sim.s
	var cerita := {}
	for d in Db.cerita.isi:
		for k in d.langkah:
			for a in d.langkah[k].get("efek", {}).get("bekal", {}):
				cerita[a] = d.langkah[k].efek.bekal[a]
	yes(cerita.size() == 8, "delapan misi menyiapkan acara")
	for a in Db.acara:
		yes(cerita.has(a.id) == (a.has("bekal") and not a.get("digagas", false)), "%s: bekalnya dan misinya berpasangan" % a.id)
		if a.get("digagas", false):                              # gagasan warga disiapkan lewat Dunia.siapkan: tests/peristiwa.gd
			continue
		if not a.has("bekal"):
			continue
		var kunci: String = cerita[a.id]
		yes(a.bekal.has(kunci), "%s: bekal %s ada isinya" % [a.id, kunci])
		s.acara["bekal"] = {}
		var h := _hari_acara(s, a.id, s.day + 1)
		if h < 0:
			Acara.jadwalkan(s, a.id, s.day + 1)
			h = s.day + 1
		s.day = h
		s.hour = a.jam[0] + 1.0
		var biasa := Acara.peserta(s, a).size()
		var barang := Acara.benda(s).size()
		s.acara.bekal[a.id] = [kunci, s.day - 3]
		var b := Acara.tambahan(s, a.id)
		var p := Acara.peserta(s, a)
		var datang := 0
		for id in p:
			if a.peran[p[id][0]].has("bekal"):
				datang += 1
		var perlu := 0
		for e in a.peran:
			if e.get("bekal", "") == kunci:
				perlu += int(e.get("maks", e.siapa.size()))
		yes(datang == perlu, "%s: %d dari %d orang tambahannya datang" % [a.id, datang, perlu])
		yes(p.size() >= biasa, "%s: tidak ada yang hilang, %d dari %d" % [a.id, p.size(), biasa])
		yes(Acara.benda(s).size() == barang + b.get("benda", []).size(), a.id + ": barang tambahannya terpasang")
		yes(perlu > 0 or not b.get("benda", []).is_empty(), a.id + ": tambahannya kelihatan di dunia")
		yes(b.teks in Acara.hari(s), a.id + ": kabar pagi menyebutnya")
		# akibatnya sesudah acara, ada atau tidak ada pemain
		var amal := int(s.lapor.get("amal", 0))
		var bank := s.bank.size()
		s.acara.usai = []
		s.hour = a.jam[1] + 0.2
		s.weather = "cerah"
		Acara.jam(w.sim)
		if b.get("dampak", {}).has("amal"):
			yes(int(s.lapor.amal) >= amal + int(a.dampak.amal) + int(b.dampak.amal), a.id + ": donasinya bertambah")
		if b.get("dampak", {}).has("sempadan"):
			var ruang: int = Db.map.sempadan.size() - Acara.SEMPADAN_MISI + int(s.stat("sempadan"))      # sisanya untuk misi pemain
			yes(s.bank.size() == mini(bank + int(a.dampak.sempadan) + int(b.dampak.sempadan), maxi(bank, ruang)) and s.bank.size() > bank + int(a.dampak.sempadan), a.id + ": sempadannya lebih rapat")
		for k in b.get("dampak", {}).get("sementara", {}):
			yes(Cerita.pengali(s, k) < 1.0, "%s: %s terasa sesudahnya" % [a.id, k])
		s.day += 1
		yes(Cerita.bekal(s, a.id) == "", a.id + ": bekalnya hanya untuk satu kali")
	# harga jajan dan hadiah lomba
	s.acara["bekal"] = {"bazar": ["lampu", s.day], "festival_panen": ["hadiah", s.day]}
	yes(Acara.harga_jajan(s, "bazar", 1) < int(Acara.def("bazar").jajan[1][1]), "jajanan bazar lebih murah")
	yes(Acara.lomba(s, "festival_panen").hadiah[0].uang > Acara.def("festival_panen").lomba.hadiah[0].uang, "hadiah lomba bertambah")
	s.acara["bekal"] = {}
	yes(Acara.harga_jajan(s, "bazar", 1) == int(Acara.def("bazar").jajan[1][1]), "tanpa bekal harganya biasa")
	return true


## Orang dan barang tambahan berdiri di tempat yang lapang dan tidak saling menimpa.
func uji_bekal_dunia() -> bool:
	await _dunia(6.0, true)
	var s := w.sim.s
	for a in Db.acara:
		if not a.has("bekal"):
			continue
		s.acara["bekal"] = {a.id: [a.bekal.keys()[0], s.day]}
		var h := _hari_acara(s, a.id, s.day)
		s.acara.bekal[a.id][1] = h
		if not await _ke_acara(a.id):
			yes(false, a.id + ": tidak berlangsung pada harinya")
			continue
		var p := Acara.peserta(s, a)
		var letak := []
		var tiba := 0
		var perlu := 0
		for id in p:
			var peran: Dictionary = a.peran[p[id][0]]
			if peran.has("jam") and (s.hour < peran.jam[0] or s.hour >= peran.jam[1]) or peran.has("at"):
				continue
			var n: Warga = w.penduduk.per_id.get(id)
			var q: Vector2 = Acara.letak("acara:%s:%d:%d" % [a.id, p[id][0], p[id][1]])[0]
			if peran.has("bekal"):
				perlu += 1
				if n != null and n.mode == "hadir" and n.pos.distance_to(q) <= (120.0 if peran.get("keg", "") == "lari" else 34.0):
					tiba += 1
				elif OS.has_environment("RINCI"):
					print("      %s: %s di %s, seharusnya %s, mode %s" % [a.id, id, n.pos.round() if n != null else "?", q, n.mode if n != null else "?"])
			if n == null or n.mode != "hadir" or peran.get("keg", "") == "lari" or n.pos.distance_to(q) > 34.0:
				continue
			for l in letak:
				yes(l[0].distance_to(n.pos) > 9.0, "%s: %s dan %s tidak bertumpuk di %s" % [a.id, id, l[1], n.pos.round()])
			letak.append([n.pos, id])
			yes(not w.grid.blocked(n.pos, Vector2(4, 3)) or peran.has("tinggi"), "%s: %s tidak berdiri di dalam benda" % [a.id, id])
		yes(tiba >= perlu * 0.85, "%s: %d dari %d orang tambahan sudah di tempatnya" % [a.id, tiba, perlu])
	return true


## Jalan di sisi alun-alun benar-benar kosong selama senam, lalu dibuka lagi. Tanpa bekalnya kendaraan lewat seperti biasa.
func uji_jalan_bebas() -> bool:
	await _dunia(5.2, true)
	get_window().size = Vector2i(1280, 720)
	await get_tree().process_frame
	var s := w.sim.s
	var j := w.traffic.jalan
	var tengah := Vector2(7232, 2848)
	for bebas in [false, true]:
		s.day = _hari_acara(s, "senam_kota", s.day + 1)
		s.acara["bekal"] = {"senam_kota": ["bebas", s.day]} if bebas else {}
		s.weather = "cerah"
		s.hour = 5.2
		w.player.pos = w.grid.unstuck(Vector2(7230, 2925), Pemain.HALF)
		s.player_pos = w.player.pos
		w.atur_ulang()
		yes(not j.dekat(tengah, true, 60.0).is_empty(), "sebelum senam jalannya dibuka")
		var lewat := {}
		var lari := 0
		var jauh := 0.0
		var detik := 0.0
		var tutup := false
		var lalu := {}
		while s.hour < 7.6:
			w.sim.advance(0.1)
			w._process(0.1)
			if s.hour > 5.6 and s.hour < 7.2:
				tutup = tutup or j.dekat(tengah, true, 60.0).is_empty()
			if s.hour > 6.0 and s.hour < 7.2:
				for m in w.traffic.cars:
					if m.st in ["jalan", "singgah"] and absf(m.pos.y - 2848.0) < 50.0 and m.pos.x > 6960.0 and m.pos.x < 7500.0:
						lewat[m.id] = "%s di %s" % [m.st, m.pos.round()]
				for id in ["mas_anton", "bang_miko", "bang_jek", "koh_acin", "dimas_k"]:
					var q: Vector2 = w.penduduk.per_id[id].pos
					if absf(q.y - 2848.0) < 45.0:
						lari += 1
						detik += World.LANGKAH
						jauh += q.distance_to(lalu.get(id, q))
					lalu[id] = q
		yes(tutup == bebas, "jalannya ditutup hanya kalau disiapkan")
		yes(lewat.is_empty() == bebas, "kendaraan yang melintas saat bebas %s: %s" % [bebas, lewat])
		yes(lari > 1000 or not bebas, "warga berlari di tengah jalan, %d" % lari)
		yes(jauh > detik * 60.0 or not bebas, "mereka sungguh berlari, rata-rata %d px per detik" % int(jauh / maxf(1.0, detik)))
		if bebas and OS.has_environment("RINCI"): print("      pelari: %d px per detik selama %d detik" % [jauh / detik, detik])
		yes(not j.dekat(tengah, true, 60.0).is_empty(), "sesudah senam jalannya dibuka lagi")
	yes(not j.potongan(Vector2(6784, 2600), Vector2(7680, 2848), true).is_empty(), "kendaraan bisa memutar")
	return true
