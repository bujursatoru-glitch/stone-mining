class_name TandaSawit
extends CanvasLayer
## Tanda keadaan sawit: lencana siap panen yang melayang di atas pohon matang, dan bar pertumbuhan pohon yang didekati.
## Lapisannya di atas cahaya malam supaya tetap terbaca dalam gelap dan hujan, dan ikut bergerak bersama kamera.

const DEKAT := 96.0                 ## jarak pemain supaya tulisannya muncul
const UKURAN := 10

var siap := 0                       ## banyaknya lencana yang terlihat pada bingkai ini
var _w: World
var _t := 0.0
var _ukur := 0.0
var _kini: PalmView
var _node := Node2D.new()
var _tebal: Font = preload("res://fonts/tebal.woff2")


func _init(w: World) -> void:
	_w = w
	layer = 2
	follow_viewport_enabled = true
	add_child(_node)
	_node.draw.connect(_gambar)


func tick(delta: float) -> void:
	_t += delta
	_ukur -= delta
	var v := _didekati()
	if v != null and (v != _kini or _ukur <= 0.0):
		_ukur = 0.5
		v.ukur(_w.sim.s)
	_kini = v
	_node.queue_redraw()


func _gambar() -> void:
	siap = 0
	var kini := _kini if is_instance_valid(_kini) else null
	for v: PalmView in _w._sawit:
		if v.tanda != "":
			siap += 1
			_lencana(v, v == kini)
	if kini != null and kini.tanda == "": _bar(kini)


## Pohon milik pemain yang paling dekat dengan pemain, kalau memang dekat dan ia sedang bisa menggarap.
func _didekati() -> PalmView:
	if not _w.control or _w.player.vehicle != "": return null
	var best: PalmView = null
	var top := DEKAT
	for v: PalmView in _w._sawit:
		if v.tahap < 0: continue
		var d: float = v.position.distance_to(_w.player.pos)
		if d < top:
			top = d
			best = v
	return best


func _lencana(v: PalmView, dekat: bool) -> void:
	var fase := _t * 2.6 + float(v.pick % 7)
	var at := v.position + Vector2(0, -v.height() - 12.0 + sin(fase) * 2.6)
	var lewat := v.tanda == "lewat"
	var c := Color("ff7a5c") if lewat else Color("ffd447")
	var nyala := 0.5 + 0.5 * sin(fase * 0.8)
	var g := Art.rect("ui/cahaya")
	_node.draw_texture_rect_region(Art.sheet("ui/cahaya"), Rect2(at - Vector2(27, 27), Vector2(54, 54)), g, Color(c, 0.30 + 0.22 * nyala))
	_node.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 12), at + Vector2(5, 12), at + Vector2(0, 19)]), Color("3a2415"))
	_node.draw_circle(at, 15.0, Color("3a2415"))
	_node.draw_circle(at, 13.4, c)
	_node.draw_circle(at, 11.4, Color("fff6dc"))
	var n := "ikon/tbs_busuk" if lewat else "ikon/siap_panen"
	var r := Art.rect(n)
	var ke := Vector2(20, 20) if not lewat else Vector2(18, 18)
	_node.draw_texture_rect_region(Art.sheet(n), Rect2(at - ke * 0.5, ke), r)
	if dekat: _papan(at + Vector2(0, -26), Db.t("Lewat matang, segera panen") if lewat else Db.t("Siap panen!"), c, -1.0)


func _bar(v: PalmView) -> void:
	if v.keterangan == "": return
	_papan(v.position + Vector2(0, -maxf(v.height(), 24.0) - 16.0), v.keterangan, Color("8fd35c") if v.tahap < Palm.DEWASA or v.tahap == Palm.PEREMAJAAN else Color("ffb04a"), v.isi)


## Papan kecil bertulisan; `isi` 0..1 menambah bar di bawahnya.
func _papan(at: Vector2, teks: String, c: Color, isi: float) -> void:
	var l := ceilf(_tebal.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, UKURAN).x)
	var h := 15.0 if isi < 0.0 else 21.0
	var kotak := Rect2((at - Vector2(l * 0.5 + 6.0, h * 0.5)).round(), Vector2(l + 12.0, h))
	_node.draw_rect(kotak.grow(1.0), Color("1f1510"))
	_node.draw_rect(kotak, Color("3a2415"))
	_node.draw_string(_tebal, kotak.position + Vector2(6, 11), teks, HORIZONTAL_ALIGNMENT_LEFT, -1, UKURAN, Color("fff3d6"))
	if isi >= 0.0:
		var b := Rect2(kotak.position + Vector2(5, 14.5), Vector2(kotak.size.x - 10.0, 4.0))
		_node.draw_rect(b, Color("1f1510"))
		_node.draw_rect(Rect2(b.position, Vector2(b.size.x * clampf(isi, 0.03, 1.0), b.size.y)), c)
