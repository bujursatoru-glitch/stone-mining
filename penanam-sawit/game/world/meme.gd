class_name Meme
extends Panggung
## Semesta Meme di dalam dunia: pahlawan kampung yang jaringnya selalu kurang panjang, monyet kecil dengan boneka percanya, kucing hitam
## yang bertepuk tangan, dan acara cari jodoh para buah. Semuanya tokoh yang berjalan, bereaksi, dan dimainkan langsung di desa, tanpa
## gambar tempelan dan tanpa video. Aturannya MemeLogic, naskahnya data/meme.json, mesin adegannya Panggung.
##
## Hanya kelompok yang dekat pemain yang bergerak; yang lain cukup diketahui tempatnya dari hari dan jamnya.
## Langkah tambahan: jaring, tali, ayun, gantung, turun, pental, benam, bangkit, putar, jerami, kerumun, tepuk, irama, genangan, beri, sayang, hadiah, pulang.

const JEDA_ADEGAN := [14.0, 30.0]
const HIDUP := 620.0               ## di luar jarak ini tokohnya tidak dihitung sama sekali
const MULAI := 250.0               ## pemain sedekat ini supaya adegannya dimulai
const SAYANG := 30.0               ## sedekat ini Cimol mulai menghampiri pemain

var tokoh := {}                    ## id -> Tokoh
var rombongan := {}                ## kelompok -> [id]
var _di := {}                      ## kelompok -> nama titiknya sekarang
var _olah := {}                    ## id -> {t, i, pindah}: urusan kecilnya sendiri di luar adegan
var _properti: Array[Sprite2D] = []
var _tali: Line2D
var _jaring: Sprite2D
var _boneka: Sprite2D
var _ditonton: Drama               ## adegan panggung lain yang sedang dilihat Arang
var _jeda_kera := 0.0
var _nanti: Array = []             ## [sisa detik, yang dikerjakan]
var _penuh: Array = []             ## warga yang diundang menonton; dilepas begitu adegannya selesai
var _letak_jaring := Vector2.ZERO
var _tempat_kini := ""


func siapkan(world: World) -> void:
	super(world)
	saluran = "meme"
	folder = "komedi"
	_jeda = 7.0
	_cek = 0.0
	for d in Db.meme.tokoh:
		var n := Tokoh.new(d, w.grid, w.penduduk)
		w.sorted.add_child(n)
		tokoh[d.id] = n
		var k: String = d.get("kelompok", d.id)
		if not rombongan.has(k): rombongan[k] = []
		rombongan[k].append(d.id)
		_olah[d.id] = {"t": randf_range(0.5, 2.5), "i": 0, "pindah": randf_range(5.0, 12.0)}
	for e in Db.meme.properti:
		var b := Art.sprite(e[0])
		b.position = Vector2(e[1], e[2])
		w.sorted.add_child(b)
		_properti.append(b)
		if e[3] > 0:
			var kotak := Rect2(e[1] - e[3] * 0.5, e[2] - e[4], e[3], e[4])
			w.grid.add_solid(kotak)
			w.grid.refresh_path(kotak)
	_tali = Line2D.new()
	_tali.width = 1.6
	_tali.default_color = Color("e9e2c8")
	_tali.visible = false
	w.sorted.add_child(_tali)
	_jaring = Art.sprite("barang/jaring")
	_jaring.visible = false
	_letak_jaring = _jaring.offset
	w.sorted.add_child(_jaring)
	_boneka = Art.sprite("barang/boneka_rebah")
	_boneka.visible = false
	w.sorted.add_child(_boneka)


## Tokoh yang sedang terlihat, untuk bayangan, sasaran, dan kamera.
func tampak() -> Array:
	return tokoh.values().filter(func(n): return n.visible)


func _tempat(k: String) -> Vector2:
	if k == "di": k = _tempat_kini
	elif k == "tali": k = "kafe_tali" if _tempat_kini == "kafe_meme" else "padang_tiang"
	return titik(k)


static func titik(k: String) -> Vector2:
	var q: Variant = Db.meme.titik.get(k)
	return Vector2(q[0], q[1]) if q != null else Tempat.titik(k)


# ---------------------------------------------------------------- setiap bingkai
func tick(delta: float) -> void:
	_cek -= delta
	if _cek <= 0.0:
		_cek = 0.5
		_atur_tempat()
	for i in range(_nanti.size() - 1, -1, -1):
		_nanti[i][0] -= delta
		if _nanti[i][0] <= 0.0: (_nanti.pop_at(i)[1] as Callable).call()
	var s := w.sim.s
	for n: Tokoh in tokoh.values():
		if n.visible: n.tick(delta, s, true)
	_menonton(delta, tengah().distance_to(w.player.pos) if not kini.is_empty() else 999.0)
	if not kini.is_empty():
		if not _utuh():
			batal()
			return
		_umur += delta
		if _terlihat(): _lihat += delta
		_jalankan(delta)
		_gambar_tali()
		return
	_jeda -= delta
	_jeda_kera -= delta
	for k: String in rombongan:
		if _di.get(k, "") == "": continue
		for id: String in rombongan[k]:
			if tokoh[id].visible: _sendiri(tokoh[id], k, delta)
	_arang(delta)
	if _jeda > 0.0 or not luang() or w.beradegan(self) or w.duo.giliran() or not w.control or w.player.vehicle != "": return
	if coba() == "": _jeda = 2.0


func _utuh() -> bool:
	for n: Warga in kini.orang:
		if n.naik or not n is Tokoh and n.talking > 0.0 or n.pos.distance_to(w.player.pos) > 900.0: return false
	return true


## Munculkan kelompok yang tempatnya dekat pemain, simpan yang jauh. Pindah tempat selalu terjadi dengan berjalan atau di luar pandangan.
func _atur_tempat() -> void:
	var s := w.sim.s
	var pelaku: Array = kini.get("orang", [])
	for k: String in rombongan:
		var di := MemeLogic.di(s, k)
		var ada: bool = tokoh[rombongan[k][0]].visible
		if ada and tokoh[rombongan[k][0]] in pelaku: continue
		var at := titik(di) if di != "" else Vector2.INF
		var dekat := di != "" and at.distance_to(w.player.pos) < HIDUP
		if not ada:
			if dekat and w.player.visible:
				_di[k] = di
				_muncul(k, at)
			else: _di[k] = ""
			continue
		if di == _di[k] and dekat: continue
		var lama: Array = rombongan[k].map(func(id): return tokoh[id])
		if dekat:                                             # tempat barunya masih dekat: berjalan ke sana
			_di[k] = di
			for i in lama.size(): lama[i].berjalan(at + _susun_letak(k, i), k == "spadermen")
		elif lama.all(func(n): return not w.view.grow(30).has_point(n.pos)):
			_di[k] = ""
			for n: Tokoh in lama: _simpan(n)
		elif lama.all(func(n): return n.path.is_empty()):     # waktunya pulang padahal masih terlihat: berjalan menjauh dulu
			for n: Tokoh in lama: n.berjalan(n.pos + (n.pos - w.player.pos).normalized() * 420.0 + Vector2(0, 30), true)
			_di[k] = "pergi"
	var hilang := MemeLogic.keadaan_boneka(s) == "hilang"
	var q := titik(MemeLogic.letak_boneka(s)) + Vector2(18, 30) if hilang else Vector2.ZERO
	_boneka.visible = hilang and q.distance_to(w.player.pos) < HIDUP
	if _boneka.visible: _boneka.position = w.grid.unstuck(q, Warga.BADAN).round()
	(tokoh.kera as Tokoh).polos = MemeLogic.keadaan_boneka(s) != ""


func _susun_letak(k: String, i: int) -> Vector2:
	return [Vector2(0, 0), Vector2(-46, 8), Vector2(46, 8), Vector2(-24, 30), Vector2(26, 30), Vector2(78, 24)][i] if k == "buah" else Vector2.ZERO


func _muncul(k: String, at: Vector2) -> void:
	for i in rombongan[k].size():
		var n: Tokoh = tokoh[rombongan[k][i]]
		n.reset(w.sim.s)
		n.pos = w.grid.unstuck(at + _susun_letak(k, i), Warga.BADAN)
		n.position = n.pos.round()
		n.visible = true


func _simpan(n: Tokoh) -> void:
	n.reset(w.sim.s)
	n.visible = false


# ---------------------------------------------------------------- urusan kecil di luar adegan
## Gerak kecil bergantian menurut wataknya, sesekali berpindah beberapa langkah, dan menoleh kepada pemain yang mendekat.
func _sendiri(n: Tokoh, k: String, delta: float) -> void:
	if n.cakap or not n.path.is_empty() or n._aksi_sisa > 0.0: return
	if k == "kera" and _kera(n, delta): return
	var o: Dictionary = _olah[n.id]
	o.t -= delta
	o.pindah -= delta
	var pemain := w.player.pos.distance_to(n.pos) if w.player.visible and w.player.vehicle == "" else 999.0
	if o.pindah <= 0.0:
		o.pindah = randf_range(7.0, 15.0)
		var jauh := 26.0 if k == "buah" else 64.0
		var asal := titik(_di[k]) if _di.get(k, "") != "pergi" else n.pos
		if k == "buah": asal += _susun_letak(k, rombongan[k].find(n.id))
		n.berjalan(asal + Vector2(randf_range(-jauh, jauh), randf_range(-jauh, jauh) * 0.35))
		return
	if o.t > 0.0: return
	var l: Array = Db.meme.ambient["kera_sedih" if n.polos else k]
	o.i = (int(o.i) + 1 + randi() % 2) % l.size()
	var e: Array = l[o.i]
	o.t = float(e[1]) * randf_range(0.8, 1.25)
	n.set_anim(n.bisa(e[0]))
	if pemain < 120.0: n.face(w.player.pos - n.pos)
	elif k == "buah": n.face((tokoh[rombongan.buah[randi() % 6]] as Tokoh).pos - n.pos)
	n._hadap_kerja(n.anim)
	if e.size() > 2 and randf() < 0.45: bunyi(e[2], n.pos, 0.55)


## Cimol menanggapi sekitarnya: mundur memeluk bonekanya kalau pemain berlari ke arahnya, menghampiri kalau sudah sayang, dan membalas
## lambaian warga yang lewat. Kembali true kalau ia sedang sibuk menanggapi.
func _kera(n: Tokoh, _delta: float) -> bool:
	if _jeda_kera > 0.0 or n.polos: return false
	var to := n.pos - w.player.pos
	var d := to.length()
	var sayang := float(MemeLogic.siap(w.sim.s).sayang)
	if w.player.visible and w.player.vehicle == "":
		if d < 70.0 and w.player.speed_now > float(Db.bal.pemain.kecepatan) * 1.1 and sayang < 60.0:
			_jeda_kera = 5.0
			w.penduduk.balon.emot(n, "kaget")
			bunyi("kera_tanya", n.pos)
			n.berjalan(n.pos + to.normalized() * 84.0, true)
			return true
		if d < 96.0 and w.player.speed_now < 4.0:
			_jeda_kera = 9.0
			n.face(-to)
			if sayang >= SAYANG and d > 44.0: n.berjalan(w.player.pos + to.normalized() * 30.0)
			else: n.aksi("pamer" if sayang >= SAYANG else "lihat", 1.8)
			w.penduduk.balon.emot(n, "hati" if sayang >= SAYANG else "tanya")
			return true
	for o: Warga in w.penduduk.tampak:
		if o.bebas() and not o.terpaku() and o.pos.distance_to(n.pos) < 78.0 and Batin.sifat(o.id, "ramah") > 0.5:
			_jeda_kera = randf_range(16.0, 30.0)
			o.face(n.pos - o.pos)
			o.aksi("lambai", 1.5)
			n.face(o.pos - n.pos)
			n.aksi("pamer" if Batin.sifat(o.id, "ceria") > 0.5 else "peluk", 1.7)
			w.penduduk.balon.emot(o, "hati")
			return true
	return false


## Arang memperhatikan panggung lain di dekatnya, lalu bertepuk tangan dan mengeong begitu adegannya selesai.
func _arang(_delta: float) -> void:
	var c: Tokoh = tokoh.kucing_hitam
	if not c.visible or c.cakap:
		_ditonton = null
		return
	if _ditonton != null:
		if _ditonton.sibuk():
			if c.path.is_empty() and c.anim != "tatap":
				c.face(_titik_panggung(_ditonton) - c.pos)
				c.set_anim("tatap")
			_olah[c.id].t = 1.0
			return
		_ditonton = null
		_olah[c.id].t = 2.4
		c.set_anim("tepuk")
		w.penduduk.balon.emot(c, "seru")
		for i in 6: _nanti.append([0.1 + i * 0.3, func(): if c.visible and c.anim == "tepuk": bunyi("tepuk_kecil", c.pos, 0.7)])
		_nanti.append([2.0, func(): if c.visible and kini.is_empty(): bunyi("meong", c.pos, 0.8)])
		if c.pos.distance_to(w.player.pos) < 260.0: w.takarir(c, Db.meme.teks.penonton, 2.4)
		return
	for e: Drama in w.panggung():
		if e != self and e.sibuk() and _titik_panggung(e).distance_to(c.pos) < 300.0:
			_ditonton = e
			c.path = PackedVector2Array()
			return


func _titik_panggung(e: Drama) -> Vector2:
	var l: Array = e.kini.get("orang", [])
	return l[0].pos if not l.is_empty() else Vector2(99999, 99999)


# ---------------------------------------------------------------- memilih dan memainkan
## Pemeran adegan ini kalau semuanya hadir, atau {}.
func _peran(d: Dictionary) -> Dictionary:
	var out := {}
	for h: String in d.peran:
		if d.peran[h] == "warga":
			var utama: Tokoh = out.values()[0]
			var l := _penonton(utama.pos, 260.0).filter(func(n): return not n.terpaku() and not n.anak())
			if l.is_empty(): return {}
			out[h] = l[0]
			continue
		var n: Tokoh = tokoh[d.peran[h]]
		if not n.visible or n.cakap or n.talking > 0.0: return {}
		out[h] = n
	return out


func coba(paksa := "") -> String:
	var s := w.sim.s
	var calon := []
	for d in Db.meme.adegan:
		if paksa != "" and d.id != paksa: continue
		var di: String = _di.get(d.tokoh, "")
		if di in ["", "pergi"] or not MemeLogic.boleh(s, d, di, paksa != ""): continue
		var at: Vector2 = tokoh[rombongan[d.tokoh][0]].pos
		if paksa == "" and at.distance_to(w.player.pos) > (150.0 if d.get("sekali", false) else MULAI): continue
		calon.append([pow(randf(), 1.0 / maxf(0.01, MemeLogic.bobot(s, d))), d, di])
	calon.sort_custom(func(a, b): return a[0] > b[0])
	for e in calon:
		if main(e[1], e[2]): return e[1].id
	return ""


func main(d: Dictionary, di: String) -> bool:
	var peran := _peran(d)
	if peran.is_empty(): return false
	_tempat_kini = di
	for n: Warga in peran.values():
		n.path = PackedVector2Array()
		n._aksi_sisa = 0.0
	w.penduduk.obrolan.beri_panggung(peran.values()[0].pos)
	mainkan(d, peran, peran.values())
	_temukan(d.tokoh)
	return true


## Pertama kali bertemu kelompok ini: catat di koleksi.
func _temukan(k: String) -> void:
	if tokoh[rombongan[k][0]].pos.distance_to(w.player.pos) > MULAI or not MemeLogic.temu(w.sim.s, k): return
	for e in MemeLogic.kelompok():
		if e.id == k: w.sim.kabar.emit("toast", {"teks": Db.meme.teks.temu % e.nama, "ikon": e.ikon})
	w.sim.gain_xp(20)


func _lepas(n: Warga) -> void:
	super(n)
	if n is Tokoh:
		n.atur_badan()
		n.set_anim("diam")
		if w.grid.blocked(n.pos, Warga.BADAN): n.pos = w.grid.unstuck(n.pos, Warga.BADAN)
		n.position = n.pos.round()


func _bersihkan() -> void:
	w.penduduk.obrolan.panggung = Vector2.INF
	_tali.visible = false
	_jaring.visible = false
	for o: Warga in _penuh:
		if o.tugas.get("tonton", false): o.selesai_tugas()
	_penuh.clear()


func _selesai() -> void:
	var id: String = kini.id
	var lihat := _lihat >= _umur * 0.5
	super()
	_bersihkan()
	MemeLogic.catat(w.sim.s, id, lihat)
	_jeda = randf_range(JEDA_ADEGAN[0], JEDA_ADEGAN[1])


func batal() -> void:
	if tokoh.is_empty(): return
	_tunda(MemeLogic.siap)
	_cek = 0.0                                              # pemain baru pindah tempat atau memuat: lihat lagi siapa yang dekat
	if not kini.is_empty(): _bersihkan()
	super()
	_jeda = maxf(_jeda, 8.0)
	_ditonton = null


# ---------------------------------------------------------------- pemain
func sasaran() -> Array:
	var out := super()
	if not out.is_empty(): return out.map(func(t): return t.merged({"utama": 34.0}))
	out = []
	if not w.player.visible or w.player.vehicle != "": return out
	if _boneka.visible: out.append({"jenis": "meme", "id": "boneka", "pos": _boneka.position, "r": 40.0, "teks": Db.meme.teks.boneka, "ikon": "hati", "utama": 24.0})
	if not kini.is_empty(): return out
	for n: Tokoh in tampak():
		if n.def.has("kelompok") or n.cakap: continue
		var a := _ajakan(n.id)
		if a != "": out.append({"jenis": "meme", "id": a, "pos": n.pos, "r": 48.0, "teks": Db.meme.ajak[a], "ikon": _ikon(a), "utama": 12.0})
	return out


## Yang bisa dilakukan pemain terhadap tokoh ini sekarang: id adegan pancingan.
func _ajakan(id: String) -> String:
	var s := w.sim.s
	match id:
		"spadermen": return "sapa_spadermen"
		"kucing_hitam": return "tepuk_bareng" if int(MemeLogic.siap(s).lihat.get("tepuk_bareng", 0)) <= int(MemeLogic.siap(s).lihat.get("elus_kucing", 0)) else "elus_kucing"
		"kera":
			var b := MemeLogic.keadaan_boneka(s)
			if b != "": return "kembali" if b == "bawa" else ""
			return "pisang" if s.bag.count("pisang") >= 1.0 else "lambai_kera"
	return ""


static func _ikon(a: String) -> String:
	return {"sapa_spadermen": "bicara", "tepuk_bareng": "senang", "elus_kucing": "muka_kucing", "pisang": "pisang", "lambai_kera": "senang", "kembali": "hati"}[a]


func pakai_pada(id: String) -> void:
	if not kini.is_empty() and kini.id == id:
		pakai()
		return
	if id == "boneka":
		MemeLogic.pungut(w.sim.s)
		_boneka.visible = false
		w.player.play_action("ambil", 0.8)
		bunyi("cling", w.player.pos, 0.8)
		w.sim.kabar.emit("toast", {"teks": Db.meme.teks.dapat, "ikon": "hati"})
		return
	if not kini.is_empty() or w.beradegan(self): return
	var d := MemeLogic.def(id)
	if d.is_empty() or not MemeLogic.boleh(w.sim.s, d, _di.get(d.tokoh, ""), true): return
	if main(d, _di[d.tokoh]): w.player.face(tokoh[rombongan[d.tokoh][0]].pos - w.player.pos)


# ---------------------------------------------------------------- langkah khusus
func _langkah(x: Array, baru: bool) -> bool:
	var t: float = kini.t
	match x[0]:
		"jaring": return _lempar_jaring(orang(x[1]), float(x[2]), x[3], baru)
		"tali":                            # ["tali", orang, titik, tinggi]: tali dari tangannya ke sana; ["tali"] melepasnya
			if x.size() < 2: _tali.visible = false
			else:
				kini["tali"] = [orang(x[1]), letak(x[2]), float(x[3])]
				_tali.visible = true
				_gambar_tali()
			return true
		"ayun": return _ayun(orang(x[1]), x, baru)
		"gantung":                         # ["gantung", orang, titik, tinggi]: tersangkut dan berayun pelan sampai diturunkan
			var n: Tokoh = orang(x[1])
			n.pos = letak(x[2])
			n.dikendali = false
			n.atur_badan(float(x[3]))
			n.set_anim("jemur")
			n._hadap_kerja("jemur")
			return true
		"turun":
			orang(x[1]).atur_badan()
			orang(x[1]).pos += Vector2(0, 9)
			return true
		"pental": return _pental(orang(x[1]), x, baru)
		"benam":                           # terbalik di dalam jerami, hanya kakinya yang kelihatan
			var n: Tokoh = orang(x[1])
			n.dikendali = false
			n.set_anim("kaki")
			n._hadap_kerja("kaki")
			n.atur_badan(-5.0, PI)
			return true
		"bangkit":
			var n: Tokoh = orang(x[1])
			n.atur_badan()
			n.pos = w.grid.unstuck(n.pos + Vector2(-4, 20), Warga.BADAN)
			n.set_anim("diam")
			return true
		"putar":                           # ["putar", orang, detik]: berputar di tempat dengan jaring di kepala
			var n: Tokoh = orang(x[1])
			if baru: kini["putar_"] = 0.0
			if t - float(kini.putar_) > 0.11:
				kini.putar_ = t
				n.tuju = posmod(n.tuju + 1, 8)
				n.hadap = n.tuju
			if t < float(x[2]): return false
			n.face(Vector2.DOWN, true)
			return true
		"jerami":                          # ["jerami", orang, banyaknya]
			for i in int(x[2]): w.fx.add("ui/daun_kecil", orang(x[1]).pos + Vector2(randf_range(-13, 13), randf_range(-26, -8)), Vector2(randf_range(-58, 58), randf_range(-96, -26)), randf_range(0.5, 0.88), [Color("ffd777"), Color("e0ac4b"), Color("fff0b5")][i % 3], 190.0, 1.0, orang(x[1]).pos.y + randf_range(-2, 8))
			return true
		"kerumun":                         # ["kerumun", n]: warga yang bebas di sekitar datang menonton setengah lingkaran
			_kerumun(int(x[1]))
			return true
		"tepuk": return _tepuk(orang(x[1]), int(x[2]), float(x[3]), baru)
		"irama":                           # ["irama", detik]: semua bertepuk mengikuti ketukannya
			if baru: kini["ketuk"] = 0.0
			if t >= float(kini.ketuk):
				kini.ketuk = float(kini.ketuk) + 0.3
				bunyi("tepuk_kecil", kini.orang[0].pos, 0.8)
			return t >= float(x[1])
		"genangan":                        # ["genangan", orang]: air matanya muncrat
			for i in 18: w.fx.add("ui/debu", orang(x[1]).pos + Vector2(randf_range(-6, 6), -18), Vector2(randf_range(-70, 70), randf_range(-60, -16)), 0.85, Color("8fd0f0"), 170.0, 0.7, orang(x[1]).pos.y + randf_range(0, 7))
			return true
		"beri":
			w.sim.s.bag.take(x[1], 1.0)
			w.sim.after()
			return true
		"sayang":
			MemeLogic.sayang(w.sim.s, float(x[1]))
			w.penduduk.balon.emot(tokoh.kera, "hati")
			return true
		"hadiah":
			var xp := MemeLogic.hadiah(w.sim.s, x[1])
			if xp > 0:
				w.sim.gain_xp(xp)
				w.fx.say(Db.t("+%d pengalaman") % xp, w.player.pos + Vector2(0, -58))
			return true
		"pulang":
			MemeLogic.kembalikan(w.sim.s)
			tokoh.kera.polos = false
			return true
		"gerak":
			if baru and orang(x[1]) is Tokoh and orang(x[1]).alas > 0.0: return true          # yang sedang tersangkut tidak bisa bergaya
	return super(x, baru)


## Sebelum bunyi dari folder lain: "duo/krik".
func bunyi(n: String, at: Vector2, k := 1.0) -> void:
	if not n.contains("/"):
		super(n, at, k)
		return
	var v := keras(at) * k * 0.8
	if v > 0.03: Sfx.play(n, v, 0.05)


func _gambar_tali() -> void:
	if not _tali.visible: return
	var e: Array = kini.get("tali", [])
	if e.is_empty(): return
	var n: Tokoh = e[0]
	var tangan := n.position + Vector2(7.0 * (1.0 if n.tuju in [1, 2, 3] else -1.0), -37.0 - n.alas)
	var ujung: Vector2 = e[1] + Vector2(0, -float(e[2]))
	_tali.position = Vector2(0, maxf(n.position.y, e[1].y) + 1.0)
	var l := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		l.append(tangan.lerp(ujung, u) + Vector2(0, sin(u * PI) * minf(7.0, tangan.distance_to(ujung) * 0.06)) - _tali.position)
	_tali.points = l


## Jaringnya naik setinggi `tinggi`, berhenti sebentar, lalu turun lagi: ke tanah di depannya, atau tepat ke kepalanya sendiri.
func _lempar_jaring(n: Tokoh, tinggi: float, kepala: bool, baru: bool) -> bool:
	var t: float = kini.t
	if baru:
		_jaring.visible = true
		n.genggam("")
	var lama := 0.5 + tinggi * 0.008
	var u := clampf(t / lama, 0.0, 1.0)
	var maju := n.facing() * (2.0 if kepala else 30.0)
	_jaring.position = (n.pos + maju * u + Vector2(0, 1)).round()
	_jaring.offset.y = -8.0 - 34.0 * (1.0 - u if not kepala else 1.0) - sin(u * PI) * tinggi
	_jaring.scale = Vector2.ONE * (1.0 + 0.35 * sin(u * PI))
	if u < 1.0: return false
	_jaring.scale = Vector2.ONE
	_jaring.offset = _letak_jaring
	if kepala:
		_jaring.visible = false
		n.genggam("barang/jaring_kepala")
	else: w.fx.dust(_jaring.position)
	return true


## ["ayun", orang, titik, detik]: berayun terlalu rendah, tumitnya menggaruk tanah dari awal sampai akhir.
func _ayun(n: Tokoh, x: Array, baru: bool) -> bool:
	if baru:
		kini["ayun"] = [n.pos, letak(x[2]), 0.0]
		n.dikendali = true
		n.face(kini.ayun[1] - n.pos, true)
		n.set_anim("gantung")
	var k: Array = kini.ayun
	var u := clampf(kini.t / float(x[3]), 0.0, 1.0)
	var halus := 0.5 - 0.5 * cos(u * PI)
	n.pos = k[0].lerp(k[1], halus)
	n.atur_badan(sin(u * PI) * 3.0, sin(u * TAU) * 0.22)
	n.advance(0.016)
	if kini.t - float(k[2]) > 0.07:
		k[2] = kini.t
		w.fx.dust(n.pos + Vector2(randf_range(-4, 4), 1))
		if randi() % 4 == 0: bunyi("duo/kursi", n.pos, 0.35)
	if u < 1.0: return false
	n.atur_badan()
	n.dikendali = false
	return true


## ["pental", orang, titik, tinggi, detik, putaran]: melambung sambil berputar, lalu mendarat di titik itu.
func _pental(n: Tokoh, x: Array, baru: bool) -> bool:
	if baru:
		kini["pental"] = [n.pos, letak(x[2]) if not (x[2] as String).begins_with("#padang_jerami") else _tempat("padang_jerami") + Vector2(2, 2)]
		n.dikendali = true
		n.face(kini.pental[1] - n.pos, true)
		if n.punya("terbang"): n.set_anim("terbang")
	var k: Array = kini.pental
	var u := clampf(kini.t / float(x[4]), 0.0, 1.0)
	var arah := 1.0 if k[1].x >= k[0].x else -1.0
	n.pos = k[0].lerp(k[1], u)
	n.position = n.pos.round()
	n.atur_badan(sin(u * PI) * float(x[3]), arah * u * TAU * float(x[5]))
	n.advance(0.016)
	if u < 1.0: return false
	n.atur_badan()
	n.dikendali = false
	if n.anim == "terbang": n.set_anim("diam")
	w._shake = maxf(w._shake, 0.35 * keras(n.pos))
	return true


func _kerumun(n: int) -> void:
	var at := tengah()
	kini["pusat"] = at
	var l := _penonton(at, 330.0).filter(func(o): return not o.terpaku() and o.mode in ["", "lingkar", "patroli"])
	for i in mini(n, l.size()):
		var o: Warga = l[i]
		var sudut := PI * (0.14 + 0.72 * (i + 0.5) / maxf(1.0, mini(n, l.size())))
		var q := w.grid.unstuck(at + Vector2(cos(sudut) * 104.0, 30.0 + sin(sudut) * 34.0), Warga.BADAN)
		if o.pos.distance_to(at) < 120.0:
			o.face(at - o.pos)
			o._wait = maxf(o._wait, 6.0)
			continue
		o.perintah("@%d,%d" % [int(q.x), int(q.y)], "", o.anak())
		o.tugas["tonton"] = true                     # sesampainya di sana ia ikut bereaksi seperti penonton lain
		_penuh.append(o)


## Tepuk tangan dengan ketukan `jeda` detik, gerak dan bunyinya bersamaan.
func _tepuk(n: Tokoh, kali: int, jeda: float, baru: bool) -> bool:
	if baru:
		kini["tepuk"] = 0
		n.dikendali = true
		n.set_anim("tepuk")
		n._hadap_kerja("tepuk")
	var i := int(kini.t / jeda)
	n._t = fposmod(kini.t / jeda, 1.0) * n._count("tepuk")
	n.show_frame()
	if i >= int(kini.tepuk) and i < kali:
		kini.tepuk = i + 1
		bunyi("tepuk_kecil", n.pos)
	if i < kali: return false
	n.dikendali = false
	n.set_anim("diam")
	return true
