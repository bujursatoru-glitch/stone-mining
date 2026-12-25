class_name Gawat
extends Node2D
## Sisi dunia dari kejadian (sim/kejadian.gd): mengirim kendaraan petugas beserta awaknya, api dan asapnya, air banjir, kabel yang memercik,
## ucapan orang di lokasi, serta sasaran yang bisa dikerjakan pemain: melapor, menyiram, mengajak orang menjauh, dan membantu.

const SIRENE := {"damkar": "damkar", "damkar2": "damkar", "ambulans": "ambulans", "ambulans_desa": "ambulans", "polisi": "polisi"}
const JANGKAU_API := 78.0
const NAIK := 620.0                ## awak yang sedekat ini langsung ikut naik saat berangkat
const TUNGGU := 14.0               ## detik menunggu awak kembali ke kendaraan

var w: World
var padam := Rect2()               ## daerah yang listriknya padam
var hidup := false                 ## ada kejadian yang perlu digambar atau dijalankan
var _air := Node2D.new()
var _cek := 0.0
var _t := 0.0
var _ujar := 1.5
var _asap := 0.0
var _percik := 2.0
var _sibuk := false
var _tunggu := {}                  ## kendaraan -> detik menunggu awaknya naik
var _warna := {}                   ## bangunan -> kadar hangus yang terpasang
var _sudah := []                   ## ucapan terakhir, supaya tidak ada dua orang mengatakan hal yang sama


func siapkan(dunia: World) -> void:
	w = dunia
	Kejadian.dunia = true
	_air.draw.connect(_gambar_air)
	w.flat.add_child(_air)
	w.sim.kabar.connect(_kabar)
	sesuaikan()


func _exit_tree() -> void:
	Kejadian.dunia = false


## Samakan dunia dengan simulasi sesudah memuat atau bangun tidur: petugas yang sudah tiba diletakkan di lokasi.
func sesuaikan() -> void:
	_tunggu.clear()
	for k in w.sim.s.kejadian:
		for u: String in k.tim.keys():
			match k.tim[u].st:
				"tiba": w.traffic.taruh(u, Kejadian.henti(k, u), SIRENE[u] + "-")
				"jalan": k.tim[u].st = "siap"
				"pulang": k.tim.erase(u)
	_periksa()


func _kabar(kind: String, d: Dictionary) -> void:
	if kind != "kejadian":
		return
	var k := Kejadian.ambil(w.sim.s, d.id)
	if k.is_empty():
		return
	match d.apa:
		"lapor":
			if d.oleh != "pemain" and (Tempat.terjangkau(w.sim.s, Kejadian.pusat(k)) or w.player.pos.distance_to(Kejadian.pusat(k)) < 900.0):
				w.pesan.emit("%s!" % Kejadian.nama(k), Kejadian.jenis(k).ikon)
				if k.jenis == "api" and w.player.pos.distance_to(Kejadian.pusat(k)) < 1500.0:
					Sfx.play("gong", 0.7)
		"tiba":
			if w.player.pos.distance_to(Kejadian.pusat(k)) < 700.0:
				w.pesan.emit(Db.t("%s sudah di lokasi") % Db.t(Kejadian.NAMA_TIM[d.unit]), Kejadian.jenis(k).ikon)
	_periksa()


# ---------------------------------------------------------------- kendaraan petugas
func _periksa() -> void:
	var s := w.sim.s
	hidup = not s.kejadian.is_empty()
	padam = Rect2()
	w.traffic.halang = []
	for k in s.kejadian:
		for u: String in k.tim.keys():
			match k.tim[u].st:
				"siap": _berangkat(k, u)
				"pulang": _jemput(k, u)
		if k.has("usai"):
			continue
		var l := Kejadian.lok(k)
		if k.jenis == "listrik":
			padam = Rect2(l.gelap[0], l.gelap[1], l.gelap[2], l.gelap[3])
		if k.jenis == "laka" and k.tahap in ["baru", "tangani"]:
			w.traffic.halang.append([Kejadian.pusat(k), 20.0])
	_hangus()


func _berangkat(k: Dictionary, u: String) -> void:
	var m: Mobil = w.traffic.per_id.get(u)
	if m == null:
		return
	k.tim[u].st = "jalan"
	if m.st == "luar":
		w.traffic._ke_parkir(m)
	for id in k.tim[u].kru:
		var n: Warga = w.penduduk.per_id.get(id)
		if n != null and not n.naik and (not n.visible or n.pos.distance_to(m.pos) < NAIK):
			n.rencana(w.sim.s)
			_naik(n, m)
	w.traffic.kirim(u, Kejadian.henti(k, u), SIRENE[u], _sampai.bind(k.id, u))


func _naik(n: Warga, m: Mobil) -> void:
	if n in m.penumpang:
		return
	n.naik = true
	n.inside = false
	n.antre = false
	n.talking = 0.0
	n.cakap = false
	n.path = PackedVector2Array()
	m.penumpang.append(n)


func _sampai(m: Mobil, id: String, u: String) -> void:
	var k := Kejadian.ambil(w.sim.s, id)
	if k.is_empty() or k.has("usai") or not k.tim.has(u) or k.tim[u].st == "pulang":
		w.traffic.bubarkan(u)
		return
	Kejadian.tiba(w.sim, k, u)
	for n: Warga in m.penumpang.duplicate():
		w.traffic.turun(n, m)
		n.rencana(w.sim.s)


## Tugasnya selesai: awak dan orang yang dibawa naik dulu, lalu kendaraannya pulang.
func _jemput(k: Dictionary, u: String) -> void:
	var m: Mobil = w.traffic.per_id.get(u)
	if m == null:
		k.tim.erase(u)
		return
	var ikut: Array = k.tim[u].kru.duplicate()
	if k.tim[u].get("bawa", "") != "":
		ikut.append(k.tim[u].bawa)
	if not _tunggu.has(u):
		_tunggu[u] = 0.0
		for id in ikut:
			w.penduduk.per_id[id].rencana(w.sim.s)
	_tunggu[u] += 0.5
	var semua := true
	for id in ikut:
		var n: Warga = w.penduduk.per_id[id]
		if n in m.penumpang:
			continue
		if m.st == "singgah" and (n.pos.distance_to(m.pos) < 74.0 or not n.visible or _tunggu[u] > TUNGGU - 2.0 and n.pos.distance_to(m.pos) < 220.0):
			_naik(n, m)
		else:
			semua = false
	if semua or _tunggu[u] > TUNGGU:
		_tunggu.erase(u)
		k.tim.erase(u)
		w.traffic.bubarkan(u)


func _hangus() -> void:
	var mau := Kejadian.hangus(w.sim.s)
	for b in _warna.keys() + mau.keys():
		var v: float = mau.get(b, 0.0)
		if not is_equal_approx(_warna.get(b, 0.0), v) and w.houses.has(b):
			w.houses[b].self_modulate = Color.WHITE.lerp(Color(0.44, 0.37, 0.34), v)
	_warna = mau


# ---------------------------------------------------------------- sasaran pemain
func _sasaran(k: Dictionary, apa: String, at: Vector2, r: float, teks: String, ikon: String, utama := 0.0) -> Dictionary:
	return {"jenis": "kejadian", "id": k.id + "|" + apa, "pos": at, "r": r, "teks": teks, "ikon": ikon, "utama": utama}


func sasaran() -> Array:
	var out := []
	var s := w.sim.s
	var p := w.player.pos
	if _sibuk:
		return out
	for k in s.kejadian:
		var c := Kejadian.pusat(k)
		if k.has("usai") or p.distance_to(c) > 760.0:
			continue
		var l := Kejadian.lok(k)
		if k.jenis == "api" and k.tahap == "asap":
			out.append(_sasaran(k, "injak", Kejadian._v(l.titik[0]), 52.0, Db.t("Timbun sumber asapnya"), "seru", 46.0))
		elif k.jenis == "api" and k.tahap == "api":
			_sasaran_api(out, k, l, p)
		if not Kejadian.umum(k) and k.tahap != "asap":
			var mendesak := Kejadian.gawat(k)                      # melapor dulu, baru menolong
			out.append(_sasaran(k, "lapor", c, 300.0 if mendesak else 110.0, Db.t("Lapor %s") % Kejadian.jenis(k).nomor, "lapor", 340.0 if mendesak else 0.0))
		elif k.tahap != "asap" and k.tahap != "api" and not Tugas.ada(s):
			var at := tempat_lihat(k, l)
			out.append(_sasaran(k, "lihat", at, 64.0, Kejadian.jenis(k).tahap[k.tahap].nama, Kejadian.jenis(k).ikon, 10.0))
	return out


## Tempat pemain menawarkan bantuan: aman dari bahaya dan dekat dengan orang yang mengurusnya.
static func tempat_lihat(k: Dictionary, l: Dictionary) -> Vector2:
	match k.jenis:
		"api": return Kejadian._v(l.kerja)
		"laka": return Kejadian._v(l.pusat) + Vector2(14, 48)
		"jalan", "tumbang", "longsor": return Kejadian._v(l.air)
		"listrik": return Kejadian._v(l.kumpul)
		"banjir": return Kejadian._v(l.dapur) if k.tahap in ["genang", "surut"] else (Kejadian._v(l.titik[0]) if k.tahap == "lumpur" else Kejadian._v(l.air))
	return Kejadian._v(l.pusat)


func _sasaran_api(out: Array, k: Dictionary, l: Dictionary, p: Vector2) -> void:
	var s := w.sim.s
	if w.player.vehicle != "":
		return
	var ember := Kejadian.ember(s)
	if ember < Kejadian.EMBER:
		out.append(_sasaran(k, "isi", Kejadian._v(l.air) + Vector2(10, 6), 52.0, Db.t("Isi ember"), "ember", 34.0))
	for i in k.ttk.size():
		if float(k.ttk[i]) > 0.0:
			out.append(_sasaran(k, "siram:%d" % i, Kejadian._v(l.titik[i]), JANGKAU_API, Db.t("Siram api (%d ember)") % ember if ember > 0 else Db.t("Ember kosong"), "ember", 40.0 if ember > 0 else 4.0))
	for o in Kejadian.panik(k):
		var n: Warga = w.penduduk.per_id[o]
		if n.visible and n.pos.distance_to(p) < 60.0:
			out.append(_sasaran(k, "ajak:" + o, n.pos, 50.0, Db.t("Ajak %s menjauh") % n.def.nama, "suara", 58.0))


## APAR lewat tombol aksi, supaya ember tetap di tombol interaksi.
func sasaran_aksi() -> Array:
	var out := []
	if w.player.vehicle != "" or _sibuk or w.sim.s.bag.count("apar") <= 0:
		return out
	for k in w.sim.s.kejadian:
		if k.jenis == "api" and k.tahap == "api":
			var l := Kejadian.lok(k)
			for i in k.ttk.size():
				if float(k.ttk[i]) > 0.0:
					var e := _sasaran(k, "apar:%d" % i, Kejadian._v(l.titik[i]), JANGKAU_API, Db.t("Semprot APAR"), "apar")
					e["aksi"] = "apar"
					out.append(e)
	return out


func pakai(t: Dictionary) -> void:
	var k := Kejadian.ambil(w.sim.s, t.id.get_slice("|", 0))
	var apa: String = t.id.get_slice("|", 1)
	if k.is_empty() or _sibuk:
		return
	match apa.get_slice(":", 0):
		"lihat":
			w.minta.emit("kejadian", k.id)
		"lapor":
			if w.player.vehicle != "" and w.player.speed_now > 30.0:
				w.pesan.emit(Db.t("Berhenti dulu sebelum menelepon."), "lapor")
				return
			_kerja("ketik", "bicara", 1.5, telepon.bind(k), 0.95)
		"injak":
			_kerja("cangkul", "cangkul", 1.3, func():
				w.fx.burst("ui/debu", t.pos, 10, Color("8a6a4a"), 34.0, 0.7, 60.0)
				Kejadian.cegah(w.sim, k), 0.9)
		"isi":
			_kerja("siram", "ambil", 0.8, func():
				Kejadian.isi_ember(w.sim.s)
				Sfx.play("cipak", 0.7)
				w.fx.burst("ui/titik", t.pos - Vector2(0, 12), 10, Color("8fd0e2"), 40.0, 0.5, 160.0), 0.9)
		"siram":
			if Kejadian.ember(w.sim.s) <= 0:
				w.pesan.emit(Db.t("Embernya kosong. Isi dulu di drum air."), "ember")
				Sfx.play("tolak", 0.5)
				return
			_kerja("cipak", "ember", 0.86, _siram.bind(k, int(apa.get_slice(":", 1)), t.pos), 0.55)
		"apar":
			_kerja("semprot", "semprot", 1.2, func():
				for i in 26:
					w.fx.add("ui/debu", w.player.pos + w.player.facing() * 16.0 - Vector2(0, 20), (t.pos - w.player.pos).normalized().rotated(randf_range(-0.35, 0.35)) * randf_range(60, 120), 0.8, Color(0.95, 0.97, 1.0, 0.85), 30.0, 1.6)
				var n := Kejadian.apar(w.sim, k, t.pos)
				w.fx.say(Db.t("%d titik kena") % n, w.player.pos - Vector2(0, 58)), 0.5)
		"ajak":
			_ajak(k, apa.get_slice(":", 1))


## Jalankan gerakan tangan, lalu akibatnya pada bagian `saat` dari gerakannya.
func _kerja(suara: String, anim: String, detik: float, cb: Callable, saat: float) -> void:
	if w.player.vehicle != "" and anim != "bicara":
		if not w._dismount():
			return
	_sibuk = true
	w._hand(suara, anim, detik)
	w._after(detik * saat, cb)
	w._after(detik + 0.04, func(): _sibuk = false)


func telepon(k: Dictionary) -> void:
	if Kejadian.umum(k) or k.has("usai"):
		return
	Kejadian.lapor(w.sim, k, "pemain")
	var u: Array = k.tim.keys()
	if u.is_empty():
		Sfx.play("gong", 0.9)
		w.pesan.emit(Db.t("Laporan diterima. Petugas kota terhalang sungai, warga segera datang membantu.") if k.jenis == "api" else Db.t("Laporanmu dicatat. Petugas segera diatur."), "lapor")
	else:
		w.pesan.emit(Db.t("Laporan diterima. %s berangkat.") % Db.t(Kejadian.NAMA_TIM[u[0]]), "lapor")


func _siram(k: Dictionary, i: int, at: Vector2) -> void:
	var habis := Kejadian.siram(w.sim, k, i)
	_ciprat(at)
	for j in 6:
		w.fx.add("ui/debu", at + Vector2(randf_range(-10, 10), -8), Vector2(randf_range(-8, 8), randf_range(-34, -18)), 1.0, Color(0.92, 0.94, 0.95, 0.7), 0.0, 1.5)
	if habis:
		w.fx.burst("ui/kilau", at - Vector2(0, 14), 8, Color("a9e2f5"), 44.0, 0.7, 30.0)


func _ciprat(at: Vector2) -> void:
	w.fx.burst("ui/titik", at - Vector2(0, 8), 12, Color("8fd0e2"), 58.0, 0.5, 190.0, 1.4)


func _ajak(k: Dictionary, o: String) -> void:
	var n: Warga = w.penduduk.per_id.get(o)
	if n == null:
		return
	w.player.face(n.pos - w.player.pos)
	w.player.play_action("lambai", 0.8)
	Sfx.play("hati", 0.5)
	Kejadian.ajak(w.sim, k, o)
	w.penduduk.balon.ucap(n, [Db.t("Iya... iya. Terima kasih, saya sempat bengong."), Db.t("Baik, saya ikut. Terima kasih!"), Db.t("Benar juga. Barang bisa dicari lagi.")][absi(o.hash()) % 3])
	n.rencana(w.sim.s)
	n._lari = true


# ---------------------------------------------------------------- tiap frame
func tick(delta: float) -> void:
	_cek -= delta
	if _cek <= 0.0:
		_cek = 0.5
		if hidup or not w.sim.s.kejadian.is_empty():
			_periksa()
	if not hidup:
		return
	_t += delta
	_asap -= delta
	_ujar -= delta
	_percik -= delta
	var asap := _asap <= 0.0
	if asap:
		_asap = 0.13
	var lihat := w.view.grow_individual(80, 60, 80, 190)
	var genang := false
	for k in w.sim.s.kejadian:
		if k.has("usai"):
			continue
		match k.jenis:
			"api": _api(k, asap, lihat, delta)
			"listrik": _kabel(k, lihat)
			"banjir": genang = genang or Kejadian.air(k) > 0.0
	if _ujar <= 0.0:
		_ujar = randf_range(1.6, 3.2)
		_ucapkan()
	_semprot(delta)
	_air.visible = genang
	if genang:
		_air.queue_redraw()


func _api(k: Dictionary, asap: bool, lihat: Rect2, delta: float) -> void:
	var l := Kejadian.lok(k)
	if k.tahap == "asap":
		var at := Kejadian._v(l.titik[0])
		if asap and lihat.has_point(at) and randf() < 0.6:
			w.fx.add("ui/debu", at + Vector2(randf_range(-3, 3), -4), Vector2(randf_range(3, 12), randf_range(-26, -16)), 1.9, Color(0.72, 0.72, 0.70, 0.5), 0.0, 1.3)
		return
	if not k.tahap in ["api", "padam"]:
		return
	for i in k.ttk.size():
		var v := float(k.ttk[i])
		var at := Kejadian._v(l.titik[i])
		if v < 0.0 or not lihat.has_point(at):
			continue
		if v > 0.0:
			if asap and randf() < 0.35 + v * 0.18:
				w.fx.add("ui/debu", at + Vector2(randf_range(-9, 9), -16 - v * 9.0), Vector2(randf_range(4, 24), randf_range(-46, -28)), 2.4, Color(0.20, 0.18, 0.17, 0.62), 0.0, 1.8 + v * 0.7)
			if randf() < delta * (2.0 + v * 2.0):
				w.fx.add("ui/titik", at + Vector2(randf_range(-10, 10), -14), Vector2(randf_range(-10, 26), randf_range(-70, -36)), 1.1, Color(1.0, randf_range(0.5, 0.85), 0.2), -8.0)
			_panas(at, v, delta)
		elif asap and randf() < 0.10:
			w.fx.add("ui/debu", at + Vector2(randf_range(-8, 8), -4), Vector2(randf_range(3, 12), randf_range(-24, -14)), 2.2, Color(0.80, 0.80, 0.78, 0.42), 0.0, 1.6)


## Berdiri terlalu dekat menguras tenaga dan mendorong pemain mundur.
func _panas(at: Vector2, v: float, delta: float) -> void:
	var pl := w.player
	var d := pl.pos.distance_to(at)
	if pl.vehicle != "" or v < 0.9 or d > 27.0:
		return
	var q := pl.pos + (pl.pos - at).normalized() * 60.0 * delta
	if not w.grid.blocked(q, pl.half):
		pl.pos = q
	w.sim.s.energy = maxf(0.0, w.sim.s.energy - 3.0 * delta)
	if fmod(_t, 2.4) < delta:
		w.fx.say(Db.t("Terlalu panas!"), pl.pos - Vector2(0, 58), Color("ffb07a"))


func _kabel(k: Dictionary, lihat: Rect2) -> void:
	if k.tahap != "putus" or _percik > 0.0:
		return
	_percik = randf_range(0.7, 2.6)
	var at := Kejadian.pusat(k) + Vector2(randf_range(24, 44), -6)
	if not lihat.has_point(at):
		return
	w.fx.burst("ui/titik", at, 9, Color("bfe9ff"), 66.0, 0.4, 150.0)
	w.fx.add("ui/petir_kecil", at - Vector2(0, 6), Vector2.ZERO, 0.14)
	w.suara_di("klik", at, 0.8)


## Air dari selang petugas dan ember warga.
func _semprot(delta: float) -> void:
	for n in w.penduduk.tampak:
		if n.mode != "hadir" or not n.place.begins_with("kejadian:") or not n.path.is_empty():
			continue
		if n.anim == "selang":
			var u := (_kena(n) - n.pos).normalized()
			for i in 2:
				if randf() < delta * 40.0:
					w.fx.add("ui/titik", n.pos + u * 16.0 - Vector2(0, 22), u.rotated(randf_range(-0.12, 0.12)) * randf_range(110, 160) - Vector2(0, 34), 0.5, Color("a9dcec"), 170.0, 1.2)
		elif n.anim == "ember" and randf() < delta * 1.3:
			_ciprat(_kena(n))


## Titik api terdekat yang sedang disiram orang ini, atau tengah lokasinya.
func _kena(n: Warga) -> Vector2:
	var best := n.pusat
	var top := INF
	for k in w.sim.s.kejadian:
		if k.jenis != "api" or k.di != n.place.get_slice(":", 1) or not k.has("ttk"):
			continue
		var l := Kejadian.lok(k)
		for i in k.ttk.size():
			var q := Kejadian._v(l.titik[i])
			var d := q.distance_squared_to(n.pos) * (1.0 if float(k.ttk[i]) > 0.0 else 9.0)
			if float(k.ttk[i]) >= 0.0 and d < top:
				top = d
				best = q
	return best


## Satu kalimat dari orang yang sedang berada di lokasi dan terlihat.
func _ucapkan() -> void:
	var calon := []
	if w.penduduk.balon.banyak() >= 2:                       # lebih dari dua balon menutupi kejadiannya
		return
	for n in w.penduduk.tampak:
		if n.mode == "hadir" and n.path.is_empty() and n.talking <= 0.0 and (n.place.begins_with("kejadian:") and n.peran.has("ujar") or n.place.begins_with("janji:") and not Dunia.ujar(w.sim.s, n.id).is_empty()):
			calon.append(n)
	if calon.is_empty():
		return
	var n: Warga = calon[randi() % calon.size()]
	var kata: Array = (n.peran.ujar if n.place.begins_with("kejadian:") else Dunia.ujar(w.sim.s, n.id)).filter(func(t): return not t in _sudah)
	if kata.is_empty():
		return
	var pilih: String = kata[randi() % kata.size()]
	_sudah.append(pilih)
	if _sudah.size() > 5:
		_sudah.pop_front()
	w.penduduk.balon.ucap(n, pilih)


## Yang sebaiknya didatangi pemain di kejadian terdekat, untuk panah penunjuk. INF kalau tidak mendesak.
func tuju() -> Vector2:
	var s := w.sim.s
	if not hidup:
		return Vector2.INF
	var p := w.player.pos
	for k in s.kejadian:
		if k.has("usai") or p.distance_to(Kejadian.pusat(k)) > 760.0:
			continue
		var l := Kejadian.lok(k)
		if k.tahap == "asap" and p.distance_to(Kejadian.pusat(k)) < 420.0:
			return Kejadian._v(l.titik[0])
		if k.jenis != "api" or k.tahap != "api":
			continue
		if Kejadian.ember(s) == 0:
			return Kejadian._v(l.air)
		var best := Vector2.INF
		for i in k.ttk.size():
			var q := Kejadian._v(l.titik[i])
			if float(k.ttk[i]) > 0.0 and q.distance_to(p) < best.distance_to(p):
				best = q
		return best
	return Vector2.INF


## Keras suara di titik ini, 0..1.
func bunyi(jenis: String, p: Vector2) -> float:
	var out := 0.0
	if not hidup:
		return out
	for k in w.sim.s.kejadian:
		if k.jenis != "api" or k.tahap != "api":
			continue
		var dekat := 1.0 - p.distance_to(Kejadian.pusat(k)) / 640.0
		if jenis == "api":
			out = maxf(out, dekat * clampf(0.35 + Kejadian.kuat(k) * 0.09, 0.0, 1.0))
		elif jenis == "selang" and Kejadian._kru(k, "damkar").size() > 0:
			out = maxf(out, dekat * 0.8)
	return clampf(out, 0.0, 1.0)


# ---------------------------------------------------------------- banjir
## Air keruh di atas tanah: tepinya bergelombang dan naik turun mengikuti tinggi air.
func _gambar_air() -> void:
	for k in w.sim.s.kejadian:
		if k.jenis != "banjir" or k.has("usai"):
			continue
		var a := Kejadian.air(k)
		if a <= 0.02:
			continue
		var l: Array = Kejadian.lok(k).luas
		var r := Rect2(l[0], l[1], l[2], l[3])
		if not w.view.grow(20).intersects(r):
			continue
		var tengah := r.get_center()
		var tinggi := r.size.y * 0.5 * (0.35 + 0.65 * a)
		var lebar := r.size.x * 0.5 * (0.6 + 0.4 * a)
		var x := -lebar
		while x < lebar:                              # kolom selebar 4 piksel, jadi tepinya bergerigi seperti gambar lainnya
			var f := sqrt(maxf(0.0, 1.0 - pow(absf(x) / lebar, 5.0)))
			var g := sin(x * 0.045) * 7.0 + sin(x * 0.11 + 2.0) * 4.0 + sin(_t * 1.1 + x * 0.05) * 1.6
			var y0 := roundf(tengah.y - tinggi * f + g)
			var y1 := roundf(tengah.y + tinggi * f + g * 0.8)
			var kolom := Rect2(roundf(tengah.x + x), y0, 4, y1 - y0)
			x += 4.0
			if y1 - y0 < 4.0 or not w.view.grow(8).intersects(kolom):
				continue
			_air.draw_rect(kolom, Color(0.44, 0.36, 0.25, 0.42 + 0.34 * a))
			_air.draw_rect(Rect2(kolom.position, Vector2(4, 2)), Color(0.80, 0.74, 0.58, 0.55))
			_air.draw_rect(Rect2(kolom.position.x, y1 - 2.0, 4, 2), Color(0.80, 0.74, 0.58, 0.40))
		for i in 46:                                  # kilau yang hanyut pelan
			var u := fmod(i * 0.137 + _t * 0.010, 1.0)
			var v := fmod(i * 0.379, 1.0)
			var q := tengah + Vector2((u - 0.5) * lebar * 1.7, (v - 0.5) * tinggi * 1.5)
			if w.view.has_point(q):
				_air.draw_rect(Rect2(q.round(), Vector2(6 + (i % 3) * 5, 1)), Color(0.93, 0.90, 0.76, 0.26 + 0.2 * sin(_t * 2.0 + i)))
		if a > 0.35:
			for n in [w.player] + w.penduduk.tampak:
				if n.visible and r.has_point(n.pos):      # riak di kaki orang yang menerobos air
					var lebar_ := 15.0 + 3.0 * sin(_t * 5.0 + n.pos.x)
					_air.draw_rect(Rect2((n.pos + Vector2(-lebar_, 0)).round(), Vector2(lebar_ * 2.0, 1)), Color(0.95, 0.93, 0.82, 0.7))
					_air.draw_rect(Rect2((n.pos + Vector2(-lebar_ * 0.6, 3)).round(), Vector2(lebar_ * 1.2, 1)), Color(0.95, 0.93, 0.82, 0.5))
