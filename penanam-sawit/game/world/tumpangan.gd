class_name Tumpangan
extends RefCounted
## Pemain sebagai penumpang angkot, bus, dan ojek yang memang sedang berjalan di dunia.
## Kendaraannya tetap menjalani trayeknya sendiri; pemain ikut sampai tujuan atau minta diturunkan.

const DEKAT := 330.0                ## berhenti sedekat ini dari tujuan sudah berarti sampai
const SETOP := 150.0                ## jarak melambaikan tangan ke kendaraan yang lewat

var w: World
var m: Mobil                        ## yang sedang ditumpangi, atau null
var tujuan := ""
var kiri := false                   ## sudah minta berhenti
var _at := Vector2.INF
var _ujar := 0.0
var _giliran := 0
var _catat := 0.0


func _init(dunia: World) -> void:
	w = dunia


static func def(id: String) -> Dictionary:
	return Db.get_def("umum", id)


static func sebut(tempat: String) -> String:
	return Db.umum.sebut.get(tempat, Tempat.nama(tempat))


func naik_apa() -> String:
	return "" if m == null else def(m.id).nama


# ---------------------------------------------------------------- sasaran di dunia
func sasaran() -> Array:
	var out := []
	if m != null or not w.player.visible:
		return out
	for k in w.traffic.tampak:
		if not Db.has_def("umum", k.id) or not k.perintah.is_empty():
			continue
		if k.st == "singgah":
			out.append({"jenis": "umum", "id": k.id, "pos": k.pos, "r": k.badan.x + 36.0, "teks": Db.t("Naik %s") % def(k.id).nama, "ikon": def(k.id).ikon, "minta": k.sela})
		elif k.st == "jalan" and k.ke >= 0 and not k.sela and k.sisa() > SETOP and _mendekat(k):
			out.append({"jenis": "umum", "id": k.id, "pos": k.pos, "r": SETOP, "teks": Db.t("Setop %s") % def(k.id).nama, "ikon": "setop", "setop": true})
	return out


## Jalurnya sebentar lagi lewat di depan pemain.
func _mendekat(k: Mobil) -> bool:
	var i := k.seg
	for x in [8.0, 35.0, 80.0, 125.0, 170.0]:
		var r := k.titik(k.at + x, i)
		i = r[2]
		if (r[0] as Vector2).distance_to(w.player.pos) < 78.0:
			return true
	return false


## Yang bisa dilakukan selama menumpang: E minta berhenti, Spasi melewati sisa perjalanan.
func pilihan(lahan: bool) -> Dictionary:
	if lahan:
		return {"jenis": "lewati", "id": "lewati", "pos": w.player.pos, "r": 0.0, "teks": Db.t("Langsung ke %s") % sebut(tujuan), "ikon": "jam"}
	return {"jenis": "tumpang", "id": "turun", "pos": w.player.pos, "r": 0.0, "teks": Db.t("Turun di sini") if m.st == "singgah" else (Db.t("Menepi sebentar lagi") if kiri else Db.t("Minta berhenti")), "ikon": "keluar"}


# ---------------------------------------------------------------- tujuan dan ongkos
## Singgahan berikutnya beserta ongkosnya: [{id, nama, ongkos, at}].
func daftar(k: Mobil) -> Array:
	var d := def(k.id)
	var l: Array = d.tujuan if d.has("tujuan") else []
	if l.is_empty():
		for i in range(1, k.henti.size()):
			l.append(k.henti[(maxi(0, k.ke) + i) % k.henti.size()])
	var out := []
	var punya := {}
	for id: String in l:
		var at := Penduduk.titik(id)
		if punya.has(id) or at.distance_to(k.pos) < DEKAT * 1.3 or not Tempat.terjangkau(w.sim.s, at):
			continue
		punya[id] = true
		out.append({"id": id, "nama": sebut(id), "ongkos": ongkos(k, at), "at": at})
	return out


func ongkos(k: Mobil, ke: Vector2) -> int:
	var d := def(k.id)
	var bawaan := int(maxf(0.0, w.sim.s.bag.total_kg() - 60.0) / 60.0) * 1000
	return int(d.ongkos) + bawaan + int(k.pos.distance_to(ke) / 900.0) * int(d.get("jauh", 0))


# ---------------------------------------------------------------- naik dan turun
func naik(k: Mobil, ke: String) -> String:
	var s := w.sim.s
	if w.player.vehicle != "":
		return Db.t("Parkirkan dulu kendaraanmu")
	if k.st != "singgah":
		return Db.t("Sudah keburu berangkat")
	if s.tugas.get("dinas", "") != "":
		return Db.t("Kendaraan dinasmu masih menunggu")
	var harga := ongkos(k, Penduduk.titik(ke))
	if s.money < harga:
		return Db.t("Uang belum cukup")
	if def(k.id).has("tujuan") and not w.traffic.kirim(k.id, Penduduk.titik(ke)):
		return Db.t("Jalan ke sana sedang tertutup")
	Economy.pay(s, harga, "Ongkos jalan")
	m = k
	tujuan = ke
	_at = Penduduk.titik(ke)
	kiri = false
	_catat = 0.0
	_ujar = 3.0
	k.wait = minf(k.wait, 1.4)
	if def(k.id).has("isi"):
		w.traffic._ganti(k, def(k.id).isi)             # pemain duduk di boncengan
	w.player.stop()
	w.player.visible = false
	w.player.busy = 0.0
	Sfx.play("pintu", 0.8)
	s.bump("angkutan")
	return ""


## Kendaraannya menepi di depan sana, atau pemain langsung turun kalau sudah berhenti.
func minta_berhenti() -> void:
	if m == null:
		return
	if m.st == "singgah":
		turun()
	elif not kiri and w.traffic.setop(m):
		kiri = true
		Sfx.play("betul", 0.5)
		w.penduduk.balon.ucap(m.node, Db.t("Kiri, ya!"), 1.6)


func turun(pesan := "") -> void:
	var k := m
	if k == null:
		return
	m = null
	kiri = false
	_kosongkan(k)
	var p := w.player
	p.pos = w.traffic._samping(k)
	var tepi := w.traffic.jalan.luar_lajur(p.pos)      # di tikungan sisi kirinya bisa jatuh di lajur lain
	if tepi.distance_to(p.pos) > 4.0 and tepi.distance_to(k.pos) < 150.0:
		p.pos = w.grid.unstuck(tepi, Pemain.HALF)
	p.visible = true
	p.speed_now = 0.0
	w.sim.s.player_pos = p.pos
	p.face(k.depan().rotated(-PI * 0.5), true)
	p.play_action("naik", 0.4)
	Sfx.play("pintu", 0.7)
	k.wait = maxf(k.wait, 1.6)
	if not k.perintah.is_empty() or k.ke == -2:
		w._after(1.8, w.traffic.bubarkan.bind(k.id))
	if pesan != "":
		w.pesan.emit(pesan, def(k.id).ikon)


func _kosongkan(k: Mobil) -> void:
	if def(k.id).has("isi"):
		w.traffic._ganti(k, k.def.varian)


## Lupakan tumpangannya tanpa memindahkan pemain: tidur, pingsan, atau dunia dimuat ulang.
func lepas() -> void:
	if m != null:
		if not m.perintah.is_empty() or m.ke == -2:
			w.traffic.bubarkan(m.id)
		_kosongkan(m)
		m = null
		kiri = false
		w.player.visible = true


# ---------------------------------------------------------------- sepanjang jalan
func tick(delta: float) -> void:
	if m == null:
		return
	var p := w.player
	var s := w.sim.s
	p.pos = m.pos
	p.speed_now = m.v if m.st == "jalan" else 0.0
	_catat -= delta
	if _catat <= 0.0:                                  # simpanan yang dibuat di perjalanan menaruh pemain di tepi jalan
		_catat = 0.5
		s.player_pos = w.traffic._samping(m)
	s.energy = minf(s.max_energy(), s.energy + delta * 0.25)
	if m.st == "singgah":
		if m.pos.distance_to(_at) < DEKAT or not m.sela and m.ke >= 0 and m.ke < m.henti.size() and m.henti[m.ke] == tujuan:      # haltenya bisa agak jauh dari pintu tempatnya
			turun(Db.t("Sampai di %s") % sebut(tujuan))
			return
		if kiri:
			turun()
			return
	if m.st != "singgah" and m.st != "jalan" or m.ke == -1 or m.st == "singgah" and not def(m.id).has("tujuan") and w.traffic._jendela(m) < 0:
		Economy.earn(s, int(def(m.id).ongkos), "Ongkos jalan")
		turun(Db.t("Trayek terakhir hari ini sampai di sini. Ongkosmu dikembalikan."))
		return
	_ujar -= delta
	if _ujar <= 0.0:
		_ujar = randf_range(11.0, 17.0)
		_giliran += 1
		var l: Array = Db.umum.penumpang if _giliran % 2 == 0 and m.id != "ojek" else def(m.id).ujar
		w.penduduk.balon.ucap(m.node, l[(_giliran / 2 + s.day) % l.size()])


## Panjang sisa perjalanan menurut trayeknya, dalam jam permainan.
func sisa_jam() -> float:
	var l: Array = [_at]
	if not def(m.id).has("tujuan"):
		l = []
		for i in m.henti.size():
			var id: String = m.henti[(maxi(0, m.ke) + i) % m.henti.size()]
			l.append(Penduduk.titik(id))
			if id == tujuan:
				break
	var px := 0.0
	var dari := m.pos
	for q: Vector2 in l:
		var r := w.traffic.jalan.rute(dari, q, true)
		px += Jaringan.panjang(r) if r.size() > 1 else dari.distance_to(q)
		dari = q
	return (px / (m.wajar * 0.72) + l.size() * float(m.def.get("lama", 5.0))) / (float(Db.bal.waktu.detik_per_hari) / 24.0)


## Lewati sisa perjalanan: jam maju, pemain sudah berdiri di tujuan.
func langsung() -> void:
	if m == null:
		return
	var jam := sisa_jam()
	var ke := tujuan
	lepas()
	Layanan.lewat(w.sim, jam)
	w.pindah(_at)
	w.atur_ulang()
	w.pesan.emit(Db.t("Sampai di %s") % sebut(ke), "bus")
