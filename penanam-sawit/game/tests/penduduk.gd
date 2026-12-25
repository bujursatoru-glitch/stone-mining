extends DasarUji
## Uji penduduk: jadwal, perjalanan sehari penuh, obrolan tanpa pemain, kabar, hubungan, dan dagangan.
## godot --headless --path . res://tests/penduduk.tscn

const MALAM := ["polisi_malam", "rs_malam", "ronda", "minyak_malam", "jaga_suar"]      ## yang memang bekerja malam


func dunia(sim: Sim, lihat := Vector2(544, 1440)) -> World:
	Game.sim = sim
	Game.paused = false
	var w := World.new()
	add_child(w)
	w.setup(sim)
	w.set_process(false)
	w.player.pos = w.grid.unstuck(lihat, w.player.half)
	w.view = Rect2(w.player.pos - Vector2(320, 200), Vector2(640, 360))
	return w


func tutup(w: World) -> void:
	w.free()
	Game.sim = null


## Jalankan dunia `detik` tanpa menunggu waktu sebenarnya.
func jalankan(w: World, detik: float, langkah := 0.1, tiap := Callable()) -> void:
	var t := 0.0
	while t < detik:
		w.sim.advance(langkah)
		w.penduduk.tick(langkah, w.view, true)
		w.penduduk.balon._process(langkah)
		t += langkah
		if tiap.is_valid():
			tiap.call(t)


# ---------------------------------------------------------------- jadwal
func uji_jadwal_sah() -> bool:
	var ids := {}
	for d in Db.npcs + Db.folk.orang:
		yes(not ids.has(d.id), "id warga tunggal: " + d.id)
		ids[d.id] = true
		var tokoh := Db.has_def("npc", d.id)
		var p: Dictionary = d if tokoh or not d.has("peran") else Db.folk.profil[d.peran]
		var spr: String = d.id if tokoh else d.sprite
		if not Art.has("%s/diam/d/0" % spr): yes(false, "%s punya gambar %s" % [d.id, spr])
		if not Art.has("potret/%s/biasa" % spr): yes(false, "%s punya potret %s" % [d.id, spr])
		if not tokoh: yes(d.ujar.size() + Db.folk.ujar.get(NpcLogic.gaya(d), []).size() >= 3 and NpcLogic.sebutan(d) != "", d.id + " punya kalimat dan sebutan")
		for k in ["jadwal", "jadwal_libur", "jadwal_jembatan"]:
			for e in p.get(k, []):
				var at: String = e[1]
				if at in ["rumah", "@rumah"] or at.begins_with("@"):
					continue
				if at.get_slice(":", 0) in ["patroli", "keliling"]:
					for r in Db.folk.patroli[at.get_slice(":", 1)]:
						if Tempat.titik(r) == Vector2.INF: yes(false, "%s: titik rute %s" % [d.id, r])
				elif at != "peron_desa" and not at.begins_with("kendara:") and Penduduk.titik(at) == Vector2.INF:
					yes(false, "%s: tempat %s ada" % [d.id, at])
	for id in Db.folk.rumah: yes(ids.has(id), "rumah untuk " + id)
	for k in Db.talks.awal: yes(ids.has(k.get_slice("|", 0)) and ids.has(k.get_slice("|", 1)), "hubungan awal " + k)
	yes(ids.size() >= 160, "jumlah warga %d" % ids.size())
	for id in ["vina", "tio", "afan", "reza", "ariski", "bian", "riski", "geral"]:
		var d := Db.get_def("npc", id)
		yes(d.dialog.size() >= 8 and d.jadwal.size() >= 5 and Db.folk.rumah.has(id), id + " lengkap")
		yes(d.dialog.filter(func(x): return not x.has("jika")).size() >= 2, id + " punya kalimat harian")
	return true


## Setiap tempat dalam jadwal bisa didatangi dari rumah orang itu setelah jembatan dibuka.
func uji_semua_bisa_berangkat() -> bool:
	var sim := game()
	sim.s.flags["jembatan"] = true
	var w := dunia(sim)
	var p := w.penduduk
	for n in p.semua:
		var asal := Penduduk.titik("pulang:" + n.rumah)
		var tempat := {}
		var prof: Dictionary = n.def if n.tokoh or not n.def.has("peran") else Db.folk.profil[n.def.peran]
		for k in ["jadwal", "jadwal_libur", "jadwal_jembatan"]:
			for e in prof.get(k, []):
				if e[1] not in ["rumah", "@rumah"] and not e[1].begins_with("kendara:") and not e[1].begins_with("patroli:") and not e[1].begins_with("keliling:"):
					tempat[e[1]] = true
		for at in tempat:
			var q := w.grid.unstuck(Penduduk.titik(at), Warga.BADAN)
			if not p.tersambung(asal, q): yes(false, "%s dari %s bisa ke %s" % [n.id, n.rumah, at])
			else: ok += 1
	tutup(w)
	return true


# ---------------------------------------------------------------- sehari penuh
## Seharian berjalan: semua orang sampai di tempatnya, tidak ada yang macet, dan malamnya semua pulang.
func _sehari(jembatan: bool, hari: int) -> void:
	var sim := game()
	sim.s.flags["jembatan"] = jembatan
	sim.s.day = hari
	sim.s.hour = 4.8
	sim.s.weather = "cerah"
	sim.s.weather_next = "cerah"
	var w := dunia(sim)
	var p := w.penduduk
	var diam := {}                      # id -> [posisi, detik]
	var macet := {}
	var telat := {}
	var cek := func(t: float) -> void:
		sim.s.weather = "cerah"
		if fposmod(t, 4.0) > 0.1:
			return
		for n in p.semua:
			if n.inside or n.naik or n.path.is_empty():
				diam.erase(n.id)
				continue
			if diam.has(n.id) and diam[n.id][0].distance_to(n.pos) < 2.0:
				if t - diam[n.id][1] > 20.0 and not n.cakap and n.talking <= 0.0: macet[n.id] = n.place
			else:
				diam[n.id] = [n.pos, t]
			telat[n.id] = telat.get(n.id, 0.0) + 4.0
	jalankan(w, 960.0 * (22.9 - 4.8) / 24.0, 0.1, cek)
	yes(macet.is_empty(), "hari %d jembatan %s: tidak ada yang macet %s" % [hari, jembatan, macet])
	var luar := p.semua.filter(func(n): return not n.inside and not n.naik and not n.def.get("peran", "") in MALAM).map(func(n): return "%s di %s" % [n.id, n.place])
	yes(luar.size() == 0, "hari %d jembatan %s: malamnya semua di rumah, masih di luar %s" % [hari, jembatan, luar])
	var lama := telat.keys().filter(func(id): return telat[id] > 400.0 and not NpcLogic.jadwal(sim.s, Db.orang(id), Db.has_def("npc", id)).any(func(e): return e[1].begins_with("patroli:") or e[1].begins_with("keliling:")))
	yes(lama.size() < 8, "hari %d jembatan %s: tidak terlalu lama di jalan %s" % [hari, jembatan, lama.map(func(id): return "%s %d" % [id, telat[id]])])
	tutup(w)


func uji_sehari_sebelum_jembatan() -> bool:
	_sehari(false, 2)
	return true


func uji_sehari_sesudah_jembatan() -> bool:
	_sehari(true, 3)
	return true


## Sesudah tidur, yang jadwalnya di luar harus benar-benar terlihat di luar.
func uji_bangun_tidur() -> bool:
	var sim := Sim.new_game("Uji", "Kebun Uji", 5)
	var w := dunia(sim)
	for h in [6.0, 6.9, 7.3, 9.6, 16.2, 18.9]:
		sim.s.hour = 23.0
		w.penduduk.atur_ulang()
		yes(w.penduduk.semua.filter(func(n): return n.inside).size() > 100, "tengah malam hampir semua orang di rumah")
		sim.s.day += 1
		sim.s.hour = h
		w.penduduk.atur_ulang()
		var salah := []
		for n in w.penduduk.semua:
			if n.inside != (n.place.begins_with("dalam:") or n.place.begins_with("pulang:")):
				salah.append(n.def.id)
		eq(salah, [], "pukul %s: yang jadwalnya di luar tidak boleh tertinggal di dalam" % h)
	tutup(w)
	return true


func uji_hari_libur() -> bool:
	_sehari(true, 6)
	_sehari(true, 7)
	return true


# ---------------------------------------------------------------- obrolan dan kabar
## Tanpa pemain berbuat apa pun, orang di pasar, sekolah, sawah, dan kota mengobrol.
func uji_obrolan_sendiri() -> bool:
	seed(int(OS.get_environment("BENIH")) if OS.has_environment("BENIH") else 5)
	for e in [["pasar_baru", 7.5, 2], ["sd_gerbang", 6.4, 2], ["saung", 10.0, 2], ["taman", 16.4, 3], ["terminal", 9.0, 3], ["kampung_nelayan", 16.0, 3], ["kebun_riski", 9.0, 2]]:
		var sim := game()
		sim.s.flags["jembatan"] = true
		sim.s.day = e[2]
		sim.s.hour = e[1]
		sim.s.weather = "cerah"
		var w := dunia(sim, Tempat.titik(e[0]))
		w.player.visible = false
		var p := w.penduduk
		var hitung := {"cakap": 0, "ucap": 0, "orang": 0}
		var lama := {}
		jalankan(w, 110.0, 0.05, func(_t):
			hitung.orang = maxi(hitung.orang, p.tampak.size())
			for c in p.obrolan.jalan:
				if not lama.has(c): lama[c] = true
			hitung.ucap = maxi(hitung.ucap, p.balon._balon.size()))
		hitung.cakap = lama.size()
		yes(hitung.orang >= 3, "%s: ada %d orang" % [e[0], hitung.orang])
		yes(hitung.cakap >= 2 and hitung.ucap >= 1, "%s: %d obrolan, %d balon" % [e[0], hitung.cakap, hitung.ucap])
		yes(p.semua.filter(func(n): return n.cakap).size() <= 4, e[0] + ": obrolan berakhir dengan rapi")
		tutup(w)
	return true


## Petugas mendatangi yang menunggu satu per satu, dan petani datang membawa hasil sawahnya.
func uji_melayani() -> bool:
	seed(3)
	for e in [["puskesmas", 7.6, 2, "periksa", ["afan", "ners_dian", "bidan_ros"], 4], ["rumah_sakit", 7.7, 3, "periksa", ["afan", "ners_lia", "ners_yoga"], 2], ["kopdes", 8.3, 0, "catat", ["mbak_sri", "bang_hadi"], 3]]:
		var sim := game()
		sim.s.flags["jembatan"] = true
		sim.s.day = 14 + e[2] + 1
		eq(sim.s.weekday(), e[2], "hari yang diuji")
		sim.s.hour = e[1]
		sim.s.weather = "cerah"
		var w := dunia(sim, Tempat.titik(e[0]) + Vector2(0, 60))
		w.player.visible = false
		var p := w.penduduk
		var dilayani := {}
		var petugas := {}
		var naskah := {}
		jalankan(w, 95.0, 0.05, func(_t):
			sim.s.weather = "cerah"
			for n in p.semua:
				if n.mode == "layan" and n.tamu != null and n.pos.distance_to(n.tamu.pos) < 34.0:
					dilayani[n.tamu.id] = true
					petugas[n.id] = true
				if n.mode == "layan" and n.anim == n.bisa(e[3]) and n._usai != null: petugas[n.id + ":gerak"] = true
			for c in p.obrolan.jalan: naskah[[c.a.gaya, c.b.gaya]] = true)
		yes(dilayani.size() >= e[5], "%s: %d orang dilayani %s" % [e[0], dilayani.size(), dilayani.keys()])
		yes(petugas.keys().any(func(k): return k.ends_with(":gerak")), "%s: petugasnya bekerja %s" % [e[0], petugas.keys()])
		if e[0] != "kopdes": yes(petugas.has("afan"), "%s: Afan ikut memeriksa" % e[0])
		yes(naskah.keys().any(func(k): return ("medis" in k or "kopdes" in k) and k[0] != k[1]), "%s: petugas berbicara dengan yang dilayani %s" % [e[0], naskah.keys()])
		if OS.has_environment("RINCI"): print("      %s: dilayani %s, petugas %s, obrolan %s" % [e[0], dilayani.keys(), petugas.keys(), naskah.keys()])
		tutup(w)
	return true


func uji_petani_berjualan() -> bool:
	seed(4)
	var sim := game()
	sim.s.day = 15
	sim.s.hour = 7.8
	var w := dunia(sim, Tempat.titik("los_desa") + Vector2(0, 40))
	w.player.visible = false
	var p := w.penduduk
	var petani := p.semua.filter(func(n): return n.def.get("peran", "") == "petani_sawah")
	var bawa := {}
	var gelar := {}
	var tawar := {}
	jalankan(w, 100.0, 0.05, func(_t):
		sim.s.weather = "cerah"
		w._t += 0.05
		w.traffic.tick(0.05, w.view)
		for n in petani:
			if n.place == "los_desa" and not n.path.is_empty() and n._membawa: bawa[n.id] = true
			if n.place == "los_desa" and n.path.is_empty() and n._peti != null and n._peti.visible: gelar[n.id] = true
		for c in p.obrolan.jalan:
			for n in [c.a, c.b]:
				if n in petani and n.place == "los_desa": tawar[c.a.gaya + "-" + c.b.gaya] = true)
	eq(bawa.size(), 3, "tiga petani berjalan membawa hasil sawahnya")
	eq(gelar.size(), 3, "dagangannya digelar di los")
	yes(not tawar.is_empty(), "mereka menawarkannya: %s" % [tawar.keys()])
	jalankan(w, 40.0, 0.1, func(_t):
		w._t += 0.1
		w.traffic.tick(0.1, w.view))
	yes(petani.all(func(n): return n.place != "los_desa" and not n._peti.visible), "sesudah itu kembali ke saung tanpa peti")
	tutup(w)
	return true


func uji_naskah_lengkap() -> bool:
	var isi := {"a": "A", "b": "B", "pa": "Bu A", "pb": "Pak B", "pemain": "P", "gosip": "G"}
	for c in Db.talks.cakap:
		yes(c.baris.size() >= 2 and c.baris.size() <= 6, "panjang naskah " + c.id)
		for l in c.baris:
			var t: String = (l[1] as String).format(isi)
			if t.contains("{") or t.length() > 110: yes(false, "naskah %s: %s" % [c.id, t])
		if c.has("jika"): NpcLogic.matches(game().s, c.jika, "vina")
	return true


## Setiap akhir cerita dibicarakan warga: naskahnya punya pemeran, muncul saat ceritanya baru usai, dan diam sebelum itu.
func uji_obrolan_kisah() -> bool:
	var w := dunia(game())
	var p := w.penduduk
	var s := w.sim.s
	s.hour = 9.0
	var dibahas := {}
	for c in Db.talks.cakap.filter(func(x): return x.get("jika", {}).has("usai")):
		var usai: Array = c.jika.usai
		for kode in usai.slice(1):
			yes(not Cerita.penutup(usai[0], kode).is_empty(), "%s: akhir %s ada" % [c.id, kode])
			dibahas[usai[0] + "." + kode] = true
		var sisi := [[], []]
		for n in p.semua:
			for i in 2:
				if Obrolan._tanda(n).any(func(t): return t in (c.a if i == 0 else c.b)) and not n.id in c.get("bukan", []): sisi[i].append(n)
		sisi[1] = sisi[1].filter(func(n): return n != sisi[0][0]) if not sisi[0].is_empty() else []
		if sisi[0].is_empty() or sisi[1].is_empty():
			yes(false, c.id + ": tidak ada pemerannya")
			continue
		s.cerita = {usai[0]: {"st": "selesai", "l": "", "akhir": usai[1], "hari": s.day, "kali": 1, "pilih": [], "jejak": [], "v": {}}}
		s.akrab[Sosial.kunci(sisi[0][0].id, sisi[1][0].id)] = -60.0 if (c.id as String).begins_with("ms") else 40.0
		if c.jika.has("acara_dekat"):
			while not Acara.dekat(s, c.jika.acara_dekat[0], 0, 5): s.day += 1
			s.cerita[usai[0]].hari = s.day
		if c.jika.has("pekan"):
			while s.weekday() != int(c.jika.pekan[0]): s.day += 1
			s.cerita[usai[0]].hari = s.day
		p.obrolan._naskah.clear()
		var kena := false
		for i in 900:
			var x: Dictionary = p.obrolan.pilih(s, sisi[0][0], sisi[1][0])
			if not x.is_empty() and x.naskah.id == c.id:
				kena = true
				break
		yes(kena, "%s: dibicarakan %s dan %s" % [c.id, sisi[0][0].id, sisi[1][0].id])
		s.cerita = {}
		for i in 60:
			var x: Dictionary = p.obrolan.pilih(s, sisi[0][0], sisi[1][0])
			if not x.is_empty() and x.naskah.get("jika", {}).has("usai"): yes(false, c.id + ": dibicarakan sebelum terjadi")
	for d in Db.cerita.isi:
		if d.jenis in ["harian"]: continue
		for l in d.langkah.values():
			if l.k == "akhir": yes(dibahas.has(d.id + "." + l.kode), "%s.%s dibicarakan warga" % [d.id, l.kode])
	tutup(w)
	return true


func uji_kabar_menyebar() -> bool:
	var sim := game()
	var s := sim.s
	Sosial.tentang_pemain(s, "panen", ["$mut:golden"], "bu_lilis")
	eq(s.gosip.size(), 1, "kabar tercatat")
	yes(Sosial.teks(s, s.gosip[0]).contains(s.player_name), "kabar menyebut nama pemain")
	for i in 40:
		s.hour = 6.0 + i % 15
		if i % 15 == 0: s.day += 1
		Sosial.jam(s)
	var g: Dictionary = s.gosip.filter(func(x): return x.k == "panen")[0]
	yes(g.t.size() >= 4, "kabar sampai ke %d orang" % g.t.size())
	yes(s.akrab.size() > 60, "pergaulan mengubah %d hubungan" % s.akrab.size())
	Sosial.dengar(g, "vina")
	yes(int(g.n) >= 1 or g.t[0] == "vina", "lewat Vina ceritanya bertambah")
	yes(Sosial.akrab(s, "bian", "riski") < 0.0, "Bian dan Riski masih bersaing")
	yes(Sosial.akrab(s, "ariski", "geral") > 60.0, "Ariski dan Geral bersahabat")
	s.day += Sosial.UMUR + 1
	Sosial.hari(s)
	eq(s.gosip.size(), 0, "kabar lama basi")
	return true


# ---------------------------------------------------------------- hubungan dengan pemain
func uji_hubungan() -> bool:
	var sim := game()
	var s := sim.s
	yes(not Hubungan.kenal(s, "bu_lilis"), "belum kenal")
	yes(sim.sapa("bu_lilis"), "sapaan pertama")
	yes(not sim.sapa("bu_lilis"), "sapaan kedua hari yang sama tidak dihitung")
	yes(Hubungan.kenal(s, "bu_lilis") and Hubungan.teman(s, "bu_lilis") > 0.0, "sudah kenal")
	s.bag.add("bumbu", 1)
	var r := sim.gift("bu_lilis", "bumbu")
	yes(r.ok and r.suka, "hadiah kesukaan ibu-ibu")
	eq(Hubungan.riwayat(s, "bu_lilis").size(), 2, "riwayat: kenal dan hadiah")
	yes(Hubungan.riwayat(s, "bu_lilis")[0][1].contains(Db.items.bumbu.nama), "riwayat menyebut barangnya")
	s.gosip = [{"k": "panen", "a": ["@pemain", "$mut:golden"], "h": 1, "n": 2, "t": ["bu_lilis"]}]
	var d: Dictionary = SaveCodec.decode(SaveCodec.encode(s)).state.to_dict()
	eq(JSON.stringify(d.riwayat), JSON.stringify(JSON.parse_string(JSON.stringify(s.to_dict().riwayat))), "riwayat tersimpan")
	eq(d.gosip.size(), 1, "kabar tersimpan")
	yes(absf(float(d.percaya.get("bu_lilis", 0.0)) - Hubungan.percaya(s, "bu_lilis")) < 0.01, "kepercayaan tersimpan")
	return true


## Tokoh tidak membuka percakapan dengan kalimat sama tiap hari, dan kalimatnya mengikuti tempat, jam, serta keadaan.
func uji_kalimat_tokoh() -> bool:
	var sim := game(3)
	var s := sim.s
	s.flags["jembatan"] = true
	for d in Db.npcs:
		var di_mana := {}
		for k in ["jadwal", "jadwal_jembatan"]:
			for e in d.get(k, []):
				if not (e[1] as String).begins_with("dalam:"): di_mana[NpcLogic.di(d, "@" + NpcLogic._depan(Db.folk.rumah[d.id]) if e[1] == "@rumah" else e[1])] = true
		for x in d.dialog:
			for t in x.get("jika", {}).get("di", []): yes(di_mana.has(t), "%s memang pernah berada di %s" % [d.id, t])
		yes(d.dialog.filter(func(x): return x.has("jika") and x.jika.has("di")).size() >= 2, d.id + ": punya kalimat menurut tempat")
		yes(d.dialog.any(func(x): return x.has("jika") and x.jika.has("jam") or d.id in ["pak_rahmat", "bu_maya"]), d.id + ": punya kalimat menurut jam")
		# dua pekan bertemu tiga kali sehari: kalimat yang sama paling cepat terdengar lagi sesudah beberapa kalimat lain
		s.relations[d.id] = 72.0
		var urut: Array[String] = []
		for hari in 14:
			s.day = 20 + hari
			for jam in [8.0, 12.5, 17.0]:
				s.hour = jam
				urut.append(sim.talk(d.id).teks)
		var jarak := 99
		var akhir := {}
		for i in urut.size():
			if akhir.has(urut[i]): jarak = mini(jarak, i - int(akhir[urut[i]]))
			akhir[urut[i]] = i
		yes(jarak >= 4, "%s: kalimat berulang paling cepat sesudah %d percakapan" % [d.id, jarak])
		yes(akhir.size() >= 8, "%s: %d kalimat berbeda dalam dua pekan" % [d.id, akhir.size()])
	# tempat yang disebutkan penonton lebih dipercaya daripada jadwalnya
	s.dengar.clear()
	var vina := Db.get_def("npc", "vina")
	var di := func(t: String) -> Array: return NpcLogic.urutan(s, vina, t).map(func(x): return x[1])
	var pasar: Array = di.call("pasar_baru")
	var masjid: Array = di.call("masjid")
	eq([pasar.filter(func(t): return not t in masjid).size(), masjid.filter(func(t): return not t in pasar).size()], [1, 1], "pasar dan masjid masing-masing punya satu kalimat sendiri")
	eq(di.call("jalan").filter(func(t): return t in pasar and not t in masjid), [], "di jalan tidak membicarakan pasar")
	# yang genting dibicarakan lebih dulu walaupun kalimat lain belum pernah terdengar
	s.sakit = {"id": "flu", "sisa": 2}
	eq(NpcLogic.line(s, Db.get_def("npc", "afan"), 0), Db.get_def("npc", "afan").dialog[0].teks, "Afan melihat pemain sakit")
	s.sakit = {}
	# ingatannya pendek, ikut tersimpan, dan tidak rusak oleh JSON
	yes(s.dengar.values().all(func(l): return l.size() <= NpcLogic.INGATAN), "ingatan dibatasi")
	sim.talk("vina")
	var balik: GameState = SaveCodec.decode(SaveCodec.encode(s)).state
	eq(balik.dengar, s.dengar, "ingatan percakapan tersimpan")
	eq(NpcLogic.line(balik, vina, 0), NpcLogic.line(s, vina, 0), "kalimat berikutnya sama sesudah dimuat")
	return true


## Pembuka warga menurut tempat: kalimatnya ada untuk tempat yang ramai, anak tidak memakai kalimat orang dewasa,
## remaja tidak menyebut dirinya "saya", dan dua orang berturut-turut tidak mengucapkan hal yang sama.
func uji_pembuka_menurut_tempat() -> bool:
	var sim := game(3)
	var s := sim.s
	s.flags["jembatan"] = true
	s.day = 16
	s.weather = "cerah"
	var w := dunia(sim)
	for t in Db.talks.sapaan_di:
		for g in Db.talks.sapaan_di[t]: yes(g in ["", "anak"] or Db.folk.ujar.has(g) and not g in NpcLogic.ANAK, "%s: golongan %s dikenal" % [t, g])
	var punya := 0
	var berdiri := 0
	var tempat := {}
	for jam in [7.6, 9.8, 12.2, 16.2]:
		s.hour = jam
		w.penduduk.atur_ulang()
		for n in w.penduduk.semua:
			if n.inside or n.tokoh or not n.path.is_empty() or n.mode == "hadir": continue
			berdiri += 1
			var l := Obrolan.setempat(n)
			if l.is_empty(): continue
			punya += 1
			tempat[NpcLogic.di(n.def, n.place)] = true
			var lain: Dictionary = Db.talks.sapaan_di[NpcLogic.di(n.def, n.place)]
			if n.anak(): yes(l == lain.get("anak", []), n.id + ": anak memakai kalimat anak")
			else: yes(l != lain.get("anak", [""]), n.id + ": dewasa tidak memakai kalimat anak")
	yes(punya > berdiri * 0.6, "%d dari %d warga yang berdiri punya kalimat menurut tempatnya (%d tempat)" % [punya, berdiri, tempat.size()])
	yes(tempat.size() >= 22, "%d tempat berbeda" % tempat.size())
	# kalimatnya berganti-ganti
	var n: Warga = w.penduduk.per_id["dimas_k"]
	eq(n.gaya, "remaja", "remaja")
	var lalu := ""
	for i in 60:
		var t := Obrolan.pembuka(s, n)
		yes(t != lalu, "pembuka tidak berulang: " + t)
		yes(not "saya" in t.to_lower(), "remaja menyebut dirinya aku: " + t)
		lalu = t
	tutup(w)
	return true


func uji_migrasi_v4() -> bool:
	var s := game().s
	s.relations = {"pak_tani": 60.0, "mak_ijah": 10.0}
	var d := s.to_dict()
	d.v = 4
	for k in ["percaya", "riwayat", "akrab", "gosip", "cerita", "kejadian", "agenda", "kerja", "kopdes", "lapor", "laku"]: d.erase(k)
	var body := JSON.stringify(d, "", true, true)
	var r := SaveCodec.decode(JSON.stringify({"game": "aku-sang-penanam-sawit", "v": 4, "sum": body.sha256_text(), "body": body}))
	yes(r.ok and r.migrasi, "simpanan versi 4 dibaca")
	near_eq(Hubungan.percaya(r.state, "pak_tani"), 44.0, "kepercayaan awal dari pertemanan lama")
	near_eq(Hubungan.teman(r.state, "pak_tani"), 60.0, "pertemanan lama utuh")
	eq(r.state.money, s.money, "uang utuh")
	return true


## Simpanan sungguhan dari versi sebelum warga punya hubungan, kepercayaan, dan kabar.
func uji_simpanan_v4() -> bool:
	var teks := FileAccess.get_file_as_string("res://tests/bahan/simpanan_v4.json")
	var lama: Dictionary = JSON.parse_string(JSON.parse_string(teks).body)
	eq(int(lama.v), 4, "bahan uji memang versi 4")
	var r := SaveCodec.decode(teks)
	yes(r.ok and r.migrasi, "terbuka dan ditandai pindah versi: " + r.pesan)
	var s: GameState = r.state
	for f in ["money", "day", "level", "xp", "karier", "tabungan"]: eq(int(s.get(f)), int(lama[f]), f)
	for f in ["palms", "vehicles", "quests", "relations", "facilities", "dex"]: eq(s.get(f).size(), lama[f].size(), "jumlah " + f)
	for id in lama.relations: near_eq(Hubungan.teman(s, id), float(lama.relations[id]), "pertemanan " + id)
	var sim := Sim.new(s)
	var w := dunia(sim)
	yes(w.penduduk.semua.size() >= 160, "dunia dari simpanan lama berisi semua warga")
	tutup(w)
	for i in 3: sim.sleep()
	yes(s.day >= int(lama.day) + 2, "permainan berlanjut sampai hari %d" % s.day)
	return true


func uji_dagangan() -> bool:
	var sim := game()
	var s := sim.s
	s.money = 5_000_000
	for id in Db.vendors:
		yes(not Db.orang(id).is_empty(), "pedagang " + id)
		var l := Dagang.isi(s, id)
		yes(l.size() >= 1, id + " punya dagangan")
		for b in l: yes(b.harga > 0 and b.sisa > 0 and Art.has("ikon/" + b.ikon), "%s: %s" % [id, b.nama])
	s.energy = 20.0
	var uang := s.money
	var h: int = Dagang.isi(s, "mang_ujang")[0].harga
	eq(Dagang.beli(sim, "mang_ujang", 0), "", "beli bakso")
	eq(s.money, uang - h, "uang berkurang sebesar harganya")
	yes(s.energy > 50.0, "energi bertambah")
	var n: int = Dagang.isi(s, "bu_hamsiah")[0].sisa
	for i in n: Dagang.beli(sim, "bu_hamsiah", 0)
	yes(Dagang.beli(sim, "bu_hamsiah", 0) != "", "habis untuk hari ini")
	eq(int(s.bag.count("ikan")), n, "semua ikan masuk tas")
	s.day += 1
	eq(int(Dagang.isi(s, "bu_hamsiah")[0].sisa), n, "besok ada lagi")
	return true


# ---------------------------------------------------------------- berbicara lewat dunia
func uji_sapa_semua() -> bool:
	var sim := game()
	sim.s.flags["jembatan"] = true
	var w := dunia(sim)
	var ui := Antarmuka.new()
	add_child(ui)
	ui.attach(w)
	for n in w.penduduk.semua:
		if n.tokoh:
			continue
		var c := Sapaan.new(ui, n.id)
		c.mulai()
		if n.gaya == "tamu":                                 # tamu negara hanya menyapa: tanpa gosip, hadiah, atau curhat
			yes(ui.stack.size() == 1 and ui.stack[-1].lines.size() == 1 and ui.stack[-1].options.is_empty(), "sapaan tamu " + n.id)
			ui.closed(ui.stack[-1])
			continue
		yes(ui.stack.size() == 1 and ui.stack[-1].lines.size() >= 1 and ui.stack[-1].options.size() >= 3, "percakapan " + n.id)
		for f in [c._kabar, c._gosip, c._diri]:
			while ui.busy(): ui.closed(ui.stack[-1])
			f.call()
			for t in ui.stack[-1].lines:
				if t == "" or t.contains("%") or t.contains("{"): yes(false, "%s berkata: %s" % [n.id, t])
		while ui.busy(): ui.closed(ui.stack[-1])
	ui.free()
	tutup(w)
	return true
