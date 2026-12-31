class_name Duo
extends Drama
## Panggung Reza Auditore dan Ladesh Gimank. Naskahnya dari data/dramok.json, pilihannya dari Dramok, langkah dasarnya dari Drama.
## Adegan berjalan sendiri di mana pun keduanya terlihat; pemain boleh menonton, ikut campur, atau lewat saja. Ucapannya berupa balon:
## tidak ada suara potongan. Satu-satunya suara mereka ialah rekaman utuh adegan DRAMOK, kalau berkasnya dipasang (lihat FilmDramok).
##
## Pelaku: "r" Reza, "l" Ladesh, "w" warga terdekat, "p" pemain. Titik: "r", "r+40,0", "sofa_a" (tempat duo_sofa_a), atau nama tempat.
## Langkah: suara (ucapan singkat dari data/suara_duo.json), kata, gerak, emot, hadap, tunggu, bunyi, ke, rapat, kejar, luncur, banting, galon,
## benda, saksi, ramai, bantu, tanya, nilai, cabang, urut (langkah menurut detiknya),
## serta acak, ulang, dan jika yang sudah diputuskan sebelum adegannya dimulai.

const JEDA_ADEGAN := [15.0, 34.0]
const JARAK_LIHAT := 250.0
const REKAMAN := "dramok_penuh"    ## suara utuh adegan DRAMOK, hanya ada di paket pribadi
const LEPAS := 0.66                ## detik ke berapa galonnya lepas dari tangan
const SEKALI := 1.08               ## lamanya satu bantingan

var r: Warga
var l: Warga
var galon: Array[Galon] = []
var _diam := 0.0                   ## lama pemain berdiri menonton
var _jendela := {}                 ## id -> titik di depan rumahnya, untuk bersuara dari dalam rumah
var otomatis := true               ## DRAMOK boleh mulai sendiri saat pertama kali didekati. Uji mematikannya supaya bagian lain tidak terpotong
var _umur := 0.0
var _lihat := 0.0


func siapkan(world: World) -> void:
	super(world)
	saluran = "duo"
	otomatis = not (Engine.get_main_loop() as SceneTree).root.has_meta("tes")
	r = w.penduduk.per_id[Dramok.DUO[0]]
	l = w.penduduk.per_id[Dramok.DUO[1]]
	for n in [r, l]:
		var j := Node2D.new()
		j.position = Tempat.pintu(n.rumah) + Vector2(0, -8)
		w.sorted.add_child(j)
		_jendela[n.id] = j
	_jeda = 8.0


# ---------------------------------------------------------------- ucapan dan bunyi
## Kerasnya suara di titik itu menurut jaraknya dari pemain, 0 sampai 1.
func keras(at: Vector2) -> float:
	return clampf(1.25 - at.distance_to(w.player.pos) / 330.0, 0.0, 1.0)


func badan(n: Warga) -> Node2D:
	return _jendela[n.id] if n.inside else n


## Ucapan singkat untuk `kunci`, nama lengkap ("debat0") atau golongannya ("tawa"): [teks, lama], atau [] kalau tidak ada.
static func ucapan(id: String, kunci: String) -> Array:
	var bank: Dictionary = Db.suara_duo.get(id, {})
	var pilihan := [kunci] if bank.has(kunci) else bank.keys().filter(func(k): return (k as String).rstrip("0123456789") == kunci)
	return [] if pilihan.is_empty() else bank[pilihan[randi() % pilihan.size()]]


## Tampilkan satu ucapan singkat. Kembali lamanya.
func suara(n: Warga, kunci: String) -> float:
	var e := ucapan(n.id, kunci)
	if e.is_empty(): return 0.0
	w.penduduk.balon.ucap(badan(n), e[0], float(e[1]) + 0.5)
	return float(e[1])


## Rekaman utuhnya sedang terdengar: bunyi galon dan bantingannya sudah ada di sana.
func merekam() -> bool:
	return kini.get("urut", {}).get("rekam", false)


func bunyi(n: String, at: Vector2, k := 1.0) -> void:
	var v := keras(at) * k * 0.8
	if v > 0.03 and not merekam(): Sfx.play("duo/" + n, v, 0.05)


# ---------------------------------------------------------------- setiap bingkai
func tick(delta: float) -> void:
	for i in range(galon.size() - 1, -1, -1):
		if not galon[i].tick(delta, w.player):
			galon[i].queue_free()
			galon.remove_at(i)
	if not kini.is_empty():
		if not _utuh():
			batal()
			return
		_umur += delta
		if _terlihat(): _lihat += delta
		_jalankan(delta)
		return
	w.penduduk.obrolan.panggung = Vector2.INF
	_jeda -= delta
	_cek -= delta
	var d := minf(r.pos.distance_to(w.player.pos) if r.visible else 9999.0, l.pos.distance_to(w.player.pos) if l.visible else 9999.0)
	_diam = _diam + delta if d < 120.0 and w.player.speed_now < 2.0 and w.control else 0.0
	if _cek > 0.0: return
	_cek = 0.7
	if not luang(): return
	if perdana(d): return
	if _diam > 3.0 and _jeda > 0.0 and _jeda < 26.0 and Dramok.boleh(w.sim.s, Dramok.def("hening"), konteks(true)):
		coba("hening")
	elif _jeda <= 0.0:
		_jeda = 2.5
		coba()


## Desa sedang tenang: tidak ada keadaan darurat, tugas, atau sorotan kamera.
func luang() -> bool:
	var s := w.sim.s
	return s.kejadian.is_empty() and not Tugas.ada(s) and (w.sinema == null or not w.sinema.aktif) and w.tumpang.m == null


## Pertama kali pemain mendekat: DRAMOK diputar. Dengan filmnya kalau ada, kalau tidak dimainkan langsung di halaman mereka.
func perdana(jarak: float) -> bool:
	var s := w.sim.s
	if not otomatis or jarak > 130.0 or not w.control or w.player.vehicle != "" or w.raga.sibuk() or Dramok.siap(s).isyarat.has("dramok"): return false
	if FilmDramok.ada():
		w.minta.emit("film", "")
		return true
	if konteks(true).di != "halaman": return false
	return coba("dramok") != ""


func _terlihat() -> bool:
	return (badan(r).position.distance_to(w.player.pos) < JARAK_LIHAT or badan(l).position.distance_to(w.player.pos) < JARAK_LIHAT) and w.player.visible


## Pelakunya masih bisa bermain: tidak masuk rumah, naik kendaraan, atau ditinggal jauh.
func _utuh() -> bool:
	for n: Warga in kini.orang:
		if n.naik or n.inside != (kini.def.get("di", []) == ["rumah"]): return false
		if badan(n).position.distance_to(w.player.pos) > 1100.0: return false
	return true


# ---------------------------------------------------------------- memilih
func siap_main(n: Warga, sela := false) -> bool:
	return n.visible and not n.inside and not n.naik and n.tugas.is_empty() and (not n.cakap or sela and w.penduduk.obrolan.sedang(n)) and n.talking <= 0.0 and n._aksi_sisa <= 0.0 and not n.antre \
		and (n.path.is_empty() or Dramok.golongan(n.place) == "jalan") and n.mode in ["", "patroli"] and w.view.grow(70).has_point(n.pos)


## Keadaan sekitar untuk Dramok.pilih. `sela`: obrolan biasa mereka dengan warga boleh diputus, karena pemain yang memancing.
func konteks(sela := false) -> Dictionary:
	var k := {"di": "", "sendiri": "", "pemain": 9999.0, "diam": _diam, "saksi": 0}
	var a := siap_main(r, sela)
	var b := siap_main(l, sela)
	if a and b and r.pos.distance_to(l.pos) < 210.0:
		var gr := Dramok.golongan(r.place)
		var gl := Dramok.golongan(l.place)
		k.di = gr if gr == gl else "jalan"
	elif r.inside and l.inside and r.di == r.rumah and l.di == l.rumah and Tempat.titik("duo_halaman").distance_to(w.player.pos) < 260.0:
		k.di = "rumah"
	elif a != b:
		var n := r if a else l
		k.sendiri = "r" if a else "l"
		k.di = Dramok.golongan(n.place)
	else: return k
	var at := badan(r).position if a or r.inside else l.pos
	k.pemain = minf(at.distance_to(w.player.pos), l.pos.distance_to(w.player.pos) if b else 9999.0) if w.player.visible and w.player.vehicle == "" else 9999.0
	k.saksi = _penonton(at).size()
	return k


## Warga lain yang bebas di sekitar titik itu, yang terdekat lebih dulu.
func _penonton(at: Vector2, jauh := 190.0) -> Array:
	var o := w.penduduk.tampak.filter(func(n): return n != r and n != l and n.gaya != "tamu" and n.bebas() and n.pos.distance_to(at) < jauh)
	o.sort_custom(func(a, b): return a.pos.distance_squared_to(at) < b.pos.distance_squared_to(at))
	return o


## Mulai satu adegan. `paksa` menyebut adegannya, untuk pancingan pemain dan pengujian. Kembali id-nya, atau "".
func coba(paksa := "") -> String:
	var k := konteks(paksa != "")
	if k.di == "": return ""
	var d := {}
	if paksa == "":
		d = Dramok.pilih(w.sim.s, k, randf)
	else:
		d = Dramok.def(paksa)
		if not d.is_empty() and not Dramok.boleh(w.sim.s, d, k, true): d = {}
	if d.is_empty(): return ""
	return d.id if main(d) else ""


func main(d: Dictionary) -> bool:
	var pelaku := [r, l] if not d.has("sendiri") else [r if siap_main(r, true) else l]
	var peran := {"r": r, "l": l}
	if d.get("syarat", {}).has("saksi"):
		var o := _penonton(pelaku[0].pos)
		if o.is_empty(): return false
		peran["w"] = o[0]
	if d.get("warga", false): pelaku.append(peran.w)
	if d.has("sendiri"): peran["x"] = pelaku[0]
	batal()
	if not pelaku[0].inside: w.penduduk.obrolan.beri_panggung(pelaku[0].pos)
	if d.id == "dramok": Dramok.siap(w.sim.s).isyarat["dramok"] = 1
	mulai(d.id, pelaku, [])
	kini["def"] = d
	kini["peran"] = peran
	kini["hasil"] = {}
	kini["nama"] = {"pemain": w.sim.s.player_name, "w": peran.w.def.nama if peran.has("w") else "", "sw": NpcLogic.sapa(peran.w.def) if peran.has("w") else "", "x": pelaku[0].def.nama}
	_umur = 0.0
	_lihat = 0.0
	var awal := []
	if d.get("di", []) != ["rumah"] and not d.get("tetap", false):
		if not d.has("sendiri"): awal.append(["rapat"])
		elif pelaku[0].terpaku(): awal.append(["ke", [["x", "x+0,20"]], 8])
	kini.l = _susun(awal + d.l)
	return true


## Hentikan adegan dan bersihkan panggungnya.
func batal() -> void:
	if r == null: return
	_hening()
	super()
	_jeda = maxf(_jeda, 8.0)


## Hentikan rekamannya dan kembalikan musik.
func _hening() -> void:
	if merekam():
		Sfx.rekaman("")
		Sfx.redam = 1.0


func _lepas(n: Warga) -> void:
	n.gaya_jalan = ""
	n.dikendali = false
	super(n)


func _selesai() -> void:
	var d: Dictionary = kini.def
	var id: String = kini.id
	var s := w.sim.s
	var lihat := _lihat >= _umur * 0.5 and _lihat > 1.5
	var baru: bool = lihat and not Dramok.siap(s).lihat.has(id)
	_hening()
	super()
	Dramok.catat(s, id, lihat)
	if lihat and not d.has("sendiri"): _obrolkan(id)
	if baru and Dramok.rahasia(d):
		w.sim.kabar.emit("toast", {"teks": Db.t("Dramok rahasia: %s") % d.judul, "ikon": "tawa"})
		w.sim.gain_xp(25)
	_jeda = randf_range(JEDA_ADEGAN[0], JEDA_ADEGAN[1]) * float(d.get("istirahat", 1.0))


## Sesudah tontonan selesai, satu warga di sekitar menimpali.
func _obrolkan(_id: String) -> void:
	if randf() < 0.45: return
	var o := _penonton(r.pos)
	if not o.is_empty(): kata(o[0], Db.dramok.timpal)


# ---------------------------------------------------------------- menyusun langkah
func orang(k: String) -> Variant:
	return w.player if k == "p" else kini.peran.get(k)


## "r+40,0" menjadi titik di dunia yang tidak menabrak apa-apa.
func letak(k: String) -> Vector2:
	var geser := Vector2.ZERO
	var i := -1
	for j in range(1, k.length()):
		if k[j] in "+-":
			i = j
			break
	if i > 0:
		geser = Vector2(float(k.substr(i).get_slice(",", 0)), float(k.get_slice(",", 1)))
		k = k.left(i)
	var o: Variant = orang(k)
	var at: Vector2 = (badan(o) as Node2D).position if o is Warga else (o.pos if o != null else Tempat.titik("duo_" + k if Db.map.tempat.has("duo_" + k) else k))
	if o is Warga and not o.inside: at = o.pos
	return at if geser == Vector2.ZERO else w.grid.unstuck(at + geser, Warga.BADAN)


func _susun(langkah: Array) -> Array:
	var out := []
	for x: Array in langkah:
		match x[0]:
			"acak": out.append_array(_susun(x[1 + randi() % (x.size() - 1)]))
			"ulang":
				for i in int(x[1]): out.append_array(_susun(x[2]))
			"jika":
				var ya := _cocok(x[1])
				if ya: out.append_array(_susun(x[2]))
				elif x.size() > 3: out.append_array(_susun(x[3]))
			"ke":                                      # ["ke", [[orang, titik, "lari"/"jalan", gaya], ...], jarak]
				var e := []
				for y in x[1]:
					var n: Warga = orang(y[0])
					var satu := [n, Vector2.ZERO, y.size() > 2 and y[2] == "lari"]
					e.append(satu)
					out.append(["lalu", func():                  # titiknya dihitung sekali saat langkahnya mulai, jadi "r+40,0" tidak ikut bergeser
						satu[1] = letak(y[1])
						n.gaya_jalan = y[3] if y.size() > 3 else ""])
				out.append(["ke", e, float(x[2]) if x.size() > 2 else 12.0])
				for y in x[1]:
					if (y[1] as String).begins_with("sofa_"):    # tepat di bantalannya, bukan di pinggir sofa
						out.append(["lalu", func():
							orang(y[0]).pos = letak(y[1])
							orang(y[0]).position = orang(y[0]).pos.round()])
			"bantu":                                   # ["bantu", orang, teks, ikon, cabang, detik]
				out.append(["bantu", orang(x[1]), x[2], x[3], _ke_cabang.bind(x[4]), float(x[5]) if x.size() > 5 else 5.0])
			"tanya":                                   # ["tanya", orang, [kalimat], [[jawaban, cabang, ikon], ...], raut]
				out.append(["dialog", _dialog.bind(x)])
				out.append(["lalu", func(): if kini.get("jawab", "") != "": _ke_cabang(kini.jawab)])
			_: out.append(x)
	return out


func _cocok(y: Dictionary) -> bool:
	var s := w.sim.s
	if y.has("suasana") and not Dramok.suasana(s) in y.suasana: return false
	if y.has("dekat") and Dramok.dekat(s) < float(y.dekat): return false
	if y.has("pemain") and w.player.pos.distance_to(badan(r).position) > float(y.pemain): return false
	if y.has("malam") and (s.hour >= 18.5 or s.hour < 5.5) != y.malam: return false
	return true


func _ke_cabang(k: String) -> void:
	var d: Dictionary = kini.def
	if d.get("cabang", {}).has(k): cabang(_susun(d.cabang[k]))


func _dialog(ui: Antarmuka, x: Array) -> Dialog:
	var n: Warga = orang(x[1])
	var teks: String = (x[2][randi() % x[2].size()] as String).format(kini.nama)
	var g := Dialog.new(ui, n.id, [teks], x[3].map(func(j): return [j[0], jawab.bind(j[1]), j[2]]))
	g.raut = x[4] if x.size() > 4 else "biasa"
	g.boleh_pergi = false
	return g


# ---------------------------------------------------------------- langkah khusus
func _langkah(x: Array, baru: bool) -> bool:
	var t: float = kini.t
	var n: Variant = orang(x[1]) if x.size() > 1 and x[1] is String and x[0] in ["suara", "kata", "gerak", "gaya", "emot", "hadap", "luncur", "banting", "galon", "jalan", "ledak"] else null
	match x[0]:
		"suara":                           # ["suara", orang, voice line, tunggu]
			if baru: kini["lama"] = suara(n, x[2])
			return t >= (float(x[3]) if x.size() > 3 else float(kini.lama) + 0.15)
		"kata":                            # ["kata", orang, [kalimat], tunggu]
			if baru:
				var teks: String = (x[2][randi() % x[2].size()] as String).format(kini.nama)
				kini["lama"] = 1.0 + teks.length() * 0.047
				kata(n if not n is Warga else badan(n), teks, kini.nama)
				if n is Warga and not n.inside and not n.terpaku() and n.anim in ["diam", "debat"] and n.punya("bicara"): n.set_anim("bicara")
			if t < (float(x[3]) if x.size() > 3 else float(kini.lama)): return false
			if n is Warga and n.anim == "bicara": n.set_anim("diam")
			return true
		"gerak":
			if baru: gerak(n, x[2])
			return t >= (float(x[3]) if x.size() > 3 else 0.0)
		"emot":
			if baru: w.penduduk.balon.emot(badan(n), x[2])
			return true
		"hadap":
			if not n.terpaku(): n.face(letak(x[2]) - n.pos)
			return true
		"bunyi":
			bunyi(x[1], badan(r).position if kini.orang.has(r) else l.pos, float(x[2]) if x.size() > 2 else 0.8)
			return true
		"rapat": return _rapat(baru)
		"duduk":                           # yang duduk tetap duduk, yang berdiri berhadapan
			for a: Warga in [r, l]:
				if not a.terpaku(): a.face((l if a == r else r).pos - a.pos)
			return true
		"gaya":                            # seperti gerak, tetapi yang sedang duduk dibiarkan duduk
			if baru and not n.terpaku(): gerak(n, x[2])
			return t >= (float(x[3]) if x.size() > 3 else 0.0)
		"tawa_santai":
			for a: Warga in [r, l]: gerak(a, "tawa_duduk" if a.terpaku() else "ngakak")
			return true
		"kejar": return _kejar(x, baru)
		"luncur": return _luncur(n, x, baru)
		"urut": return _urut(x, baru)
		"jalan":                           # ["jalan", orang, x, y, gaya, laju]: di dalam urut, menuju titik dari tengah halaman
			kini.urut.tuju[n] = [kini.urut.pusat + Vector2(float(x[2]), float(x[3])), x[4] if x.size() > 4 else "", float(x[5]) if x.size() > 5 else 62.0]
			n.dikendali = true
			return true
		"ledak":                           # ["ledak", orang]: TV-nya jatuh dan semuanya berantakan
			var at: Vector2 = n.pos + Vector2(8, 6)
			for i in 26: w.fx.add("ui/debu", at + Vector2(randf_range(-10, 10), randf_range(-14, 2)), Vector2.from_angle(randf() * TAU) * randf_range(16, 92) - Vector2(0, 26), randf_range(0.5, 1.3), [Color("fff1c4"), Color("ffc14d"), Color("f0752b"), Color(0.25, 0.24, 0.27, 0.85)][i % 4])
			for i in 3: w.fx.dust(at + Vector2(i * 14 - 14, 2))
			bunyi("galon_runtuh", at)
			w._shake = maxf(w._shake, 1.1 * keras(at))
			var b := Art.sprite("duo/tv")
			b.position = at.round()
			w.sorted.add_child(b)
			_barang.append(b)
			return true
		"film":                            # tombol untuk melihatnya dari dekat, kalau filmnya ada
			if FilmDramok.ada(): kini.bantu = {"n": r, "teks": Db.t("Tonton dari dekat"), "ikon": "video", "cb": func(): w.minta.emit("film", "")}
			return true
		"banting": return _banting(n, int(x[2]) if x.size() > 2 else 1, baru)
		"galon":                           # ["galon", orang, dorongan x, dorongan y, naik]
			_lempar_galon(n.pos + Vector2(signf(float(x[2])) * 12.0, 1), Vector2(float(x[2]), float(x[3])), float(x[4]), 16.0)
			return true
		"taruh":                           # ["taruh", titik]: galon berdiri di sana
			_tambah_galon(letak(x[1]), true)
			return true
		"runtuh":                          # ["runtuh", titik, banyaknya]: galon berjatuhan
			for i in int(x[2]): _lempar_galon(letak(x[1]) + Vector2(randf_range(-10, 10), randf_range(-3, 5)), Vector2.from_angle(randf() * TAU) * Vector2(110, 46), randf_range(30, 130), 10.0 + i * 9.0)
			bunyi("galon_runtuh", letak(x[1]))
			w._shake = maxf(w._shake, 0.5 * keras(letak(x[1])))
			return true
		"benda":                           # ["benda", gambar, titik]
			var b := Art.sprite(x[1])
			b.position = letak(x[2]).round()
			w.sorted.add_child(b)
			_barang.append(b)
			return true
		"angkut":                          # benda terakhir diambil lagi
			if not _barang.is_empty(): _barang.pop_back().queue_free()
			return true
		"saksi":                           # ["saksi", [kalimat], ikon]
			_saksi(badan(kini.orang[0]).position, kini.orang, x[1], x[2] if x.size() > 2 else "")
			return true
		"ramai":                           # ["ramai", gerak, detik]: semua yang menonton ikut
			for o: Warga in _penonton(kini.orang[0].pos, 230.0):
				if not o.terpaku(): o.face(kini.orang[0].pos - o.pos)
				o.aksi(x[1], float(x[2]) + randf() * 0.8)
				w.penduduk.balon.emot(o, "tawa")
				Batin.rasa(w.sim.s, o.id, "senang", 0.3)
			return true
		"nilai":
			Dramok.nilai(w.sim.s, x[1])
			return true
		"pemain":                          # ["pemain", gerak, detik]
			if w.player.vehicle == "": w.player.play_action(x[1], float(x[2]))
			return true
		"cabang":
			_ke_cabang(x[1])
			return true
	return super(x, baru)


## Berdiri berhadapan: yang duduk bangun dulu, yang jauh mendekat.
func _rapat(baru: bool) -> bool:
	var sisi := 1.0 if l.pos.x >= r.pos.x else -1.0
	if baru:
		if not r.terpaku() and not l.terpaku() and absf(l.pos.x - r.pos.x) > 24.0 and absf(l.pos.x - r.pos.x) < 52.0 and absf(l.pos.y - r.pos.y) < 10.0:
			r.face(l.pos - r.pos)
			l.face(r.pos - l.pos)
			return true
		var dasar := r.pos
		if r.terpaku(): dasar = w.grid.unstuck(r.pos + Vector2(0, 24), Warga.BADAN)
		elif l.terpaku() and l.kursi >= 0: dasar = w.grid.unstuck(l.pos + Vector2(-sisi * 36.0, 26), Warga.BADAN)
		kini["rapat"] = [dasar, w.grid.unstuck(dasar + Vector2(sisi * 36.0, 0), Warga.BADAN)]
	if not _pergi(["ke", [[r, kini.rapat[0], false], [l, kini.rapat[1], false]], 9.0], baru): return false
	if kini.is_empty(): return true
	r.face(l.pos - r.pos)
	l.face(r.pos - l.pos)
	return true


## ["kejar", pengejar, buron, detik, gaya pengejar, gaya buron]: berputar-putar mengitari tempat itu.
func _kejar(x: Array, baru: bool) -> bool:
	var a: Warga = orang(x[1])
	var b: Warga = orang(x[2])
	if baru:
		var dirumah := b.pos.distance_to(Tempat.titik("duo_halaman")) < 150.0
		kini["putar"] = {"pusat": Tempat.titik("duo_halaman") if dirumah else b.pos, "sudut": (b.pos - a.pos).angle(), "macet": 0.0, "arah": 1.0 if randf() < 0.5 else -1.0, "t": 0.0}
		for n: Warga in [a, b]:
			if n.kursi >= 0: w.penduduk.lepas(n)
			n.dikendali = true
			n.path = PackedVector2Array()
	var k: Dictionary = kini.putar
	var delta := clampf(kini.t - float(k.t), 0.0, 0.1)
	k.t = kini.t
	if kini.t >= float(x[3]):
		for n: Warga in [a, b]:
			n.dikendali = false
			n.set_anim("diam")
		return true
	var q: Vector2 = k.pusat + Vector2(cos(k.sudut) * 84.0, sin(k.sudut) * 36.0)
	var lama := b.pos
	b.kejar(q, delta, 116.0, x[5] if x.size() > 5 else "")
	k.macet = float(k.macet) + delta if b.pos.distance_to(lama) < 40.0 * delta else 0.0
	if b.pos.distance_to(q) < 20.0 or float(k.macet) > 0.25:
		k.sudut += 0.75 * float(k.arah)
		if float(k.macet) > 0.25: k.macet = 0.0
	if a.pos.distance_to(b.pos) > 34.0: a.kejar(b.pos, delta, 122.0 if a.pos.distance_to(b.pos) > 70.0 else 104.0, x[4] if x.size() > 4 else "")
	else:
		a.face(b.pos - a.pos)
		a.advance(delta)
	for n: Warga in [a, b]: n.position = n.pos.round()
	return false


## ["luncur", orang, jarak x, detik, gerak, benda]: meluncur lurus, misalnya di atas kursi beroda.
func _luncur(n: Warga, x: Array, baru: bool) -> bool:
	if baru:
		kini["luncur"] = {"t": 0.0, "b": null}
		n.dikendali = true
		n.face(Vector2(float(x[2]), 0), true)
		n.set_anim(n.bisa(x[4]))
		if x.size() > 5 and x[5] != "":
			var b := Art.sprite(x[5] + "/0")
			w.sorted.add_child(b)
			_barang.append(b)
			kini.luncur.b = b
	var k: Dictionary = kini.luncur
	var delta := clampf(kini.t - float(k.t), 0.0, 0.1)
	k.t = kini.t
	var maju := float(x[2]) / float(x[3])
	n.pos = w.grid.slide(n.pos, Warga.BADAN, Vector2(maju * delta * (1.4 - 0.8 * kini.t / float(x[3])), 0))
	n.position = n.pos.round()
	n.advance(delta)
	if k.b != null:
		Art.put(k.b, "%s/%d" % [x[5], int(kini.t * 14.0) % 8])
		k.b.position = n.pos.round() + Vector2(0, -1)
	if kini.t < float(x[3]): return false
	n.dikendali = false
	return true


## ["urut", lama, [[detik, langkah...], ...]]: langkah menurut detiknya, untuk adegan yang geraknya mengikuti sebuah rekaman. Kalau rekamannya
## dipasang, jamnya mengikuti rekaman itu dan ucapannya diambil dari takarirnya; yang dilewati hanya baris "kata" di naskah.
func _urut(x: Array, baru: bool) -> bool:
	if baru:
		kini["urut"] = {"i": 0, "t": 0.0, "rekam": FilmDramok.ada(), "takarir": 0, "tuju": {}, "pose": {}, "banting": [], "pusat": Tempat.titik("duo_halaman") + Vector2(0, 4)}
		if kini.urut.rekam: Sfx.rekaman(REKAMAN, 0.0)
	var k: Dictionary = kini.urut
	if k.rekam:
		var dengar := keras(r.pos)
		var kata_ke := Sfx.detik_rekaman()
		if kata_ke >= 0.0 and absf(kata_ke - kini.t) > 0.1: kini.t = kata_ke
		Sfx.keras_rekaman(dengar)
		Sfx.redam = 1.0 - 0.85 * dengar
		var isi: Array = Db.film.takarir
		while k.takarir < isi.size() and kini.t >= float(isi[k.takarir][0]):
			var e: Array = isi[k.takarir]
			k.takarir += 1
			if kini.t < float(e[1]): w.penduduk.balon.ucap(r if e[2] == "r" else l, e[4] if Fmt.en and e.size() > 4 else e[3], float(e[1]) - kini.t + 0.25)
	var delta := clampf(kini.t - float(k.t), 0.0, 0.1)
	k.t = kini.t
	while k.i < x[2].size() and kini.t >= float(x[2][k.i][0]):
		var y: Array = (x[2][k.i] as Array).slice(1)
		k.i += 1
		var n: Variant = orang(y[1]) if y.size() > 1 and y[1] is String else null
		match y[0]:
			"banting":
				k.banting = [n, int(y[2]), kini.t]
				k.tuju.erase(n)
				n.dikendali = false
				_banting(n, int(y[2]), true, kini.t)
			"kata":
				if not k.rekam: w.penduduk.balon.ucap(n, (y[2][randi() % y[2].size()] as String).format(kini.nama), float(y[3]) if y.size() > 3 else 0.0)
			"gerak":
				if k.tuju.has(n): k.pose[n] = y[2]
				else: gerak(n, y[2])
			_: _langkah(y, true)
		if kini.is_empty(): return true
	if not k.banting.is_empty() and _banting(k.banting[0], k.banting[1], false, k.banting[2]): k.banting = []
	for n: Warga in k.tuju.keys():
		var e: Array = k.tuju[n]
		if n.kejar(e[0], delta, e[2], e[1]) < 5.0:
			k.tuju.erase(n)
			n.dikendali = false
			n.face((l if n == r else r).pos - n.pos)
			gerak(n, k.pose.get(n, "diam"))
			k.pose.erase(n)
		n.position = n.pos.round()
	if kini.t < float(x[1]): return false
	_hening()
	k.rekam = false
	for n: Warga in [r, l]: n.dikendali = false
	return true


## Mengangkat lalu membanting galon `kali` kali. Bantingan terakhir membuatnya terlempar.
func _banting(n: Warga, kali: int, baru: bool, mulai_ := 0.0) -> bool:
	if baru:
		kini["banting"] = [0, false]
		n.set_anim("banting")
		n._hadap_kerja("banting")
	var k: Array = kini.banting
	var t: float = kini.t - mulai_ - k[0] * SEKALI
	if not k[1] and t >= LEPAS:
		k[1] = true
		var maju := n.facing() * Vector2(24, 14)
		var akhir: bool = k[0] >= kali - 1
		bunyi("galon_banting", n.pos)
		w._shake = maxf(w._shake, 0.45 * keras(n.pos))
		w.fx.dust(n.pos + maju)
		if akhir: _lempar_galon(n.pos + maju, n.facing() * randf_range(70, 120) + Vector2(0, randf_range(-20, 30)), 150.0, 2.0)
		else:
			var g := _tambah_galon(n.pos + maju, false)
			g.umur = SEKALI - LEPAS + 0.05
			g.lempar(-n.facing() * 20.0, 130.0, 2.0)
	if t >= SEKALI:
		k[0] += 1
		k[1] = false
		if k[0] >= kali:
			n.set_anim("diam")
			return true
		n._t = 0.0
	return false


func _tambah_galon(at: Vector2, tegak: bool) -> Galon:
	var g := Galon.new(w.grid, at, tegak)
	g.suara = bunyi
	g.ditendang.connect(func(): w.sim.s.bump("galon_tendang"))
	w.sorted.add_child(g)
	galon.append(g)
	if galon.size() > 9:
		galon[0].queue_free()
		galon.remove_at(0)
	return g


func _lempar_galon(at: Vector2, v: Vector2, naik: float, dari: float) -> void:
	_tambah_galon(at, false).lempar(v, naik, dari)


# ---------------------------------------------------------------- pemain ikut campur
## Reaksi atas pancingan: orangnya bergaya, lalu kadang memancing adegan utuh.
func pancing(n: Warga, h: Dictionary) -> void:
	if not n.cakap and n.path.is_empty(): n.aksi(h.gerak, 1.8)
	if h.adegan != "" and kini.is_empty():
		_jeda = 60.0
		w.get_tree().create_timer(2.2).timeout.connect(func():
			if kini.is_empty() and w.duo == self and coba(h.adegan) == "": _jeda = 6.0)



## Film DRAMOK dibuka: adegan di halaman berhenti, dan sesudah ditutup tidak diputar sendiri lagi.
func film_mulai() -> void:
	batal()
	Dramok.siap(w.sim.s).isyarat["dramok"] = 1
	_jeda = 20.0


## Sesudah film ditonton sampai habis: keduanya masih terpingkal, dan yang lewat ikut tertawa.
func film_usai(tamat: bool) -> void:
	if not tamat: return
	Dramok.catat(w.sim.s, "dramok", true)
	for n: Warga in [r, l]:
		if siap_main(n, true): n.aksi("ngakak", 4.0)
	_obrolkan("dramok")
