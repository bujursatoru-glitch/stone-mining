extends LapanganUji
## Reza Auditore dan Ladesh Gimank: setiap adegan dan cabangnya dimainkan sampai selesai, muncul sendiri tanpa pemain, berjeda, ikut
## tersimpan, dan bereaksi menurut hubungan. godot --headless --path . res://tests/duo.tscn -- [nama]

const DARI := {"halaman": "duo_halaman", "kafe": "kafe", "warung": "warung", "jalan": "lapangan", "rumah": "duo_halaman"}
const LANGKAH := {"suara": 3, "kata": 3, "gerak": 3, "gaya": 3, "emot": 3, "hadap": 3, "tunggu": 2, "bunyi": 2, "ke": 2, "rapat": 1, "kejar": 4, "luncur": 5, "banting": 2, "galon": 5, "taruh": 2, "runtuh": 3,
	"benda": 3, "angkut": 1, "saksi": 2, "ramai": 3, "bantu": 5, "tanya": 4, "nilai": 2, "cabang": 2, "pemain": 3, "duduk": 1, "tawa_santai": 1, "acak": 2, "ulang": 3, "jika": 3, "urut": 3, "jalan": 4, "ledak": 2}

var d: Duo


func _siap(jam := 10.0, hari := 5) -> void:
	get_window().size = Vector2i(1280, 720)
	await _dunia(jam, true, hari)
	var s := w.sim.s
	for k in ["weather", "weather_next", "weather_prev"]: s.set(k, "cerah")
	s.basah = 0.0
	d = w.duo
	d._jeda = 9999.0
	w.drama._jeda = 9999.0


## Letakkan orang ini dalam keadaan bebas di dekat pemain, dengan rencana yang tidak berubah selama adegan.
func _taruh(n: Warga, geser: Vector2, tempat := "") -> void:
	n.reset(w.sim.s)
	n._masuk(false)
	n.naik = false
	n._mulai(["@%d,%d" % [int(w.player.pos.x + geser.x), int(w.player.pos.y + geser.y)], ""])
	n.pos = w.grid.unstuck(w.player.pos + geser, Warga.BADAN)
	n.position = n.pos.round()
	n.home = n.pos
	n.path = PackedVector2Array()
	n.antre = false
	n.tugas = {}
	n._cek = 60.0
	n.visible = true
	if tempat != "": n.place = tempat
	n.set_anim("diam")


## Siapkan panggung yang cocok untuk adegan ini: tempat, suasana, dan penonton.
func _panggung(a: Dictionary) -> void:
	var di: String = a.di[0] if a.has("di") else "jalan"
	d.batal()
	for g in d.galon: g.umur = 0.0
	w.pindah(Tempat.titik(DARI[di]) + Vector2(0, 26))
	_maju(0.2)
	d._jeda = 9999.0
	w.drama._jeda = 9999.0
	if di == "rumah":
		w.sim.s.hour = 23.0
		for n: Warga in [d.r, d.l]:
			n._mulai(["pulang:" + n.rumah, ""])
			n.pos = n.home
			n._masuk(true)
			n._cek = 60.0
		return
	var tempat: String = {"halaman": "duo_halaman", "kafe": "kafe", "warung": "warung", "jalan": "lapangan"}[di]
	_taruh(d.r, Vector2(-40, -20), tempat)
	_taruh(d.l, Vector2(60, -14), tempat)
	if a.has("sendiri"):
		var lain := d.l if "r" in a.sendiri else d.r
		lain.pos = w.player.pos + Vector2(2400, 0)
		lain.visible = false
		lain._cek = 60.0
	var o: Array = [w.penduduk.per_id["lisya"], w.penduduk.per_id["andi"], w.penduduk.per_id["pak_joko"], w.penduduk.per_id["dimas"]]
	for i in o.size(): _taruh(o[i], Vector2(-90 + i * 58, 34))
	w.penduduk.tick(0.001, w.view, true)


func _tonton(batas := 90.0, saat := Callable()) -> float:
	var t := 0.0
	while d.sibuk() and t < batas:
		_maju(0.1)
		t += 0.1
		if saat.is_valid(): saat.call()
	return -1.0 if d.sibuk() else t


func _bersih(apa: String) -> void:
	for n: Warga in [d.r, d.l]:
		yes(not n.cakap and n.tugas.is_empty() and not n.dikendali and n.gaya_jalan == "", "%s: %s kembali bebas" % [apa, n.id])
	yes(d._barang.is_empty() and d.kini.is_empty(), apa + ": panggungnya bersih")


# ---------------------------------------------------------------- naskah
func _periksa(l: Array, a: Dictionary, apa: String, orang: Array) -> int:
	var n := 0
	for x in l:
		n += 1
		yes(LANGKAH.has(x[0]) and x.size() >= LANGKAH[x[0]], "%s: langkah %s dikenal" % [apa, str(x).left(60)])
		match x[0]:
			"acak":
				for i in range(1, x.size()): n += _periksa(x[i], a, apa, orang)
			"ulang": n += _periksa(x[2], a, apa, orang)
			"urut":
				n += _periksa(x[2].map(func(y): return y.slice(1)), a, apa, orang)
				var lalu := 0.0
				for y in x[2]:
					yes(float(y[0]) >= lalu and float(y[0]) < float(x[1]), "%s: detik %s berurutan" % [apa, y[0]])
					lalu = float(y[0])
			"jika": n += _periksa(x[2], a, apa, orang) + (_periksa(x[3], a, apa, orang) if x.size() > 3 else 0)
			"suara":
				for id in (["auditore"] if x[1] == "r" else (["ladesh"] if x[1] == "l" else [Dramok.HURUF[a.sendiri[0]]])):
					var ada: Array = Db.suara_duo[id].keys().filter(func(k): return k == x[2] or (k as String).rstrip("0123456789") == x[2])
					yes(not ada.is_empty(), "%s: %s punya suara %s" % [apa, id, x[2]])
			"gerak":
				yes(x[1] in orang, apa + ": pelakunya ada")
				if x[1] in ["r", "l", "x"]:
					var id: String = {"r": "auditore", "l": "ladesh", "x": Dramok.HURUF[a.get("sendiri", ["r"])[0]]}[x[1]]
					yes(d.w.penduduk.per_id[id].punya(x[2]) or x[2] == "jatuh", "%s: %s punya gerak %s" % [apa, id, x[2]])
			"kata":
				yes(x[1] in orang and x[2] is Array and not x[2].is_empty(), apa + ": ada yang mengucapkannya")
				for t: String in x[2]: yes(t.length() < 110 and not t.contains("  "), "%s: kalimatnya muat di balon: %s" % [apa, t])
			"bantu", "tanya":
				yes(x[1] in orang, apa + ": sasarannya ada")
				for k in ([x[4]] if x[0] == "bantu" else x[3].map(func(j): return j[1])): yes(a.get("cabang", {}).has(k), "%s: cabang %s ada" % [apa, k])
				for k in ([x[3]] if x[0] == "bantu" else x[3].map(func(j): return j[2])): yes(Art.has("ikon/" + k), "%s: ikon %s ada" % [apa, k])
			"bunyi": yes(ResourceLoader.exists("res://audio/duo/%s.ogg" % x[1]), "%s: bunyi %s ada" % [apa, x[1]])
			"benda": yes(Art.has(x[1]), "%s: benda %s ada" % [apa, x[1]])
			"saksi": yes(x.size() < 3 or Art.has("ikon/" + x[2]), apa + ": ikon saksinya ada")
			"emot": yes(Art.has("ikon/" + x[2]), apa + ": ikon emotnya ada")
	return n


func uji_naskah() -> bool:
	await _siap()
	var id := {}
	var gerak := {}
	var kalimat := {}
	for a in Db.dramok.adegan:
		yes(not id.has(a.id), a.id + ": namanya hanya satu")
		id[a.id] = true
		yes(a.jenis in ["harian", "gimmick", "rahasia"] and a.judul != "" and float(a.jeda) > 0.0, a.id + ": lengkap")
		yes(a.has("di") or a.has("sendiri"), a.id + ": punya tempat")
		var o := ["r", "l", "p"] if not a.has("sendiri") else ["x", "p"]
		if a.get("syarat", {}).has("saksi"): o.append("w")
		var n := _periksa(a.l, a, a.id, o)
		for k in a.get("cabang", {}): n += _periksa(a.cabang[k], a, a.id + "/" + k, o)
		yes(n >= 6, "%s: %d langkah" % [a.id, n])
		for x in JSON.stringify(a).split("[\"gerak\",").slice(1): gerak[x.split("\"")[3]] = true
		for x in JSON.stringify(a).split("[\"kata\",").slice(1): kalimat[x] = true
	var per := {}
	for a in Db.dramok.adegan: per[a.jenis] = int(per.get(a.jenis, 0)) + 1
	yes(per.harian >= 13 and per.gimmick >= 6 and per.rahasia >= 5, "jumlah adegan %s" % per)
	yes(gerak.size() >= 25, "%d macam gerak dipakai" % gerak.size())
	yes(kalimat.size() >= 250, "%d ucapan" % kalimat.size())
	for x in Db.suara_duo:                                 # ucapan singkat: balon saja, tidak ada suara potongan
		for k in Db.suara_duo[x]: yes(Duo.ucapan(x, k).size() == 2 and Duo.ucapan(x, k)[0] != "" and float(Duo.ucapan(x, k)[1]) > 0.3, "ucapan %s %s" % [x, k])
	for f in DirAccess.get_files_at("res://audio/duo"): yes(not f.begins_with("auditore") and not f.begins_with("ladesh"), "tidak ada suara potongan: " + f)
	for a in Db.dramok.adegan: yes(not (a.judul as String).contains("Galon") and not (a.judul as String).contains("Gimmick"), a.judul + ": tentang dramoknya, bukan galonnya")
	for a in Db.dramok.pancing:
		yes(Art.has("ikon/" + Db.dramok.pancing[a].ikon), "pancingan %s punya ikon" % a)
		if Db.dramok.pancing[a].has("adegan"): yes(id.has(Db.dramok.pancing[a].adegan), "pancingan %s memicu adegan yang ada" % a)
		for x in ["r", "l"]:
			for t in ["baru", "kenal", "akrab"]: yes(Db.dramok.pancing[a][x].has(t), "pancingan %s/%s/%s" % [a, x, t])
	return true


# ---------------------------------------------------------------- setiap adegan dimainkan
func _mainkan(dari: int, sampai: int) -> void:
	await _siap()
	var rinci := OS.has_environment("RINCI")
	for i in range(dari, mini(sampai, Db.dramok.adegan.size())):
		var a: Dictionary = Db.dramok.adegan[i]
		if OS.has_environment("HANYA") and a.id != OS.get_environment("HANYA"): continue
		var pilihan: Array = [""] + a.get("cabang", {}).keys()
		for k: String in pilihan:
			w.sim.s.hour = 11.0
			w.sim.s.dramok = {}
			_panggung(a)
			var id := d.coba(a.id)
			yes(id == a.id, "%s: bisa dimulai (%s)" % [a.id, d.konteks()])
			if id != a.id: continue
			var galon := [0]
			var anim := {}
			var geser := [d.r.pos, d.l.pos, 0.0]
			var ditolong := [false]
			var langsung: bool = k != "" and not a.l.any(func(x): return x[0] == "bantu" and x[4] == k)
			var amati := func():
				if d.kini.is_empty(): return
				for n: Warga in d.kini.orang: anim[n.anim] = true
				if rinci and OS.has_environment("JEJAK") and int(d.kini.t * 10.0) % 5 == 0: print("      ", d.kini.l[d.kini.i][0], " ", d.r.pos.round(), d.l.pos.round(), " ", d.r.anim, " ", d.l.anim)
				geser[2] = maxf(geser[2], maxf(d.r.pos.distance_to(geser[0]), d.l.pos.distance_to(geser[1])))
				if k != "" and not ditolong[0] and not d.kini.bantu.is_empty():
					var t := d.sasaran()
					yes(t.size() == 1 and t[0].jenis == "duo", a.id + ": tombol bantunya muncul")
					d.pakai()
					ditolong[0] = true
				if d.kini.has("dialog") and d.kini.jawab == "" and langsung: d.jawab(k)
				elif d.kini.has("dialog") and d.kini.jawab == "": d.jawab(a.cabang.keys()[1])
			var t := _tonton(95.0, func():
				amati.call()
				galon[0] = maxi(galon[0], d.galon.size()))
			yes(t > 3.0 and t < (85.0 if a.id == "dramok" else 75.0), "%s%s: selesai dalam %.1f detik" % [a.id, "/" + k if k != "" else "", t])
			if k != "": yes(ditolong[0], "%s/%s: pemain sempat ikut" % [a.id, k])
			yes(anim.size() >= (1 if a.di == ["rumah"] else 3) if a.has("di") else anim.size() >= 2, "%s: bergerak, bukan hanya bicara: %s" % [a.id, anim.keys()])
			yes(Dramok.siap(w.sim.s).kabar.size() == 1 and w.sim.s.dramok.kabar[0][1] == a.id, a.id + ": tercatat")
			_bersih(a.id)
			for n: Warga in [d.r, d.l]: yes(is_finite(n.pos.x) and (n.inside or not w.grid.blocked(n.pos, Vector2(3, 3))), "%s: %s tidak tersangkut di %s" % [a.id, n.id, n.pos])
			if rinci: print("    %-14s %-8s %5.1f dtk  gerak %d  geser %3.0f  galon %d  ditonton %s" % [a.id, k, t, anim.size(), geser[2], galon[0], w.sim.s.dramok.kabar[0][2]])


func uji_adegan_1() -> bool:
	await _mainkan(0, 10)
	return true


func uji_adegan_2() -> bool:
	await _mainkan(10, 19)
	return true


func uji_adegan_3() -> bool:
	await _mainkan(19, 31)
	return true


func uji_adegan_4() -> bool:
	await _mainkan(31, 99)
	return true


# ---------------------------------------------------------------- DRAMOK, diperankan langsung
## Adegan utamanya: berjalan menurut detiknya, keduanya benar-benar bergerak, dan muncul sendiri saat pemain pertama kali mendekat.
func uji_dramok() -> bool:
	await _siap()
	var s := w.sim.s
	s.dramok = {}
	d.otomatis = true
	_panggung(Dramok.def("dramok"))
	d._jeda = 9999.0
	_maju(4.0)
	eq(d.kini.get("id", ""), "dramok", "dimainkan saat pertama kali didekati")
	yes(Dramok.siap(s).isyarat.has("dramok"), "tidak diputar otomatis dua kali")
	d.otomatis = false
	var ucap := {}
	var anim := {}
	var jauh := [0.0, 0.0]
	var asal := [Vector2.INF, Vector2.INF]
	var urut := {"mulai": -99.0, "akhir": 0.0, "bantu": false, "goyang": 0.0}
	var jam := [0.0]
	var t := _tonton(100.0, func():
		jam[0] += 0.1
		if d.kini.is_empty(): return
		urut.goyang = maxf(urut.goyang, w._shake)
		if d.kini.has("urut") and d.kini.l[d.kini.i][0] == "urut":
			if urut.mulai < -90.0:
				urut.mulai = jam[0] - d.kini.t
				asal[0] = d.r.pos
				asal[1] = d.l.pos
			urut.akhir = jam[0]
			anim[d.r.anim] = true
			anim[d.l.anim] = true
			jauh[0] = maxf(jauh[0], d.r.pos.distance_to(asal[0]))
			jauh[1] = maxf(jauh[1], d.l.pos.distance_to(asal[1]))
			urut.bantu = urut.bantu or not d.kini.bantu.is_empty()
		for b in w.penduduk.balon._balon: ucap[" ".join(b.baris)] = true)
	yes(t > 60.0, "sampai selesai: %.1f detik" % t)
	yes(absf(urut.akhir - urut.mulai - 66.4) < 1.5, "bagian utamanya %.1f detik, sesuai naskahnya" % (urut.akhir - urut.mulai))
	yes(anim.size() >= 18, "%d macam gerak: %s" % [anim.size(), anim.keys()])
	yes(jauh[0] > 40.0 and jauh[1] > 70.0, "berpindah tempat: Reza %.0f, Ladesh %.0f" % jauh)
	yes(ucap.size() >= 24, "%d ucapan terlihat" % ucap.size())
	yes(ucap.has("Kamu yang gila!") and ucap.has("Gila kamu!"), "adu mulutnya lengkap")
	eq(urut.bantu, false, "tidak ada tombol yang membuka tayangan: semuanya terjadi di dunia")
	yes(int(Dramok.siap(s).lihat.get("dramok", 0)) == 1, "tercatat ditonton")
	_bersih("dramok")
	# dihentikan di tengah
	_panggung(Dramok.def("dramok"))
	d.coba("dramok")
	_maju(12.0)
	yes(d.sibuk(), "berjalan lagi")
	d.batal()
	_bersih("dramok dihentikan")
	return true


## Dramok tidak memakai video sama sekali: tidak ada pemutar, berkas film, rekaman, atau takarir film di permainan.
func uji_tanpa_video() -> bool:
	await _siap()
	var video := []
	var antre := ["res://"]
	while not antre.is_empty():
		var at: String = antre.pop_back()
		for n in DirAccess.get_directories_at(at):
			if not n.begins_with("."): antre.append(at.path_join(n))
		for n in DirAccess.get_files_at(at):
			if n.get_extension().to_lower() in ["ogv", "webm", "mp4", "avi", "mov", "mkv", "gif"] or n.begins_with("film_dramok") or n.begins_with("dramok_utuh"): video.append(at.path_join(n))
	eq(video, [], "tidak ada berkas video atau rekaman")
	eq(ProjectSettings.get_global_class_list().any(func(c): return c["class"] == "FilmDramok"), false, "pemutar filmnya sudah tidak ada")
	for d_ in Db.dramok.adegan + Db.kampung.adegan + Db.meme.adegan:
		eq(JSON.stringify(d_).contains("[\"film\""), false, "%s: tidak ada langkah film" % d_.id)
	for n in get_tree().root.find_children("*", "VideoStreamPlayer", true, false): yes(false, "pemutar video: " + str(n.get_path()))
	return true


# ---------------------------------------------------------------- hidup sendiri
## Sehari penuh mengikuti mereka dari jauh tanpa menyentuh apa pun: adegannya muncul sendiri, beragam, dan tidak mengulang yang baru saja selesai.
## Batas banyaknya dari delapan benih acak: 9 sampai 14 adegan, tergantung apakah DRAMOK yang panjang ikut muncul.
func uji_mandiri() -> bool:
	await _siap(8.0)
	var s := w.sim.s
	var urut := []
	var di := {}
	var diam := 0.0
	d._jeda = 1.0
	var lalu := ""
	for i in 6200:
		s.hour = 8.0 + i * 0.1 / 50.0
		if d.kini.is_empty() and i % 20 == 0:
			var n := d.r if not d.r.inside else d.l
			if not n.inside and n.pos.distance_to(w.player.pos) > 170.0:
				w.player.pos = w.grid.unstuck(n.pos + Vector2(-130, 24), Pemain.HALF)
				s.player_pos = w.player.pos
				w._camera(0.0, true)
		_maju(0.1)
		var k: String = d.kini.get("id", "")
		if k != lalu and OS.has_environment("RINCI"): print("    %5.1f jam %4.1f %-12s %s %s | %s %s | jeda %.0f" % [i * 0.1, s.hour, k, d.r.place, d.r.anim, d.l.place, d.l.anim, d._jeda])
		if k != "" and k != lalu:
			urut.append(k)
			di[d.konteks().di if d.konteks().di != "" else Dramok.lokasi(s, "auditore")] = true
		if k == "": diam += 0.1
		if d.kini.has("dialog") and d.kini.get("jawab", "") == "": d.jawab("salah")
		lalu = k
	yes(urut.size() >= 9, "%d adegan muncul sendiri: %s" % [urut.size(), urut])
	var macam := {}
	for k in urut: macam[k] = true
	yes(macam.size() >= urut.size() * 0.7, "beragam: %d macam dari %d" % [macam.size(), urut.size()])
	for i in range(1, urut.size()): yes(urut[i] != urut[i - 1], "tidak mengulang %s" % urut[i])
	yes(diam > 200.0, "ada jeda tenang %.0f detik" % diam)
	yes(urut.filter(func(k): return Dramok.rahasia(Dramok.def(k))).size() <= 2, "yang rahasia tetap jarang")
	return true


## Seharian menurut jadwal: bangun, berolahraga, ke warung, saling berkunjung, ke kafe, lalu tidur di rumahnya sendiri.
func uji_sehari() -> bool:
	await _siap(6.0)
	var s := w.sim.s
	for hari in [5, 6]:
		s.day = hari
		var singgah := {"auditore": {}, "ladesh": {}}
		for j in range(12, 48):
			s.hour = j * 0.5 + 0.3
			w.penduduk.atur_ulang()
			for n: Warga in [d.r, d.l]:
				singgah[n.id][n.place] = true
				yes(n.inside or n.kursi >= 0 or not w.grid.blocked(n.pos, Vector2(3, 3)), "%s berdiri di tempat lapang jam %.1f: %s" % [n.id, s.hour, n.place])
				if s.hour >= 21.6: yes(n.inside and n.di == n.rumah, "%s tidur di rumahnya jam %.1f, bukan %s" % [n.id, s.hour, n.place])
		for id in singgah: yes(singgah[id].size() >= 7, "%s pergi ke %s" % [id, singgah[id].keys()])
		if hari == 5:
			yes(singgah.auditore.has("dalam:rumah_ladesh") and singgah.ladesh.has("dalam:rumah_auditore"), "saling berkunjung ke dalam rumah")
			for id in singgah: yes(singgah[id].has("warung") and singgah[id].has("kafe") and singgah[id].has("patroli:duo"), id + " ke warung, kafe, dan berjalan-jalan")
	s.day = 8
	s.hour = 11.7
	w.pindah(Tempat.titik("duo_halaman"))
	w.penduduk.atur_ulang()
	_maju(6.0)
	yes(d.r.anim in Warga.DUDUK and d.l.anim in Warga.DUDUK and d.r.kursi >= 0 and d.l.kursi == d.r.kursi, "duduk berdua di sofa halaman: %s %s, sedang %s" % [d.r.anim, d.l.anim, w.panggung().map(func(e): return e.kini.get("id", ""))])
	return true


## Di luar pandangan hidup mereka tetap berjalan, dan akibatnya terasa saat ditemui.
func uji_jauh() -> bool:
	await _siap(7.0)
	var s := w.sim.s
	s.dramok = {}
	for i in 24 * 8:
		s.hour += 1.0
		if s.hour >= 24.0:
			s.hour -= 24.0
			s.day += 1
		Dramok.jam(w.sim)
	yes(s.dramok.kabar.size() >= 6, "%d kejadian selama delapan hari" % s.dramok.kabar.size())
	yes(s.dramok.kabar.all(func(x): return not x[2]) and s.dramok.lihat.is_empty(), "yang tidak dilihat tidak dihitung sebagai ditonton")
	yes(not s.dramok.kabar.any(func(x): return Dramok.rahasia(Dramok.def(x[1]))), "yang rahasia hanya terjadi di depan mata")
	s.dramok.akur = 5.0
	eq(Dramok.suasana(s), "ngambek", "bisa saling mendiamkan")
	for i in 40: Dramok.jam(w.sim)
	yes(Dramok.suasana(s) != "ngambek", "lama-lama baik sendiri")
	return true


# ---------------------------------------------------------------- hubungan, pancingan, dan simpanan
func uji_pancing() -> bool:
	await _siap()
	var s := w.sim.s
	for id in Dramok.DUO:
		for apa in Db.dramok.pancing:
			var beda := {}
			for t in [0.0, 20.0, 80.0]:
				s.relations[id] = t
				s.sekali.clear()
				s.dramok = {}
				var h := Dramok.pancing(s, id, apa)
				beda[h.teks] = true
				yes(h.teks != "" and Art.has("potret/%s/%s" % [id, h.raut]) and d.w.penduduk.per_id[id].bisa(h.gerak) != "", "%s/%s: lengkap" % [id, apa])
			yes(beda.size() == 3, "%s/%s: jawabannya berbeda menurut kedekatan" % [id, apa])
		s.dramok = {"akur": 10.0}
		s.sekali.clear()
		s.relations[id] = 80.0
		yes(Dramok.pancing(s, id, "puji").teks in Db.dramok.pancing.puji["r" if id == "auditore" else "l"].ngambek, id + ": jawabannya lain saat sedang ngambek")
		s.dramok = {}
		s.sekali.clear()
		var akhir := {}
		for i in 6: akhir = Dramok.pancing(s, id, "lelucon")
		yes(akhir.bosan, id + ": bosan kalau dipancing terus")
		s.day += 1
		yes(not Dramok.pancing(s, id, "lelucon").bosan, id + ": besoknya segar lagi")
	# pancingan yang memicu adegan utuh
	s.dramok = {}
	s.sekali.clear()
	s.dramok = {}
	_panggung(Dramok.def("dramok"))
	d._jeda = 2.0
	w.player.pos = d.r.pos + Vector2(0, 60)
	yes(d.giliran(), "pemain dekat dan waktunya tiba: panggung lain mengalah")
	d._jeda = 40.0
	yes(not d.giliran(), "belum waktunya: panggung lain boleh main")
	d._jeda = 2.0
	w.player.pos = d.r.pos + Vector2(0, 600)
	yes(not d.giliran(), "pemain jauh: panggung lain tidak ikut menunggu")
	for sibuk in [0.0, 5.0]:                           # yang sedang diajak bicara pun tetap ingat pancingannya
		s.dramok = {}
		_panggung(Dramok.def("dramok"))
		d.r.talking = sibuk
		d.pancing(d.l, Dramok.pancing(s, "ladesh", "dramok"))
		var n := 0
		while not d.sibuk() and n < 130:
			_maju(0.1)
			n += 1
		eq(d.kini.get("id", ""), "dramok", "menyebut dramok memancing DRAMOK, Reza sibuk %.0f detik" % sibuk)
		_tonton()
	return true


## Membela salah satu diingat, dan ucapan pembukanya berubah.
func uji_ingatan() -> bool:
	await _siap()
	var s := w.sim.s
	s.dramok = {}
	eq(Dramok.ucapan(s, "auditore"), "", "belum ada yang perlu dibahas")
	for i in 3: Dramok.nilai(s, {"bela": "r", "suka_r": 3, "suka_l": -1})
	yes(Dramok.ucapan(s, "auditore") in Db.dramok.ingat.dibela.r, "Reza ingat dibela")
	yes(Dramok.ucapan(s, "ladesh") in Db.dramok.ingat.ditinggal.l, "Ladesh ingat ditinggal")
	eq(Dramok.ucapan(s, "auditore"), "", "tidak diulang di hari yang sama")
	yes(Hubungan.teman(s, "auditore") > Hubungan.teman(s, "ladesh"), "hubungannya ikut berubah")
	Dramok.catat(s, "galon", true)
	yes(Dramok.ucapan(s, "ladesh") in Db.dramok.ingat.galon.l, "membahas yang baru saja terjadi")
	for x in [["di mana ladesh sekarang", "ladesh"], ["kenal gimank tidak", "ladesh"], ["auditore ke mana", "auditore"], ["menurutmu reza auditore gimana", "auditore"]]:
		eq(Paham.baca(x[0]).get("orang", ""), x[1], "disebut: " + x[0])
	for k in Db.dramok.ingat:
		yes(k in ["ngambek", "dibela", "ditinggal"] or not Dramok.def(k).is_empty(), k + ": ingatannya punya adegan")
		for x in ["r", "l"]: yes(not Db.dramok.ingat[k][x].is_empty(), "%s/%s ada isinya" % [k, x])
	return true


func uji_simpan() -> bool:
	await _siap()
	var s := w.sim.s
	Dramok.catat(s, "galon", true)
	Dramok.catat(s, "dengkur", true)
	Dramok.nilai(s, {"skor": "l", "bela": "r"})
	var b := SaveCodec.decode(SaveCodec.encode(s))
	yes(b.ok, "tersimpan")
	var t: GameState = b.state
	eq(t.dramok.lihat.size(), 2, "yang ditonton terbawa")
	eq([int(t.dramok.skor.l), int(t.dramok.bela.r)], [int(s.dramok.skor.l), 1], "skor dan pembelaan terbawa")
	yes(not Dramok.boleh(t, Dramok.def("galon"), {"di": "halaman", "sendiri": ""}), "jedanya tetap berlaku sesudah dimuat")
	yes(not Dramok.boleh(t, Dramok.def("panggung"), {"di": "halaman", "sendiri": "", "pemain": 10.0}), "jeda antaradegan rahasia tetap berlaku")
	for rusak in [{}, {"akur": "x", "lihat": [], "kabar": {}}, {"kabar": [1, "a", [2, "tidak_ada", true]], "lihat": {"tidak_ada": 3, "galon": "x"}, "nanti": {"galon": []}, "skor": {}}, {"akur": 900}]:
		s.dramok = rusak
		var u: GameState = SaveCodec.decode(SaveCodec.encode(s)).state
		yes(u.dramok.has("skor") and float(u.dramok.akur) <= 100.0 and not u.dramok.lihat.has("tidak_ada") and u.dramok.kabar.is_empty(), "simpanan berlubang dirapikan: %s" % [rusak])
		Dramok.pilih(u, {"di": "halaman", "sendiri": "", "saksi": 1, "pemain": 50.0, "diam": 0.0}, randf)
	return true


# ---------------------------------------------------------------- gangguan dan batas
func uji_gangguan() -> bool:
	await _siap()
	var a := Dramok.def("kejar_tv")
	_panggung(a)
	d.coba("kejar_tv")
	_maju(9.0)
	yes(d.sibuk(), "adegannya berjalan")
	w.pindah(Tempat.titik("alun_alun"))
	yes(not d.sibuk(), "berpindah jauh menghentikannya")
	_bersih("ditinggal")
	_panggung(a)
	d.coba("kejar_tv")
	_maju(4.0)
	w.atur_ulang()
	yes(not d.sibuk(), "tidur atau melompati waktu menghentikannya")
	_bersih("tidur")
	_panggung(a)
	d.coba("galon")
	_maju(3.0)
	var n := d.l
	n._masuk(true)
	_maju(0.2)
	yes(not d.sibuk(), "pelakunya masuk rumah: adegan ditutup baik-baik")
	n._masuk(false)
	# keadaan darurat: tidak ada yang melucu
	_panggung(a)
	w.sim.s.kejadian = [{"jenis": "api"}]
	yes(not d.luang(), "tidak melucu saat ada keadaan darurat")
	w.sim.s.kejadian = []
	yes(d.luang(), "kembali luang")
	return true


## Galon memantul, berhenti, bisa ditendang pemain, dan akhirnya dibereskan.
func uji_galon() -> bool:
	await _siap()
	w.pindah(Tempat.titik("duo_halaman"))
	var g := d._tambah_galon(w.player.pos + Vector2(60, 0), false)
	g.lempar(Vector2(60, 0), 150.0, 4.0)
	var puncak := 0.0
	for i in 60:
		_maju(0.05)
		puncak = maxf(puncak, g.z)
	yes(puncak > 18.0 and g.pantul >= 2, "memantul %d kali setinggi %.0f" % [g.pantul, puncak])
	for i in 60:
		if g.diam(): break
		_maju(0.1)
	yes(g.diam(), "berhenti menggelinding")
	var tendang := w.sim.s.stat("galon_tendang")
	w.player.pos = g.pos + Vector2(-9, 0)
	w.player.speed_now = 90.0
	w.player.face(Vector2.RIGHT, true)
	g.tick(0.05, w.player)
	yes(w.sim.s.stat("galon_tendang") == tendang + 1.0 and g.laju.length() > 40.0, "bisa ditendang")
	w.player.pos += Vector2(-80, 0)
	_maju(16.0)
	yes(d.galon.is_empty(), "akhirnya dibereskan")
	for i in 30: d._lempar_galon(w.player.pos + Vector2(40, 20), Vector2(randf_range(-90, 90), 20), 80.0, 5.0)
	yes(d.galon.size() <= 9, "paling banyak sembilan galon sekaligus")
	return true


## Pemain yang diam memperhatikan membuat mereka mendadak hening.
func uji_hening() -> bool:
	await _siap()
	_panggung(Dramok.def("hening"))
	d._jeda = 20.0
	var n := 0
	while not d.sibuk() and n < 80:
		w.player.speed_now = 0.0
		_maju(0.1)
		n += 1
		if n == 60 and OS.has_environment("RINCI"): print(d._diam, " ", d._jeda, " ", d.luang(), " ", w.control, " ", d.konteks(), " ", Dramok.boleh(w.sim.s, Dramok.def("hening"), d.konteks()))
	eq(d.kini.get("id", ""), "hening", "sadar sedang diperhatikan sesudah %.1f detik" % (n * 0.1))
	_tonton()
	return true


## Adegan rahasia memang langka: berjeda panjang dan tidak datang beruntun.
func uji_rahasia() -> bool:
	await _siap()
	var s := w.sim.s
	s.dramok = {}
	s.relations["auditore"] = 30.0
	s.relations["ladesh"] = 30.0
	var hitung := {"rahasia": 0, "lain": 0}
	var macam := {}
	for hari in 40:
		for j in range(8, 21):
			s.day = 10 + hari
			s.hour = float(j)
			for di in ["halaman", "warung"]:
				s.hour += 0.3
				var a := Dramok.pilih(s, {"di": di, "saksi": 3, "pemain": 60.0, "diam": 0.0, "sendiri": ""}, randf)
				if a.is_empty(): continue
				Dramok.catat(s, a.id, true)
				hitung["rahasia" if Dramok.rahasia(a) else "lain"] += 1
				macam[a.id] = true
	yes(hitung.rahasia >= 8 and hitung.rahasia <= 45 and hitung.rahasia * 8 < hitung.lain, "langka: %s dalam 40 hari" % hitung)
	yes(macam.size() >= 30, "%d macam adegan muncul" % macam.size())
	return true


## Ketiga misinya bisa diselesaikan lewat hal yang sungguh terjadi di dunia.
func uji_misi() -> bool:
	await _siap()
	var s := w.sim.s
	s.level = 5
	for id in ["s9", "s10", "s11"]:
		var q := Db.get_def("quest", id)
		yes(q.pemberi in Dramok.DUO and Quests.available(s, q), id + ": bisa diambil")
		Quests.start(s, id)
		yes(not Quests.ready_to_finish(s, id), id + ": belum selesai")
		match id:
			"s9":
				for a in ["ejek", "tatapan", "debat"]: Dramok.catat(s, a, true)
				_panggung(Dramok.def("wasit"))
				d.coba("wasit")
				_tonton(60.0, func():
					if not d.kini.is_empty() and not d.kini.bantu.is_empty(): d.pakai()
					elif d.kini.has("dialog") and d.kini.jawab == "": d.jawab("bela_l"))
			"s10":
				for i in 3:
					var g := d._tambah_galon(w.player.pos + Vector2(6, 0), false)
					w.player.speed_now = 80.0
					g.tick(0.02, w.player)
				s.dramok = {}
				_panggung(Dramok.def("lerai"))
				d.coba("lerai")
				_tonton(60.0, func(): if not d.kini.is_empty() and not d.kini.bantu.is_empty(): d.pakai())
			"s11":
				s.sekali.clear()
				for i in 4: Dramok.pancing(s, Dramok.DUO[i % 2], "tatap")
				Dramok.catat(s, "sekampung", true)
		yes(Quests.ready_to_finish(s, id), "%s: siap diselesaikan" % id)
		yes(Quests.finish(s, id), id + ": hadiahnya diterima")
	return true


## Beban prosesor adegan ini harus kecil supaya ponsel sederhana tetap lancar.
func uji_ringan() -> bool:
	await _siap()
	_panggung(Dramok.def("kejar_tv"))
	d.coba("kejar_tv")
	_maju(6.0)
	for i in 8: d._lempar_galon(w.player.pos + Vector2(40, 20), Vector2(60, 20), 80.0, 5.0)
	var t := Time.get_ticks_usec()
	for i in 600: d.tick(0.016)
	var ms := (Time.get_ticks_usec() - t) / 600000.0
	yes(ms < 0.35, "%.3f ms per bingkai" % ms)
	return true
