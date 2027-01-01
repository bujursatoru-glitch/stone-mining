extends LapanganUji
## Semesta Meme: setiap adegan dan cabangnya dimainkan tokohnya sendiri di dunia sampai selesai, tokohnya muncul dan pergi menurut jadwal,
## bereaksi terhadap pemain, warga, dan kejadian lain, boneka Cimol bisa dikembalikan, dan semuanya tersimpan.
## godot --headless --path . res://tests/meme.tscn -- [nama]

const LANGKAH := {"kata": 3, "gerak": 3, "gaya": 3, "emot": 3, "hadap": 3, "tunggu": 2, "bunyi": 2, "ke": 2, "rapat": 1, "kejar": 4, "benda": 3, "angkut": 1, "pegang": 3, "lepas": 2, "saksi": 1, "ramai": 3, "reaksi": 1, "bantu": 5, "acak": 2, "pemain": 3, "kilau": 2, "debu": 2,
	"jaring": 4, "tali": 1, "ayun": 4, "gantung": 4, "turun": 2, "pental": 6, "benam": 2, "bangkit": 2, "putar": 3, "jerami": 3, "kerumun": 2, "tepuk": 4, "irama": 2, "genangan": 2, "beri": 2, "sayang": 2, "hadiah": 2, "pulang": 1}

var k: Meme


func _siap(jam := 10.0, hari := 5) -> void:
	get_window().size = Vector2i(1280, 720)
	await _dunia(jam, true, hari)
	_cerah()
	k = w.meme
	for e: Drama in w.panggung(): e._jeda = 99999.0


func _cerah() -> void:
	for x in ["weather", "weather_next", "weather_prev"]: w.sim.s.set(x, "cerah")
	w.sim.s.basah = 0.0


## Hadirkan kelompok-kelompok ini di satu titik bersama beberapa warga yang menonton.
func _hadir(kel: Array, di: String, warga := 5) -> void:
	for e: Drama in w.panggung(): e.batal()
	for e: Drama in w.panggung(): e._jeda = 99999.0
	for n: Tokoh in k.tokoh.values(): k._simpan(n)
	var at := Meme.titik(di)
	w.player.stop()
	w.pindah(w.grid.unstuck(at + Vector2(20, 92), Vector2(7, 5)))
	for g: String in kel:
		k._di[g] = di
		k._muncul(g, at + (Vector2(54, 4) if g != kel[0] else Vector2.ZERO))
	k._cek = 9999.0
	k._jeda_kera = 9999.0
	var l := w.penduduk.semua.filter(func(n): return n.gaya == "warga" or n.anak())
	for i in warga:
		var n: Warga = l[i]
		n.reset(w.sim.s)
		n._masuk(false)
		n._mulai(["@%d,%d" % [int(at.x - 90 + i * 44), int(at.y + 54)], ""])
		n.pos = w.grid.unstuck(at + Vector2(-90 + i * 44, 54), Warga.BADAN)
		n.position = n.pos.round()
		n.home = n.pos
		n.path = PackedVector2Array()
		n.antre = false
		n._cek = 90.0
		n.visible = true
	w.penduduk.tick(0.001, w.view, true)


func _tonton(batas := 90.0, saat := Callable()) -> float:
	var t := 0.0
	while k.sibuk() and t < batas:
		_maju(0.1)
		t += 0.1
		if saat.is_valid(): saat.call()
	return -1.0 if k.sibuk() else t


# ---------------------------------------------------------------- naskah
func _periksa(l: Array, d: Dictionary, apa: String) -> int:
	var n := 0
	for x in l:
		n += 1
		yes(LANGKAH.has(x[0]) and x.size() >= LANGKAH[x[0]], "%s: langkah %s dikenal" % [apa, str(x).left(60)])
		match x[0]:
			"acak":
				for y in x.slice(1): n += _periksa(y, d, apa)
			"kata":
				yes(d.peran.has(x[1]) and not x[2].is_empty(), apa + ": ada yang mengucapkannya")
				for t: String in x[2]: yes(t.length() < 110 and not t.contains("  ") and not t.contains("—"), "%s: kalimatnya muat di balon: %s" % [apa, t])
			"gerak":
				if not d.peran.has(x[1]): yes(false, "%s: pelaku %s ada" % [apa, x[1]])
				elif d.peran[x[1]] != "warga":
					var o: Tokoh = k.tokoh[d.peran[x[1]]]
					yes(o.punya(x[2]) or x[2] == "jatuh", "%s: %s punya gerak %s" % [apa, o.id, x[2]])
			"bunyi":
				var b: String = x[1] if (x[1] as String).contains("/") else "komedi/" + x[1]
				yes(ResourceLoader.exists("res://audio/%s.ogg" % b), "%s: bunyi %s ada" % [apa, b])
			"emot": yes(Art.has("ikon/" + x[2]), "%s: ikon %s ada" % [apa, x[2]])
			"saksi": yes(x.size() < 3 or x[2] == "" or Art.has("ikon/" + x[2]), "%s: ikon %s ada" % [apa, x])
			"benda", "pegang": yes(Art.has(x[1] if x[0] == "benda" else x[2]), "%s: barang %s ada" % [apa, x])
			"reaksi": yes(Db.meme.sorak.has(x[1] if x.size() > 1 else d.reaksi), apa + ": jenis reaksinya ada")
			"bantu": yes(d.get("cabang", {}).has(x[4]) and Art.has("ikon/" + x[3]), "%s: cabang %s ada" % [apa, x[4]])
			"hadiah": yes(k.rombongan.has(x[1]), apa + ": kelompok hadiahnya ada")
	return n


func uji_naskah() -> bool:
	await _siap()
	var id := {}
	var per := {}
	for d in Db.meme.adegan:
		yes(not id.has(d.id), d.id + ": namanya hanya satu")
		id[d.id] = true
		per[d.tokoh] = int(per.get(d.tokoh, 0)) + 1
		yes(k.rombongan.has(d.tokoh) and d.peran.values().all(func(o): return o == "warga" or k.tokoh.has(o)), d.id + ": tokohnya ada")
		for t in d.di: yes(t in Db.meme.jadwal[d.tokoh].di, "%s: %s termasuk jadwalnya" % [d.id, t])
		yes(d.get("pancing", false) or not d.di.is_empty() or d.has("boneka"), d.id + ": bisa muncul")
		var n := _periksa(d.l, d, d.id)
		for c in d.get("cabang", {}): n += _periksa(d.cabang[c], d, d.id + "/" + c)
		yes(n >= 5, "%s: %d langkah" % [d.id, n])
		if d.pancing if d.has("pancing") else false: yes(Db.meme.ajak.has(d.id) and Art.has("ikon/" + Meme._ikon(d.id)), d.id + ": punya tombol")
	eq(per, {"spadermen": 7, "kera": 7, "kucing_hitam": 5, "buah": 8}, "adegan per tokoh")
	for kel in Db.meme.jadwal:
		for t in Db.meme.jadwal[kel].di:
			var at := Meme.titik(t)
			yes(not w.grid.blocked(w.grid.unstuck(at, Warga.BADAN), Warga.BADAN) and w.grid.unstuck(at, Warga.BADAN).distance_to(at) < 60.0, "%s: titik %s bisa dipijak" % [kel, t])
	for t in Db.meme.boneka: yes(not w.grid.blocked(w.grid.unstuck(Meme.titik(t) + Vector2(18, 30), Warga.BADAN), Warga.BADAN), "boneka bisa tercecer di " + t)
	for kel in Db.meme.ambient:
		for e in Db.meme.ambient[kel]: yes(k.tokoh[{"kera_sedih": "kera", "buah": "durian"}.get(kel, kel)].punya(e[0]), "%s bisa %s" % [kel, e[0]])
	var kata := {}
	var gali := func(x, f) -> void:
		if x is Array:
			for y in x: f.call(y, f)
		elif x is Dictionary:
			for y in x.values(): f.call(y, f)
		elif x is String and x.contains(" "): kata[x] = true
	gali.call(Db.load_json("meme"), gali)
	var en: Dictionary = Db.load_json("en")
	for t in kata: yes(en.has(t), "ada terjemahannya: " + t)
	return true


# ---------------------------------------------------------------- setiap adegan dimainkan
func _mainkan(kel: Array) -> void:
	await _siap()
	var s := w.sim.s
	for d in Db.meme.adegan:
		if not d.tokoh in kel or OS.has_environment("HANYA") and d.id != OS.get_environment("HANYA"): continue
		for j: String in [""] + d.get("cabang", {}).keys():
			for tempat: String in (d.di if not d.di.is_empty() and j == "" and d.tokoh == "spadermen" and d.id != "pose" else [d.di[0] if not d.di.is_empty() else Db.meme.jadwal[d.tokoh].di[0]]):
				s.meme = {"lihat": {"kenal_kera": 1}} if d.id != "kenal_kera" else {}
				if d.get("boneka", "") == "bawa": MemeLogic.pungut(s)
				elif d.get("boneka", "") == "hilang":
					s.hour = 12.0
					while posmod(s.day + s.seed_value, MemeLogic.SELANG) != 0: s.day += 1
				elif d.tokoh == "kera":
					while posmod(s.day + s.seed_value, MemeLogic.SELANG) == 0: s.day += 1
				s.bag.add("pisang", 1)
				var hadir := [d.tokoh]
				for o in d.peran.values():
					if k.rombongan.has(o) and not o in hadir: hadir.append(o)
				_hadir(hadir, tempat)
				var apa: String = "%s/%s@%s" % [d.id, j, tempat]
				if d.get("pancing", false): k.pakai_pada(d.id)
				else: k.coba(d.id)
				eq(k.kini.get("id", ""), d.id, apa + ": mulai")
				var anim := {}
				var ucap := {}
				var tolong := [false]
				var tinggi := [0.0]
				var naik := [0.0]
				var xp := s.xp
				var t := _tonton(95.0, func():
					if k.kini.is_empty(): return
					for n: Warga in k.kini.orang:
						anim[n.anim] = true
						if n is Tokoh:
							tinggi[0] = maxf(tinggi[0], absf(n.body.rotation))
							naik[0] = maxf(naik[0], n.alas)
					for b in w.penduduk.balon._balon: ucap[" ".join(b.baris)] = true
					if j != "" and not tolong[0] and not k.kini.bantu.is_empty():
						var q := k.sasaran()
						yes(q.size() == 1 and q[0].id == d.id, apa + ": tombol bantunya muncul")
						k.pakai_pada(q[0].id)
						tolong[0] = true)
				yes(t > 2.5 and t < 80.0, "%s: selesai dalam %.1f detik" % [apa, t])
				if j != "": yes(tolong[0] and s.xp > xp, apa + ": pemain sempat ikut dan dihargai")
				yes(anim.size() >= (5 if d.tokoh == "buah" else (2 if d.get("pancing", false) or d.id in ["hilang", "pose"] else 3)), "%s: bergerak: %s" % [apa, anim.keys()])
				if d.id in ["jemuran", "jerami"]: yes(tinggi[0] > 2.5 and naik[0] > 40.0, "%s: benar-benar melambung dan berputar (%.1f rad, %.0f px)" % [apa, tinggi[0], naik[0]])
				for n: Tokoh in k.tampak():
					yes(not n.cakap and not n.dikendali and n.alas == 0.0 and n.body.rotation == 0.0 and n._pegang == null and n.tugas.is_empty(), "%s: %s kembali biasa" % [apa, n.id])
					yes(not w.grid.blocked(n.pos, Vector2(3, 3)), "%s: %s tidak menembus benda di %s" % [apa, n.id, n.pos])
				for n: Warga in w.penduduk.semua: yes(not n.cakap or w.penduduk.obrolan.sedang(n), "%s: %s tidak tertahan" % [apa, n.id])
				yes(not k._tali.visible and not k._jaring.visible and k._barang.is_empty(), apa + ": panggungnya bersih")
				eq(int(s.meme.lihat.get(d.id, 0)), 2 if d.id == "kenal_kera" and false else 1, apa + ": tercatat ditonton")
				if OS.has_environment("RINCI"): print("    %-34s %5.1f dtk  gerak %2d  ucapan %d" % [apa, t, anim.size(), ucap.size()])


func uji_spadermen() -> bool:
	await _mainkan(["spadermen"])
	return true


func uji_hewan() -> bool:
	await _mainkan(["kera", "kucing_hitam"])
	return true


func uji_buah() -> bool:
	await _mainkan(["buah"])
	return true


# ---------------------------------------------------------------- hidup sendiri
func uji_jadwal() -> bool:
	await _siap()
	var s := w.sim.s
	var tempat := {}
	for h in range(3, 9):
		for j in range(0, 24):
			s.day = h
			s.hour = j + 0.3
			for kel in Db.meme.jadwal:
				var di := MemeLogic.di(s, kel)
				eq(di, MemeLogic.di(s, kel), "jadwalnya tetap")
				if di != "": tempat.get_or_add(kel, {})[di] = true
				if j < 5: eq(di, "", "%s tidak keluar pukul %d" % [kel, j])
	for kel in ["spadermen", "kera", "kucing_hitam"]: yes(tempat[kel].size() >= 4, "%s mendatangi %d tempat" % [kel, tempat[kel].size()])
	s.hour = 10.0
	s.weather = "hujan"
	eq(MemeLogic.di(s, "spadermen") + MemeLogic.di(s, "buah"), "", "hujan: pahlawan dan buah berteduh")
	_cerah()
	# muncul saat pemain dekat, hilang saat ia jauh, dan berjalan kalau tempatnya berganti di depan mata
	s.day = 5
	var di := MemeLogic.di(s, "spadermen")
	w.pindah(Meme.titik(di) + Vector2(0, 120))
	_maju(1.2)
	var n: Tokoh = k.tokoh.spadermen
	yes(n.visible and n.pos.distance_to(Meme.titik(di)) < 120.0, "Spadermen ada di %s" % di)
	w.pindah(Vector2(5200, 2400))
	_maju(1.2)
	yes(not n.visible, "pemain jauh: ia tidak dihitung lagi")
	yes(k.tampak().size() <= 9, "paling banyak sembilan tokoh sekaligus")
	return true


## Pemain berdiri di tiap tempat: adegannya mulai sendiri, berbeda-beda, berjeda, dan tidak menabrak adegan lain.
func uji_sendiri() -> bool:
	await _siap(9.0)
	var s := w.sim.s
	var main := []
	var aktif := ""
	var tabrak := 0
	for kel in ["spadermen", "buah", "kera", "kucing_hitam"]:
		var di := MemeLogic.di(s, kel)
		w.pindah(w.grid.unstuck(Meme.titik(di) + Vector2(0, 80), Vector2(7, 5)))
		for e: Drama in w.panggung(): e._jeda = 8.0
		for i in 750:
			_maju(0.1)
			if i % 200 == 0: _cerah()
			if w.panggung().filter(func(e): return e.sibuk()).size() > 1: tabrak += 1
			var kini: String = k.kini.get("id", "")
			if kini != "" and kini != aktif: main.append(kini)
			aktif = kini
	if OS.has_environment("RINCI"): print("    ", main)
	yes(main.size() >= 4, "dalam 300 detik muncul %d adegan: %s" % [main.size(), main])
	eq(tabrak, 0, "tidak pernah dua panggung sekaligus")
	eq(main.filter(func(x): return (x as String).begins_with("buah_")).slice(0, 1), ["buah_1"] if main.any(func(x): return (x as String).begins_with("buah_")) else [], "Kebun Jodoh mulai dari episode pertama")
	yes(MemeLogic.siap(s).temu.size() >= 2, "koleksi mencatat %d kelompok" % s.meme.temu.size())
	return true


func uji_reaksi() -> bool:
	await _siap()
	var s := w.sim.s
	while posmod(s.day + s.seed_value, MemeLogic.SELANG) == 0: s.day += 1
	s.meme = {"lihat": {"kenal_kera": 1}}
	# pemain berlari ke arah Cimol: ia mundur
	_hadir(["kera"], "lapangan_meme", 0)
	var m: Tokoh = k.tokoh.kera
	w.player.pos = m.pos + Vector2(50, 0)
	w.player.speed_now = 160.0
	k._jeda_kera = 0.0
	k._kera(m, 0.1)
	yes(not m.path.is_empty(), "Cimol mundur kalau didekati sambil berlari")
	_maju(2.5)
	yes(m.pos.distance_to(w.player.pos) > 80.0, "jaraknya sekarang %.0f" % m.pos.distance_to(w.player.pos))
	# sesudah sayang: menghampiri
	_hadir(["kera"], "lapangan_meme", 0)
	s.meme.sayang = 50.0
	w.player.pos = w.grid.unstuck(m.pos + Vector2(86, 0), Vector2(7, 5))
	w.player.speed_now = 0.0
	k._jeda_kera = 0.0
	k._kera(m, 0.1)
	_maju(4.0)
	yes(m.pos.distance_to(w.player.pos) < 50.0, "Cimol yang sudah sayang menghampiri: %.0f" % m.pos.distance_to(w.player.pos))
	# warga ramah melambai kepadanya
	_hadir(["kera"], "lapangan_meme", 5)
	w.player.pos = m.pos + Vector2(0, 200)
	for n: Warga in w.penduduk.tampak: n.pos = m.pos + Vector2(randf_range(-50, 50), 30)
	k._jeda_kera = 0.0
	yes(k._kera(m, 0.1) and w.penduduk.tampak.any(func(n): return n._aksi != "" and n._aksi_sisa > 0.0), "warga yang ramah melambai kepada Cimol")
	# Arang melihat adegan lain lalu bertepuk tangan
	_hadir(["kucing_hitam"], "pasar_meme", 5)
	var c: Tokoh = k.tokoh.kucing_hitam
	var l := w.penduduk.tampak.filter(func(n): return n.bebas() and n.pos.distance_to(c.pos) < 200.0)
	yes(l.size() >= 2, "ada %d warga di sekitar Arang" % l.size())
	w.kampung.mainkan({"id": "uji", "l": [["tunggu", 1.5]]}, {"a": l[0], "b": l[1]}, [l[0], l[1]])
	_maju(0.6)
	eq(c.anim, "tatap", "Arang memperhatikan")
	w.kampung.batal()
	_maju(0.3)
	eq(c.anim, "tepuk", "lalu bertepuk tangan begitu selesai")
	# pemain lewat saja: tidak ada yang berhenti bekerja
	yes(w.penduduk.semua.filter(func(n): return not n.path.is_empty()).size() > 2, "warga lain tetap berjalan")
	return true


## Boneka hilang, ditemukan, dikembalikan; sisanya tersimpan dan simpanan rusak tidak mematikan permainan.
func uji_boneka() -> bool:
	await _siap(10.0)
	var s := w.sim.s
	while posmod(s.day + s.seed_value, MemeLogic.SELANG) != 0: s.day += 1
	eq(MemeLogic.keadaan_boneka(s), "", "belum kenal: bonekanya tidak hilang")
	MemeLogic.catat(s, "kenal_kera", true)
	eq(MemeLogic.keadaan_boneka(s), "hilang", "sesudah kenal, suatu hari bonekanya tercecer")
	var di := MemeLogic.letak_boneka(s)
	w.pindah(Meme.titik(di) + Vector2(10, 60))
	for e: Drama in w.panggung(): e._jeda = 9999.0
	_maju(1.0)
	yes(k._boneka.visible, "bonekanya terlihat di " + di)
	var t := k.sasaran().filter(func(e): return e.id == "boneka")
	eq(t.size(), 1, "bisa dipungut")
	k.pakai_pada("boneka")
	eq(MemeLogic.keadaan_boneka(s), "bawa", "dibawa pemain")
	w.pindah(Meme.titik(MemeLogic.di(s, "kera")) + Vector2(0, 50))
	for e: Drama in w.panggung(): e._jeda = 9999.0
	_maju(1.2)
	yes(k.tokoh.kera.visible and k.tokoh.kera.polos, "Cimol berjalan tanpa bonekanya")
	var xp := s.xp
	t = k.sasaran().filter(func(e): return e.id == "kembali")
	eq(t.size(), 1, "bisa dikembalikan")
	k.pakai_pada("kembali")
	yes(_tonton() > 3.0, "adegan pulangnya selesai")
	eq(MemeLogic.keadaan_boneka(s), "", "bonekanya kembali")
	yes(float(s.meme.sayang) >= 25.0 and s.xp > xp and not k.tokoh.kera.polos, "Cimol jadi sayang")
	var c: GameState = SaveCodec.decode(SaveCodec.encode(s)).state
	eq([c.meme.temu.size(), c.meme.lihat.size(), snappedf(c.meme.sayang, 0.1)], [s.meme.temu.size(), s.meme.lihat.size(), snappedf(s.meme.sayang, 0.1)], "tersimpan")
	yes(c.meme.lihat.has("kembali") and c.meme.temu.has("kera"), "isinya sama")
	s.meme = {"temu": {"kera": "x"}, "lihat": {"tidak_ada": 3, "jaring": 2}, "sayang": 900, "kabar": "rusak"}
	MemeLogic.rapikan(s)
	eq([s.meme.temu, s.meme.lihat, s.meme.sayang, s.meme.kabar], [{}, {"jaring": 2}, 100.0, []], "simpanan rusak dirapikan")
	return true


## Biaya seluruh Semesta Meme per bingkai, dengan kelompok terbesar sedang tampil.
func uji_laju() -> bool:
	await _siap()
	_hadir(["buah", "spadermen", "kera", "kucing_hitam"], "jodoh", 5)
	var t0 := Time.get_ticks_usec()
	for i in 600: k.tick(1.0 / 30.0)
	var us := (Time.get_ticks_usec() - t0) / 600.0
	print("    Semesta Meme: %.0f mikrodetik per bingkai dengan %d tokoh" % [us, k.tampak().size()])
	yes(us < 1500.0, "%.0f mikrodetik per bingkai" % us)
	return true
