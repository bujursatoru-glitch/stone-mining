extends LapanganUji
## Drama antarwarga (Kampung): setiap adegan dengan setiap penyelesaian dan cabangnya dimainkan oleh warga sungguhan sampai selesai, pemicunya
## ditemukan sendiri dari keadaan desa, hubungannya berubah dan tersimpan, tidak berulang-ulang, dan warga kembali ke jadwalnya.
## godot --headless --path . res://tests/kampung.tscn -- [nama]

const LANGKAH := {"kata": 3, "gerak": 3, "gaya": 3, "emot": 3, "hadap": 3, "tunggu": 2, "bunyi": 2, "ke": 2, "rapat": 1, "kejar": 4, "benda": 3, "angkut": 1, "pegang": 3, "lepas": 2, "saksi": 1, "ramai": 3, "reaksi": 1, "bantu": 5,
	"tanya": 4, "akhir": 1, "pemain": 3, "rasa": 3, "suka": 3, "hubungan": 4, "selisih": 4, "damai": 3, "debu": 2, "kilau": 2}
const TITIK := {"jalan": "lapangan", "umum": "lapangan", "warung": "warung", "kafe": "kafe", "pasar": "pasar_desa", "kebun": "kebun", "rumah": "rumah_c"}
const DEWASA := ["lisya", "andi", "rina", "pak_tani", "bu_maya", "pak_budi"]

var k: Kampung


func _siap(jam := 10.0, hari := 5) -> void:
	get_window().size = Vector2i(1280, 720)
	await _dunia(jam, true, hari)
	_cerah()
	k = w.kampung
	_tahan()


func _cerah() -> void:
	for x in ["weather", "weather_next", "weather_prev"]: w.sim.s.set(x, "cerah")
	w.sim.s.basah = 0.0


## Panggung lain tidak ikut mulai selama satu adegan diperiksa.
func _tahan() -> void:
	for e: Drama in w.panggung(): e._jeda = 99999.0


func _taruh(n: Warga, geser: Vector2, tempat: String) -> void:
	n.reset(w.sim.s)
	n._masuk(false)
	n.naik = false
	n._mulai(["@%d,%d" % [int(w.player.pos.x + geser.x), int(w.player.pos.y + geser.y)], ""])
	n.pos = w.grid.unstuck(w.player.pos + geser, Warga.BADAN)
	n.position = n.pos.round()
	n.home = n.pos
	n.path = PackedVector2Array()
	n.antre = false
	n._cek = 90.0
	n.visible = true
	n.place = tempat
	n.set_anim("diam")


func _orang(saring: Callable, kecuali := []) -> Warga:
	for n: Warga in w.penduduk.semua:
		if not n in kecuali and not n.gaya in Kampung.TAK_IKUT and not n.id in Dramok.DUO and not n.def.has("resmi") and saring.call(n): return n
	return null


## Siapkan pemeran dan tempat yang memenuhi pemicu adegan ini.
func _panggung(d: Dictionary) -> Dictionary:
	for e: Drama in w.panggung(): e.batal()
	var di: String = d.lokasi[0]
	w.sim.s.hour = clampf(11.0, float(d.kondisi.get("jam", [0, 24])[0]) + 0.1, float(d.kondisi.get("jam", [0, 24])[1]) - 0.3)
	var tuan := _orang(func(m): return not m.anak() and Tempat.hunian(m.rumah) and not m.gaya in Obrolan.PELAYAN)
	var rumah: String = tuan.rumah
	w.pindah((Tempat.pintu(rumah) + Vector2(20, 56)) if di == "rumah" else Tempat.titik(TITIK[di]) + Vector2(0, 26))
	_maju(0.2)
	_tahan()
	var l := {}
	var pakai := []
	for h: String in d.peserta:
		var y: Dictionary = d.peserta[h]
		var n: Warga = null
		if y.get("anak", false): n = _orang(func(m): return m.anak(), pakai)
		elif y.get("jual", false): n = _orang(func(m): return m.gaya in Obrolan.PELAYAN, pakai)
		elif h == "a" and d.pemicu.jenis == "tamu": n = tuan
		else:
			for id in DEWASA:
				if not w.penduduk.per_id[id] in pakai and w.penduduk.per_id[id].gaya != "tamu" and not (d.pemicu.jenis == "tamu" and w.penduduk.per_id[id].rumah == rumah):
					n = w.penduduk.per_id[id]
					break
		pakai.append(n)
		l[h] = n
	var tempat: String = TITIK[di] if di != "jalan" else "patroli:1"
	if di == "rumah": tempat = "@1,1"
	var at := {"a": Vector2(-34, -18), "b": Vector2(40, -12), "c": Vector2(10, 22)}
	for h in l: _taruh(l[h], at[h], tempat if h != "b" or di != "jalan" else TITIK.umum)
	if d.pemicu.jenis == "tamu":
		l.a._mulai(["pulang:" + l.a.rumah, ""])
		l.a.pos = l.a.home
		l.a._masuk(true)
		l.a._cek = 90.0
	if d.pemicu.jenis == "papasan": l.b.path = PackedVector2Array([l.b.pos + Vector2(160, 4)])
	elif di == "jalan": l.b.place = "@1,1" if "rumah" in d.lokasi else l.b.place
	var s := w.sim.s
	s.relasi = {}
	s.kampung = {}
	for x in pakai:
		for y in pakai:
			if x != y: s.akrab[Sosial.kunci(x.id, y.id)] = 30.0
	if d.jenis == "damai": Sosial.berselisih(s, l.a.id, l.b.id, "makanan")
	var saksi: Array = [_orang(func(m): return m.gaya == "warga" or not m.anak(), pakai)]
	saksi.append(_orang(func(m): return m.anak(), pakai + saksi))
	for i in saksi.size(): _taruh(saksi[i], Vector2(-70 + i * 140, 44), tempat)
	w.penduduk.tick(0.001, w.view, true)
	if d.pemicu.jenis == "tamu": l.a.di = l.a.rumah              # jam kerjanya boleh berkata lain, di uji ini ia sedang di rumah
	return l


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
	var orang: Array = d.peserta.keys() + ["p"]
	for x in l:
		n += 1
		yes(LANGKAH.has(x[0]) and x.size() >= LANGKAH[x[0]], "%s: langkah %s dikenal" % [apa, str(x).left(60)])
		match x[0]:
			"kata":
				yes(x[1] in orang and x[2] is Array and not x[2].is_empty(), apa + ": ada yang mengucapkannya")
				for t: String in x[2]: yes(t.length() < 110 and not t.contains("  ") and not t.contains("—"), "%s: kalimatnya muat di balon: %s" % [apa, t])
			"gerak":
				yes(x[1] in orang, apa + ": pelakunya ada")
				yes(Orang.LAJU.has(x[2]) or x[2] in ["lari", "tawa"], "%s: gerak %s dikenal" % [apa, x[2]])
				for id in DEWASA: yes(w.penduduk.per_id[id].bisa(x[2]) != "", "%s: %s bisa %s" % [apa, id, x[2]])
			"ke":
				for y in x[1]: yes(y[0] in orang, apa + ": yang berjalan ada")
			"bantu", "tanya":
				for c in ([x[4]] if x[0] == "bantu" else x[3].map(func(j): return j[1])): yes(d.get("cabang", {}).has(c), "%s: cabang %s ada" % [apa, c])
				for c in ([x[3]] if x[0] == "bantu" else x[3].map(func(j): return j[2])): yes(Art.has("ikon/" + c), "%s: ikon %s ada" % [apa, c])
			"bunyi": yes(ResourceLoader.exists("res://audio/komedi/%s.ogg" % x[1]), "%s: bunyi %s ada" % [apa, x[1]])
			"benda", "pegang": yes(Art.has(x[1] if x[0] == "benda" else x[2]), "%s: barang %s ada" % [apa, x])
			"emot": yes(Art.has("ikon/" + x[2]), "%s: ikon %s ada" % [apa, x[2]])
			"reaksi": yes(Db.meme.sorak.has(x[1] if x.size() > 1 else d.reaksi), apa + ": jenis reaksinya ada")
			"selisih": yes(Db.kampung.soal.has(x[3]), "%s: soal %s ada" % [apa, x[3]])
	return n


func uji_naskah() -> bool:
	await _siap()
	var id := {}
	var per := {}
	for d in Db.kampung.adegan:
		yes(not id.has(d.id), d.id + ": namanya hanya satu")
		id[d.id] = true
		per[d.jenis] = int(per.get(d.jenis, 0)) + 1
		for x in ["judul", "pemicu", "lokasi", "peserta", "kondisi", "l", "reaksi", "komentar", "akhir", "jeda"]: yes(d.has(x), "%s: punya %s" % [d.id, x])
		yes(d.pemicu.jenis in ["dekat", "papasan", "layan", "tamu"] and float(d.pemicu.jarak) > 0.0 and float(d.jeda) > 0.0, d.id + ": pemicu dan jedanya sah")
		for x in d.lokasi: yes(x in TITIK, "%s: lokasi %s dikenal" % [d.id, x])
		yes(d.peserta.has("a") and d.peserta.has("b") and Db.kampung.jenis.has(d.jenis), d.id + ": pesertanya ada")
		yes(d.akhir.size() >= 2 and d.akhir[-1].bila.is_empty(), d.id + ": penyelesaiannya beragam dan selalu ada yang cocok")
		var n := _periksa(d.l, d, d.id)
		for c in d.get("cabang", {}): n += _periksa(d.cabang[c], d, d.id + "/" + c)
		for a in d.akhir: n += _periksa(a.l, d, d.id + "/" + a.nama)
		yes(n >= 20, "%s: %d langkah" % [d.id, n])
	for j in ["salah_paham", "warung", "jalan", "kebun", "kunjungan", "damai"]: yes(int(per.get(j, 0)) >= 3, "golongan %s ada %d" % [j, per.get(j, 0)])
	return true


# ---------------------------------------------------------------- setiap adegan dimainkan
func _mainkan(dari: int, sampai: int) -> void:
	await _siap()
	var rinci := OS.has_environment("RINCI")
	for i in range(dari, mini(sampai, Db.kampung.adegan.size())):
		var asli: Dictionary = Db.kampung.adegan[i]
		if OS.has_environment("HANYA") and asli.id != OS.get_environment("HANYA"): continue
		_panggung(asli)
		var ketemu := k.coba(asli.id)
		eq(ketemu, asli.id, asli.id + ": pemicunya menemukan pemeran sendiri")
		if ketemu == "" and rinci: print("    sekitar: ", k._sekitar().map(func(l): return l.map(func(n): return [n.id, n.place, n.terpaku()])), " rumah dekat ", w._dekat_rumah())
		k.batal()
		var jalur: Array = asli.akhir.map(func(a): return a.nama) + asli.get("cabang", {}).keys().map(func(c): return ">" + c)
		for j: String in jalur:
			var d: Dictionary = asli.duplicate(true)
			if not j.begins_with(">"): d.akhir = d.akhir.filter(func(a): return a.nama == j).map(func(a): return {"nama": a.nama, "bila": {}, "l": a.l})
			var l := _panggung(d)
			k.main(d, l, d.lokasi[0])
			var anim := {}
			var ucap := {}
			var tolong := [false]
			var langsung: bool = j.begins_with(">") and not d.l.any(func(x): return x[0] == "bantu" and x[4] == j.substr(1))
			var t := _tonton(95.0, func():
				if k.kini.is_empty(): return
				for n: Warga in k.kini.orang: anim[n.anim] = true
				for b in w.penduduk.balon._balon: ucap[" ".join(b.baris)] = true
				if j.begins_with(">") and not tolong[0] and not k.kini.bantu.is_empty():
					var q := k.sasaran()
					yes(q.size() == 1 and q[0].jenis == "kampung" and not (q[0].teks as String).contains("{"), d.id + ": tombol bantunya muncul")
					k.pakai()
					tolong[0] = true
				if k.kini.has("dialog") and k.kini.jawab == "": k.jawab(j.substr(1) if langsung else d.cabang.keys()[-1]))
			var apa: String = d.id + "/" + j
			yes(t > 5.0 and t < 75.0, "%s: selesai dalam %.1f detik" % [apa, t])
			if j.begins_with(">"): yes(tolong[0], apa + ": pemain sempat ikut")
			yes(anim.size() >= 5, "%s: bergerak, bukan hanya bicara: %s" % [apa, anim.keys()])
			yes(ucap.size() >= 4 and not ucap.keys().any(func(x): return (x as String).contains("{")), "%s: %d ucapan utuh" % [apa, ucap.size()])
			yes(w.sim.s.kampung.nanti.has(d.id) and not DramaWarga.boleh(w.sim.s, asli, l.a.id, l.b.id), apa + ": berjeda sebelum boleh muncul lagi")
			for h in l:
				var n: Warga = l[h]
				yes(not n.cakap and n.tugas.is_empty() and not n.dikendali and n._pegang == null, "%s: %s kembali bebas" % [apa, n.id])
				yes(n.inside or not w.grid.blocked(n.pos, Vector2(3, 3)), "%s: %s tidak menembus benda di %s" % [apa, n.id, n.pos])
			yes(k._barang.is_empty() and k.kini.is_empty(), apa + ": panggungnya bersih")
			if rinci: print("    %-12s %-14s %5.1f dtk  gerak %d  ucapan %d  %s" % [d.id, j, t, anim.size(), ucap.size(), Sosial.status(w.sim.s, l.a.id, l.b.id)])


func uji_adegan_1() -> bool:
	await _mainkan(0, 6)
	return true


func uji_adegan_2() -> bool:
	await _mainkan(6, 12)
	return true


func uji_adegan_3() -> bool:
	await _mainkan(12, 17)
	return true


func uji_adegan_4() -> bool:
	await _mainkan(17, 99)
	return true


# ---------------------------------------------------------------- hidup sendiri
## Sesiang penuh tanpa disuruh: pemain berdiri di beberapa tempat ramai. Dramanya muncul sendiri, beragam, berjeda, dan orangnya kembali.
func uji_sendiri() -> bool:
	await _siap(8.0)
	for e: Drama in w.panggung(): e._jeda = 6.0
	var main := []
	var aktif := ""
	var t := 0.0
	var bersama := 0
	for at in ["pasar_desa", "warung", "lapangan", "kafe", "kebun", "toko"]:
		w.pindah(Tempat.titik(at) + Vector2(0, 40))
		for i in 1000:
			w.sim.advance(0.1)                             # jam ikut berjalan seperti di permainan, supaya warga berpindah menurut jadwalnya
			_maju(0.1)
			t += 0.1
			if i % 200 == 0: _cerah()
			if w.beradegan() and w.panggung().filter(func(e): return e.sibuk()).size() > 1: bersama += 1
			var kini: String = k.kini.get("id", "")
			if kini != "" and kini != aktif: main.append([kini, w.penduduk.per_id.size(), k._tempat_kini])
			aktif = kini
	if OS.has_environment("RINCI"): print("    ", main.map(func(x): return x[0] + "@" + x[2]))
	yes(main.size() >= 5, "dalam %.0f detik muncul %d drama warga" % [t, main.size()])
	var beda := {}
	for x in main: beda[x[0]] = true
	yes(beda.size() >= main.size() * 0.7, "%d dari %d adegan berbeda" % [beda.size(), main.size()])
	for i in range(1, main.size()): yes(main[i][0] != main[i - 1][0], "%s tidak berulang dua kali berturut-turut" % main[i][0])
	eq(bersama, 0, "dua panggung tidak pernah berebut penonton pada saat yang sama")
	k.batal()
	for e: Drama in w.panggung(): e.batal()
	for n: Warga in w.penduduk.semua: yes(not n.dikendali and not n.cakap or n.talking > 0.0 or w.penduduk.obrolan.jalan.any(func(o): return n in [o.a, o.b]), n.id + " tidak tertinggal di panggung")
	return true


func uji_gangguan() -> bool:
	await _siap()
	var d: Dictionary = DramaWarga.def("ember")
	# pemain lari menerobos: ditegur sekali, adegannya tetap jalan
	var l := _panggung(d)
	k.main(d, l, d.lokasi[0])
	_maju(2.5)
	for i in 40:
		w.player.pos = l.a.pos + Vector2(4, 0)
		w.player.speed_now = 80.0
		k._diganggu()
		_maju(0.1)
	yes(k._terganggu and k.sibuk(), "pemain menerobos: ditegur, adegannya diteruskan")
	yes(_tonton() > 0.0, "lalu selesai seperti biasa")
	# pemain pergi jauh: dibubarkan rapi
	l = _panggung(d)
	k.main(d, l, d.lokasi[0])
	_maju(4.0)
	w.pindah(Tempat.titik("sawah"))
	_maju(0.3)
	yes(not k.sibuk(), "pemain pergi jauh: adegannya dibubarkan")
	yes(float(w.sim.s.kampung.nanti.get(d.id, -1.0)) > Kejadian.sekarang(w.sim.s), "yang terputus tidak langsung diulang dari awal")
	for h in l: yes(not l[h].cakap and not l[h].dikendali and l[h]._pegang == null, h + " bebas lagi")
	# pemain mengajak bicara salah satunya
	l = _panggung(d)
	k.main(d, l, d.lokasi[0])
	_maju(3.0)
	l.a.talking = 1.0
	_maju(0.1)
	yes(not k.sibuk(), "diajak bicara pemain: adegannya berhenti")
	# yang di luar adegan tidak ikut berhenti saat pemain lewat
	l = _panggung(d)
	k.main(d, l, d.lokasi[0])
	_maju(4.0)
	var jalan := w.penduduk.semua.filter(func(n): return not n.path.is_empty()).size()
	yes(jalan >= 2, "warga lain tetap beraktivitas: %d orang sedang berjalan" % jalan)
	k.batal()
	return true


## Akibatnya tinggal: berselisih, mempengaruhi obrolan, lalu berdamai; semuanya ikut tersimpan.
func uji_hubungan() -> bool:
	await _siap()
	var s := w.sim.s
	var d: Dictionary = DramaWarga.def("bakwan").duplicate(true)
	d.akhir = d.akhir.filter(func(a): return JSON.stringify(a.l).contains("selisih")).map(func(a): return {"nama": a.nama, "bila": {}, "l": a.l})
	yes(not d.akhir.is_empty(), "drama bakwan bisa berakhir berselisih")
	var l := _panggung(d)
	eq(Sosial.status(s, l.a.id, l.b.id), "teman", "awalnya teman")
	k.main(d, l, d.lokasi[0])
	_tonton()
	eq(Sosial.status(s, l.a.id, l.b.id), "selisih", "sesudah rebutan bakwan mereka berselisih")
	yes(Batin.emosi(s, l.a.id) in ["marah", "tersinggung", "sedih"] or Batin.emosi(s, l.b.id) in ["marah", "tersinggung", "sedih"], "perasaannya ikut berubah: %s dan %s" % [Batin.emosi(s, l.a.id), Batin.emosi(s, l.b.id)])
	for j in ["ember", "tegur", "foto"]: yes(not DramaWarga.boleh(s, DramaWarga.def(j), l.a.id, l.b.id, true), "yang sedang berselisih tidak ikut adegan " + j)
	yes(DramaWarga.boleh(s, DramaWarga.def("gengsi"), l.a.id, l.b.id, true), "tetapi bisa masuk adegan berdamai")
	var c := (SaveCodec.decode(SaveCodec.encode(s)).state as GameState)
	eq(Sosial.status(c, l.a.id, l.b.id), "selisih", "perselisihannya ikut tersimpan")
	for x in ["nanti", "pasang", "kabar"]: eq(c.kampung[x], s.kampung[x], "catatan dramanya ikut tersimpan: " + x)
	eq(int(c.kampung.lihat.bakwan), 1, "termasuk yang sudah ditonton")
	s.kampung = {"nanti": {"tidak_ada": 3, "ember": "rusak"}, "pasang": 7, "kabar": [3, "ember"]}
	DramaWarga.rapikan(s)
	eq(s.kampung, {"nanti": {}, "pasang": {}, "lihat": {}, "kabar": ["ember"]}, "simpanan rusak dirapikan, bukan dibuang semua")
	var damai: Dictionary = DramaWarga.def("sogok").duplicate(true)
	damai.akhir = damai.akhir.filter(func(a): return JSON.stringify(a.l).contains("\"damai\"")).map(func(a): return {"nama": a.nama, "bila": {}, "l": a.l})
	var m := _panggung(damai)
	eq(Sosial.status(s, m.a.id, m.b.id), "selisih", "awalnya berselisih")
	k.main(damai, m, damai.lokasi[0])
	_tonton()
	yes(Sosial.status(s, m.a.id, m.b.id) != "selisih", "sesudah disogok makanan mereka berbaikan: " + Sosial.status(s, m.a.id, m.b.id))
	var n := int(s.stats.get("drama_warga", 0))
	yes(n >= 1, "tercatat %d drama yang ditonton" % n)
	return true


func uji_bahasa() -> bool:
	await _siap()
	var id := {}
	var gali := func(x, f) -> void:
		if x is Array:
			for y in x: f.call(y, f)
		elif x is Dictionary:
			for y in x.values(): f.call(y, f)
		elif x is String and x.contains(" "): id[x] = true
	var d: Dictionary = Db.load_json("dramok_warga")
	gali.call(d, gali)
	yes(id.size() > 300, "%d kalimat drama warga" % id.size())
	var kata: Dictionary = Db.load_json("en")
	for t in id: yes(kata.has(t) or t.begins_with("["), "ada terjemahannya: " + t)
	return true


## Mutu gambar diturunkan dan dinaikkan di tengah adegan: lembar gerak pergaulan dilepas, tidak ada gambar yang hilang, adegannya tetap selesai.
func uji_mutu() -> bool:
	await _siap()
	var mutu: String = Settings.values.mutu
	for id in ["ember", "bakwan", "tegur", "kumat"]:
		var d: Dictionary = DramaWarga.def(id)
		Settings.values.mutu = "tinggi"
		Settings.berubah.emit()
		yes(Art.has("rina/debat/s/0"), "mutu tinggi: gerak lengkap")
		var l := _panggung(d)
		k.main(d, l, d.lokasi[0])
		var hilang := [0]
		var t := 0.0
		while k.sibuk() and t < 90.0:
			_maju(0.1)
			t += 0.1
			if int(t * 10.0) % 37 == 0:
				Settings.values.mutu = "hemat" if Settings.values.mutu == "tinggi" else "tinggi"
				Settings.berubah.emit()
			for n: Warga in k.kini.get("orang", []):
				if not n.punya(n.anim) and n.varian == "": hilang[0] += 1
		yes(t < 90.0, "%s: selesai dalam %.1f detik" % [id, t])
		eq(hilang[0], 0, id + ": tidak ada gambar yang hilang")
	Settings.values.mutu = "hemat"
	Settings.berubah.emit()
	yes(not Art.has("rina/debat/s/0"), "mutu hemat: lembarnya benar-benar dilepas")
	Settings.values.mutu = mutu
	Settings.berubah.emit()
	return true


## Setiap orang dan tokoh punya alat musik bicaranya sendiri, semua berkasnya ada, dan volumenya mengikuti Pengaturan.
func uji_suara() -> bool:
	await _siap()
	var alat := {}
	for n: Warga in w.penduduk.semua + w.meme.tokoh.values():
		var e := Celoteh.suara_dari(n)
		alat[e[0]] = int(alat.get(e[0], 0)) + 1
		yes(e[1] > 0.7 and e[1] < 1.7, "%s: nadanya wajar" % n.id)
		for t in ["Hah?", "Ember itu kok kenal sama saya?", "Semua ember di desa ini lecetnya di kiri, jadi jangan menuduh!"]: yes(ResourceLoader.exists("res://audio/%s.ogg" % Celoteh.alunan(e[0], t)), n.id + ": alunannya ada")
	eq(alat.size(), 6, "enam alat dipakai: %s" % [alat])
	Sfx.enabled = true
	var b: float = Settings.values.celoteh
	Settings.values.celoteh = 1.0
	Celoteh.ucap(w.penduduk.semua[0], "Halo!", 0.5)
	var keras: float = Sfx._omong.volume_db
	Settings.values.celoteh = 0.3
	Celoteh.ucap(w.penduduk.semua[0], "Halo!", 0.5)
	yes(Sfx._omong.volume_db < keras - 6.0, "digeser pelan di Pengaturan: lebih pelan (%.1f ke %.1f dB)" % [keras, Sfx._omong.volume_db])
	Sfx._omong.stream = null
	Settings.values.celoteh = 0.0
	Celoteh.ucap(w.penduduk.semua[0], "Halo!", 0.5)
	yes(Sfx._omong.stream == null, "dimatikan: tidak berbunyi")
	Settings.values.celoteh = b
	Sfx.enabled = false
	return true
