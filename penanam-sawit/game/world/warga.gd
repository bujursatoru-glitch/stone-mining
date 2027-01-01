class_name Warga
extends Orang
## Satu warga. Rencananya dari NpcLogic, jalannya dan barisannya dari Penduduk. Perintah mendadak (`tugas`) mengalahkan jadwal.
## Yang terlihat bergerak dan bergaya tiap bingkai; yang jauh hanya dimajukan posisinya beberapa kali sedetik.

const JALAN := 52.0
const GEGAS := 70.0
const LARI := 118.0
const LEBAT := ["deras", "petir"]
const BADAN := Vector2(8, 6)
const ANGKUT := ["bawa", "dorong", "kotak"]
## gerak: [suara, keras, jeda terpendek dalam milidetik]
const BERSUARA := {"nangis": ["nangis", 0.6, 3200], "tawa": ["tawa", 0.42, 5000], "olok": ["tawa", 0.42, 5000], "ngopi": ["cangkir", 0.3, 9000]}
const SABAR := 1.4                 ## detik menunggu di tepi jalan sebelum meminta jalan
const DUDUK := ["ngopi", "duduk", "baca", "kelereng", "gendang", "gambus", "makan", "kantuk", "tawa_duduk"]
const DEPAN := [0, 1, 2, 6, 7]                 ## arah yang punya gambar bicara

var def: Dictionary
var id := ""
var tokoh := true                 ## tokoh cerita (punya percakapan panjang) atau warga biasa
var gaya := ""                    ## golongan bicara: guru, pedagang, polisi, ...
var grid: WorldGrid
var p: Penduduk
var pos := Vector2.ZERO
var place := ""                   ## tempat menurut rencana, lengkap dengan susunannya
var mode := ""                    ## baris, pimpin, lingkar, main, kerja, patroli, keliling, hadir, atau ""
var path := PackedVector2Array()
var talking := 0.0
var home := Vector2.ZERO          ## titik berdirinya di tempat itu
var pusat := Vector2.ZERO         ## tengah kelompoknya, untuk menghadap ke sana
var mark := Sprite2D.new()
var inside := false               ## sedang di dalam bangunan, tidak terlihat dan tidak bisa disapa
var naik := false                 ## sedang menumpang kendaraan
var di := ""                      ## id bangunan yang sedang ditempati saat `inside`
var rumah := ""                   ## id rumahnya
var tugas := {}                   ## {ke: tempat, act: kegiatan, cepat: bool}
var cakap := false                ## sedang mengobrol dengan warga lain; gayanya diatur Obrolan
var slot := 0                     ## urutan di tempat ini
var kursi := -1                   ## bangku yang ditempati
var antre := false                ## menunggu jalurnya dihitung
var lewat := 0.0                  ## detik dunia saat terakhir dimajukan
var lekat := 0.0                     ## sampai detik ini tetap dihitung penuh walau di luar layar
var _work := ""
var _wait := 0.0
var _on := 0.0
var _cek := 0.0
var _mark := ""
var _lari := false
var _membawa := false
var _giliran := 0
var _titik := 0                   ## urutan titik patroli
var _buntu := ""                  ## tempat yang ternyata tidak terjangkau
var _geser := 0.0
var _tengok := 0.0
var _tunggu := 0.0                 ## detik menunggu kendaraan lewat di tepi jalan
var _nyebrang := -4.0              ## detik tersisa sopir memberi jalan; di bawah nol berarti jeda sebelum boleh meminta lagi
var _minggir := 0.0                ## detik tersisa untuk menyingkir dari depan kendaraan
var _terkurung := 0.0              ## sudah berapa detik terus-menerus diminta menepi oleh kendaraan yang berdiri
var _sisi := Vector2.ZERO
var _aksi := ""                   ## gerak spontan yang menyela kegiatan: tertawa, terkejut, tersandung
var _aksi_sisa := 0.0
var _aksi_lama := 1.5
var ke_mobil := false             ## sedang berjalan ke kendaraannya sendiri
var peran := {}                   ## perannya di acara yang dihadiri, dari data/acara.json
var alas := 0.0                   ## berdiri sekian pixel lebih tinggi, misalnya di atas panggung
var gaya_jalan := ""               ## cara berjalannya selama adegan: panik, menggotong galon, mengobrol
var dikendali := false             ## geraknya sedang diatur langsung oleh sebuah adegan
var _suara_nanti := 0             ## milidetik paling cepat ia boleh bersuara lagi
var _santai := false              ## acaranya tanpa naskah, jadi yang hadir bebas mengobrol
var _arah_untuk := ""             ## kegiatan dan tempat yang sudah dihitung arahnya
var _awal := []                    ## [rencana sekarang, rencana berikutnya, kegiatan] kalau turun dari tumpangan lebih awal
var tamu: Warga                    ## yang sedang dilayani: pasien puskesmas, anggota koperasi
var _pegang: Sprite2D              ## barang di tangannya selama adegan
var _usai: Warga                   ## yang baru saja selesai dilayani
var _peti: Sprite2D                ## dagangan yang diletakkan di samping petani yang sedang berjualan
var gerobak := "gerobak"           ## gambar gerobaknya, menurut dagangannya
var _dorong := false               ## gerobaknya sedang dibawa: selama berkeliling dan sampai ia pulang


func _init(d: Dictionary, g: WorldGrid, tokoh_ := true) -> void:
	super(d.id if tokoh_ else d.sprite)
	def = d
	id = d.id
	tokoh = tokoh_
	grid = g
	gaya = NpcLogic.gaya(d)
	rumah = Db.folk.rumah.get(id, "") if tokoh else d.rumah
	if punya("gerobak_" + str(Db.talks.dagang.get(id, ""))):
		gerobak = "gerobak_" + str(Db.talks.dagang[id])
	_geser = (absi(id.hash()) % 100) / 100.0 * 0.3 - 0.15 if NpcLogic.gaya(def) != "tamu" else 0.0
	mark.visible = false
	add_child(mark)


func bisa(a: String) -> String:
	return super(gerobak if a == "gerobak" else a)


## Barang yang terlihat di tangannya selama adegan. Kosong berarti tangannya kosong lagi.
func genggam(gambar: String) -> void:
	if gambar == "":
		if _pegang != null: _pegang.queue_free()
		_pegang = null
		return
	if _pegang == null:
		_pegang = Sprite2D.new()
		body.add_child(_pegang)
	Art.put(_pegang, gambar)
	_letak_pegang()


## Ikut arah badannya: di samping saat menyamping, di depan perut saat menghadap ke bawah, tertutup badan saat membelakangi.
func _letak_pegang() -> void:
	_pegang.position = Vector2(0 if tuju in [0, 4] else 9, -15 - alas if not anim in DUDUK else -8.0)
	_pegang.show_behind_parent = hadap in [3, 4, 5]


func show_frame() -> void:
	super()
	if _pegang != null: _letak_pegang()


func anak() -> bool:
	return gaya in NpcLogic.ANAK


## Suara yang keluar bersama geraknya: tangis, tawa, denting cangkir. Makin jauh makin pelan, dan tiap orang punya tinggi suara sendiri.
func set_anim(a: String) -> void:
	if a != anim and BERSUARA.has(a) and visible and not inside: _bersuara(a)
	super(a)


func _bersuara(a: String) -> void:
	var b: Array = BERSUARA[a]
	var kini := Time.get_ticks_msec()
	if kini < _suara_nanti or p == null or p.w == null: return
	var v := clampf(1.15 - pos.distance_to(p.w.player.pos) / 420.0, 0.0, 1.0)
	if v <= 0.05: return
	_suara_nanti = kini + int(b[2])
	Sfx.play(b[0], v * float(b[1]), 0.03, 1.0 if a == "ngopi" else (0.92 + float(absi(id.hash()) % 23) * 0.01) * (1.3 if anak() and a == "tawa" else 1.0))


## Tinggi badan dalam pixel, untuk letak balon ucapan.
func tinggi() -> float:
	return (40.0 if gaya in ["murid_sd", "kecil"] else 50.0) - (12.0 if anim in DUDUK else 0.0) + alas


## Siap diajak mengobrol: diam di tempat, tidak sibuk, dan tidak sedang menjalankan tugas mendadak.
func bebas() -> bool:
	return gaya != "tamu" and visible and not inside and not naik and talking <= 0.0 and not cakap and _aksi_sisa <= 0.0 and path.is_empty() and not antre and (tugas.is_empty() or tugas.get("tonton", false)) and (mode in ["", "lingkar", "kerja", "layan"] or mode == "hadir" and _santai or mode in ["patroli", "keliling"] and _wait > 1.0)


## Duduk atau memegang gerobak: berbicara tanpa berputar badan.
func terpaku() -> bool:
	return anim in DUDUK or anim == gerobak


## Letakkan langsung di tempat yang seharusnya, tanpa berjalan. Dipakai saat memuat dan sesudah tidur.
func reset(s: GameState) -> void:
	tugas = {}
	cakap = false
	talking = 0.0
	_aksi_sisa = 0.0
	genggam("")
	naik = false
	antre = false
	ke_mobil = false
	_awal = []
	_buntu = ""
	_membawa = false
	_mulai(_mau(s))
	pos = home
	position = pos.round()
	path = PackedVector2Array()
	_gelar(_work == "jual")
	_masuk(place.begins_with("pulang:") or place.begins_with("dalam:"))      # yang tadinya di dalam rumah harus keluar lagi
	tuju = 0
	hadap = 0
	_wait = randf_range(0.0, 2.0)
	_on = 0.0
	set_anim("diam")


func _masuk(ya: bool) -> void:
	inside = ya
	di = NpcLogic.pokok(place.trim_prefix("pulang:").trim_prefix("dalam:")) if ya else ""


## Rencana yang berlaku sekarang, sesudah tugas mendadak dan panggilan acara.
func _mau(s: GameState) -> Array:
	if not tugas.is_empty():
		return [tugas.ke, tugas.get("act", "")]
	var want := NpcLogic.plan(s, def, tokoh, _geser)
	if not _awal.is_empty():
		if want[0] == _awal[0]:
			return [_awal[1], _awal[2]]
		_awal = []
	if want[0] == _buntu:
		return ["pulang:" + rumah, ""]
	_buntu = ""
	return want


func mau_ke(s: GameState) -> String:
	return _mau(s)[0]


## Turun dari tumpangan dekat tempat berikutnya: rencana berikutnya dijalani lebih awal.
func mendahului(s: GameState) -> void:
	var j := NpcLogic.jadwal(s, def, tokoh)
	for i in j.size() - 1:
		if j[i][1] == place and s.hour >= float(j[i][0]) - 0.3 and s.hour < float(j[i + 1][0]):
			var ke: String = j[i + 1][1]
			_awal = [place, "pulang:" + rumah if ke == "rumah" else ke, j[i + 1][2] if j[i + 1].size() > 2 else ""]


## Kendaraannya sudah terparkir: sisa perjalanan ditempuh berjalan kaki, atau lanjut ke rencana yang baru.
func sampai_parkir(s: GameState) -> void:
	var lama := place
	rencana(s)
	if place == lama:
		p.minta_jalan(self)


## Catat tempat dan kegiatan baru, lalu tentukan titik berdirinya.
func _mulai(want: Array) -> void:
	p.lepas(self)
	tamu = null
	_gelar(false)
	place = want[0]
	_work = want[1]
	_dorong = _work == "gerobak" or _dorong and place in ["rumah", "pulang:" + rumah]
	mode = "" if place.begins_with("pulang:") or place.begins_with("dalam:") or place.begins_with("@") else place.get_slice(":", 1) if place.contains(":") else ""
	if place.begins_with("patroli:") or place.begins_with("keliling:"):
		mode = place.get_slice(":", 0)
	elif place.begins_with("acara:"):
		mode = "hadir"
		_arah_untuk = ""
		_santai = not Acara.def(place.get_slice(":", 1)).has("naskah")
	elif place.begins_with("tonton:"):
		mode = "hadir"
		_arah_untuk = ""
		_santai = true
	elif place.begins_with("kejadian:") or place.begins_with("janji:"):
		mode = "hadir"
		_arah_untuk = ""
		_santai = false
	elif place.begins_with("kendara:"):
		mode = ""
		p.menunggu(self)
	p.isi_tempat(self)


func rencana(s: GameState) -> void:
	if cakap and tugas.is_empty():
		return                                       # selesaikan dulu obrolannya
	var m := p.w.traffic.tumpangan(self) if naik else null
	if m != null and (m.id.begins_with("w:") or m.st == "jalan" or m.st == "singgah" and Lalin.awak(self)):
		return                                       # menunggu kendaraannya berhenti
	var want := _mau(s)
	if want[0] == place:
		_work = want[1]
		return
	var luar := inside
	var dari := di
	if m != null:
		p.w.traffic.turun(self, m)
	naik = false
	ke_mobil = false
	_mulai(want)
	if luar and place in ["dalam:" + dari, "pulang:" + dari]:
		return                                       # sudah di dalam bangunan yang sama
	if luar:
		_masuk(false)
	_membawa = _work == "jual" or tugas.get("bawa", false)                       # hasil panennya dibawa dari rumah atau sawah sampai ke pasar
	_lari = false
	cakap = false
	_on = 0.0
	p.minta_jalan(self)
	_lari = mode == "hadir" and peran.has("lari")            # yang menolong datang berlari


## Tempat tujuannya tidak bisa dicapai, misalnya jembatan masih putus: pulang saja.
func buntu() -> void:
	if place.begins_with("pulang:"):
		if not visible:
			pos = home
			_masuk(true)
		return
	_buntu = place
	_mulai(["pulang:" + rumah, ""])
	p.minta_jalan(self)


## Nama tempat yang sedang dituju atau ditempati, untuk ditanyakan ke tetangga.
func nama_tempat() -> String:
	if naik:
		return Db.t("jalan")
	if place.begins_with("patroli:"):
		return Db.t("jalan, berpatroli")
	if place.begins_with("keliling:"):
		return Db.t("jalan, berjualan keliling")
	if place.begins_with("@"):
		return Db.t("depan rumah")
	var a := NpcLogic.pokok(place.trim_prefix("pulang:").trim_prefix("dalam:"))
	var n := Tempat.nama(a)
	return n if n != "" else Db.t("sekitar desa")


func perintah(ke: String, act := "", cepat := false) -> void:
	tugas = {"ke": ke, "act": act, "cepat": cepat}
	_cek = 0.0


func selesai_tugas() -> void:
	tugas = {}
	_cek = 0.0


func tick(delta: float, s: GameState, near: bool) -> void:
	_cek -= delta
	if _cek <= 0.0:
		_cek = randf_range(0.5, 0.9) if near else randf_range(1.2, 2.4)
		rencana(s)
	var tinggi_ := float(peran.get("tinggi", 0.0)) if mode == "hadir" and path.is_empty() and not antre and not inside else 0.0
	if tinggi_ != alas:
		alas = tinggi_
		body.position.y = -alas
	if inside or naik:
		return
	if _minggir > 0.0:
		_menyingkir(delta)
		position = pos.round()
		return
	if _aksi_sisa > 0.0 and talking <= 0.0:
		_aksi_sisa -= delta
		if near: _beraksi(delta)
		position = pos.round()
		return
	if talking > 0.0:
		talking -= delta
		if near:
			_omong()
			advance(delta)
	elif cakap:
		if near and not dikendali: advance(delta)
	elif not path.is_empty():
		_jalan(delta, s, near)
	elif not antre:
		_wait -= delta
		_on -= delta
		if mode in ["patroli", "keliling"]:
			_berkeliling(delta, near)
		elif near:
			match mode:
				"baris", "pimpin": _berbaris()
				"lingkar": _melingkar(delta)
				"hadir": _hadir(delta)
				"main": _bermain(delta)
				"kerja": _bekerja(delta)
				"layan": _melayani(delta)
				_: _busy(delta, s)
	elif near:
		set_anim("diam")
		advance(delta)
	position = pos.round()


## Gerak spontan sebentar, lalu kegiatannya dilanjutkan. Yang sedang duduk cukup tandanya saja.
func aksi(a: String, lama: float) -> void:
	var x := bisa(a)
	if terpaku() or naik or inside or x == "" or not punya(x) or mode in ["baris", "pimpin"] or p.jalan.luar_lajur(pos).distance_squared_to(pos) > 4.0:      # tidak berhenti di lajur kendaraan
		return
	_aksi = x
	_aksi_sisa = lama
	_aksi_lama = lama
	_hadap_kerja(x)
	set_anim(x)


func _beraksi(delta: float) -> void:
	set_anim(_aksi)
	if _aksi == "jatuh":                               # tidak berulang: rebah, lalu bangkit lewat bingkai yang sama
		turn(delta)
		_t = clampf((_aksi_lama - _aksi_sisa) * 6.0, 0.0, _count(_aksi) - 0.01) if _aksi_sisa > 0.4 else maxf(0.0, _aksi_sisa * 6.0)
		show_frame()
	else:
		advance(delta)
	if _aksi_sisa <= 0.0:
		set_anim("diam")


## Terdorong selangkah karena tersenggol atau menghindar.
func oleng(arah: Vector2) -> void:
	if terpaku() or _work == "atur":
		return
	var q := grid.slide(pos, BADAN, arah.normalized() * 11.0)
	if not grid.blocked(q, BADAN):
		pos = q


## Diminta memberi jalan oleh kendaraan yang tertahan: melangkah ke luar lajurnya lalu menunggu sebentar.
## Titik di depan orang yang sedang meminta jalan, atau tempatnya berdiri kalau tidak.
func sebrang() -> Vector2:
	return pos + (path[0] - pos).normalized() * 22.0 if _nyebrang > 0.0 and not path.is_empty() else pos


## Diminta menepi oleh kendaraan yang tertahan. Yang sudah lama menepi padahal hendak lewat gantian diberi jalan, supaya tidak saling mengunci.
func diklakson(m: Mobil, at := m.pos, f := m.depan()) -> void:
	if _nyebrang > 0.0: return
	if _terkurung > 5.0 and not path.is_empty():
		_terkurung = 0.0
		_minggir = 0.0
		_nyebrang = 8.0
		_tunggu = 5.0
		_tengok = 0.6
	else: minggir(m, at, f)


func minggir(m: Mobil, at := m.pos, f := m.depan()) -> void:
	if _minggir > 1.9 or anim in DUDUK and kursi >= 0 or _work == "atur":
		return
	var kanan := Vector2(-f.y, f.x)
	var t := (pos - at).dot(kanan)
	for k in [1.0 if t >= 0.0 else -1.0, -1.0 if t >= 0.0 else 1.0]:
		var q: Vector2 = pos + kanan * (k * (m.badan.y + 16.0) - t)
		if not grid.blocked(q, BADAN):
			_sisi = q
			_minggir = 2.6
			return


func _menyingkir(delta: float) -> void:
	_minggir -= delta
	_terkurung += delta
	var to := _sisi - pos
	if to.length() > 2.0:
		var step := minf(to.length(), GEGAS * 1.3 * delta)
		pos += to.normalized() * step
		face(to)
		set_anim(_larian())
		advance_walk(delta, step)
	else:
		set_anim("diam")
		advance(delta)


## Gaya berbicara: yang sedang duduk tetap duduk.
func _omong() -> void:
	if terpaku():
		return
	set_anim("bicara" if tuju in DEPAN and punya("bicara") else "diam")


## Gerak berlari untuk arah yang sedang dituju. Yang hanya punya gambar lari ke samping melangkah cepat saat menuju ke atas atau ke bawah.
func _larian() -> String:
	return "lari" if punya("lari") and (not tuju in [0, 4] or Art.has("%s/lari/%s/0" % [who, NAMA[tuju]])) else "jalan"


func dengar() -> void:
	if not terpaku():
		set_anim("diam")


func _jalan(delta: float, s: GameState, near: bool) -> void:
	var gegas: bool = tugas.get("cepat", false) or _lari
	var v := LARI if gegas else (GEGAS if s.weather in LEBAT else JALAN)
	var step := v * delta
	_terkurung = maxf(0.0, _terkurung - delta * 1.5)
	if near:                                          # tengok dulu sebelum menyeberang
		_nyebrang -= delta
		_tengok -= delta
		if _tengok <= 0.0:
			_tengok = 0.12
			_tunggu = _tunggu + 0.12 if p.w.traffic.awas(pos, (path[0] - pos).normalized()) else 0.0
			if _tunggu > (0.2 if gaya == "tamu" else SABAR) and _nyebrang <= (-0.6 if gaya == "tamu" else -4.0): _nyebrang = 3.4      # sudah lama menunggu: minta jalan, sopir yang jauh melambat. Rombongan tamu selalu didahulukan
		if _tunggu > 0.0 and _tunggu < 5.0:
			set_anim("bawa_diam" if _membawa and punya("bawa_diam") else ("lambai" if _nyebrang > 0.0 and punya("lambai") else "diam"))
			advance(delta)
			return
	if not near and path.size() > 6:
		step *= 4.0                                   # perjalanan jauh di luar layar dipersingkat
	var sisa := step
	var to := Vector2.ZERO
	while sisa > 0.0 and not path.is_empty():
		to = path[0] - pos
		var d := to.length()
		if d <= sisa:
			pos = path[0]
			path.remove_at(0)
			sisa -= d
		else:
			pos += to / d * sisa
			sisa = 0.0
	if near:
		face(to)
		var a := _larian() if gegas or s.weather in LEBAT else "jalan"
		if _dorong and mode in ["", "keliling"] and punya(gerobak):
			a = gerobak
		elif _membawa:
			a = bisa(_work if not tugas.get("bawa", false) else "kotak")
		if gaya_jalan != "" and punya(gaya_jalan): a = gaya_jalan
		elif _work == "gotong_galon" and punya(_work): a = _work
		set_anim(a)
		advance_walk(delta, step)
	if path.is_empty():
		_tiba()


func _tiba() -> void:
	_lari = false
	if ke_mobil:
		p.w.traffic.masuk_mobil(self)
		return
	if place.begins_with("pulang:") or place.begins_with("dalam:"):
		_masuk(true)
		return
	_wait = randf_range(0.2, 1.0)
	if _work == "jual" and _membawa:
		_membawa = false
		_gaya(bisa("ambil"), 1)
		_gelar(true)
	if mode == "patroli":
		_wait = randf_range(2.0, 6.0)
	elif mode == "keliling":
		_wait = randf_range(10.0, 18.0)


# ---------------------------------------------------------------- kegiatan
## Arah yang punya gambar untuk kegiatan ini.
func _hadap_kerja(a: String) -> void:
	var pilihan := []
	if Art.has("%s/%s/d/0" % [who, a]): pilihan.append(0)
	if Art.has("%s/%s/s/0" % [who, a]): pilihan.append_array([2, 6])
	if not pilihan.is_empty() and not tuju in pilihan:
		tuju = pilihan[randi() % pilihan.size()]
		hadap = tuju


func _gaya(a: String, putaran: int) -> void:
	_hadap_kerja(a)
	set_anim(a)
	_on = _count(a) / float(LAJU.get(a, 6.0)) * putaran


## Kegiatan di satu tempat, diselingi berpindah sedikit, melihat sekitar, dan beristirahat.
func _busy(delta: float, s: GameState) -> void:
	if _work == "gerobak" and punya(gerobak):
		_pegang_gerobak(delta)
		return
	if _on > 0.0:
		advance(delta)
		return
	if _wait > 0.0 and not (kursi >= 0 and not anim in DUDUK and bisa(_work) in DUDUK):      # yang sudah di bangkunya langsung duduk, tidak berdiri di atasnya
		set_anim("putar" if hadap != tuju and punya("putar") else "diam")
		advance(delta)
		return
	var a := bisa("lambai" if _work == "jual" else _work)
	if a in DUDUK:
		if kursi >= 0 or a == "kelereng": tuju = p.arah_kursi(self)
		_hadap_kerja(a)
		set_anim(a)
		_on = randf_range(6.0, 14.0)
		return
	if _work in ANGKUT and a in ANGKUT:
		_angkut()
		return
	if a != "" and not a in ["lari", "jalan"] and randf() < 0.72:
		_gaya(a, randi_range(2, 5) if a != "lambai" else 1)
		_wait = randf_range(0.6, 2.4)
		return
	if a == "lari" and not s.weather in LEBAT:
		_bolak_balik()
		return
	var q := p.jalan.luar_lajur(home + Vector2(randf_range(-30.0, 30.0), randf_range(-6.0, 15.0)))
	if kursi < 0 and randf() < 0.45 and not s.weather in LEBAT and not grid.blocked(q, BADAN):
		_ke(q)
	else:
		face([Vector2.DOWN, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][randi() % 4])
	_wait = randf_range(0.8, 3.0)


## Berlari bolak-balik sepanjang jalurnya, dengan jeda napas sesekali.
func _bolak_balik() -> void:
	_giliran += 1
	var q := p.jalan.luar_lajur(home + Vector2(randf_range(70.0, 130.0) * (1.0 if _giliran % 2 == slot % 2 else -1.0), randf_range(-8.0, 8.0)))
	if not grid.blocked(q, BADAN):
		_ke(q, true)
	_wait = randf_range(1.4, 2.8) if randf() < 0.3 else 0.15


## Berjalan ke titik dekat. Jalur pendek dicari supaya tidak menembus pagar.
func _ke(q: Vector2, lari_ := false) -> void:
	path = grid.path(pos, q) if pos.distance_to(q) > 40.0 else PackedVector2Array([q])
	if not path.is_empty() and path[-1].distance_to(q) > 40.0:
		path = PackedVector2Array()
	_lari = lari_


## Mengangkut: ambil di satu ujung, letakkan di ujung lain, lalu kembali dengan tangan kosong.
func _angkut() -> void:
	_giliran += 1
	var ujung := p.jalan.luar_lajur(home + Vector2(76.0 if slot % 2 == 0 else -76.0, 14.0 + 10.0 * (slot % 3)))
	if grid.blocked(ujung, BADAN):
		ujung = home + Vector2(-64.0 if slot % 2 == 0 else 64.0, 22.0)
	if _giliran % 2 == 1:
		_gaya(bisa("ambil"), 1)
		_membawa = true
		_ke(ujung if not grid.blocked(ujung, BADAN) else home)
	else:
		_gaya(bisa("ambil"), 1)
		_membawa = false
		_ke(home)
	_wait = randf_range(0.2, 0.8)


## Peti dagangan di samping kaki, selama petaninya berjualan di pasar.
func _gelar(ya: bool) -> void:
	if ya and _peti == null:
		_peti = Art.sprite("obj/keranjang%d" % (1 + slot % 2))
		_peti.position = Vector2(19.0 if slot % 2 == 0 else -19.0, 3.0)
		add_child(_peti)
	if _peti != null:
		_peti.visible = ya


## Melayani bergiliran: datangi yang menunggu di tempat yang sama, hadapi, kerjakan, lalu ke orang berikutnya.
func _melayani(delta: float) -> void:
	if _on > 0.0 or _wait > 0.0:
		if _on <= 0.0: set_anim("diam")
		advance(delta)
		return
	if tamu != null and (not tamu.path.is_empty() or tamu.inside or tamu.naik):
		tamu = null
	if tamu != null and pos.distance_to(tamu.pos) < 34.0:
		tuju = 2 if tamu.pos.x > pos.x else 6
		hadap = tuju
		var a := bisa(_work)
		set_anim(a if a != "" else "diam")
		_on = _count(anim) / float(LAJU.get(anim, 6.0)) * randi_range(2, 3)
		_wait = randf_range(0.8, 2.2)
		_usai = tamu
		tamu = null
		return
	tamu = p.yang_menunggu(self)
	_wait = randf_range(0.4, 0.9)
	if tamu == null:
		if pos.distance_to(home) > 12.0:
			_ke(home)
		else:
			_gaya(bisa("catat"), 2)
			_wait = randf_range(1.5, 4.0)
		return
	var kiri := p.di_ujung_kiri(tamu) if tamu.kursi >= 0 else pos.x < tamu.pos.x
	for x: float in ([-24.0, 24.0] if kiri else [24.0, -24.0]):
		var q := tamu.pos + Vector2(x, 2.0)
		if not grid.blocked(q, BADAN) and not p.ada_orang(q, self):
			_ke(q)
			return
	tamu = null


## Baris dan pemimpinnya bergerak serempak mengikuti irama Penduduk.
func _berbaris() -> void:
	tuju = 4 if mode == "baris" else 0
	var a := bisa(_work)
	if a != "" and not Art.has("%s/%s/u/0" % [who, a]) and mode == "baris":
		tuju = 0 if Art.has("%s/%s/d/0" % [who, a]) else 2
	hadap = tuju
	set_anim(a if a != "" and not a in ["lari", "jalan"] else "diam")
	_t = fmod(p.waktu * float(LAJU.get(anim, 2.0)), _count(anim))
	show_frame()


func _melingkar(delta: float) -> void:
	face(pusat - pos)
	var a := bisa(_work)
	if a in DUDUK:
		if not Art.has("%s/%s/%s/0" % [who, a, NAMA[tuju]]):
			tuju = 0 if pusat.y >= pos.y - 4.0 else (2 if pusat.x > pos.x else 6)
		set_anim(a)
	elif _on <= 0.0:
		if a != "" and randf() < 0.75 and Art.has("%s/%s/%s/0" % [who, a, NAMA[tuju]]):
			set_anim(a)
			_on = _count(a) / float(LAJU.get(a, 6.0)) * randi_range(2, 4)
		elif randf() < 0.3 and punya("lambai") and tuju in DEPAN:
			set_anim("lambai")
			_on = _count("lambai") / 8.0
		else:
			set_anim("diam")
			_on = randf_range(1.5, 4.0)
	advance(delta)


## Menghadiri acara: menghadap ke arah perannya dan mengerjakan bagiannya. Yang serempak mengikuti irama Penduduk.
func _hadir(delta: float) -> void:
	var a := bisa(_work)
	if a == "lari" and not p.w.sim.s.weather in LEBAT:
		if _wait > 0.0:
			set_anim("diam")
			advance(delta)
		else:
			_bolak_balik()
		return
	if _arah_untuk != a + place:
		_arah_untuk = a + place
		tuju = _arah_terdekat(a, pusat - pos)
	if peran.get("serempak", false) and a != "":
		hadap = tuju
		set_anim(a)
		_t = fmod(p.waktu * float(LAJU.get(anim, 2.0)), _count(anim))
		show_frame()
		return
	if a in DUDUK or a in ["pancing", "gambus", "gendang", "tari", "aduk"]:
		set_anim(a)
	elif _on <= 0.0:
		if a != "" and not a in ["lari", "jalan"] and anim == "diam":
			set_anim(a)
			_on = _count(a) / float(LAJU.get(a, 6.0)) * randi_range(2, 4 if a in ["tepuk", "lambai", "hormat"] else 7)
		else:
			set_anim("diam")
			_on = randf_range(1.2, 4.0)
	advance(delta)


## Arah yang punya gambar untuk kegiatan ini dan paling dekat dengan yang dipandang.
func _arah_terdekat(a: String, ke: Vector2) -> int:
	var sudut := PI * 0.5 - ke.angle()
	var best := kunci_arah(ke)
	var top := INF
	for i in 8:
		if a != "" and Art.has("%s/%s/%s/0" % [who, a, NAMA[i]]):
			var d := absf(angle_difference(i * PI * 0.25, sudut))
			if d < top:
				top = d
				best = i
	return best


func _bekerja(delta: float) -> void:
	if _on > 0.0:
		advance(delta)
		return
	if _wait > 0.0:
		set_anim("diam")
		advance(delta)
		return
	_giliran += 1
	var a := bisa(_work)
	if a == "" or a == "lari" or _giliran % 4 == 0:
		_ke(p.dekat_rekan(self) if randf() < 0.45 else p.titik_acak(self, 220.0))
		return
	_gaya(a, randi_range(2, 4))
	_wait = randf_range(0.3, 1.2)


func _bermain(delta: float) -> void:
	var a := bisa(_work)
	if _work == "tendang" and p.main_bola(self, delta):
		return
	if a in DUDUK:
		_hadap_kerja(a)
		set_anim(a)
		advance(delta)
		return
	if _on > 0.0:
		advance(delta)
		return
	if _wait > 0.0:
		set_anim("diam")
		advance(delta)
		return
	if randf() < 0.25 and punya("lambai"):
		_gaya("lambai", 1)
		return
	_ke(p.titik_acak(self, 130.0), true)
	_wait = randf_range(0.2, 1.4)


## Berlari langsung ke titik tanpa jalur, untuk mengejar bola di lapangan terbuka. Kembali jarak yang tersisa.
func kejar(q: Vector2, delta: float, v := LARI, cara := "") -> float:
	var to := q - pos
	var d := to.length()
	if d < 5.0:
		set_anim("diam")
		advance(delta)
		return d
	var step := minf(d, v * delta)
	pos = grid.slide(pos, BADAN, to / d * step)
	face(to)
	set_anim(cara if cara != "" and punya(cara) else (_larian() if v > 80.0 else "jalan"))
	advance_walk(delta, step)
	return d - step


func tendang(ke: Vector2) -> void:
	face(ke - pos, true)
	_gaya("tendang" if punya("tendang") else "diam", 1)
	_wait = 0.25


## Berhenti berjualan: berdiri memegang gerobak, kakinya tidak melangkah.
func _pegang_gerobak(delta: float) -> void:
	set_anim(gerobak)
	turn(delta)
	show_frame()


func _berkeliling(delta: float, near: bool) -> void:
	if _wait > 0.0:
		if near:
			if mode == "keliling" and punya(gerobak):            # gerobaknya tetap terlihat saat berhenti
				_pegang_gerobak(delta)
				return
			if _on <= 0.0:
				_on = randf_range(1.2, 2.6)
				face([Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT][randi() % 3])
			var a := bisa(_work)
			set_anim(a if a != "" and not a in ["lari", "jalan"] else "diam")
			_hadap_kerja(anim)
			advance(delta)
		return
	var rute := p.rute_keliling(self)
	_titik = (_titik + 1) % rute.size()
	home = p.singgah(self, rute[_titik])
	p.minta_jalan(self)
	_lari = _work == "lari"


# ---------------------------------------------------------------- tanda di atas kepala
func set_mark(m: String) -> void:
	if m == _mark:
		return
	_mark = m
	mark.visible = m != ""
	if m != "":
		Art.put(mark, "ikon/" + m)
		mark.offset = Vector2(-12, -24)


func bounce(t: float) -> void:
	if mark.visible:
		mark.position = Vector2(0, -54.0 - absf(sin(t * 3.2)) * 4.0)
