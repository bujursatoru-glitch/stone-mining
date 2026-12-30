class_name Raga
extends Node
## Tubuh pemain di dunia: gerak makan, minum, mandi, mencuci tangan, ganti baju, memilih barang di rak, dan duduk di kafe sampai
## pesanannya diantar. Juga tergelincir di jalan becek, batuk saat sakit, dan noda lumpur di baju.
## Akibatnya selalu dihitung Badan, Cucian, dan Kafe pada saat geraknya selesai, jadi yang terlihat dan yang tercatat sama.

const KURSI := ["kafe_0a", "kafe_0b", "kafe_1a", "kafe_1b", "kafe_2a", "kafe_2b", "kafe_3a", "kafe_3b"]
const PELAYAN := "kak_nala"
const JEDA_LICIN := 38.0

var w: World
var kursi := ""                   ## kursi kafe yang sedang diduduki
var _urut: Array = []             ## [gerak, detik, putaran, dimulai: Callable, selesai: Callable]
var _kini := []
var _saji: Array[Sprite2D] = []   ## hidangan yang terlihat di meja
var _tunggu := 0.0
var _licin := 0.0                 ## pixel berlari di tempat licin sejak terakhir aman
var _batas := 900.0
var _jeda := 12.0
var _batuk := 6.0
var _belanja := -1.0
var _noda := -1.0
var _ke := ""                     ## kursi yang sedang dituju


func siapkan(world: World) -> void:
	w = world
	_belanja = w.sim.s.stat("belanja") + w.sim.s.stat("belanja_toko")


func sibuk() -> bool:
	return not _urut.is_empty() or not _kini.is_empty()


## Jalankan beberapa gerak berurutan. Tiap isi: [gerak, detik, putaran, dimulai, selesai]; dua yang terakhir boleh tidak ada.
func urut(l: Array) -> void:
	_urut.append_array(l)
	if w.player.busy <= 0.0: _lanjut()


func _lanjut() -> void:
	if not _kini.is_empty():
		var cb: Callable = _kini[4] if _kini.size() > 4 else Callable()
		_kini = []
		if cb.is_valid(): cb.call()
	if _urut.is_empty():
		if kursi != "" and w.player.busy <= 0.0: duduk(kursi)
		return
	_kini = _urut.pop_front()
	w.player.play_action(_kini[0] if w.player.punya(_kini[0]) else "ambil", _kini[1], _kini[2])
	if _kini.size() > 3 and (_kini[3] as Callable).is_valid(): (_kini[3] as Callable).call()


## Berhenti di tengah jalan: dunia disusun ulang, naik kendaraan, atau tertidur.
func batal() -> void:
	_urut.clear()
	_kini = []
	kursi = ""
	_ke = ""
	_bersihkan_meja()


func _bersihkan_meja() -> void:
	for sp in _saji: sp.queue_free()
	_saji.clear()


func tick(delta: float, live: bool) -> void:
	var p := w.player
	var s := w.sim.s
	if sibuk() and p.busy <= 0.0: _lanjut()
	if kursi != "" and not p.duduk and not sibuk():        # berdiri dari kursinya
		kursi = ""
		_bersihkan_meja()
	var n := snappedf(Badan.noda(s), 0.1)
	if n != _noda:
		_noda = n
		p.pakai_baju()
	if not live:
		return
	if kursi != "": _di_kafe(delta)
	if _ke != "" and p.path.is_empty():
		var k := _ke
		_ke = ""
		if p.pos.distance_to(Tempat.titik(k)) < 40.0:
			if terisi(k): menuju(kosong())
			else: duduk(k)
	if w.control and p.vehicle == "" and not sibuk(): _selesai_belanja()
	_jeda -= delta
	if p.vehicle != "" or p.busy > 0.0:
		_licin = 0.0
		return
	if p.speed_now > 4.0: Badan.injak(s, p.muka, p.speed_now * delta, p.anim == "lari")
	_becek(delta)
	if not s.sakit.is_empty() and p.speed_now < 2.0 and not p.duduk and not p.carrying():
		_batuk -= delta
		if _batuk <= 0.0:
			_batuk = randf_range(9.0, 18.0)
			urut([["batuk", 1.1, 2]])


# ---------------------------------------------------------------- makan dan minum
## Makan atau minum bekal dari tas. Barangnya berkurang sesudah gerakannya selesai. Kembali alasan kalau tidak bisa.
func makan(id: String) -> String:
	var why := w.sim.makan_ditolak(id)
	if why != "":
		return why
	var m := Badan.makanan(id)
	var telan := func():
		var e := w.sim.s.energy
		if w.sim.eat(id): _terasa(m, w.sim.s.energy - e)
	if w.player.vehicle != "" or m.is_empty():
		Sfx.play("makan")
		telan.call()
		return ""
	var g: String = m[2]
	if w.player.duduk: g = {"ngemil": "makan_s", "minum_s": "ngopi"}.get(g, g)
	urut([["ambil", 0.55, 1, Sfx.play.bind("ambil", 0.5)], [g, 2.6 if g != "makan_s" else 3.4, 2, Sfx.play.bind("cangkir" if g == "ngopi" else "makan", 0.7), telan]])
	return ""


func minum_air() -> void:
	var g := func():
		Badan.minum_air(w.sim.s)
		_terasa([0, 32], 0.0)
	urut([["minum_s", 2.2, 1, Sfx.play.bind("cipak", 0.4), g]])


## Makan di tempat: hidangannya sudah dibayar, tinggal geraknya.
func santap(isi: Array) -> void:
	if w.player.vehicle != "": return
	urut([[isi[2], 2.8 if isi[2] != "makan_s" else 3.6, 2, Sfx.play.bind("makan", 0.7), func(): _terasa(isi, 0.0)]])


func _terasa(m: Array, energi: float) -> void:
	var t := []
	if energi >= 1.0: t.append(Db.t("Energi +%d") % int(energi))
	if not m.is_empty() and float(m[0]) >= 8.0: t.append(Db.t("Kenyang +%d") % int(m[0]))
	if not m.is_empty() and float(m[1]) >= 8.0: t.append(Db.t("Segar +%d") % int(m[1]))
	if not t.is_empty(): w.fx.say(", ".join(t), w.player.pos - Vector2(0, 58), Color("ffd9a0"), 2.0)


# ---------------------------------------------------------------- membersihkan diri
## Masuk ke bilik di belakang rumah, mengguyur badan, lalu keluar dengan segar.
func mandi() -> void:
	var p := w.player
	var luar := Tempat.titik("mandi")
	urut([["diam", 0.25, 1, func(): p.pos = Tempat.titik("bilik"); p.position = p.pos; p.tuju = 0; p.hadap = 0],
		["mandi", 3.6, 3, func(): Sfx.play("siram", 0.8); _guyur(3), func():
			Badan.mandi(w.sim.s)
			p.pos = luar
			w.fx.say(Db.t("Segar! Bersih lagi."), p.pos - Vector2(0, 58), Color("a9e2f5"), 2.0)
			if Badan.nilai(w.sim.s, "j") < 40.0: w.pesan.emit(Db.t("Badan sudah bersih, bajunya belum. Ganti baju di dalam rumah."), "baju")]])


func _guyur(n: int) -> void:
	for i in n:
		w._after(0.6 + i * 1.2, func():
			Sfx.play("cipak", 0.6)
			for k in 7: w.fx.add("ui/titik", w.player.pos + Vector2(randf_range(-9, 9), -40), Vector2(randf_range(-16, 16), randf_range(10, 40)), 0.7, Color("bfe9f4"), 160.0))


func cuci_tangan() -> void:
	urut([["cuci_tangan", 1.9, 2, Sfx.play.bind("cipak", 0.6), func():
		Badan.cuci_tangan(w.sim.s)
		w.fx.say(Db.t("Tangan bersih"), w.player.pos - Vector2(0, 58), Color("a9e2f5"))]])


## Berputar sebentar di depan lemari sesudah berganti.
func ganti_baju() -> void:
	_noda = -1.0
	urut([["seka", 0.9, 1, Sfx.play.bind("naik", 0.5)], ["tawa", 0.8, 1]])


# ---------------------------------------------------------------- gaya
## Bergaya di depan orang: pemain bergerak dan bersuara, lalu warga di dekatnya menanggapi dengan caranya sendiri. Kembali alasan kalau tidak bisa.
func gaya(id: String) -> String:
	var g := Setelan.gaya(w.sim.s, id)
	if g.is_empty():
		return Db.t("Gaya itu tidak ada")
	if w.player.vehicle != "" or not w.player.visible:
		return Db.t("Turun dulu dari kendaraan")
	if w.player.carrying():
		return Db.t("Taruh dulu bawaanmu")
	if sibuk() or w.player.busy > 0.0:
		return Db.t("Selesaikan dulu yang sedang dikerjakan")
	if kursi != "" or w.player.duduk: w.player.duduk = false
	if not w.player.punya(g.anim) and g.anim != "lambai": g = g.merged({"anim": "lambai"}, true)
	if w.player.tuju in [3, 4, 5]: w.player.tuju = 0        # menghadap layar supaya gayanya terlihat
	urut([[g.anim, g.detik, g.putaran, func():
		w.penduduk.balon.ucap(w.player, g.ujar[randi() % g.ujar.size()], g.detik)
		Sfx.play({"joget": "tepuk", "tepuk": "tepuk", "semangat": "tepuk", "gitar": "hati"}.get(g.anim, "betul"), 0.5)
		w.pengikut.senang()
		w._after(0.9, _ditanggapi.bind(g))]])
	w.sim.s.bump("gaya")
	return ""


func _ditanggapi(g: Dictionary) -> void:
	var s := w.sim.s
	var l := w.penduduk.tampak.filter(func(n): return n.bebas() and n.pos.distance_to(w.player.pos) < 170.0)
	l.sort_custom(func(a, b): return a.pos.distance_squared_to(w.player.pos) < b.pos.distance_squared_to(w.player.pos))
	for i in mini(4, l.size()):
		var n: Warga = l[i]
		if not n.terpaku(): n.face(w.player.pos - n.pos)
		n._wait = maxf(n._wait, 2.6)
		var ramah := Batin.sifat(n.id, "ceria") * 0.6 + Hubungan.teman(s, n.id) * 0.006
		if Batin.emosi(s, n.id) in ["marah", "sedih"]: ramah -= 0.4
		if i == 0:
			w._after(0.5, func(): if is_instance_valid(n): w.penduduk.balon.ucap(n, g.tanggap[randi() % g.tanggap.size()] if ramah > 0.1 else Db.t("Hmm. Nanti saja, ya.")))
		else:
			w.penduduk.balon.emot(n, "tawa" if ramah > 0.45 else ("senang" if ramah > 0.2 else "bingung"))
		if ramah > randf_range(0.2, 0.7): n.aksi(g.get("ikut", "tepuk") if g.get("ikut", "tepuk") != "" else "tawa", 2.4)
		if ramah > 0.1 and not Layanan.sudah(s, "gaya_" + n.id):
			Layanan.tandai(s, "gaya_" + n.id)
			Hubungan.tambah(s, n.id, 0.8, 0.0)
			Batin.rasa(s, n.id, "senang", 0.3)


## Merekam video untuk TokTok: menyetel HP, melakukan geraknya, lalu `sesudah` dipanggil dengan video yang jadi.
func rekam(u: Dictionary, sesudah: Callable) -> String:
	var why := ""
	if w.player.vehicle != "" or not w.player.visible: why = Db.t("Turun dulu dari kendaraan")
	elif w.player.carrying(): why = Db.t("Taruh dulu bawaanmu")
	elif sibuk() or w.player.busy > 0.0: why = Db.t("Selesaikan dulu yang sedang dikerjakan")
	if why != "": return why
	if w.player.duduk: w.player.duduk = false
	if w.player.tuju in [3, 4, 5]: w.player.tuju = 0
	var g: Dictionary = Setelan.gaya(w.sim.s, u.g) if u.y == "gaya" else {}
	var a: String = g.get("anim", u.g)
	if not w.player.punya(a): a = "lambai"
	urut([["selfie", 1.0, 1, func(): Sfx.play("kamera", 0.6)], [a, 2.6, 2, func(): if not g.is_empty(): w.penduduk.balon.ucap(w.player, g.ujar[randi() % g.ujar.size()], 2.2), sesudah]])
	for n in w.penduduk.tampak.filter(func(x): return x.bebas() and x.pos.distance_to(w.player.pos) < 130.0).slice(0, 3):
		if not n.terpaku(): n.face(w.player.pos - n.pos)
		n._wait = maxf(n._wait, 3.0)
		w.penduduk.balon.emot(n, ["bingung", "tawa", "senang"][randi() % 3])
	return ""


# ---------------------------------------------------------------- belanja
## Baru keluar dari jendela toko dan ada yang dibeli: ambil dari rak lalu masukkan ke tas.
func _selesai_belanja() -> void:
	var n := w.sim.s.stat("belanja") + w.sim.s.stat("belanja_toko")
	if _belanja >= 0.0 and n > _belanja and not w.player.duduk and not w.player.carrying():
		var p := w.player
		if p.tuju in [0, 1, 7]: p.tuju = 4
		urut([["raih", 1.3, 1, Sfx.play.bind("ambil", 0.5)], ["ambil", 0.6, 1, Sfx.play.bind("kotak", 0.4)]])
	_belanja = n


# ---------------------------------------------------------------- kafe
static func meja(k: String) -> Vector2:
	return (Tempat.titik(k.left(-1) + "a") + Tempat.titik(k.left(-1) + "b")) * 0.5


## Kursi ini sedang ditempati warga.
func terisi(k: String) -> bool:
	var q := Tempat.titik(k)
	return w.penduduk.tampak.any(func(n): return n.pos.distance_squared_to(q) < 170.0 or not n.path.is_empty() and n.home.distance_squared_to(q) < 60.0 and n.kursi >= 0)


## Kursi kosong terdekat, atau "".
func kosong() -> String:
	var l := KURSI.filter(func(k): return not terisi(k))
	l.sort_custom(func(a, b): return Tempat.titik(a).distance_squared_to(w.player.pos) < Tempat.titik(b).distance_squared_to(w.player.pos))
	return "" if l.is_empty() else l[0]


## Bangku atau kursi di `q` sedang dipakai atau dituju pemain, jadi warga mencari yang lain.
func memakai(q: Vector2) -> bool:
	return w.player.duduk and w.player.pos.distance_squared_to(q) < 150.0 or _ke != "" and Tempat.titik(_ke).distance_squared_to(q) < 150.0


func duduk(k: String) -> void:
	kursi = k
	w.player.sit(Tempat.titik(k))
	w.player.tuju = 2 if k.ends_with("a") else 6
	w.player.hadap = w.player.tuju
	_tunggu = 1.2


## Berjalan sendiri ke kursi, lalu duduk begitu sampai.
func menuju(k: String) -> void:
	_ke = k if k != "" and w.player.go_to(Tempat.titik(k) + Vector2(0, 14)) else ""


func _di_kafe(delta: float) -> void:
	var o := Kafe.pesanan(w.sim.s)
	if o.is_empty() or sibuk():
		return
	if not o.meja:
		_antar(delta, o)
		return
	if _saji.is_empty(): _hidangkan(o)
	var m := Kafe.menu(str(o.m[0]))
	if m.is_empty():
		Kafe.santap(w.sim)
		return
	urut([[{"ngemil": "makan_s", "minum_s": "ngopi"}.get(m.isi[2], m.isi[2]), 3.4, 2, Sfx.play.bind("cangkir" if m.isi[2] == "minum_s" else "makan", 0.6), func():
		var r := Kafe.santap(w.sim)
		if not _saji.is_empty(): _saji.pop_front().queue_free()
		if r.is_empty(): return
		_terasa(r.isi, float(r.energi))
		if randf() < 0.5: w._after(1.0, func(): w.fx.say(Db.badan.santap[randi() % Db.badan.santap.size()], w.player.pos - Vector2(0, 46)))]])


## Pelayan membawa nampan ke meja pemain. Kalau ia sedang tidak ada di tempat, baristanya yang mengantar dari balik meja.
func _antar(delta: float, o: Dictionary) -> void:
	_tunggu -= delta
	var n: Warga = w.penduduk.per_id.get(PELAYAN)
	var q := meja(kursi) + Vector2(0, 14)
	var bisa := n != null and n.visible and not n.inside and not n.naik and n.pos.distance_to(q) < 420.0
	if bisa and n.tugas.is_empty() and _tunggu <= 0.0 and _tunggu > -14.0:
		w.penduduk.obrolan.putus(n)
		n.perintah("@%d,%d" % [int(q.x), int(q.y)], "kotak_diam", false)
		n.tugas["bawa"] = true
		_tunggu = -0.01
	var sampai := bisa and not n.tugas.is_empty() and n.pos.distance_to(q) < 44.0
	if sampai or _tunggu < -14.0:
		if bisa and not n.tugas.is_empty():
			n.selesai_tugas()
			n.face(w.player.pos - n.pos)
			w.penduduk.balon.ucap(n, Db.badan.antar[randi() % Db.badan.antar.size()])
		o.meja = true
		Sfx.play("kotak", 0.5)
		_hidangkan(o)


func _hidangkan(o: Dictionary) -> void:
	_bersihkan_meja()
	var c := meja(kursi)
	for i in o.m.size():
		var sp := Art.sprite("ikon_k/" + str(Kafe.menu(str(o.m[i])).ikon))
		sp.position = c + Vector2([0, -9, 9][i % 3], 1.0)
		sp.offset = Vector2(-sp.region_rect.size.x * 0.5, -sp.region_rect.size.y - 14.0)
		w.sorted.add_child(sp)
		_saji.append(sp)


# ---------------------------------------------------------------- tergelincir
## Berlari di tanah becek lama-lama pasti terpeleset; berjalan biasa aman. Ini bisa dihindari pemain, bukan undian.
func _becek(delta: float) -> void:
	var p := w.player
	var m := Db.ground(p.muka)
	var licin := float(m.licin) < 0.4 and w.sim.s.basah > 0.55
	if not licin or p.anim != "lari" or not p.path.is_empty() or p.carrying():
		_licin = maxf(0.0, _licin - delta * 160.0)
		return
	_licin += p.speed_now * delta * (1.6 if p.muka == "l" else 1.0)
	if _licin < _batas or _jeda > 0.0:
		return
	_licin = 0.0
	_batas = randf_range(700.0, 1500.0)
	_jeda = JEDA_LICIN
	jatuh()


func jatuh() -> void:
	var p := w.player
	p.speed_now = 0.0
	Badan.jatuh(w.sim.s)
	w.sim.s.dunia["tt_kepleset"] = w.sim.s.day
	Sfx.play("cipak", 0.8)
	w._shake = maxf(w._shake, 0.35)
	for i in 10: w.fx.add("ui/titik", p.pos + Vector2(randf_range(-10, 10), -2), Vector2(randf_range(-46, 46), randf_range(-70, -24)), 0.6, Color("7a5434"), 210.0)
	urut([["tergelincir", 1.9, 1, Callable(), func(): w.fx.say(Db.badan.licin[randi() % Db.badan.licin.size()], p.pos - Vector2(0, 50))]])
	var l := w.penduduk.tampak.filter(func(n): return n.bebas() and n.pos.distance_to(p.pos) < 150.0)
	if not l.is_empty():
		var n: Warga = l[randi() % l.size()]
		n.face(p.pos - n.pos)
		w._after(1.0, func():
			if is_instance_valid(n) and n.visible:
				w.penduduk.reaksi.tunjukkan(n, "tertawa" if Batin.sifat(n.id, "ceria") > 0.55 else "terkejut")
				w.penduduk.balon.ucap(n, Db.badan.tawa_licin[randi() % Db.badan.tawa_licin.size()]))
