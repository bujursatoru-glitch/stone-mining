class_name GambarPeta
extends RefCounted
## Gambar peta desa dan simbol di atasnya. Dipakai peta kecil di HUD dan peta besar.

const BERKAS := "res://assets/ui/peta.png"
const ASAL := Vector2(-192, -100)      # titik dunia (x, z) di sudut kiri atas gambar
const LUAS := Vector2(320, 232)        # meter yang tercakup gambar
const TEMPAT := [["SMP7", 0, 2.0, 1], ["Ruang kelas", 0, -44.5, 2], ["Ruang guru", -26, -28.5, 2], ["Perpustakaan", 26, -29.5, 2], ["Kantin", 25, 12.0, 2], ["Rumahmu", -150, 0.0, 1], ["Warung Acil Imah", -70, 3.5, 1], ["Musholla Al-Ikhlas", -95, -3.0, 1], ["Pos ronda", -58, 31.5, 2], ["Rumah Rangga", 60, -43.0, 1], ["Tepian Sungai", 84, -60.0, 1], ["Jembatan Ulin", 88, 27.5, 1], ["Kebun Sawit", 38, 66.0, 1]]

static func gambar() -> Texture2D: return load(BERKAS)

static func panah(c: CanvasItem, o: Vector2, a: float, r: float) -> void:
	var f := Vector2(0, 1).rotated(a)
	var n := f.orthogonal()
	var q := PackedVector2Array([o + f * r, o - f * r * .75 + n * r * .72, o - f * r * .35, o - f * r * .75 - n * r * .72])
	c.draw_colored_polygon(q, Color.WHITE)
	q.append(q[0])
	c.draw_polyline(q, Ui.TINTA, 1.5, true)

static func tujuan(c: CanvasItem, s: Vector2, r: float) -> void:
	Ui.gambar_bundar(c, s, r * 1.7, Color(Ui.TINTA, .85))
	c.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -r), s + Vector2(r, 0), s + Vector2(0, r), s + Vector2(-r, 0)]), Ui.KUNYIT)

class Kecil extends Control:
	## peta bundar di pojok layar, utara selalu di atas
	signal dibuka
	const SKALA := 1.35      # piksel per meter
	var u: Node
	var _tex: Texture2D
	var _t := 0.0
	func _init() -> void:
		custom_minimum_size = Vector2(132, 132)
		mouse_filter = MOUSE_FILTER_STOP
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_tex = GambarPeta.gambar()
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			dibuka.emit()
	func _process(d: float) -> void:
		_t += d
		if _t > .05 and is_visible_in_tree():
			# 20 kali per detik sudah cukup halus
			_t = 0
			queue_redraw()
	func _draw() -> void:
		if u == null or u.pemain == null: return
		var o := size / 2
		var r := size.x / 2 - 2
		var pp: Vector3 = u.pemain.global_position
		var p := Vector2(pp.x, pp.z)
		var titik := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in 48:
			var a := Vector2.from_angle(TAU * i / 48.0) * r
			titik.append(o + a)
			uv.append((p + a / SKALA - ASAL) / LUAS)
		Ui.gambar_bundar(self, o, r + 3, Color(Ui.TINTA, .55))
		draw_polygon(titik, PackedColorArray([Color(.86, .88, .84)]), uv, _tex)
		Ui.gambar_bundar(self, o, r + 1.5, Color(1, 1, 1, .62), true)
		var tj: Variant = u.posisi_tujuan()
		if tj != null: GambarPeta.tujuan(self, o + ((Vector2(tj.x, tj.z) - p) * SKALA).limit_length(r - 8), 5)
		GambarPeta.panah(self, o, -u.pemain.tokoh.rotation.y, 9)
		draw_string(Ui.huruf("Jakarta-Bold"), Vector2(o.x - 4, 15), "U", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, .85))
