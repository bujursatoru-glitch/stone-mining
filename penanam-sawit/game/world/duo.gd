class_name Duo
extends Panggung
## Panggung Reza Auditore dan Ladesh Gimank. Naskahnya dari data/dramok.json, pilihannya dari Dramok, cara mainnya dari Panggung.
## Semuanya diperankan oleh kedua warga itu sendiri di dalam dunia: berjalan, mengejar, membanting, tertawa, lalu kembali ke jadwalnya.
## Adegan berjalan di mana pun keduanya terlihat; pemain boleh menonton, ikut campur, atau lewat saja.
##
## Pelaku: "r" Reza, "l" Ladesh, "w" warga terdekat, "p" pemain, "x" yang sedang sendirian. Nama tempat "sofa_a" berarti tempat duo_sofa_a.
## Langkah tambahan di luar Panggung: suara (ucapan singkat dari data/suara_duo.json), banting, galon, taruh, runtuh, ledak, duduk, tawa_santai, nilai.

const JEDA_ADEGAN := [15.0, 34.0]
const DAHULU := 230.0              ## sedekat ini dengan pemain, giliran mereka didahulukan
const SABAR := 12.0                ## detik pancingan pemain ditunggu kalau mereka sedang sibuk
const LEPAS := 0.66                ## detik ke berapa galonnya lepas dari tangan
const SEKALI := 1.08               ## lamanya satu bantingan

var r: Warga
var l: Warga
var galon: Array[Galon] = []
var _pesan := ""                   ## adegan yang dipancing pemain dan belum sempat dimainkan
var _pesan_t := 0.0
var _jendela := {}                 ## id -> titik di depan rumahnya, untuk bersuara dari dalam rumah
var otomatis := true               ## DRAMOK boleh mulai sendiri saat pertama kali didekati. Uji mematikannya supaya bagian lain tidak terpotong


func siapkan(world: World) -> void:
	super(world)
	saluran = "duo"
	otomatis = not (Engine.get_main_loop() as SceneTree).root.has_meta("tes")
	r = w.penduduk.per_id[Dramok.DUO[0]]
	l = w.penduduk.per_id[Dramok.DUO[1]]
	for n in [r, l]:
		var j := Node2D.new()
		j.position = Tempat.pintu(n.rumah) + Vector2(0, -8)
		j.set_meta("nama", n.def.nama)
		j.set_meta("suara", Celoteh.KHAS[n.id])
		w.sorted.add_child(j)
		_jendela[n.id] = j
	_jeda = 8.0


# ---------------------------------------------------------------- ucapan dan bunyi
## Ucapan singkat untuk `kunci`, nama lengkap ("debat0") atau golongannya ("tawa"): [teks, lama], atau [] kalau tidak ada.
static func ucapan(id: String, kunci: String) -> Array:
	var bank: Dictionary = Db.suara_duo.get(id, {})
	var pilihan := [kunci] if bank.has(kunci) else bank.keys().filter(func(k): return (k as String).rstrip("0123456789") == kunci)
	return [] if pilihan.is_empty() else bank[pilihan[randi() % pilihan.size()]]


## Tampilkan satu ucapan singkat. Kembali lamanya.
func suara(n: Warga, kunci: String) -> float:
	var e := ucapan(n.id, kunci)
	if e.is_empty(): return 0.0
	ucapkan(badan(n), e[0], float(e[1]) + 0.5)
	return float(e[1])


func badan(n: Warga) -> Node2D:
	return _jendela[n.id] if n.inside and _jendela.has(n.id) else n


func boleh_menonton(n: Warga) -> bool:
	return n != r and n != l


func _tempat(k: String) -> Vector2:
	return Tempat.titik("duo_" + k if Db.map.tempat.has("duo_" + k) else k)


# ---------------------------------------------------------------- setiap bingkai
func tick(delta: float) -> void:
	for i in range(galon.size() - 1, -1, -1):
		if not galon[i].tick(delta, w.player):
			galon[i].queue_free()
			galon.remove_at(i)
	var d := minf(r.pos.distance_to(w.player.pos) if r.visible else 9999.0, l.pos.distance_to(w.player.pos) if l.visible else 9999.0)
	_menonton(delta, d + 70.0)
	if not kini.is_empty():
		if not _utuh():
			batal()
			return
		_umur += delta
		if _terlihat(): _lihat += delta
		_jalankan(delta)
		return
	_jeda -= delta
	if _jalankan_pesan(delta): return
	_cek -= delta
	if _cek > 0.0: return
	_cek = 0.7
	if not luang() or w.beradegan(self): return
	w.penduduk.obrolan.panggung = Vector2.INF
	if perdana(d): return
	if _diam > 3.0 and _jeda > 0.0 and _jeda < 26.0 and Dramok.boleh(w.sim.s, Dramok.def("hening"), konteks(true)):
		coba("hening")
	elif _jeda <= 0.0:
		_jeda = 2.5
		coba()


## Pertama kali pemain mendekati halaman mereka: DRAMOK dimainkan di depan matanya, langsung oleh Reza dan Ladesh.
func perdana(jarak: float) -> bool:
	if not otomatis or jarak > 130.0 or not w.control or w.player.vehicle != "" or w.raga.sibuk() or Dramok.siap(w.sim.s).isyarat.has("dramok"): return false
	return konteks(true).di == "halaman" and coba("dramok") != ""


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


## Dimainkan sekarang juga atas permintaan pemain: DRAMOK kalau di halaman mereka, selain itu adegan konyol yang cocok dengan tempatnya.
func minta() -> String:
	if coba("dramok") != "": return "dramok"
	var k := konteks(true)
	var l_: Array = Db.dramok.adegan.filter(func(d): return d.jenis == "gimmick" and not d.has("sendiri") and d.id != "dramok" and Dramok.boleh(w.sim.s, d, k, true))
	l_.shuffle()
	for d in l_:
		if coba(d.id) != "": return d.id
	return ""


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
	var awal := []
	if d.get("di", []) != ["rumah"] and not d.get("tetap", false):
		if not d.has("sendiri"): awal.append(["rapat"])
		elif pelaku[0].terpaku(): awal.append(["ke", [["x", "x+0,20"]], 8])
	mainkan(d, peran, pelaku, awal)
	return true


## Hentikan adegan dan bersihkan panggungnya.
func batal() -> void:
	if r == null: return
	_tunda(Dramok.siap)
	_pesan = ""
	super()
	_jeda = maxf(_jeda, 8.0)


func _selesai() -> void:
	var d: Dictionary = kini.def
	var id: String = kini.id
	var s := w.sim.s
	var lihat := _lihat >= _umur * 0.5 and _lihat > 1.5
	var baru: bool = lihat and not Dramok.siap(s).lihat.has(id)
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


# ---------------------------------------------------------------- langkah khusus
func _cocok(y: Dictionary) -> bool:
	if y.has("suasana") and not Dramok.suasana(w.sim.s) in y.suasana: return false
	if y.has("dekat") and Dramok.dekat(w.sim.s) < float(y.dekat): return false
	return super(y)


func _putaran(b: Warga) -> Vector2:
	var q := Tempat.titik("duo_halaman")
	return q if b.pos.distance_to(q) < 150.0 else b.pos


func _pusat_urut() -> Vector2:
	return Tempat.titik("duo_halaman") + Vector2(0, 4)


func _langkah(x: Array, baru: bool) -> bool:
	match x[0]:
		"suara":                           # ["suara", orang, kunci ucapan, tunggu]
			if baru: kini["lama"] = suara(orang(x[1]), x[2])
			return kini.t >= (float(x[3]) if x.size() > 3 else float(kini.lama) + 0.15)
		"duduk":                           # yang duduk tetap duduk, yang berdiri berhadapan
			for a: Warga in [r, l]:
				if not a.terpaku(): a.face((l if a == r else r).pos - a.pos)
			return true
		"tawa_santai":
			for a: Warga in [r, l]: gerak(a, "tawa_duduk" if a.terpaku() else "ngakak")
			return true
		"ledak":                           # ["ledak", orang]: TV-nya jatuh dan semuanya berantakan
			var at: Vector2 = orang(x[1]).pos + Vector2(8, 6)
			for i in 26: w.fx.add("ui/debu", at + Vector2(randf_range(-10, 10), randf_range(-14, 2)), Vector2.from_angle(randf() * TAU) * randf_range(16, 92) - Vector2(0, 26), randf_range(0.5, 1.3), [Color("fff1c4"), Color("ffc14d"), Color("f0752b"), Color(0.25, 0.24, 0.27, 0.85)][i % 4])
			for i in 3: w.fx.dust(at + Vector2(i * 14 - 14, 2))
			bunyi("galon_runtuh", at)
			w._shake = maxf(w._shake, 1.1 * keras(at))
			return super(["benda", "duo/tv", x[1] + "+8,6"], baru)
		"banting": return _banting(orang(x[1]), int(x[2]) if x.size() > 2 else 1, baru)
		"galon":                           # ["galon", orang, dorongan x, dorongan y, naik]
			_lempar_galon(orang(x[1]).pos + Vector2(signf(float(x[2])) * 12.0, 1), Vector2(float(x[2]), float(x[3])), float(x[4]), 16.0)
			return true
		"taruh":                           # ["taruh", titik]: galon berdiri di sana
			_tambah_galon(letak(x[1]), true)
			return true
		"runtuh":                          # ["runtuh", titik, banyaknya]: galon berjatuhan
			for i in int(x[2]): _lempar_galon(letak(x[1]) + Vector2(randf_range(-10, 10), randf_range(-3, 5)), Vector2.from_angle(randf() * TAU) * Vector2(110, 46), randf_range(30, 130), 10.0 + i * 9.0)
			bunyi("galon_runtuh", letak(x[1]))
			w._shake = maxf(w._shake, 0.5 * keras(letak(x[1])))
			return true
		"nilai":
			Dramok.nilai(w.sim.s, x[1])
			return true
	return super(x, baru)


## Di dalam "urut", bantingan berjalan sendiri sambil yang lain tetap bermain.
func _urut_khusus(y: Array) -> bool:
	if y[0] != "banting": return false
	var n: Warga = orang(y[1])
	kini.urut.banting = [n, int(y[2]), kini.t]
	kini.urut.tuju.erase(n)
	n.dikendali = false
	_banting(n, int(y[2]), true, kini.t)
	return true


func _urut_jalan(k: Dictionary) -> void:
	if not k.banting.is_empty() and _banting(k.banting[0], k.banting[1], false, k.banting[2]): k.banting = []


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
		_pesan = h.adegan
		_pesan_t = 2.2


## Reza dan Ladesh sebentar lagi beradegan di dekat pemain: panggung lain mengalah dulu, supaya Dramok tidak terus mengantre.
func giliran() -> bool:
	if r == null or not kini.is_empty() or _jeda > 5.0 and _pesan == "": return false
	if not (r.visible and r.pos.distance_to(w.player.pos) < DAHULU or l.visible and l.pos.distance_to(w.player.pos) < DAHULU): return false
	return konteks().di != ""


## Pancingan yang ditunggu: dimainkan begitu keduanya sempat, dan dilupakan kalau terlalu lama. Benar selama masih ditunggu.
func _jalankan_pesan(delta: float) -> bool:
	if _pesan == "": return false
	_pesan_t -= delta
	if _pesan_t > 0.0: return true
	var jadi := false
	if luang() and not w.beradegan(self):
		jadi = (minta() if _pesan == "dramok" and not konteks(true).di in ["", "halaman"] else coba(_pesan)) != ""      # jauh dari halamannya: yang konyol dan cocok dengan tempat itu
	if jadi or _pesan_t < -SABAR:
		_pesan = ""
		_jeda = maxf(_jeda, 6.0)
	return true



