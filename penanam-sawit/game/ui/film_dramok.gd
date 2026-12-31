class_name FilmDramok
extends Control
## Film "DRAMOK": adegan Reza Auditore dan Ladesh Gimank dari awal sampai akhir, layar penuh. Gerak tokohnya digambar mengikuti video
## aslinya bingkai demi bingkai dan suaranya diputar utuh, tidak dipotong. Berkasnya hanya ada di paket pribadi: film/dramok.ogv dan
## data/film_dramok.json, lihat README. Tanpa keduanya `ada()` false dan adegan yang sama tetap dimainkan di halaman mereka oleh Duo.

signal usai(tamat: bool)

const BERKAS := "res://film/dramok.ogv"
const LUAS := Vector2(640, 360)

var ui: Antarmuka
var tamat := false                 ## ditonton sampai habis
var _putar := VideoStreamPlayer.new()
var _teks := PanelContainer.new()
var _kata := Label.new()
var _judul: Label
var _lewati: Button
var _akhir: VBoxContainer
var _kini := -1
var _t := 0.0
var _macet := 0.0
var _tertutup := false


static func ada() -> bool:
	return not Db.film.is_empty() and ResourceLoader.exists(BERKAS)


func _init(u: Antarmuka) -> void:
	ui = u


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_putar.stream = load(BERKAS)
	_putar.expand = true
	_putar.mouse_filter = MOUSE_FILTER_IGNORE
	_putar.finished.connect(_habis)
	add_child(_putar)
	_teks.add_theme_stylebox_override("panel", Kit.box("gelap", [6], [10, 4, 10, 5]))
	_teks.mouse_filter = MOUSE_FILTER_IGNORE
	_teks.visible = false
	_kata = Kit.strong("", 14, Kit.CREAM)
	_kata.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_teks.add_child(_kata)
	add_child(_teks)
	_judul = Kit.outline(Kit.title("DRAMOK", 30, Kit.CREAM), Color("12211f"), 8)
	_judul.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_judul)
	_lewati = Kit.button(Db.t("Lewati"), close, "Kertas", "maju" if Art.has("ikon/maju") else "")
	add_child(_lewati)
	resized.connect(_tata)
	_tata()
	mulai()


func grab_first() -> void:
	if _lewati.is_inside_tree(): _lewati.grab_focus()


func mulai() -> void:
	if _akhir != null:
		_akhir.queue_free()
		_akhir = null
	_kini = -1
	_t = 0.0
	_macet = 0.0
	_judul.visible = true
	_lewati.visible = true
	_putar.visible = true
	Sfx.redam = 0.0
	_putar.volume = Settings.values.efek * Settings.values.utama
	_putar.paused = false
	_putar.play()


## Detik yang sedang tampil.
func detik() -> float:
	return maxf(_putar.stream_position, 0.0) if _putar.is_playing() else _t


func _tata() -> void:
	var k := minf(size.x / LUAS.x, size.y / LUAS.y)
	_putar.size = (LUAS * k).round()
	_putar.position = ((size - _putar.size) * 0.5).round()
	var nyata := k * get_viewport().get_screen_transform().get_scale().x if is_inside_tree() else k
	_putar.texture_filter = TEXTURE_FILTER_NEAREST if nyata > 2.4 or absf(nyata - roundf(nyata)) < 0.04 else TEXTURE_FILTER_LINEAR     # kelipatan bulat: pixelnya tetap rata
	_lewati.position = Vector2(size.x - _lewati.get_combined_minimum_size().x - 10, 8)
	_judul.position = Vector2(14, 6)
	_letak_teks()


func _letak_teks() -> void:
	_teks.reset_size()
	_teks.position = Vector2((size.x - _teks.size.x) * 0.5, minf(size.y - 8, _putar.position.y + _putar.size.y - 6) - _teks.size.y).round()


func _process(delta: float) -> void:
	if _tertutup or not _putar.is_playing() or _putar.paused: return
	var t := _putar.stream_position
	_macet = _macet + delta if t <= _t else 0.0
	_t = maxf(t, _t)
	if _macet > 6.0:                       # pemutarnya gagal di perangkat ini: jangan sampai pemain terjebak
		_habis()
		return
	_judul.modulate.a = clampf(3.2 - t, 0.0, 1.0)
	_takarir(t)


func _takarir(t: float) -> void:
	var i := -1
	for j in Db.film.takarir.size():
		var x: Array = Db.film.takarir[j]
		if t >= float(x[0]) and t < float(x[1]): i = j
	if i == _kini: return
	_kini = i
	_teks.visible = i >= 0
	if i < 0: return
	var x: Array = Db.film.takarir[i]
	_kata.text = x[4] if Fmt.en and x.size() > 4 else x[3]
	_kata.add_theme_color_override("font_color", {"r": Color("ffe0a3"), "l": Color("a9e4f2")}.get(x[2], Kit.CREAM))
	_letak_teks()


func _habis() -> void:
	if _tertutup or _akhir != null: return
	_putar.stop()
	_putar.visible = false
	_teks.visible = false
	_lewati.visible = false
	_judul.visible = false
	var baru := not tamat
	tamat = true
	Sfx.redam = 1.0
	_akhir = Kit.col(10)
	_akhir.alignment = BoxContainer.ALIGNMENT_CENTER
	_akhir.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var h := Kit.row(18)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	Kit.add(h, [Kit.framed("auditore", "senang", 48), Kit.title("DRAMOK", 40, Color("ffd24a")), Kit.framed("ladesh", "senang", 48)])
	var l := Kit.label(Db.t("Ribut lagi besok. Sahabatnya tetap."), 13, Kit.CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := Kit.row(8)
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	var selesai := Kit.button(Db.t("Selesai"), close, "Hijau", "cek")
	Kit.add(b, [Kit.button(Db.t("Tonton lagi"), mulai, "Emas", "tawa"), selesai])
	Kit.add(_akhir, [h, l, b])
	add_child(_akhir)
	if not Settings.use_touch(): selesai.grab_focus.call_deferred()
	if baru: usai.emit(true)


func close() -> void:
	if _tertutup: return
	_tertutup = true
	_putar.stop()
	Sfx.redam = 1.0
	if not tamat: usai.emit(false)
	ui.closed(self)


func _exit_tree() -> void:
	Sfx.redam = 1.0


## Aplikasi ditinggalkan: film berhenti di tempatnya dan lanjut saat dibuka lagi.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED] and _putar.is_playing(): _putar.paused = what == NOTIFICATION_APPLICATION_PAUSED


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("07070a"))
