class_name Drama
extends RefCounted
## Kejadian kecil antarwarga yang berjalan sendiri di dekat pemain: anak diejek lalu pulang memanggil orang tuanya, orang terpeleset,
## belanjaan tumpah, pusing kepanasan, terserempet, kendaraan mogok, dan warga yang menghampiri pemain. Pemain boleh menolong, boleh
## tidak; adegannya tetap selesai. Satu adegan adalah daftar langkah yang dijalankan berurutan.

const JEDA := [55.0, 110.0]
const DEKAT := 300.0
const RUMAH := 1000.0              ## paling jauh rumah anak dari tempat bermainnya supaya adegannya tidak terlalu lama
const PANGGILAN := {"Bu": "Ibu", "Pak": "Ayah", "Nek": "Nenek", "Mbah": "Kakek", "Kai": "Kakek"}

var w: World
var saluran := "drama"             ## nama permintaan dan sasaran ke dunia, supaya panggung lain bisa memakai mesin yang sama
var kini := {}                     ## {id, l: langkah, i, t, orang, bantu, jawab, titik, sopir}
var _jeda := 30.0
var _cek := 3.0
var _kali := {}                    ## "id:hari" -> banyaknya adegan ini hari itu
var _barang: Array[Sprite2D] = []


func siapkan(world: World) -> void:
	w = world


func sibuk() -> bool:
	return not kini.is_empty()


## Hentikan adegan dan kembalikan semua orang ke urusannya: tidur, memuat, pindah tempat, atau cerita dimulai.
func batal() -> void:
	for n in kini.get("orang", []): _lepas(n)
	kini = {}
	for b in _barang: b.queue_free()
	_barang.clear()
	_jeda = maxf(_jeda, 20.0)


func _lepas(n: Warga) -> void:
	n.cakap = false
	n.lekat = 0.0
	if not n.tugas.is_empty(): n.selesai_tugas()


func tick(delta: float) -> void:
	if not kini.is_empty():
		_jalankan(delta)
		return
	_jeda -= delta
	_cek -= delta
	if _jeda > 0.0 or _cek > 0.0:
		return
	_cek = 3.5
	if w.control and not w.beradegan(self) and not Tugas.ada(w.sim.s) and not w.raga.sibuk() and w.tumpang.m == null and randf() < 0.6: coba()


# ---------------------------------------------------------------- memilih adegan
## Pilih satu adegan yang masuk akal di sekitar pemain sekarang. `paksa` menyebut adegannya, untuk pengujian. Kembali id-nya, atau "".
func coba(paksa := "") -> String:
	var s := w.sim.s
	var l := [["hampiri", 1.0], ["anak", 2.4], ["tumpah", 1.2], ["pusing", 1.6 if s.weather in ["kemarau", "cerah"] and s.hour > 10.0 and s.hour < 16.0 else 0.5],
		["jatuh", 3.0 if s.basah > 0.45 else 0.0], ["serempet", 0.8], ["mogok", 0.9]]
	if paksa != "": l = [[paksa, 1.0]]
	while not l.is_empty():
		var jumlah: float = l.reduce(func(a, x): return a + x[1], 0.0)
		if jumlah <= 0.0:
			return ""
		var r := randf() * jumlah
		var i := 0
		while i < l.size() - 1 and r >= l[i][1]:
			r -= l[i][1]
			i += 1
		var id: String = l[i][0]
		l.remove_at(i)
		var kunci := "%s:%d" % [id, s.day]
		if paksa == "" and int(_kali.get(kunci, 0)) >= 2:
			continue
		if call("_coba_" + id):
			if _kali.size() > 40: _kali.clear()
			_kali[kunci] = int(_kali.get(kunci, 0)) + 1
			return id
	return ""


## Warga bebas di dekat pemain, yang paling dekat lebih dulu.
func _bebas(jauh := DEKAT, saring := Callable()) -> Array:
	var l := w.penduduk.tampak.filter(func(n): return n.bebas() and n.pos.distance_to(w.player.pos) < jauh and w.view.grow(-30).has_point(n.pos) and (not saring.is_valid() or saring.call(n)))
	l.sort_custom(func(a, b): return a.pos.distance_squared_to(w.player.pos) < b.pos.distance_squared_to(w.player.pos))
	return l


## Orang dewasa serumah yang bisa dipanggil anak ini, atau null.
func wali(n: Warga) -> Warga:
	var l: Array = w.penghuni(n.rumah).filter(func(m): return m != n and not m.anak() and not m.naik and not m.gaya in ["remaja", "tamu"] and m.tugas.is_empty() and not m.mode in ["hadir", "baris", "pimpin"])
	l.sort_custom(func(a, b): return _tua(a) > _tua(b))
	return null if l.is_empty() else l[0]


static func _tua(n: Warga) -> int:
	return {"Bu": 4, "Pak": 3, "Nek": 2, "Mbah": 2, "Kai": 2}.get(NpcLogic.sapa(n.def), 1)


static func panggilan(n: Warga) -> String:
	return Db.t(PANGGILAN.get(NpcLogic.sapa(n.def), "Kakak"))


# ---------------------------------------------------------------- menjalankan langkah
func mulai(id: String, orang: Array, langkah: Array) -> void:
	for n: Warga in orang:
		w.penduduk.obrolan.putus(n)
		w.penduduk.balon.diam(n)
		n.cakap = true
		if not n.terpaku(): n.set_anim("diam")
	kini = {"id": id, "l": langkah, "i": 0, "t": 0.0, "baru": true, "orang": orang.duplicate(), "bantu": {}, "jawab": ""}


func _jalankan(delta: float) -> void:
	for n: Warga in kini.orang:
		n.lekat = w.penduduk.waktu + 3.0
	kini.t += delta
	for x in 12:                       # langkah tanpa waktu dijalankan berturut-turut
		if kini.is_empty():
			return
		if kini.i >= kini.l.size():
			_selesai()
			return
		var baru: bool = kini.baru
		kini.baru = false
		var l: Array = kini.l
		if not _langkah(l[kini.i], baru):
			return
		if kini.is_empty() or kini.l != l:      # adegannya bercabang
			continue
		kini.i += 1
		kini.t = 0.0
		kini.baru = true


## Ganti sisa adegan dengan langkah lain.
func cabang(langkah: Array) -> void:
	if kini.is_empty():
		return
	kini.l = langkah
	kini.i = 0
	kini.t = 0.0
	kini.baru = true
	kini.bantu = {}


func _selesai() -> void:
	for n in kini.orang: _lepas(n)
	for b in _barang: b.queue_free()
	_barang.clear()
	kini = {}
	_jeda = randf_range(JEDA[0], JEDA[1])
	w.sim.after()


func _langkah(x: Array, baru: bool) -> bool:
	var t: float = kini.t
	match x[0]:
		"kata":                            # ["kata", orang, kalimat atau daftar, tunggu]
			if baru: kata(x[1], x[2])
			return t >= (x[3] if x.size() > 3 else 2.3)
		"gerak":                           # ["gerak", orang, anim, tunggu]
			if baru: gerak(x[1], x[2])
			return t >= (x[3] if x.size() > 3 else 0.0)
		"emot":
			if baru: w.penduduk.balon.emot(x[1], x[2])
			return true
		"hadap":                           # ["hadap", orang, orang lain atau titik]
			if not x[1].terpaku(): x[1].face(_titik(x[2]) - x[1].pos)
			return true
		"tunggu":
			return t >= x[1]
		"lalu":
			(x[1] as Callable).call()
			return true
		"bantu":                           # ["bantu", orang, teks, ikon, sesudah ditolong, detik]
			if baru: kini.bantu = {"n": x[1], "teks": x[2], "ikon": x[3], "cb": x[4]}
			if t < x[5]:
				return false
			kini.bantu = {}
			return true
		"asap":
			if randf() < 0.35: w.fx.add("ui/debu", x[1].pos + x[1].depan() * x[1].badan.x * 0.7 - Vector2(0, 14), Vector2(randf_range(-6, 6), -26), 1.1, Color(0.35, 0.35, 0.38, 0.8))
			return t >= x[2]
		"dialog":                          # ["dialog", pembuat jendela]: berhenti sampai pemain menjawab
			if baru:
				kini.jawab = ""
				kini.dialog = x[1]
				w.minta.emit(saluran, "")
			return t > 0.35 and not Game.paused
		"ke":                              # ["ke", [[orang, titik, lari], ...], jarak]
			return _pergi(x, baru)
		"iring":                           # ["iring", orang, detik]: berjalan bersama pemain
			return _iring(x[1], x[2], baru)
	return true


func _titik(x: Variant) -> Vector2:
	if x is Callable: return x.call()
	return x if x is Vector2 else x.pos


func _pergi(x: Array, baru: bool) -> bool:
	var jarak: float = x[2] if x.size() > 2 else 30.0
	var sampai := true
	for e in x[1]:
		var n: Warga = e[0]
		var q := _titik(e[1])
		var kunci := "ke" + n.id
		if baru or (kini.get(kunci, q) as Vector2).distance_to(q) > 60.0:          # tujuannya ikut bergeser: pemain berjalan pergi
			kini[kunci] = q
			n.cakap = false
			n.perintah("@%d,%d" % [int(q.x), int(q.y)], "", e[2] if e.size() > 2 else true)
		var dekat: bool = n.pos.distance_to(q) < jarak or kini.t > 1.5 and n.path.is_empty() and not n.antre and not n.inside
		if dekat:
			n.cakap = true
			n.path = PackedVector2Array()
			if n.anim in ["jalan", "lari"]: n.set_anim("diam")
		else:
			sampai = false
	if sampai:
		return true
	if kini.t > 24.0:                      # jalannya terhalang: adegan ditutup baik-baik
		batal()
	return false


func kata(n: Node2D, x: Variant, isi := {}) -> void:
	var t: String = x if x is String else x[randi() % x.size()]
	if n is Warga: t = t.format(kini.get("nama", {}))
	else: t = t.format(isi)
	w.penduduk.balon.ucap(n, t)
	if n is Warga and not n.terpaku() and n.anim == "diam" and n.punya("bicara"): n.set_anim("bicara")


func gerak(n: Warga, a: String) -> void:
	if a == "jatuh":                       # rebah lalu bangkit sekali, tidak berulang
		n.aksi("jatuh", 2.4)
		return
	var b := n.bisa(a)
	if b == "" or b in Warga.DUDUK and not a in Warga.DUDUK: b = "bicara" if n.punya("bicara") else "diam"      # tanpa gambar lembar sosial: cukup berbicara
	n.set_anim(b)
	n._hadap_kerja(b)


func _rasa(n: Warga, e: String, kuat := 0.5) -> void:
	Batin.rasa(w.sim.s, n.id, e, kuat)


# ---------------------------------------------------------------- pertolongan pemain
func sasaran() -> Array:
	var b: Dictionary = kini.get("bantu", {})
	if b.is_empty() or not w.player.visible or w.player.vehicle != "" and kini.id != "tertabrak":
		return []
	return [{"jenis": saluran, "id": kini.id, "pos": b.n.pos, "r": 56.0, "teks": b.teks, "ikon": b.ikon}]


func pakai() -> void:
	var b: Dictionary = kini.get("bantu", {})
	if b.is_empty():
		return
	kini.bantu = {}
	(b.cb as Callable).call()


func jawab(k: String) -> void:
	if not kini.is_empty(): kini.jawab = k


func _tolong(n: Warga, suka := 3.0, percaya := 3.0) -> void:
	var s := w.sim.s
	Hubungan.tambah(s, n.id, suka, percaya)
	Batin.ingat(s, n.id, "bantu", "", 0.5)
	Reputasi.add(s, "warga", 0.6)
	s.bump("tolong_warga")
	w.sim.gain_xp(6)
	w.penduduk.balon.emot(n, "hati")
	Sfx.play("hati", 0.7)


## Orang di sekitar yang ikut melihat, menoleh ke kejadian.
func _saksi(at: Vector2, kecuali: Array, l: Array, ikon := "") -> Warga:
	var out: Warga = null
	for n in w.penduduk.tampak:
		if n in kecuali or not n.bebas() or n.pos.distance_to(at) > 170.0:
			continue
		if not n.terpaku(): n.face(at - n.pos)
		n._wait = maxf(n._wait, 3.0)
		if ikon != "": w.penduduk.balon.emot(n, ikon)
		if out == null: out = n
	if out != null and not l.is_empty(): kata(out, l)
	return out


# ---------------------------------------------------------------- anak menangis
func _coba_anak() -> bool:
	var l := _bebas(DEKAT, func(n): return n.gaya in ["murid_sd", "kecil", "murid_smp"])
	for k in l:
		if not k.gaya in ["murid_sd", "kecil"]:
			continue
		var o := wali(k)
		if o == null or Penduduk.titik("pulang:" + k.rumah).distance_to(k.pos) > RUMAH:
			continue
		for p in l:
			if p != k and p.rumah != k.rumah and p.pos.distance_to(k.pos) < 170.0:
				anak_menangis(k, p, o)
				return true
	return false


func _nama(k: Warga, p: Warga, o: Warga) -> void:
	kini.nama = {"k": k.def.nama, "p": p.def.nama if p != null else w.sim.s.player_name, "w": panggilan(o) if o != null else Db.t("Ibu"), "s": NpcLogic.sapa(o.def) if o != null else "Bu"}


## Enam tahap: diejek, menangis, pulang mencari orang tuanya, orang tuanya datang, ditegur baik-baik, lalu berdamai.
func anak_menangis(k: Warga, p: Warga, o: Warga) -> void:
	var d: Dictionary = Db.drama.anak
	mulai("anak", [k, p], [
		["ke", [[p, k.pos + Vector2(34 if p.pos.x > k.pos.x else -34, 2), false]], 26.0],
		["hadap", p, k], ["hadap", k, p], ["gerak", p, "olok"], ["kata", p, d.ejek, 2.4],
		["gerak", k, "sedih"], ["kata", k, d.korban, 2.0], ["gerak", p, "tawa", 1.0],
		["lalu", func():
			_rasa(k, "sedih", 0.8)
			_saksi(k.pos, [k, p], d.saksi, "bingung")],
		["gerak", k, "nangis"], ["kata", k, d.nangis, 1.6],
		["bantu", k, Db.t("Tenangkan %s") % k.def.nama, "hati", _tenangkan.bind(k, p), 7.0],
		["lalu", _mengadu.bind(k, p, o)]])
	_nama(k, p, o)


func _tenangkan(k: Warga, p: Warga) -> void:
	var d: Dictionary = Db.drama.anak
	w.player.play_action("elus" if w.player.punya("elus") else "lambai", 1.6)
	w.player.face(k.pos - w.player.pos)
	cabang([["hadap", k, w.player], ["tunggu", 1.2], ["gerak", k, "diam"], ["kata", k, d.tenang, 2.6], ["lalu", func():
			_tolong(k, 5.0, 5.0)
			_rasa(k, "senang", 0.5)],
		["hadap", p, w.player], ["gerak", p, "sedih"], ["kata", p, d.tegur, 2.2], ["hadap", p, k], ["gerak", p, "salam", 1.2], ["gerak", k, "tawa"], ["kata", k, d.damai, 2.2]])


func _mengadu(k: Warga, p: Warga, o: Warga) -> void:
	var d: Dictionary = Db.drama.anak
	var pintu := Penduduk.titik("pulang:" + k.rumah)
	var ke := (o.pos if not o.inside and o.visible and o.pos.distance_to(k.pos) < pintu.distance_to(k.pos) else pintu)
	if not o in kini.orang:
		kini.orang.append(o)
	var di := ke + Vector2(28, 26)
	cabang([["ke", [[k, ke + Vector2(-6, 30), true]], 34.0],
		["ke", [[o, di, true]], 20.0], ["hadap", o, k], ["hadap", k, o], ["gerak", k, "nangis"], ["gerak", o, "kaget"], ["kata", o, d.wali_tanya, 2.4], ["kata", k, d.lapor, 2.4],
		["gerak", o, "marah"], ["kata", o, d.berangkat, 2.0]] + _datangi(k, p, o))


func _datangi(k: Warga, p: Warga, o: Warga) -> Array:
	var d: Dictionary = Db.drama.anak
	if p == null:
		return _datangi_pemain(k, o)
	return [["lalu", func(): p.cakap = true],
		["ke", [[o, func(): return p.pos + Vector2(-36, 4), true], [k, func(): return p.pos + Vector2(-58, 14), true]], 13.0],
		["hadap", o, p], ["hadap", k, p], ["hadap", p, o], ["gerak", p, "kaget"], ["kata", o, d.wali_tegur, 2.6],
		["bantu", o, Db.t("Ceritakan yang kamu lihat"), "bicara", _bersaksi.bind(k, p, o), 4.0],
		["gerak", p, "sedih"], ["kata", p, d.pelaku_maaf, 2.4]] + _damai(k, p, o)


func _damai(k: Warga, p: Warga, o: Warga) -> Array:
	var d: Dictionary = Db.drama.anak
	return [["gerak", o, "bicara"], ["kata", o, d.nasihat, 2.8], ["ke", [[p, func(): return k.pos + Vector2(30, 0), false]], 13.0], ["hadap", p, k], ["hadap", k, p], ["gerak", p, "salam", 1.4],
		["gerak", o, "elus", 0.8], ["gerak", k, "tawa"], ["kata", k, d.damai, 2.4], ["lalu", func():
			_rasa(k, "senang", 0.6)
			_rasa(p, "malu", 0.4)
			Hubungan.tambah(w.sim.s, o.id, 0.5, 0.5)]]


func _bersaksi(k: Warga, p: Warga, o: Warga) -> void:
	var d: Dictionary = Db.drama.anak
	cabang([["dialog", func(ui): return Dialog.new(ui, o.id, [Db.t("Kamu melihatnya? Tolong ceritakan apa adanya.")], [
			[Db.t("%s memang mengejek duluan.") % p.def.nama, jawab.bind("jujur"), "bicara"],
			[Db.t("Dua-duanya bercanda, tapi kelewatan."), jawab.bind("adil"), "jabat"],
			[Db.t("Saya kurang memperhatikan."), jawab.bind("tidak"), "tanya"]])],
		["lalu", func():
			if kini.jawab in ["jujur", "adil"]: _tolong(o, 2.0, 5.0)
			if kini.jawab == "adil": Hubungan.tambah(w.sim.s, p.id, 2.0, 2.0)],
		["gerak", p, "sedih"], ["kata", p, d.pelaku_maaf, 2.4]] + _damai(k, p, o))


## Pemain sendiri yang membuatnya menangis: orang tuanya mencari pemain.
func diganggu_pemain(k: Warga) -> void:
	var o := wali(k)
	if kini.has("id"): batal()
	var d: Dictionary = Db.drama
	mulai("anak", [k], [["hadap", k, w.player], ["gerak", k, "nangis"], ["kata", k, d.goda.nangis, 1.4],
		["bantu", k, Db.t("Tenangkan %s") % k.def.nama, "hati", func():
			w.player.play_action("elus", 1.6)
			cabang([["tunggu", 1.4], ["gerak", k, "diam"], ["kata", k, d.anak.tenang, 2.6], ["lalu", func():
				Batin.maaf(w.sim.s, k.id)
				_rasa(k, "senang", 0.4)
				Hubungan.tambah(w.sim.s, k.id, 2.0, 2.0)]]), 5.0],
		["lalu", func():
			if o == null: Hubungan.tambah(w.sim.s, k.id, -4.0, -5.0)
			else: _mengadu(k, null, o)]])
	_nama(k, null, o)
	_saksi(k.pos, [k], d.anak.saksi, "bingung")


func _datangi_pemain(k: Warga, o: Warga) -> Array:
	var d: Dictionary = Db.drama
	var s := w.sim.s
	return [["ke", [[o, func(): return w.player.pos + Vector2(-34, 4), true], [k, func(): return w.player.pos + Vector2(-56, 14), true]], 16.0],
		["hadap", o, w.player], ["hadap", k, w.player], ["gerak", o, "marah", 0.7],
		["dialog", func(ui):
			var g := Dialog.new(ui, o.id, [(d.wali_pemain[randi() % d.wali_pemain.size()] as String).format(kini.nama)], [
				[Db.t("Maaf, saya keterlaluan"), jawab.bind("maaf"), "jabat", "Emas"],
				[Db.t("Maaf, ini buat jajan (Rp5.000)"), jawab.bind("jajan"), "koin", "", "" if s.money >= 5000.0 else "x"],
				[Db.t("Cuma bercanda, kok"), jawab.bind("canda"), "tawa"],
				[Db.t("Bukan saya!"), jawab.bind("bohong"), "seru"]])
			g.raut = "marah"
			g.boleh_pergi = false
			return g],
		["lalu", func(): _putusan_wali(k, o)]]


func _putusan_wali(k: Warga, o: Warga) -> void:
	var s := w.sim.s
	var d: Dictionary = Db.drama
	var j: String = kini.jawab if kini.jawab != "" else "bohong"
	match j:
		"maaf":
			Batin.maaf(s, k.id)
			Hubungan.tambah(s, o.id, 1.0, 3.0)
			Hubungan.tambah(s, k.id, 2.0, 2.0)
			_rasa(k, "senang", 0.4)
		"jajan":
			Economy.pay(s, 5000, "Lain-lain")
			Batin.maaf(s, k.id)
			Hubungan.tambah(s, k.id, 5.0, 3.0)
			Hubungan.tambah(s, o.id, 1.0, 1.0)
			_rasa(k, "senang", 0.7)
		"canda":
			Hubungan.tambah(s, o.id, -3.0, -4.0)
			_rasa(o, "tersinggung", 0.5)
		"bohong":
			Hubungan.tambah(s, o.id, -6.0, -8.0)
			Hubungan.tambah(s, k.id, -4.0, -6.0)
			Batin.ingat(s, o.id, "ganggu", "", 0.7)
			Reputasi.add(s, "warga", -1.5)
			_rasa(o, "marah", 0.6)
	var damai: bool = j in ["maaf", "jajan"]
	w.player.play_action("salam" if damai else "geleng", 1.2)
	cabang([["gerak", o, "diam" if damai else "marah"], ["kata", o, d.jawab[j], 3.0], ["gerak", k, "tawa" if damai else "sedih"], ["tunggu", 1.6]])


# ---------------------------------------------------------------- terpeleset
func _coba_jatuh() -> bool:
	if w.sim.s.basah < 0.45:
		return false
	for n in _bebas(260.0, func(n): return not n.terpaku() and n.punya("jatuh") and w.grid.surface(n.pos) in ["t", "l", "r"]):
		terpeleset(n)
		return true
	return false


func terpeleset(n: Warga) -> void:
	var d: Dictionary = Db.drama.jatuh
	mulai("jatuh", [n], [["lalu", func():
			gerak(n, "jatuh")
			w.fx.burst("ui/titik", n.pos - Vector2(0, 4), 9, Color("7a5230"), 60.0, 0.6, 160.0)
			Sfx.play("bentur", 0.25)
			w.penduduk.balon.emot(n, "pusing")
			_rasa(n, "malu", 0.4)
			_saksi(n.pos, [n], Db.batin.tolong)], ["tunggu", 0.9], ["kata", n, d.kata, 0.6],
		["bantu", n, Db.t("Bantu berdiri"), "jabat", func():
			w.player.play_action("raih", 1.0)
			w.fx.say(d.bantu[randi() % d.bantu.size()], w.player.pos - Vector2(0, 60))
			cabang([["tunggu", 0.9], ["gerak", n, "diam"], ["hadap", n, w.player], ["kata", n, d.tolong, 2.6], ["lalu", func(): _tolong(n)]]), 5.0],
		["gerak", n, "seka"], ["kata", n, d.sendiri, 2.2]])


# ---------------------------------------------------------------- belanjaan tumpah
func _coba_tumpah() -> bool:
	for n in _bebas(260.0, func(n): return not n.anak() and not n.terpaku() and not n.gaya in ["polisi", "tamu"] and n.mode == ""):
		tumpah(n)
		return true
	return false


func tumpah(n: Warga) -> void:
	var d: Dictionary = Db.drama.tumpah
	mulai("tumpah", [n], [["lalu", func():
			for i in 5:
				var g: String = ["telur", "sayur", "buah", "roti", "pisang"][i]
				var sp := Sprite2D.new()
				Art.put(sp, "ikon/" + g)
				sp.scale = Vector2(0.5, 0.5)
				var q: Vector2 = n.pos + Vector2.from_angle(i * 1.3 + 0.4) * Vector2(26, 13)
				sp.position = n.pos - Vector2(0, 20)
				w.sorted.add_child(sp)
				_barang.append(sp)
				w.create_tween().tween_property(sp, "position", q.round(), 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			Sfx.play("kotak", 0.5)
			w.penduduk.balon.emot(n, "kaget")], ["gerak", n, "kaget", 0.8], ["kata", n, d.kata, 1.2], ["gerak", n, "ambil"],
		["bantu", n, Db.t("Bantu memungut"), "kotak", func():
			w.player.play_action("ambil", 1.4, 2)
			_pungut(0.28)
			cabang([["tunggu", 1.5], ["gerak", n, "diam"], ["hadap", n, w.player], ["kata", n, d.terima, 2.6], ["lalu", func():
				_tolong(n)
				if randf() < 0.6:
					w.sim.s.bag.add("buah", 1)
					w.fx.say("+1 " + Db.items.buah.nama, w.player.pos - Vector2(0, 60))]]), 6.5],
		["lalu", _pungut.bind(0.2)], ["tunggu", 1.2], ["gerak", n, "seka"], ["kata", n, d.sendiri, 2.2]])


func _pungut(jeda: float) -> void:
	var l := _barang.duplicate()
	_barang.clear()
	for i in l.size():
		var tw := w.create_tween()
		tw.tween_interval(jeda * i)
		tw.tween_property(l[i], "modulate:a", 0.0, 0.18)
		tw.tween_callback(l[i].queue_free)


# ---------------------------------------------------------------- pusing atau tidak enak badan
func _coba_pusing() -> bool:
	var s := w.sim.s
	for n in _bebas(260.0, func(n): return not n.anak() and not n.terpaku() and n.gaya != "polisi" and (Batin.isi(s, n.id).h > 45.0 or Batin.isi(s, n.id).c > 60.0 or randf() < 0.25)):
		pusing(n)
		return true
	return false


func pusing(n: Warga) -> void:
	var d: Dictionary = Db.drama.pusing
	var s := w.sim.s
	mulai("pusing", [n], [["lalu", func(): w.penduduk.balon.emot(n, "pusing", 2.4)], ["gerak", n, "sedih"], ["kata", n, d.kata, 1.6], ["gerak", n, "jatuh"], ["tunggu", 1.0],
		["lalu", func():
			_saksi(n.pos, [n], d.tetangga, "kaget")
			gerak(n, "duduk" if n.punya("duduk") else "sedih")],
		["bantu", n, Db.t("Tolong %s") % n.def.nama, "kesehatan", func():
			cabang([["dialog", func(ui):
				var g := Dialog.new(ui, n.id, [Db.t("Kepala saya masih berputar...")], [
					[Db.t("Beri air minummu"), jawab.bind("minum"), "air", "Emas"],
					[Db.t("Temani ke puskesmas"), jawab.bind("antar"), "kesehatan"],
					[Db.t("Panggil tetangga saja"), jawab.bind("sendiri"), "bicara"]])
				g.raut = "sakit" if Art.has("potret/%s/sakit" % n.who) else "cemas"
				return g], ["lalu", _rawat.bind(n)]]), 8.0],
		["gerak", n, "diam"], ["kata", n, d.sendiri, 2.4], ["lalu", func(): Batin.jatuh_sakit(s, n.id)]])


func _rawat(n: Warga) -> void:
	var d: Dictionary = Db.drama.pusing
	var s := w.sim.s
	match kini.jawab:
		"minum":
			Badan.ubah(s, "a", -8.0)
			w.player.play_action("raih", 1.0)
			var x := Batin.isi(s, n.id)
			x.h = 0.0
			x.c = maxf(0.0, float(x.c) - 25.0)
			cabang([["tunggu", 0.8], ["gerak", n, "minum", 1.8], ["gerak", n, "diam"], ["hadap", n, w.player], ["kata", n, d.minum, 2.8], ["lalu", func(): _tolong(n, 4.0, 4.0)]])
		"antar":
			var pk := Tempat.titik("puskesmas")
			var jauh := pk.distance_to(n.pos) > 700.0
			cabang([["gerak", n, "diam"], ["hadap", n, w.player], ["kata", n, d.antar, 2.4], ["lalu", func():
				_tolong(n, 4.0, 5.0)
				Batin.jatuh_sakit(s, n.id, 1)],
				["ke", [[n, n.pos.move_toward(pk, 200.0) if jauh else pk, false]], 60.0]])
		_:
			cabang([["gerak", n, "diam"], ["kata", n, d.sendiri, 2.4], ["lalu", func(): Batin.jatuh_sakit(s, n.id)]])


# ---------------------------------------------------------------- kendaraan
## Motor yang sedang melaju dan orang yang berdiri di pinggir lintasannya.
func _coba_serempet() -> bool:
	for m in w.traffic.tampak:
		if m.st != "jalan" or not m.varian.begins_with("motor") or m.sirene != "" or m.id.begins_with("w:") or m.v < 60.0 or m.sisa() < 260.0 or not w.traffic.sopir.punya(m.id):
			continue
		for n in _bebas(330.0, func(n): return not n.anak() and not n.terpaku() and n.punya("jatuh")):
			var ke: Vector2 = n.pos - m.pos
			var f := m.depan()
			if ke.dot(f) > 60.0 and ke.dot(f) < 240.0 and absf(ke.cross(f)) < 74.0 and w.traffic.setop(m):
				serempet(n, m)
				return true
	return false


func serempet(n: Warga, m: Mobil) -> void:
	var d: Dictionary = Db.drama.serempet
	kini = {}
	mulai("serempet", [n], [["lalu", func():
			w.suara_di("klakson", m.pos, 0.7)
			n.face(m.pos - n.pos)], ["gerak", n, "kaget", 0.5],
		["lalu", func():
			gerak(n, "jatuh")
			Sfx.play("bentur", 0.35)
			w.penduduk.balon.emot(n, "pusing")
			_rasa(n, "takut", 0.6)
			_saksi(n.pos, [n], Db.drama.tertabrak.saksi.slice(1, 2), "kaget")], ["tunggu", 0.8], ["kata", n, d.korban, 1.6],
		["lalu", func(): _sopir_datang(n, m)],
		["bantu", n, Db.t("Bantu dan tengahi"), "jabat", func():
			w.player.play_action("raih", 1.0)
			cabang([["tunggu", 0.9], ["gerak", n, "diam"], ["kata", n, d.dibantu, 2.8], ["lalu", func(): _tolong(n, 4.0, 4.0)], ["tunggu", 1.0]] + _sopir_minta_maaf(n, m)), 5.0]] + _sopir_minta_maaf(n, m))


func _sopir_datang(n: Warga, m: Mobil) -> void:
	m.wait = 14.0
	w.traffic.sopir.keluar(m, [["ke", n.pos + Vector2(-30 if m.pos.x < n.pos.x else 30, 4)], ["hadap", n.pos], ["kata", Db.drama.serempet.sopir], ["gerak", "bicara", 2.6], ["kata", Db.drama.serempet.ganti], ["gerak", "salam", 2.4]])


func _sopir_minta_maaf(n: Warga, m: Mobil) -> Array:
	return [["gerak", n, "diam"], ["hadap", n, m], ["tunggu", 2.2], ["kata", n, Db.drama.serempet.tidak_apa, 2.8]]


## Kendaraan pemain mengenai orang. Berhenti dan menolong selalu lebih baik daripada pergi.
func tertabrak(n: Warga) -> void:
	if kini.get("id", "") == "tertabrak":
		return
	if sibuk(): batal()
	var d: Dictionary = Db.drama.tertabrak
	var s := w.sim.s
	w.player.kemudi.stop()
	Sfx.play("bentur", 0.7)
	mulai("tertabrak", [n], [["lalu", func():
			gerak(n, "jatuh")
			w.fx.burst("ui/debu", n.pos, 6, Color.WHITE, 46.0, 0.5, 10.0)
			w.penduduk.balon.emot(n, "pusing", 2.4)
			_rasa(n, "takut", 0.8)], ["tunggu", 0.8], ["kata", n, d.korban, 0.8], ["lalu", func(): _saksi(n.pos, [n], d.saksi, "kaget")],
		["bantu", n, Db.t("Berhenti dan tolong"), "kesehatan", func():
			if w.player.vehicle != "": w.dismount()
			cabang([["dialog", func(ui):
				var g := Dialog.new(ui, n.id, [d.tanya[0]], [
					[Db.t("Maaf sekali. Sini, saya bantu berdiri"), jawab.bind("tolong"), "jabat", "Emas"],
					[Db.t("Ini uang obat, periksa ya (Rp50.000)"), jawab.bind("obat"), "kesehatan", "", "" if s.money >= 50000.0 else "x"]])
				g.raut = "marah"
				g.boleh_pergi = false
				return g], ["lalu", func():
					var obat: bool = kini.jawab == "obat"
					w.player.play_action("raih", 1.0)
					if obat: Economy.pay(s, 50000, "Ganti rugi")
					Hubungan.tambah(s, n.id, 1.0 if obat else -0.5, 3.0 if obat else 1.0)
					Batin.ingat(s, n.id, "maaf", "", 0.5)
					cabang([["tunggu", 0.8], ["gerak", n, "diam"], ["hadap", n, w.player], ["kata", n, d.obat if obat else d.tolong, 3.0]])]]), 9.0],
		["lalu", func():                       # pemain tidak turun
			Hubungan.tambah(s, n.id, -8.0, -12.0)
			Batin.ingat(s, n.id, "ganggu", "", 0.9)
			Reputasi.add(s, "warga", -4.0)
			Sosial.kabar(s, "kabur", [Sosial.PEMAIN, "@" + n.id], n.id)], ["gerak", n, "marah"], ["kata", n, d.kabur, 2.6]])


func _coba_mogok() -> bool:
	for m in w.traffic.tampak:
		if m.st == "jalan" and m.v > 40.0 and m.sirene == "" and not m.id.begins_with("w:") and not Db.has_def("umum", m.id) and m.suara != "" and m.sisa() > 300.0 and m.pos.distance_to(w.player.pos) < 330.0 and w.traffic.sopir.punya(m.id) and w.traffic.setop(m):
			mesin_mogok(m)
			return true
	return false


func mesin_mogok(m: Mobil) -> void:
	var d: Dictionary = Db.drama.mogok
	var lama := 13.0
	mulai("mogok", [], [["tunggu", 1.6], ["lalu", func():
			m.wait = lama + 5.0
			w.traffic.sopir.keluar(m, [["samping", 0.0], ["hadap", m.pos], ["kata", d.kata], ["gerak", "periksa", 5.0], ["gerak", "palu", 4.0], ["kata", d.sendiri], ["tunggu", 1.6]])],
		["asap", m, 1.2],
		["bantu", m, Db.t("Bantu periksa mesin"), "kunci", func():
			w.player.play_action("ambil", 2.0, 3)
			Sfx.play("palu", 0.5)
			cabang([["tunggu", 2.0], ["lalu", func():
				var u: int = [10000, 15000, 20000][randi() % 3]
				w.traffic.sopir.potong(m, [["hadap", w.player.pos], ["kata", d.bantu], ["gerak", "salam", 2.2]])
				Economy.earn(w.sim.s, u, "Lain-lain")
				w.fx.say("+" + Fmt.rp(u), w.player.pos - Vector2(0, 60), Color("ffd84d"))
				Reputasi.add(w.sim.s, "warga", 0.8)
				w.sim.s.bump("tolong_warga")
				w.sim.gain_xp(8)
				Sfx.play("koin", 0.6)], ["tunggu", 2.4]]), lama]])


# ---------------------------------------------------------------- warga menghampiri pemain
func _coba_hampiri() -> bool:
	var s := w.sim.s
	for n in _bebas(280.0, func(n): return Hubungan.kenal(s, n.id) and not n.terpaku() and not Batin.menolak(s, n.id) and Hubungan.teman(s, n.id) >= 12.0):
		var apa := _niat(n)
		if apa != "":
			hampiri(n, apa)
			return true
	return false


## Apa yang ingin ia sampaikan, menurut keadaan pemain dan yang ia ketahui.
func _niat(n: Warga) -> String:
	var s := w.sim.s
	var teman := Hubungan.teman(s, n.id)
	if not s.sakit.is_empty(): return "sakit"
	if Badan.nilai(s, "k") < 28.0 and not n.anak(): return "lapar"
	if Badan.noda(s) > 0.7 and not n.anak(): return "kotor"
	if Bicara.lanjutan(s, n.id) != "": return "lanjut"
	if s.hour > 21.0 and not n.anak(): return "malam"
	if s.weather == "mendung" or s.weather_next in ["deras", "petir", "hujan"] and s.hour > 13.0 and s.hour < 17.5 and s.basah < 0.3: return "hujan"
	if teman >= 20.0 and s.palms.values().any(func(p): return p.is_ripe()): return "panen"
	if teman >= 30.0 and Tempat.buka(s, "kafe") and Kafe.pesanan(s).is_empty() and Tempat.titik("kafe").distance_to(w.player.pos) < 2600.0 and s.energy < s.max_energy() * 0.7: return "ajak"
	if not Layanan.sudah(s, "tt_hampir") and Toktok.ucapan(s, n.id) != "": return "video"
	if teman >= 40.0 and not Layanan.sudah(s, "titip_hampir") and randf() < 0.4 and not n.anak(): return "titip"
	return "kabar" if not Sosial.untuk(s, n.id).is_empty() else ""


func hampiri(n: Warga, apa: String) -> void:
	var s := w.sim.s
	var d: Dictionary = Db.drama.hampiri
	var bekal: String = ["roti", "pisang", "nasi"][randi() % 3]
	var g := Sosial.untuk(s, n.id) if apa == "kabar" else {}
	mulai("hampiri", [n], [["emot", n, {"lapar": "makan", "ajak": "kafe", "kabar": "gosip", "sakit": "kesehatan", "lanjut": "hati", "video": "toktok", "titip": "pisang"}.get(apa, "seru")],
		["ke", [[n, func(): return w.player.pos + (n.pos - w.player.pos).normalized() * 34.0, false]], 40.0], ["hadap", n, w.player], ["gerak", n, "lambai", 0.7],
		["dialog", func(ui):
			var t: String = Bicara.lanjutan(s, n.id) if apa == "lanjut" else (Toktok.ucapan(s, n.id) if apa == "video" else d[apa][randi() % d[apa].size()])
			var o := []
			match apa:
				"lapar":
					t = t.format([(Db.items[bekal].nama as String).to_lower()])
					o = [[Db.t("Terima kasih banyak"), jawab.bind("ya"), bekal, "Emas"], [Db.t("Tidak usah, saya masih kuat"), jawab.bind("tidak"), "silang"]]
				"lanjut":
					for e in Db.bicara.lanjut_opsi: o.append([e[0], jawab.bind(e[1]), "senang" if e[2] == "senang" else "sedih"])
					Batin.isi(s, n.id).erase("p")
				"video": Layanan.tandai(s, "tt_hampir")
				"titip":
					Layanan.tandai(s, "titip_hampir")
					o = [[Db.t("Terima kasih banyak"), jawab.bind("titip"), "pisang", "Emas"]]
				"ajak": o = [[Db.t("Ayo!"), jawab.bind("ya"), "kafe", "Emas"], [Db.t("Lain kali, ya"), jawab.bind("tidak"), "silang"]]
				"kabar":
					if not g.is_empty():
						t = t.format([Batin.cerita(s, n.id, g)])
						if not g.t.has(Sosial.PEMAIN): g.t.append(Sosial.PEMAIN)
			var x := Dialog.new(ui, n.id, [t], o)
			x.raut = "cemas" if apa in ["sakit", "lapar"] else "senang"
			x.bond = Hubungan.teman(s, n.id)
			return x],
		["lalu", func():
			if kini.jawab == "ya" and apa == "lapar":
				s.bag.add(bekal, 1)
				w.fx.say("+1 " + Db.items[bekal].nama, w.player.pos - Vector2(0, 60))
				Hubungan.tambah(s, n.id, 1.5, 1.0)
				kata(n, d.terima)
			elif kini.jawab == "ya" and apa == "ajak":
				Kafe.traktir(w.sim, "kopi_susu")
				Hubungan.tambah(s, n.id, 2.0, 1.5)
				kata(n, d.ngopi)
			elif apa == "titip" and kini.jawab == "titip":
				s.bag.add("pisang", 2)
				w.fx.say("+2 " + Db.items.pisang.nama, w.player.pos - Vector2(0, 60))
				Hubungan.tambah(s, n.id, 1.0, 1.0)
				kata(n, d.terima)
			elif apa == "lanjut" and kini.jawab != "":
				Hubungan.tambah(s, n.id, 1.0, 1.5)
				kata(n, kini.jawab)
			elif kini.jawab == "tidak": kata(n, d.tolak)
			else: Hubungan.tambah(s, n.id, 0.5, 0.5)], ["tunggu", 1.8]])


# ---------------------------------------------------------------- berjalan bersama
## Warga ikut berjalan bersama pemain sebentar sambil mengobrol. Kalau pemain terlalu jauh, ia pulang.
func temani(n: Warga) -> bool:
	if sibuk() or n.terpaku() or n.inside or w.player.vehicle != "": return false
	var s := w.sim.s
	var d: Dictionary = Db.bicara.temani
	var l := [["hadap", n, w.player], ["kata", n, d.awal, 1.4]]
	var urut: Array = range(d.jalan.size())
	urut.shuffle()
	for i in 4:
		for j in 3: l.append(["iring", n, 4.0])
		l.append(["kata", n, d.jalan[urut[i]], 0.2])
	for j in 2: l.append(["iring", n, 4.0])
	l.append_array([["hadap", n, w.player], ["gerak", n, "lambai"], ["lalu", func():
		Hubungan.tambah(s, n.id, 3.0, 2.0)
		Hubungan.catat(s, n.id, "cerita")
		Batin.isi(s, n.id).b = 0.0
		Batin.rasa(s, n.id, "senang", 0.6)
		s.bump("jalan_bareng")], ["kata", n, d.usai, 2.2]])
	mulai("temani", [n], l)
	return true


## Mengiringi di samping pemain, tidak menempel dan tidak menghalangi jalannya.
func _iring(n: Warga, lama: float, baru: bool) -> bool:
	var p := w.player
	var jarak := n.pos.distance_to(p.pos)
	if jarak > 620.0 or p.vehicle != "":
		cabang([["gerak", n, "diam"], ["kata", n, Db.bicara.temani.pisah, 1.6]])
		return false
	var q: Vector2 = p.pos + (n.pos - p.pos).normalized() * 40.0 if jarak > 1.0 else p.pos + Vector2(40, 0)
	var kunci: Vector2 = kini.get("iring", Vector2.INF)
	if jarak > 74.0:
		if baru or kunci.distance_to(q) > 46.0:
			kini["iring"] = q
			n.cakap = false
			n.perintah("@%d,%d" % [int(q.x), int(q.y)], "", jarak > 190.0)
	else:
		if not n.cakap:
			n.cakap = true
			n.path = PackedVector2Array()
			if n.anim in ["jalan", "lari"]: n.set_anim("diam")
		if n.anim == "diam": n.face(p.pos - n.pos)
	return kini.t >= lama
