class_name Tayangan
extends Control
## Pemutar video TokTok: panggung kecil yang digambar dari sprite permainan. Tokohnya bergerak menurut titik waktu, kameranya bisa mendekat,
## tulisannya muncul bergantian, dan sesudah selesai diputar lagi dari awal.

const LEBAR := 156.0
const TINGGI := 190.0
const SARING := {"asli": 0, "bw": 1, "hangat": 2, "dingin": 3, "lawas": 4, "kilau": 5}

static var _shader: Shader

var d := {}
var jeda := false
var t := 0.0
var bunyi := true
var _panggung := Node2D.new()
var _latar := Latar.new()
var _aktor: Array = []
var _hias: Array = []
var _bayang := Bayang.new()
var _atas := Atas.new()
var _saring := ColorRect.new()
var _foto: TextureRect
var _sudah := 0
var _muter := 0


func _init() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_latar.t = self
	_atas.t = self
	add_child(_panggung)
	_panggung.add_child(_latar)
	_bayang.t = self
	_panggung.add_child(_bayang)
	_saring.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_saring.mouse_filter = MOUSE_FILTER_IGNORE
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """shader_type canvas_item;
uniform sampler2D layar : hint_screen_texture, repeat_disable, filter_nearest;
uniform int macam = 0;
uniform float waktu = 0.0;
void fragment() {
	vec3 c = texture(layar, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	if (macam == 1) c = vec3(clamp((g - 0.5) * 1.15 + 0.5, 0.0, 1.0));
	else if (macam == 2) c = c * vec3(1.12, 1.0, 0.82) + vec3(0.03, 0.01, 0.0);
	else if (macam == 3) c = mix(c, vec3(g), 0.15) * vec3(0.86, 0.98, 1.15);
	else if (macam == 4) c = mix(c, vec3(g) * vec3(1.1, 0.93, 0.68), 0.75) - 0.05 * step(0.5, fract(UV.y * 60.0 + waktu * 0.4));
	else if (macam == 5) c = c * 1.05 + 0.1 * smoothstep(0.62, 1.0, g);
	float d = distance(UV, vec2(0.5));
	COLOR = vec4(c * (1.0 - 0.28 * smoothstep(0.42, 0.78, d)), 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = _shader
	_saring.material = m
	add_child(_saring)
	_atas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_atas.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_atas)


func putar(isi: Dictionary) -> void:
	d = isi
	t = 0.0
	_sudah = 0
	_muter = 0
	for a in _aktor: a.n.queue_free()
	_aktor.clear()
	if _foto != null:
		_foto.queue_free()
		_foto = null
	Art.muat("aksesori", "aks/")
	for a in d.get("aktor", []):
		var sp := Sprite2D.new()
		sp.centered = false
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if a.has("warna") and Setelan.def(a.g).get("kain", false): sp.material = Pemain.kain(int(a.warna))
		_panggung.add_child(sp)
		var aks := []
		for l in a.get("aks", {}):
			var h := Sprite2D.new()
			h.centered = false
			sp.add_child(h)
			aks.append([h, a.aks[l]])
		_aktor.append({"n": sp, "d": a, "x": aks})
	if d.get("foto", "") != "":
		var tex := HpKamera.gambar({"f": d.foto})
		_foto = TextureRect.new()
		_foto.texture = tex
		_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_foto.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(_foto)
		move_child(_foto, 1)
	_panggung.visible = _foto == null
	(_saring.material as ShaderMaterial).set_shader_parameter("macam", SARING.get(d.get("saring", "asli"), 0))
	_latar.queue_redraw()
	_langkah()


func _process(delta: float) -> void:
	if d.is_empty() or jeda or not is_visible_in_tree():
		return
	t += delta
	if t >= float(d.lama):
		t = fmod(t, float(d.lama))
		_sudah = 0
		_muter += 1
	var b: Array = d.get("bunyi", [])
	if bunyi and _sudah < b.size() and t >= float(b[_sudah][0]):
		if _muter < 2: Sfx.play(b[_sudah][1], 0.35)
		_sudah += 1
	_langkah()


## [x, y, gerak, berbalik] tokoh pada detik `w`.
static func titik(k: Array, w: float) -> Array:
	var i := 0
	while i < k.size() - 1 and float(k[i + 1][0]) <= w: i += 1
	var a: Array = k[i]
	if i == k.size() - 1 or w < float(a[0]):
		return [float(a[1]), float(a[2]), a[3], i > 0 and float(a[1]) < float(k[i - 1][1]) and (a[3] as String).ends_with("/s")]
	var b: Array = k[i + 1]
	var u := clampf((w - float(a[0])) / maxf(0.01, float(b[0]) - float(a[0])), 0.0, 1.0)
	return [lerpf(a[1], b[1], u), lerpf(a[2], b[2], u), a[3], float(b[1]) < float(a[1]) - 0.5]


func _langkah() -> void:
	var w := t
	if d.has("beku") and t > d.beku[0] and t < d.beku[1]: w = d.beku[0]
	for a in _aktor:
		var q := titik(a.d.k, w)
		var sp: Sprite2D = a.n
		sp.visible = w >= float(a.d.k[0][0])
		if not sp.visible: continue
		var g: String = a.d.g + ("/" + q[2] if q[2] != "" else "")
		var n := Art.frames(g)
		var laju: float = Orang.LAJU.get((q[2] as String).get_slice("/", 0), 6.0) * float(d.get("laju", 1.0))
		var nama_: String = g if Art.has(g) else ("%s/%d" % [g, int((w + float(a.d.get("mulai", 0.0))) * laju) % n] if n > 0 else a.d.g)
		if not Art.has(nama_): nama_ = a.d.g + "/diam/d/0"
		if Art.has(nama_): Art.put(sp, nama_)
		sp.position = Vector2(q[0], q[1])
		if a.d.g.begins_with("ikon/"): sp.position.y += sin(w * 5.0) * 2.0
		sp.scale.x = -1.0 if q[3] else 1.0
		for h in a.x:
			var kp := Art.kepala(nama_)
			var na: String = "aks/%s/%s" % [h[1], nama_.get_slice("/", 2)]
			h[0].visible = not kp.is_empty() and int(kp[2]) == 0 and Art.has(na)
			if h[0].visible:
				Art.put(h[0], na)
				h[0].position = Vector2(kp[0], kp[1])
	_bayang.queue_redraw()
	_kamera(w)
	_atas.queue_redraw()
	if d.get("basah", false) or d.get("efek", "") != "": _latar.queue_redraw()


func _kamera(w: float) -> void:
	var z := float(d.get("zum", 1.5))
	var c := Vector2(78, 122)
	if d.has("kamera"):
		var k: Array = d.kamera
		var i := 0
		while i < k.size() - 1 and float(k[i + 1][0]) <= w: i += 1
		var b: Array = k[mini(i + 1, k.size() - 1)]
		var u := clampf((w - float(k[i][0])) / maxf(0.01, float(b[0]) - float(k[i][0])), 0.0, 1.0) if b != k[i] else 0.0
		c = Vector2(k[i][1], k[i][2]).lerp(Vector2(b[1], b[2]), u)
		z = lerpf(k[i][3], b[3], u)
	var dasar := maxf(size.x / LEBAR, size.y / TINGGI)
	var s := maxf(dasar, roundf(dasar * z * 2.0) / 2.0)
	c += Vector2(sin(t * 0.7), cos(t * 0.9)) * 0.8                      # tangan perekamnya tidak pernah benar-benar diam
	var g: Array = d.get("guncang", [])
	if g.size() == 2 and t > g[0] and t < g[1]: c += Vector2(randf_range(-3, 3), randf_range(-3, 3))
	var paruh := size / s * 0.5
	c.x = clampf(c.x, paruh.x, maxf(paruh.x, LEBAR - paruh.x))
	c.y = clampf(c.y, paruh.y, maxf(paruh.y, TINGGI - paruh.y))
	_panggung.scale = Vector2(s, s)
	_panggung.position = (size * 0.5 - c * s).round()
	if _foto != null:
		var u := 1.02 + 0.1 * t / float(d.lama)
		_foto.size = size * u
		_foto.position = (size - _foto.size) * Vector2(0.5, 0.4)


func _notification(apa: int) -> void:
	if apa == NOTIFICATION_RESIZED and not d.is_empty(): _langkah()


## Langit, tanah, bangunan, malam, dan hujan.
class Latar extends Node2D:
	var t: Tayangan

	func _draw() -> void:
		if t.d.is_empty(): return
		var l: Dictionary = Db.toktok.latar[t.d.latar]
		var jam := float(t.d.get("jam", 10.0))
		var dalam: bool = l.get("dalam", false)
		var malam := 0.0 if dalam else clampf(maxf((jam - 18.2) / 1.2, (5.8 - jam) / 0.8), 0.0, 1.0)
		var senja := 0.0 if dalam else clampf(1.0 - absf(jam - 17.7) / 1.3, 0.0, 1.0)
		var basah: bool = t.d.get("basah", false)
		var a := Color(l.langit[0]).lerp(Color("e58a5c"), senja * 0.6).lerp(Color("1c2547"), malam)
		var b := Color(l.langit[1]).lerp(Color("ffc978"), senja * 0.8).lerp(Color("3d3f63"), malam)
		if basah:
			a = a.lerp(Color("6f7f88"), 0.7)
			b = b.lerp(Color("a7b2b0"), 0.7)
		var g := float(l.garis)
		var n := 10
		for i in n: draw_rect(Rect2(-20, g * i / n - 1, 200, g / n + 2.0), a.lerp(b, float(i) / (n - 1)))
		if senja > 0.3 and not basah: draw_circle(Vector2(112, g - 16), 9, Color("fff0bc"))
		if dalam:
			for i in 8: draw_rect(Rect2(i * 20 - 2, 0, 1, g), Color(l.bintik, 0.35))
			draw_rect(Rect2(60, 34, 36, 40), Color("5c3f28"))
			draw_rect(Rect2(63, 37, 30, 34), Color("8fc4d8").lerp(Color("1c2547"), clampf(maxf((jam - 18.0) / 1.0, (6.0 - jam)), 0.0, 1.0)))
			draw_rect(Rect2(77, 37, 2, 34), Color("5c3f28"))
		var redup := Color.WHITE.lerp(Color(1.0, 0.86, 0.72), senja * 0.6).lerp(Color(0.46, 0.5, 0.72), malam * 0.85)
		if basah: redup *= Color(0.86, 0.9, 0.94)
		draw_rect(Rect2(-20, g, 200, 190 - g + 40), Color(l.tanah) * redup)
		if l.has("tepi"): draw_rect(Rect2(-20, l.tepi, 200, 120), Color(l.tepi_warna) * redup)
		for i in 60:
			var h := absi(hash([t.d.latar, i]))
			var p := Vector2(h % 176 - 10, g + 3 + (h / 200) % int(190 - g))
			var c := Color(l.bintik)
			if l.has("tepi") and p.y > float(l.tepi): c = Color(l.tepi_warna).darkened(0.12)
			draw_rect(Rect2(p, Vector2(4 + h % 5, 1)), c * redup)
		for x in l.isi:
			var nama_: String = x[0]
			if not Art.has(nama_): nama_ += "/0"
			if Art.has(nama_):
				var r := Art.rect(nama_)
				var di := Vector2(x[1], x[2])
				draw_circle(di - Vector2(0, 1), 0.1, Color.TRANSPARENT)
				draw_texture_rect_region(Art.sheet(nama_), Rect2(di + Art.offset(nama_), r.size), r, redup)
				var nyala: String = "malam/" + nama_.trim_prefix("bgn/")
				if malam > 0.3 and nama_.begins_with("bgn/") and Art.has(nyala):
					var q := Art.rect(nyala)
					draw_texture_rect_region(Art.sheet(nyala), Rect2(di + Art.offset(nyala), q.size), q, Color(1, 1, 1, malam))
		if basah:
			for i in 46:
				var h := absi(hash([i, "h"]))
				var y := fmod(h % 190 + t.t * (210.0 + h % 60), 200.0) - 6.0
				var p := Vector2(h / 191 % 170 - 5 - y * 0.12, y)
				draw_line(p, p + Vector2(-1.2, 7), Color(0.85, 0.93, 1.0, 0.45), 0.6)
		match t.d.get("efek", ""):
			"kilau":
				for i in 12:
					var h := absi(hash([i, "k"]))
					var u := fmod(t.t * 0.7 + (h % 100) / 100.0, 1.0)
					var p := Vector2(h % 150 + 3, 60 + h / 151 % 90 - u * 14.0)
					var e := sin(u * PI) * 2.2
					draw_line(p - Vector2(e, 0), p + Vector2(e, 0), Color(1, 0.96, 0.7, 0.9), 0.7)
					draw_line(p - Vector2(0, e), p + Vector2(0, e), Color(1, 0.96, 0.7, 0.9), 0.7)
			"hati":
				for i in 7:
					var h := absi(hash([i, "c"]))
					var u := fmod(t.t * 0.4 + (h % 100) / 100.0, 1.0)
					var p := Vector2(20 + h % 116, 150 - u * 110.0)
					draw_circle(p, 2.0, Color(0.95, 0.35, 0.4, 1.0 - u))
					draw_circle(p + Vector2(2.6, 0), 2.0, Color(0.95, 0.35, 0.4, 1.0 - u))
					draw_colored_polygon(PackedVector2Array([p + Vector2(-2, 0.8), p + Vector2(4.6, 0.8), p + Vector2(1.3, 5)]), Color(0.95, 0.35, 0.4, 1.0 - u))


## Bayangan lonjong di kaki setiap tokoh.
class Bayang extends Node2D:
	var t: Tayangan

	func _draw() -> void:
		for a in t._aktor:
			if not a.n.visible or a.d.g.begins_with("ikon/"): continue
			var w := 11.0 if not a.d.g.begins_with("k/") else 24.0
			draw_set_transform(a.n.position, 0.0, Vector2(1.0, 0.32))
			draw_circle(Vector2.ZERO, w, Color(0.08, 0.06, 0.05, 0.16))
			draw_circle(Vector2.ZERO, w * 0.7, Color(0.08, 0.06, 0.05, 0.2))
		draw_set_transform(Vector2.ZERO)


## Tulisan di dalam video, di atas gambarnya.
class Atas extends Control:
	var t: Tayangan

	func _draw() -> void:
		if t.d.is_empty(): return
		(t._saring.material as ShaderMaterial).set_shader_parameter("waktu", t.t)
		for x in t.d.get("tulis", []):
			var u := t.t - float(x[0])
			if u < 0.0 or t.t > float(x[1]): continue
			var besar := int(Kit.big(17))
			var lebar := size.x * 0.68
			var h := Kit.bold.get_multiline_string_size(x[2], HORIZONTAL_ALIGNMENT_CENTER, lebar, besar)
			var skala := 1.0 if not Settings.values.goyang else minf(1.0, 0.7 + u * 2.4)
			var pusat := Vector2(size.x * 0.44, size.y * 0.2 + h.y * 0.35)
			draw_set_transform(pusat, 0.0, Vector2(skala, skala))
			var at := Vector2(-lebar * 0.5, -h.y * 0.5 + Kit.bold.get_ascent(besar))
			draw_multiline_string_outline(Kit.bold, at, x[2], HORIZONTAL_ALIGNMENT_CENTER, lebar, besar, -1, 7, Color("14201f"))
			draw_multiline_string(Kit.bold, at, x[2], HORIZONTAL_ALIGNMENT_CENTER, lebar, besar, -1, Color("fffaf0"))
			draw_set_transform(Vector2.ZERO)
		if t.d.has("beku") and t.t > t.d.beku[0] and t.t < t.d.beku[1]:
			draw_arc(size * 0.5, 16, t.t * 6.0, t.t * 6.0 + 4.4, 20, Color.WHITE, 4.0)
		var f := t.t / float(t.d.lama)
		draw_rect(Rect2(0, size.y - 2, size.x, 2), Color(1, 1, 1, 0.25))
		draw_rect(Rect2(0, size.y - 2, size.x * f, 2), Color("ffd75e"))
