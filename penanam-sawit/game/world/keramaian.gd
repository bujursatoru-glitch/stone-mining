class_name Keramaian
extends Node
## Sisi dunia dari acara (sim/acara.gd): pengumuman saat mulai, perlengkapan yang dipasang dan dibereskan, serta pembicara yang membawakan naskahnya.

const DENGAR := 520.0

var w: World
var _cek := 0.0
var _jalan := {}                   ## acara yang sedang berlangsung -> [baris naskah berikutnya, detik menunggu]
var _dulu: Array = []
var sasaran: Array = []            ## acara yang bisa diikuti sekarang, untuk tombol interaksi


func siapkan(dunia: World) -> void:
	w = dunia
	_dulu = Acara.kini(w.sim.s)
	sasaran = Acara.sasaran(w.sim.s)
	for id in _dulu:
		_jalan[id] = [0, 2.0]


func tick(delta: float) -> void:
	_cek -= delta
	if _cek <= 0.0:
		_cek = 0.5
		_ganti()
	for id in _jalan:
		var a := Acara.lengkap(w.sim.s, id)
		if a.get("naskah", []).is_empty() or not w.view.grow(60).has_point(Acara.pusat(a)):
			continue
		var j: Array = _jalan[id]
		j[1] -= delta
		if j[1] <= 0.0:
			j[1] = _ucapkan(a, int(j[0]))
			j[0] = int(j[0]) + 1


func _ganti() -> void:
	var s := w.sim.s
	w.dekor.segarkan()
	sasaran = Acara.sasaran(s)
	var kini := Acara.kini(s)
	if kini == _dulu:
		return
	for id in kini:
		if id in _dulu:
			continue
		_jalan[id] = [0, 1.5]
		var a := Acara.def(id)
		if a.get("umumkan", true) and Tempat.terjangkau(s, Acara.pusat(a)):
			w.pesan.emit(Db.t("%s dimulai di %s.") % [a.nama, Acara.di(a)], a.ikon)
	for id in _dulu:
		if not id in kini:
			_jalan.erase(id)
	_dulu = kini


## Baris berikutnya dari naskah. Kembali lama menunggu sebelum baris sesudahnya.
func _ucapkan(a: Dictionary, i: int) -> float:
	var e: Array = a.naskah[i % a.naskah.size()]
	var n: Warga = w.penduduk.per_id.get(e[0])
	if n == null or not n.visible or n.mode != "hadir" and not n.place.begins_with(a.tempat) or not n.path.is_empty() or n.talking > 0.0:
		return 0.6
	if e[1] == "*":                                    # tepuk tangan
		Sfx.play("tepuk", 0.5)
		return 2.4
	return w.penduduk.balon.ucap(n, e[1]) + 1.0


## Keras suara kerumunan dan musik acara di titik ini, 0..1.
func bunyi(jenis: String, p: Vector2) -> float:
	var k := 0.0
	for id in _jalan:
		var a := Acara.def(id)
		if a.get("bunyi", "") == jenis:
			k = maxf(k, 1.0 - p.distance_to(Acara.pusat(a)) / DENGAR)
	return clampf(k, 0.0, 1.0)


func musik(p: Vector2) -> String:
	for id in _jalan:
		var a := Acara.def(id)
		if a.has("musik") and p.distance_to(Acara.pusat(a)) < DENGAR:
			return a.musik
	return ""
