class_name Lapangan
extends Node2D
## Sisi dunia dari tugas lapangan (sim/tugas.gd): penanda di setiap sasaran, pekerjaan di titiknya, kendaraan dinas, dan seragam.

const PELAN := 40.0                 ## laju terbesar saat melayani perhentian

var w: World
var titik: Array = []               ## sasaran yang berlaku sekarang, dari Tugas.sasaran()
var proses := {}                    ## perhentian yang sedang dilayani: {i, sisa, lama, at}
var _alas := Node2D.new()
var _t := 0.0
var _sibuk := false
var _teman: Warga                   ## yang sedang berjalan bersama pemain (langkah iring)
var _teman_cek := 0.0
var _obrol := 0.0
var _ke_obrol := 0


func siapkan(dunia: World) -> void:
	w = dunia
	z_index = 8
	_alas.draw.connect(_gambar_alas)
	w.flat.add_child(_alas)
	w.sim.kabar.connect(_kabar)
	if Tugas.ada(w.sim.s):
		var l: String = w.sim.s.tugas.get("lalin", "")
		if l != "":
			w.traffic.pinjam(l)
	segarkan()


func segarkan() -> void:
	titik = Tugas.sasaran(w.sim.s)
	_sibuk = false
	proses = {}
	if _teman != null and Tugas.kini(w.sim.s).get("k", "") != "iring":
		_teman.selesai_tugas()
		_teman = null


func _kabar(kind: String, d: Dictionary) -> void:
	match kind:
		"tugas":
			if d.apa == "mulai":
				_mulai()
			segarkan()
			w.player._dress()
			w.player.pakai_baju()
		"dinas_kembali":
			if w.player.vehicle == d.id:
				w.player.mount("")
		"dinas_lepas":
			if d.lalin != "":
				w.traffic.kembalikan(d.lalin)
			w.refresh_parked()
			if w.player.vehicle == "":
				w.player.pos = w.grid.unstuck(w.player.pos, w.player.half)


# ---------------------------------------------------------------- menyiapkan titik
## Letak di data hanya perkiraan. Di sini setiap titik digeser ke tempat yang benar-benar bisa didatangi.
func _mulai() -> void:
	var t := w.sim.s.tugas
	if t.get("lalin", "") != "":
		w.traffic.pinjam(t.lalin)
	for l in t.langkah:
		match l.k:
			"titik", "cari": l.at = rapikan(l.at)
			"ke", "gim", "jaga", "iring": l.at = aman(l.at)
			"bawa":
				l.dari = aman(l.dari)
				l.ke = aman(l.ke, l.dari)
			"rute":
				var badan: Array = Db.get_def("vehicle", t.dinas).badan
				for h in l.henti:
					var p := Vector2(h.at[0], h.at[1])
					var j: Dictionary = w.traffic.jalan.dekat(p, true, 150.0)
					p = j.titik if not j.is_empty() else w.grid.unstuck(p + Vector2(0, 20), Vector2(badan[0], badan[1]))
					h.at = [roundf(p.x), roundf(p.y)]
	if t.get("dinas", "") != "":
		w.refresh_parked()


## Titik berpijak terdekat yang tersambung dengan `asal`.
func aman(a: Array, asal: Array = []) -> Array:
	var p := Vector2(a[0], a[1])
	var o := Vector2(asal[0], asal[1]) if not asal.is_empty() else Vector2.INF
	for i in 25:
		var q := w.traffic.jalan.luar_lajur(p + (Vector2.ZERO if i == 0 else Vector2.from_angle(i * 2.4) * (10.0 + i * 7.0)))
		q = w.grid.unstuck(q, Pemain.HALF)
		if not w.grid.blocked(q, Pemain.HALF) and not w.grid.is_water(q) and (o == Vector2.INF or o.distance_to(q) < 8.0 or not w.grid.path(o, q).is_empty()):
			return [roundf(q.x), roundf(q.y)]
	return a


func rapikan(l: Array) -> Array:
	var out := []
	for a in l:
		var q := aman(a, out[0] if not out.is_empty() else [])
		for i in 14:
			if not out.any(func(e): return Vector2(e[0], e[1]).distance_to(Vector2(q[0], q[1])) < 26.0):
				break
			var g := Vector2.from_angle(i * 2.4) * (30.0 + i * 5.0)
			q = aman([a[0] + g.x, a[1] + g.y], out[0])
		out.append(q)
	return out


# ---------------------------------------------------------------- mengerjakan
func sasaran() -> Array:
	return [] if _sibuk or not proses.is_empty() else titik.filter(func(t): return t.i >= 0 and not t.get("lewat", false)).map(func(t): return {"jenis": "tugas", "id": str(t.i), "pos": t.at, "r": t.r, "teks": t.teks, "ikon": t.ikon})


## Sasaran terdekat dari pemain, untuk panah petunjuk. INF kalau tidak ada.
func terdekat() -> Vector2:
	var best := Vector2.INF
	for t in titik:
		if best == Vector2.INF or t.at.distance_to(w.player.pos) < best.distance_to(w.player.pos):
			best = t.at
	return best


func pakai(t: Dictionary) -> void:
	var l := Tugas.kini(w.sim.s)
	if l.is_empty() or _sibuk or not proses.is_empty():
		return
	if l.k == "rute":
		if w.player.speed_now > PELAN:
			w.pesan.emit(Db.t("Berhenti dulu di tempat yang ditandai."), "kendaraan")
			return
		var g := Tugas.gerak(w.sim.s)
		proses = {"i": int(t.id), "sisa": g.detik, "lama": g.detik, "at": w.player.pos}
		Sfx.play("pintu", 0.6)
		return
	if w.player.vehicle != "" and not w._dismount():
		return
	if l.k == "gim":
		w.minta.emit("gim", "")
		return
	if l.k == "temui":
		_temui(l)
		return
	var g := Tugas.gerak(w.sim.s)
	_sibuk = true
	w.player.face(t.pos - w.player.pos, true)
	w._hand(g.suara, g.anim, g.detik)
	w._after(g.detik * 0.94, _usai.bind(int(t.id), t.pos))


func _usai(i: int, at: Vector2) -> void:
	_sibuk = false
	var l := Tugas.kini(w.sim.s)
	if l.get("k", "") != "cari" or int(l.ada) == i:
		w.fx.burst("ui/kilau", at - Vector2(0, 10), 8, Color("ffd84d"), 42.0, 0.7, 30.0)
	else:
		w.fx.burst("ui/debu", at, 5, Color("a06f42"), 30.0, 0.5, 40.0, 0.7)
	Tugas.tandai(w.sim, i)


## Bicara dengan orang yang dicari. Yang sudah di rumah dipanggil lewat pintunya, asal belum terlalu malam.
func _temui(l: Dictionary) -> void:
	var n: Warga = w.penduduk.per_id[l.orang]
	var h := w.sim.s.hour
	if n.inside and (h >= 22.0 or h < 5.0):
		w.pesan.emit(Db.t("Sudah larut. %s sudah tidur.") % n.def.nama, "tidur")
		return
	if n.naik and _melaju(n):
		w.pesan.emit(Db.t("%s sedang di kendaraan. Tunggu sampai turun.") % n.def.nama, "kendaraan")
		return
	if n.place.begins_with("janji:") and n.pos.distance_to(w.player.pos) > 96.0:
		w.pesan.emit(Db.t("Tunggu %s sampai di sini dulu.") % n.def.nama, "istirahat")
		return
	if l.has("bersama"):                               # keduanya harus sudah berdiri di sini
		var m: Warga = w.penduduk.per_id[l.bersama]
		if m.inside or n.inside or m.pos.distance_to(n.pos) > 96.0:
			w.pesan.emit(Db.t("Tunggu %s sampai di sini dulu.") % (m if m.inside or m.pos.distance_to(w.player.pos) > n.pos.distance_to(w.player.pos) else n).def.nama, "istirahat")
			return
	w.penduduk.obrolan.putus(n)
	w.penduduk.balon.diam(n)
	n.talking = 1.0
	if not n.inside and not n.naik and not n.terpaku():
		n.face(w.player.pos - n.pos)
	w.player.face(n.pos - w.player.pos)
	w.player.bicara = true
	w.minta.emit("temui", "")


## Orang ini di dalam kendaraan yang sedang berjalan. Selagi kendaraannya berhenti ia bisa diajak bicara lewat jendela.
func _melaju(n: Warga) -> bool:
	var m := w.traffic.tumpangan(n) if n.naik else null
	return n.naik and (m == null or m.v > 4.0)


## Penanda langkah bicara menempel pada orangnya, ke mana pun ia pergi. Yang masih menuju tempat janji ditunggu di sana.
func _ikuti() -> void:
	var l := Tugas.kini(w.sim.s)
	if l.k != "temui" or titik.is_empty():
		return
	var n: Warga = w.penduduk.per_id[l.orang]
	var menuju := n.place.begins_with("janji:") and (n.naik or n.antre or not n.path.is_empty())
	titik[0].at = n.home if menuju else n.pos
	titik[0]["naik"] = 0.0 if n.inside or menuju else n.tinggi() - 22.0
	titik[0]["lewat"] = _melaju(n)                     # selagi melaju, yang ditawarkan tombolnya adalah menyetop angkutannya
	titik[0].r = Tugas.JANGKAU.temui if not n.naik else 92.0
	l.at = [roundf(titik[0].at.x), roundf(titik[0].at.y)]


## Berjaga: waktunya berjalan selama pemain berada di dalam lingkarannya dan tidak terlalu dekat dengan yang diamati.
func _jaga(l: Dictionary, delta: float) -> void:
	var p := w.player.pos
	var dekat := false
	if l.has("jauhi"):
		dekat = p.distance_to(Vector2(l.jauhi[0], l.jauhi[1])) < float(l.jauhi[2])
	Tugas.jaga(w.sim, delta, w.player.vehicle == "" and p.distance_to(Vector2(l.at[0], l.at[1])) < float(l.get("jari", Tugas.JANGKAU.jaga)), dekat)


## Berjalan bersama seseorang: ia menyusul pemain, mengobrol di jalan, dan urusannya selesai saat keduanya sampai.
func _iring(l: Dictionary, delta: float) -> void:
	var n: Warga = w.penduduk.per_id[l.orang]
	if _teman != n:
		_teman = n
		_teman_cek = 0.0
		_obrol = 2.0
		_ke_obrol = 0
	if n.naik:
		return
	var d := n.pos.distance_to(w.player.pos)
	var sampai := Vector2(l.at[0], l.at[1])
	if not n.inside and d < 130.0 and w.player.pos.distance_to(sampai) < Tugas.JANGKAU.iring:
		Tugas.tandai(w.sim, 0)
		return
	_teman_cek -= delta
	if _teman_cek <= 0.0:
		_teman_cek = 0.5
		if n.inside or d > 70.0:
			var q := w.player.pos + (Vector2(-34, 6) if n.inside else (n.pos - w.player.pos).normalized() * 40.0)
			n.perintah("janji:%d,%d:%d,%d%s" % [q.x, q.y, w.player.pos.x, w.player.pos.y, ":lari" if d > 170.0 else ""])
	_obrol -= delta
	var kata: Array = l.get("kata", [])
	if _obrol <= 0.0 and _ke_obrol < kata.size() and d < 200.0 and not n.inside:
		_obrol = w.penduduk.balon.ucap(n, kata[_ke_obrol]) + 2.4
		_ke_obrol += 1


# ---------------------------------------------------------------- tiap frame
func tick(delta: float) -> void:
	_t += delta
	var s := w.sim.s
	if s.tugas.is_empty():
		if visible:
			visible = false
			_alas.visible = false
		return
	Tugas.tick(s, delta)
	_ikuti()
	match Tugas.kini(s).k:
		"jaga": _jaga(Tugas.kini(s), delta)
		"iring": _iring(Tugas.kini(s), delta)
	if s.tugas.is_empty():                              # langkah terakhirnya baru saja selesai
		return
	if not proses.is_empty():
		proses.sisa -= delta
		if w.player.vehicle != s.tugas.get("dinas", "") or w.player.pos.distance_to(proses.at) > 34.0:
			proses = {}
			w.pesan.emit(Db.t("Kendaraannya bergerak sebelum selesai."), "kendaraan")
		elif proses.sisa <= 0.0:
			_usai(proses.i, proses.at)
	elif s.tugas.get("dinas", "") != "" and (titik.is_empty() or (titik[0].i < 0) == (s.active_vehicle == s.tugas.dinas)):
		segarkan()                      # baru naik atau turun dari kendaraan dinas
	visible = true
	_alas.visible = true
	queue_redraw()
	_alas.queue_redraw()


func _gambar_alas() -> void:
	var lihat := w.view.grow(60)
	for t in titik:
		if not lihat.has_point(t.at):
			continue
		if t.get("zona", false):         # tempat berjaga: lingkaran putus-putus
			for i in 24:
				var a := i * TAU / 24.0 + _t * 0.12
				_alas.draw_arc(t.at, t.r, a, a + TAU / 46.0, 3, Color("ffd84d", 0.75), 2.0)
			_alas.draw_circle(t.at, t.r, Color("ffd84d", 0.05 + 0.03 * sin(_t * 3.0)))
		elif t.r > 60.0:                 # perhentian kendaraan: petak parkir bergaris
			var r := Rect2(t.at - Vector2(44, 26), Vector2(88, 52))
			_alas.draw_rect(r, Color("ffd84d", 0.10 + 0.05 * sin(_t * 4.0)))
			for i in 8:
				var x := r.position.x + i * 11.0
				_alas.draw_rect(Rect2(x, r.position.y, 6, 2), Color("ffd84d", 0.8))
				_alas.draw_rect(Rect2(x, r.end.y - 2, 6, 2), Color("ffd84d", 0.8))
			for i in 5:
				_alas.draw_rect(Rect2(r.position.x, r.position.y + i * 11.0, 2, 6), Color("ffd84d", 0.8))
				_alas.draw_rect(Rect2(r.end.x - 2, r.position.y + i * 11.0, 2, 6), Color("ffd84d", 0.8))
		else:
			_alas.draw_texture(Art.tex("ui/sorot"), (t.at + Vector2(-24, -12)).round(), Color(1.0, 0.9, 0.5, 0.45 + 0.25 * sin(_t * 4.0)))


func _draw() -> void:
	var lihat := w.view.grow_individual(20, 10, 20, 70)
	for t in titik:
		if not lihat.has_point(t.at):
			continue
		var p: Vector2 = (t.at - Vector2(0, 40 + t.get("naik", 0.0) + absf(sin(_t * 2.8 + t.at.x * 0.02)) * 4.0)).round()
		draw_colored_polygon(PackedVector2Array([p + Vector2(-5, 11), p + Vector2(5, 11), p + Vector2(0, 18)]), Color("1b1412"))
		draw_rect(Rect2(p.x - 12, p.y - 11, 24, 22), Color("1b1412"))
		draw_rect(Rect2(p.x - 11, p.y - 12, 22, 24), Color("1b1412"))
		draw_rect(Rect2(p.x - 11, p.y - 10, 22, 20), Color("ffd84d"))
		draw_rect(Rect2(p.x - 10, p.y - 9, 20, 18), Color("fbf0d2"))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 10), p + Vector2(3, 10), p + Vector2(0, 15)]), Color("ffd84d"))
		draw_texture(Art.tex("ikon_k/" + t.ikon), p - Vector2(8, 8))
	var kini := Tugas.kini(w.sim.s)
	if not proses.is_empty() or kini.get("k", "") == "jaga" and float(kini.j) > 0.0:
		var k: float = clampf(float(kini.j) / float(kini.detik), 0.0, 1.0) if proses.is_empty() else 1.0 - clampf(proses.sisa / proses.lama, 0.0, 1.0)
		var at: Vector2 = (w.player.pos - Vector2(0, 84)).round()
		draw_rect(Rect2(at.x - 24, at.y - 4, 48, 8), Color("1b1412"))
		draw_rect(Rect2(at.x - 23, at.y - 3, roundf(46 * k), 6), Color("ffd84d"))
