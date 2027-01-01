class_name Tokoh
extends Warga
## Tokoh Semesta Meme: Spadermen, Cimol, Arang, dan para buah. Memakai tubuh, balon, dan langkah yang sama dengan warga, tetapi bukan
## penduduk: tidak punya rumah, pekerjaan, atau antrean jalur, jadi mesin warga tidak pernah ikut mengurusnya. Gerak bebasnya dari Meme.

const TENGAH := 26.0               ## tinggi titik putar badan manusia dari telapaknya

var tinggi_badan := 50.0
var langkah := 34.0
var laju := 52.0
var polos := false                 ## berjalan dengan tangan kosong: Cimol tanpa bonekanya
var tujuan := Vector2.ZERO
var _kepala := false


func _init(d: Dictionary, g: WorldGrid, penduduk: Penduduk) -> void:
	super(d, g, false)
	p = penduduk
	tinggi_badan = float(d.tinggi)
	langkah = float(d.langkah)
	laju = float(d.laju)
	visible = false


func tinggi() -> float:
	return tinggi_badan + alas


func bebas() -> bool:
	return visible and talking <= 0.0 and not cakap and _aksi_sisa <= 0.0 and path.is_empty() and not dikendali


func anak() -> bool:
	return false


func _bersuara(_a: String) -> void:
	pass


## Ketinggian dan putaran badan: melompat, tersangkut, atau terbalik di jerami. Putarannya mengitari tengah badan, bukan telapak.
func atur_badan(tinggi_ := 0.0, putar := 0.0) -> void:
	alas = tinggi_
	var t := tinggi_badan * 0.5
	body.rotation = putar
	body.position = Vector2(0, -t - tinggi_) - Vector2(0, -t).rotated(putar)


func reset(_s: GameState) -> void:
	tugas = {}
	cakap = false
	dikendali = false
	talking = 0.0
	_aksi_sisa = 0.0
	_lari = false
	path = PackedVector2Array()
	genggam("")
	atur_badan()
	set_anim("diam")


func rencana(_s: GameState) -> void:
	pass


func perintah(ke: String, _act := "", cepat := false) -> void:
	var q := ke.substr(1)
	tugas = {"ke": ke}
	berjalan(Vector2(float(q.get_slice(",", 0)), float(q.get_slice(",", 1))), cepat)


func selesai_tugas() -> void:
	tugas = {}
	path = PackedVector2Array()
	_lari = false


## Jaring yang mendarat di kepala ikut kepalanya, bukan tangannya.
func genggam(gambar: String) -> void:
	_kepala = gambar.ends_with("_kepala")
	super(gambar)


func _letak_pegang() -> void:
	if not _kepala:
		super()
		return
	_pegang.position = Vector2(0, -tinggi_badan - 2.0 + (2.0 if anim == "gantung" else 0.0))
	_pegang.show_behind_parent = false


func berjalan(q: Vector2, cepat := false) -> void:
	tujuan = grid.unstuck(q, BADAN)
	_lari = cepat
	path = PackedVector2Array() if pos.distance_to(tujuan) < 3.0 else grid.path(pos, tujuan)
	if not path.is_empty() and path[-1].distance_to(tujuan) < 24.0: path[-1] = tujuan


func tick(delta: float, _s: GameState, near: bool) -> void:
	if talking > 0.0: talking -= delta
	if _aksi_sisa > 0.0:
		_aksi_sisa -= delta
		_beraksi(delta)
	elif not path.is_empty(): _melangkah(delta)
	elif near and not dikendali: advance(delta)
	position = pos.round()


func _melangkah(delta: float) -> void:
	var sisa := laju * (2.0 if _lari else 1.0) * delta
	var langkah_ := sisa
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
	face(to)
	set_anim(_larian() if _lari else ("jalan_k" if polos and punya("jalan_k") else "jalan"))
	advance_walk(delta, langkah_)
	if path.is_empty():
		_lari = false
		set_anim("diam")


func advance_walk(delta: float, moved: float) -> void:
	super(delta, moved * 34.0 / langkah)


func minggir(_m: Mobil, _at := Vector2.ZERO, _f := Vector2.ZERO) -> void:
	pass
