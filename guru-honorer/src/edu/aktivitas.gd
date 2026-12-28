class_name Aktivitas
extends Control
## Sembilan aktivitas mapel. Tiap aktivitas 3 babak kecil dan mengembalikan skor 0..1 lewat sinyal selesai.

signal selesai(skor: float)
var d: Dictionary            # isi data/mapel.json
var jenis := ""
var babak := 0
var total := 3
var nilai := 0.0
var _w: VBoxContainer
var _info: Label
var _r := RandomNumberGenerator.new()
var solusi: Callable         # untuk bot uji: menjalankan langkah benar berikutnya

static func buat(j: String, data: Dictionary, benih: int) -> Aktivitas: var a := Aktivitas.new(); a.jenis = j; a.d = data; a._r.seed = benih; return a

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Ui.tema(); mouse_filter = MOUSE_FILTER_IGNORE; var p := Ui.panel(20, Color(.045, .072, .063, .95), 20); p.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE); p.anchor_left = .40; p.offset_left = 0; p.offset_right = -18; p.offset_top = 74; p.offset_bottom = -16; add_child(p); var v := Ui.vbox(8); p.add_child(v); _w = Ui.vbox(10); Ui.isi(_w, true, true); v.add_child(_w); _info = Ui.label("", 17, Ui.KUNYIT, "Jakarta-SemiBold", true); _info.custom_minimum_size.y = 26; v.add_child(_info); _mulai()

func _mulai() -> void: Ui.bersih(_w); _info.text = ""; call("_a_" + jenis)
func _dijeda() -> bool:
	var g := get_tree().current_scene
	return g != null and g.get("menu") != null and g.menu.visible

func _kepala(j: String, p: String) -> void:
	var h := Ui.hbox(); _w.add_child(h); h.add_child(Ui.isi(Ui.label(j, 23, Ui.KERTAS, "Lora-SemiBold", true))); if total > 1: h.add_child(Ui.label("%d / %d" % [babak + 1, total], 17, Ui.REDUP, "Jakarta-SemiBold"))
	_w.add_child(Ui.label(p, 17, Ui.REDUP, "Jakarta-Regular", true))
var sibuk := false
func _lanjut(s: float, t: String) -> void:
	if sibuk: return
	sibuk = true
	nilai += clampf(s, 0, 1)
	babak += 1
	_info.text = t
	_info.add_theme_color_override("font_color", Ui.hijau() if s > .5 else Ui.KUNYIT)
	Sfx.main("benar" if s > .5 else "salah", -8)
	var tutup := Control.new()
	tutup.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(tutup)
	await get_tree().create_timer(1.7).timeout
	tutup.queue_free()
	sibuk = false
	if babak >= total: selesai.emit(nilai / total)
	else: _mulai()
func _kata(t: String, b := true) -> void: _info.text = t; _info.add_theme_color_override("font_color", Ui.hijau() if b else Ui.merah()); if not b: Sfx.main("salah", -12)
class Gambar extends Control:
	var f: Callable
	func _init(cb: Callable, m := Vector2(0, 250)) -> void: f = cb; custom_minimum_size = m; size_flags_horizontal = SIZE_EXPAND_FILL; clip_contents = true
	func _process(_d): queue_redraw()
	func _draw(): f.call(self)
static func _tx(c: Control, p: Vector2, t: String, s := 20, w := Ui.KERTAS, f := "Jakarta-Bold") -> void: var ft := Ui.huruf(f); c.draw_string(ft, p - Vector2(ft.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x / 2, -s * .35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, w)

# ---------- 1 Matematika: timbangan persamaan ----------
func _a_timbangan() -> void:
	var x := _r.randi_range(2, 5); var a := [2, 3, 2][babak] as int; var c := [0, 0, 1][babak] as int; var b := _r.randi_range(1, 4); a += c
	var s := {"a": a, "b": b, "c": c, "e": (a - c) * x + b, "l": 0, "m": 0.0}; _kepala("Timbangan persamaan", "Tiap kantong berisi kelereng yang sama banyak. Sisakan satu kantong di kiri tanpa merusak keseimbangan.")
	var g := Gambar.new(func(q: Control):
		var o := Vector2(q.size.x / 2, 205); s.m = lerpf(s.m, 0.0, .08); var th: float = s.m; var L := minf(q.size.x * .31, 190); var u1 := Vector2(cos(th), sin(th)); q.draw_line(o, o - Vector2(0, 118), Color("8a7a5c"), 8, true); q.draw_line(o + Vector2(-60, 0), o + Vector2(60, 0), Color("8a7a5c"), 8, true); var t := o - Vector2(0, 118); q.draw_line(t - u1 * L, t + u1 * L, Color("cbb68a"), 7, true); q.draw_circle(t, 8, Ui.KUNYIT)
		for sd in 2: var e: Vector2 = t + u1 * L * (1 if sd else -1); var pz := e + Vector2(0, 74); q.draw_line(e, pz + Vector2(-78, 0), Color("cbb68a"), 2, true); q.draw_line(e, pz + Vector2(78, 0), Color("cbb68a"), 2, true); q.draw_line(pz + Vector2(-88, 0), pz + Vector2(88, 0), Color("e6d6ac"), 7, true); _isi_piring(q, pz, s.c if sd else s.a, s.e if sd else s.b), Vector2(0, 235)); _w.add_child(g)
	var pers := Ui.label("", 34, Ui.KERTAS, "Kalam"); pers.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _w.add_child(pers)
	var tulis := func(): pers.text = "%s%s = %s%s" % [("%dx" % s.a if s.a > 1 else "x") if s.a else "", (" + %d" % s.b) if s.b else "", (("%dx" % s.c if s.c > 1 else "x") + (" + " if s.e else "")) if s.c else "", str(s.e) if s.e or not s.c else ""]
	tulis.call()
	var cek := func(): s.l += 1; tulis.call(); if s.a == 1 and s.b == 0 and s.c == 0: _lanjut(1.0 - maxf(0, s.l - (s.min)) * .12, "x = %d. Periksa: %d kantong berisi %d kelereng." % [s.e, a - c, x])
	s["min"] = b + c + 1; var h := Ui.grid(2, 8); _w.add_child(h)
	var satu := func():
		if s.b > 0 and s.e > 0:
			s.b -= 1
			s.e -= 1
			_kata("Kedua sisi berkurang 1. Tetap seimbang.")
			cek.call()
		else: s.m = .16; _kata("Tidak ada kelereng lepas di kedua sisi.", false)
	var kt := func():
		if s.a > 1 and s.c > 0:
			s.a -= 1
			s.c -= 1
			_kata("Satu kantong diambil dari kedua sisi.")
			cek.call()
		else: s.m = -.16; _kata("Kantong harus ada di kedua sisi untuk diambil bersama.", false); s.l += 1
	var bagi := func():
		if s.b == 0 and s.c == 0 and s.a > 1:
			s.e = int(s.e / s.a)
			s.a = 1
			_kata("Dibagi rata ke tiap kantong.")
			cek.call()
		else: s.m = .16; _kata("Belum bisa dibagi rata. Masih ada kelereng lepas atau kantong di kanan.", false); s.l += 1
	var kiri := func(): s.b = maxi(0, s.b - 1); s.m = .30; s.b += 1; s.l += 2; _kata("Kalau hanya satu sisi yang diambil, timbangan miring. Dikembalikan.", false)
	for z in [["Ambil 1 kelereng dari kedua sisi", satu], ["Ambil 1 kantong dari kedua sisi", kt], ["Bagi rata isi kanan", bagi], ["Ambil 1 dari sisi kiri saja", kiri]]: h.add_child(Ui.opsi(z[0], z[1]))
	solusi = func():
		if s.c > 0:
			kt.call()
		elif s.b > 0: satu.call()
		else: bagi.call()

func _isi_piring(q: Control, p: Vector2, kan: int, kel: int) -> void:
	var x := -72.0
	for i in kan: q.draw_colored_polygon(PackedVector2Array([p + Vector2(x, -4), p + Vector2(x + 28, -4), p + Vector2(x + 25, -28), p + Vector2(x + 18, -32), p + Vector2(x + 10, -32), p + Vector2(x + 3, -28)]), Color("b5764a")); _tx(q, p + Vector2(x + 14, -16), "x", 18); x += 31
	var ro := maxi(3, int((76 - x) / 13.0)); for i in kel: q.draw_circle(p + Vector2(x + 7 + (i % ro) * 13, -10 - (i / ro) * 12), 5.5, Color("6fb0d8"), true, -1, true)

# ---------- 2 Bahasa Indonesia: susun kalimat ----------
func _a_susun() -> void:
	var t: Dictionary = d.susun[(babak + _r.randi() % 1) % d.susun.size()]; var urut: Array = range(t.k.size()); _acak(urut); var pil: Array = []; var salah := [0]; _kepala("Susun paragraf: " + t.judul, Ui.kata("Ketuk kalimat sesuai urutan. Perhatikan kata penghubungnya.")); var ks := Ui.kertas(16); _w.add_child(ks); var ls := Ui.vbox(4); ks.add_child(ls); ls.custom_minimum_size.y = 150; var bw := Ui.vbox(7); _w.add_child(bw); var btn := {}
	for i: int in urut:
		var b := Ui.opsi(t.k[i], func():
			if i == pil.size(): pil.append(i); btn[i].queue_free(); btn.erase(i); ls.add_child(Ui.label("%d. %s" % [pil.size(), t.k[i]], 18, Ui.TINTA, "Kalam", true)); Sfx.main("tulis", -10); _kata("Pas. Kalimatnya menyambung.")
			else: salah[0] += 1; _kata("Baca lagi. Kalimat apa yang seharusnya mendahului ini?", false)
			if pil.size() == t.k.size(): _lanjut(1.0 - salah[0] * .15, "Paragrafnya padu dan urut.")); btn[i] = b; bw.add_child(b)
	solusi = func(): if btn.has(pil.size()): btn[pil.size()].pressed.emit()

# ---------- 3 Bahasa Inggris: ubin kata ----------
func _a_kata() -> void:
	var t: Dictionary = d.kata[(_r.randi() + babak) % d.kata.size()] if babak == 0 else d.kata[(int(get_meta("k", 0)) + 1) % d.kata.size()]; set_meta("k", d.kata.find(t)); var kunci: PackedStringArray = str(t.e).split(" "); var ubin: Array = Array(kunci) + t.x; _acak(ubin); var pil: Array = []; var coba := [0]
	_kepala("Susun kalimat", t.i); var ks := Ui.kertas(18); _w.add_child(ks); var jw := Ui.label(" ", 30, Ui.TINTA, "Kalam", true); jw.custom_minimum_size.y = 84; ks.add_child(jw); var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 8); f.add_theme_constant_override("v_separation", 8); _w.add_child(f); var bs: Array = []
	var tulis := func(): jw.text = " ".join(pil.map(func(i): return ubin[i])).replace(" .", ".").replace(" ?", "?") + " "
	for i in ubin.size(): var b := Ui.tombol(ubin[i], func(): pil.append(i); bs[i].disabled = true; tulis.call()); bs.append(b); f.add_child(b)
	var h := Ui.hbox(); _w.add_child(h); var hapus := func(): if pil: var i: int = pil.pop_back(); bs[i].disabled = false; tulis.call()
	h.add_child(Ui.isi(Ui.tombol("Hapus terakhir", hapus)))
	var periksa := func():
		var s := " ".join(pil.map(func(i): return ubin[i]))
		if s == t.e: _lanjut(1.0 - coba[0] * .25, "Correct! " + jw.text)
		else:
			coba[0] += 1; var n := 0
			while n < pil.size() and n < kunci.size() and ubin[pil[n]] == kunci[n]: n += 1
			_kata("Benar sampai kata ke-%d. Periksa kata berikutnya." % n if n > 0 else "Mulai dari subjeknya dulu.", false); while pil.size() > n: hapus.call()
	h.add_child(Ui.isi(Ui.tombol("Periksa", periksa, true)))
	solusi = func():
		if pil.size() == kunci.size(): periksa.call(); return
		for i in ubin.size(): if not i in pil and ubin[i] == kunci[pil.size()]: bs[i].pressed.emit(); return

# ---------- 4 IPA: tuas ----------
func _a_tuas() -> void:
	var opt: Array = [[2, 3, 1, 6], [3, 2, 1, 6], [4, 3, 2, 6], [6, 2, 3, 4], [5, 2, 2, 5]]; var z: Array = opt[(_r.randi() + babak * 2) % opt.size()]; var fb: int = z[0] * 10; var lb: int = z[1]; var fk: int = z[2] * 10; var s := {"p": 1, "m": -.18, "n": 0}
	_kepala("Seimbangkan tuas", "Beban %d N berada %d m dari titik tumpu. Geser kuasa %d N sampai papan ulin mendatar." % [fb, lb, fk])
	_w.add_child(Gambar.new(func(q: Control):
		var o := Vector2(q.size.x * .42, 165); var u1 := minf(q.size.x * .54 / 6.6, 52); var tm := clampf((fk * s.p - fb * lb) / 400.0, -.22, .22); s.m = lerpf(s.m, tm, .07); var e := Vector2(cos(s.m), sin(s.m)); q.draw_colored_polygon(PackedVector2Array([o, o + Vector2(-26, 52), o + Vector2(26, 52)]), Color("7d8a86")); q.draw_line(o - e * u1 * 4.4, o + e * u1 * 6.5, Color("8a5a38"), 11, true)
		for i in range(1, 7): var p: Vector2 = o + e * u1 * i; q.draw_line(p + Vector2(0, 7), p + Vector2(0, 15), Ui.REDUP, 2); _tx(q, p + Vector2(0, 27), str(i), 14, Ui.REDUP)
		var pb: Vector2 = o - e * u1 * lb; q.draw_rect(Rect2(pb - Vector2(24, 52), Vector2(48, 46)), Color("a8533a")); _tx(q, pb - Vector2(0, 29), "%d N" % fb, 15); _tx(q, pb + Vector2(0, 27), "%d m" % lb, 14, Ui.REDUP); var pk: Vector2 = o + e * u1 * s.p; q.draw_rect(Rect2(pk - Vector2(19, 42), Vector2(38, 36)), Color("4c86ad")); _tx(q, pk - Vector2(0, 24), "%d N" % fk, 14), Vector2(0, 230)))
	var l := Ui.label("", 24, Ui.KERTAS, "Kalam"); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _w.add_child(l); var up := func(): l.text = "%d x %d = %d        %d x %d = %d" % [fb, lb, fb * lb, fk, s.p, fk * s.p]
	up.call(); var h := Ui.hbox(); _w.add_child(h); var ki := func(): s.p = maxi(1, s.p - 1); up.call()
	var ka := func(): s.p = mini(6, s.p + 1); up.call()
	var ck := func():
		if fk * s.p == fb * lb:
			_lanjut(1.0 - s.n * .3, "Seimbang. Beban x lengan beban = kuasa x lengan kuasa.")
		else: s.n += 1; _kata("Belum mendatar. Sisi %s masih terlalu berat." % ("beban" if fk * s.p < fb * lb else "kuasa"), false)
	h.add_child(Ui.isi(Ui.tombol("Dekatkan", ki))); h.add_child(Ui.isi(Ui.tombol("Jauhkan", ka))); h.add_child(Ui.isi(Ui.tombol("Uji", ck, true)))
	solusi = func():
		if fk * s.p < fb * lb:
			ka.call()
		elif fk * s.p > fb * lb: ki.call()
		else: ck.call()

# ---------- 5 IPS: pilah ----------
func _a_pilah() -> void:
	total = 2; var t: Dictionary = d.pilah[babak] if d.pilah[0].has("p") else d.pilah[_r.randi() % d.pilah.size()] if babak == 0 else d.pilah[(int(get_meta("k", 0)) + 1) % d.pilah.size()]; set_meta("k", d.pilah.find(t)); var q: Array = t.i.duplicate(); _acak(q); var s := {"i": 0, "s": 0}; _kepala(t.judul, t.get("p", "Masukkan setiap kartu ke kotak yang tepat.")); var ks := Ui.kertas(24); _w.add_child(ks); var kt := Ui.label("", 32, Ui.TINTA, "Kalam", true); kt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kt.custom_minimum_size.y = 90; kt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; ks.add_child(kt); var sis := Ui.mini(""); _w.add_child(sis); var h := Ui.hbox(); _w.add_child(h); var up := func(): kt.text = q[s.i][0]; sis.text = "Kartu %d dari %d" % [s.i + 1, q.size()]
	up.call(); var tol := Ui.hbox(8); var kl: Array = []
	for i in t.b.size():
		var v := Ui.vbox(6)
		Ui.isi(v)
		h.add_child(v)
		var ls := Ui.vbox(2)
		kl.append(ls)
		v.add_child(Ui.tombol(t.b[i], func():
			if s.i >= q.size(): return
			var bn: int = q[s.i][1]; kl[bn].add_child(Ui.label(q[s.i][0], 15, Ui.KERTAS if bn == i else Ui.KUNYIT, "Jakarta-Regular", true))
			if bn == i: _kata("Tepat.")
			else: s.s += 1; _kata("%s termasuk %s." % [q[s.i][0], str(t.b[bn]).to_lower()], false)
			s.i += 1; if s.i < q.size(): up.call()
			else: _lanjut(1.0 - s.s * .14, "Terpilah semua, %d keliru." % s.s))); v.add_child(ls)
	tol.queue_free(); solusi = func(): if s.i < q.size(): h.get_child(int(q[s.i][1])).get_child(0).pressed.emit()

# ---------- 6 PPKn: musyawarah ----------
func _a_musyawarah() -> void:
	total = 1; var t: Dictionary = d.musyawarah[_r.randi() % d.musyawarah.size()]; var s := {"l": 0, "n": 0, "m": 30.0}; _kepala(t.judul, "Pandu murid sampai mufakat. Setiap suara perlu didengar.")
	for p in t.p: var h := Ui.hbox(); h.add_child(Ui.label(Game.NPC[p[0]], 17, Ui.KUNYIT, "Jakarta-Bold")); h.get_child(0).custom_minimum_size.x = 84; h.add_child(Ui.isi(Ui.label(p[1], 17, Ui.KERTAS, "Jakarta-Regular", true))); _w.add_child(h)
	var hb := Ui.hbox(); _w.add_child(hb); hb.add_child(Ui.mini("Kesepakatan")); var br := Ui.bar(s.m, Ui.hijau(), 100, 10); br.size_flags_vertical = SIZE_SHRINK_CENTER; hb.add_child(Ui.isi(br)); var ar := Ui.vbox(8); _w.add_child(ar)
	var gb := {}
	gb.f = func():
		Ui.bersih(ar); if s.l >= t.l.size(): _lanjut(s.n / 6.0, "Mufakat tercapai." if s.n >= 5 else "Keputusan ada, tetapi sebagian merasa belum didengar."); return
		var L: Array = t.l[s.l]; ar.add_child(Ui.label(L[0], 19, Ui.KERTAS, "Jakarta-SemiBold")); var o: Array = L.slice(1); _acak(o)
		for x in o: ar.add_child(Ui.opsi(x[0], func(): s.n = maxi(0, s.n + int(x[1])); s.m = clampf(s.m + x[1] * 13.0 - 3, 0, 100); br.nilai = s.m; _kata("Suasana lebih tenang. Semua merasa dilibatkan." if x[1] == 2 else ("Beberapa murid saling pandang." if x[1] == 0 else "Kelas mulai gaduh."), x[1] == 2); s.l += 1; gb.f.call())); if x[1] == 2: ar.set_meta("b", ar.get_child(-1))
	gb.f.call(); solusi = func(): if s.l < t.l.size(): ar.get_meta("b").pressed.emit()

# ---------- 7 PJOK: denyut ----------
func _a_denyut() -> void:
	total = 2; var bpm := _r.randi_range(11, 13) * 6 if babak == 0 else _r.randi_range(18, 21) * 6; var pr := 60.0 / bpm; var s := {"t": -1.0, "k": 0, "e": [], "f": 0.0}; _kepala("Hitung denyut nadi " + ("saat istirahat" if babak == 0 else "setelah lari di tempat"), Ui.kata("Ketuk tombol mengikuti denyut selama 10 detik, lalu hitung per menit."))
	_w.add_child(Gambar.new(func(q: Control):
		if s.t >= 0 and not _dijeda(): s.t += get_process_delta_time()
		var ph := fmod(maxf(s.t, 0), pr) / pr; var o := Vector2(q.size.x / 2, 100); var k := exp(-ph * 6.0) if s.t >= 0 else 0.0
		if s.t >= 0 and int(s.t / pr) != s.get("b", -1): s.b = int(s.t / pr); Sfx.main("denyut", -4)
		q.draw_circle(o, 52 + k * 20, Color(Ui.merah(), .22 + k * .3), true, -1, true); q.draw_circle(o, 44 + k * 10, Ui.merah(), true, -1, true); _tx(q, o, str(s.k), 34); q.draw_rect(Rect2(20, 188, q.size.x - 40, 6), Color(1, 1, 1, .15)); q.draw_rect(Rect2(20, 188, (q.size.x - 40) * clampf(s.t / 10.0, 0, 1), 6), Ui.KUNYIT)
		if s.t >= 10.0 and not s.has("u"): s.u = true; _tanya_denyut.call_deferred(s, bpm), Vector2(0, 205)))
	var b := Ui.tombol(Ui.kata("Mulai dan ketuk"), func():
		if s.t < 0:
			s.t = 0.0
			(get_meta("btn") as Button).text = Ui.kata("Ketuk tiap denyut")
		elif s.t < 10: s.k += 1; var off := fmod(s.t, pr); s.e.append(minf(off, pr - off)), true); b.custom_minimum_size.y = 84; _w.add_child(b); set_meta("btn", b)
	solusi = func():
		if s.t < 0: b.pressed.emit()
		elif s.t < 10 and s.k < int(s.t / pr) + 1: b.pressed.emit()

func _tanya_denyut(s: Dictionary, bpm: int) -> void:
	get_meta("btn").queue_free(); var n := bpm / 6; var ak := 1.0 - minf(1.0, absf(s.k - n) / 6.0); _w.add_child(Ui.label("Denyut sebenarnya %d kali dalam 10 detik, hitunganmu %d. Berapa per menit?" % [n, s.k], 18, Ui.KERTAS, "Jakarta-SemiBold", true)); var o: Array = [n * 6, n * 10, n * 5 + 3]; _acak(o); var h := Ui.hbox(); _w.add_child(h); var bn: Button
	for x: int in o: var b := Ui.tombol(str(x), func(): _lanjut(ak * .5 + (.5 if x == n * 6 else 0.0), "%d x 6 = %d denyut per menit." % [n, n * 6])); h.add_child(Ui.isi(b)); if x == n * 6: bn = b
	solusi = func(): if is_instance_valid(bn): bn.pressed.emit()

# ---------- 8 Seni Budaya: motif simetris ----------
func _a_simetri() -> void:
	total = 2; var n := 4; var m := 7; var kiri: Array = []; var kn: Array = []; var W := [Color("b5452f"), Color("e9ab3c"), Color("2f6d55")]; var s := {"w": 0, "n": 0, "sl": 0}
	for y in m:
		var a: Array = []
		for x in n:
			a.append(_r.randi() % 3 if _r.randf() < (.42 if babak == 0 else .55) else -1)
		kiri.append(a); kn.append([-1, -1, -1, -1])
	_kepala("Motif cermin", Ui.kata("Lengkapi sisi kanan agar menjadi pantulan sisi kiri. Pilih warna, lalu ketuk petaknya.")); var h := Ui.hbox(8); _w.add_child(h)
	var grup := ButtonGroup.new()
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 44)
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, Ui.kotak(W[i], 10))
		b.text = ["Merah", "Kuning", "Hijau"][i]; b.toggle_mode = true; b.button_group = grup; b.button_pressed = i == 0; if i == 1: for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, Ui.TINTA)
		b.add_theme_stylebox_override("pressed", Ui.kotak(W[i], 10, 8, Ui.KERTAS, 4)); b.pressed.connect(func(): s.w = i; Sfx.main("klik", -10)); h.add_child(Ui.isi(b))
	var hp := Ui.tombol("Hapus", func(): s.w = -1)
	hp.toggle_mode = true
	hp.button_group = grup
	hp.add_theme_stylebox_override("pressed", Ui.kotak(Color("1b2a26"), 10, 8, Ui.KERTAS, 4))
	hp.custom_minimum_size.y = 44
	h.add_child(Ui.isi(hp))
	var g := Gambar.new(func(q: Control):
		var c := minf(q.size.x / (n * 2 + 1), q.size.y / m); var o := Vector2(q.size.x / 2, 0); s.c = c; s.o = o
		for y in m:
			for x in n:
				for sd in 2:
					var v: int = kiri[y][x] if sd == 0 else kn[y][x]; var px := o.x - (n - x) * c if sd == 0 else o.x + (n - 1 - x) * c; var r := Rect2(px + 2, y * c + 2, c - 4, c - 4); q.draw_rect(r, Color("efe4c9") if v < 0 else W[v])
					if v >= 0: var z := r.get_center(); var u1 := c * .3; q.draw_colored_polygon(PackedVector2Array([z + Vector2(0, -u1), z + Vector2(u1, 0), z + Vector2(0, u1), z + Vector2(-u1, 0)]), W[v].lightened(.35))
		q.draw_line(o, o + Vector2(0, m * c), Ui.KUNYIT, 3), Vector2(0, 300)); Ui.isi(g, true, true); _w.add_child(g)
	g.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and s.has("c"): var x := n - 1 - int((e.position.x - s.o.x) / s.c); var y := int(e.position.y / s.c); if e.position.x > s.o.x and x >= 0 and y < m: kn[y][x] = s.w; Sfx.main("kuas", -10))
	var ck := func():
		var sl := 0; for y in m: for x in n: if kn[y][x] != kiri[y][x]: sl += 1
		if sl == 0: _lanjut(1.0 - s.sl * .2, "Simetris sempurna. Motifnya bisa diulang jadi kain panjang.")
		else: s.sl += 1; _kata("%d petak belum menjadi cerminannya." % sl, false)
	_w.add_child(Ui.tombol("Periksa motif", ck, true))
	solusi = func():
		for y in m: for x in n: if kn[y][x] != kiri[y][x]: kn[y][x] = kiri[y][x]; return
		ck.call()

# ---------- 9 Informatika: blok program ----------
func _a_blok() -> void:
	var L: Array = [[["....G", ".....", "S...."], "KKKKNN"], [["..#.G", "S.#..", "....."], ""], [["S#...", ".#.#G", "...#."], ""]]; var pt: Array = L[babak][0]; var st := Vector2i.ZERO; var gl := Vector2i.ZERO
	for y in 3:
		for x in 5:
			if pt[y][x] == "S":
				st = Vector2i(x, y)
			elif pt[y][x] == "G": gl = Vector2i(x, y)
	var s := {"p": [], "q": Vector2(st), "j": false, "n": 0}
	_kepala("Program perahu", "Susun blok perintah agar perahu sampai ke dermaga, lalu jalankan.")
	var g := Gambar.new(func(q: Control):
		var c := minf(q.size.x / 5, q.size.y / 3); var o := Vector2((q.size.x - c * 5) / 2, 0)
		for y in 3:
			for x in 5:
				var r := Rect2(o + Vector2(x, y) * c + Vector2(2, 2), Vector2(c - 4, c - 4))
				q.draw_rect(r, Color("2f5f70") if pt[y][x] != "#" else Color("4d6b3a"))
				if pt[y][x] == "#":
					_tx(q, r.get_center(), "darat", 14)
				elif pt[y][x] == "G": q.draw_rect(r.grow(-c * .2), Color("8a5a38")); _tx(q, r.get_center(), "dermaga", 13)
		var z: Vector2 = o + (s.q + Vector2(.5, .5)) * c; q.draw_colored_polygon(PackedVector2Array([z + Vector2(-c * .32, -c * .10), z + Vector2(c * .32, -c * .10), z + Vector2(c * .2, c * .16), z + Vector2(-c * .2, c * .16)]), Ui.KUNYIT); q.draw_line(z + Vector2(0, -c * .1), z + Vector2(0, -c * .3), Ui.KERTAS, 3), Vector2(0, 215)); _w.add_child(g)
	var pl := Ui.label("Program: (kosong)", 19, Ui.KERTAS, "Kalam", true); pl.custom_minimum_size.y = 54; _w.add_child(pl); var NM := {"K": "kanan", "N": "naik", "T": "turun", "I": "kiri"}; var AR := {"K": Vector2i(1, 0), "N": Vector2i(0, -1), "T": Vector2i(0, 1), "I": Vector2i(-1, 0)}
	var up := func():
		var o: Array = []; var i := 0
		while i < s.p.size():
			var j := i
			while j < s.p.size() and s.p[j] == s.p[i]:
				j += 1
			o.append(("ulangi %dx [%s]" % [j - i, NM[s.p[i]]]) if j - i > 1 else NM[s.p[i]]); i = j
		pl.text = "Program: " + ("  >  ".join(o) if o else "(kosong)")
	var h := Ui.grid(4, 8); _w.add_child(h)
	for k in ["K", "N", "T", "I"]: h.add_child(Ui.isi(Ui.tombol(str(NM[k]).capitalize(), func(): if not s.j and s.p.size() < 14: s.p.append(k); up.call())))
	var h2 := Ui.hbox(8)
	_w.add_child(h2)
	h2.add_child(Ui.isi(Ui.tombol("Hapus blok", func(): if not s.j: s.p.pop_back(); up.call())))
	var run := func():
		if s.j: return
		s.j = true; var p := st; s.q = Vector2(st); var ok := true
		for k in s.p:
			var nx: Vector2i = p + AR[k]; if nx.x < 0 or nx.x > 4 or nx.y < 0 or nx.y > 2 or pt[nx.y][nx.x] == "#": ok = false; break
			p = nx; var tw := create_tween(); tw.tween_property(self, "_q", Vector2(p), .28); _q = s.q; while tw.is_running(): s.q = _q; await get_tree().process_frame
			s.q = Vector2(p); Sfx.main("klik", -14)
		s.j = false
		if ok and p == gl: _lanjut(1.0 - s.n * .2, "Program berjalan benar: %d perintah." % s.p.size())
		else: s.n += 1; _kata("Perahu menabrak di langkah itu. Telusuri lagi urutannya." if not ok else "Belum sampai dermaga. Langkah mana yang kurang?", false)
	h2.add_child(Ui.isi(Ui.tombol("Jalankan", run, true)))
	var jw := _jalur(pt, st, gl)
	solusi = func():
		if s.j:
			return
		elif s.p != jw.slice(0, s.p.size()): s.p.pop_back(); up.call()
		elif s.p.size() < jw.size(): s.p.append(jw[s.p.size()]); up.call()
		else: run.call()
var _q := Vector2.ZERO
func _jalur(pt: Array, a: Vector2i, b: Vector2i) -> Array:
	var an := [a]; var dr := {a: []}; var AR := {"K": Vector2i(1, 0), "N": Vector2i(0, -1), "T": Vector2i(0, 1), "I": Vector2i(-1, 0)}
	while an:
		var p: Vector2i = an.pop_front()
		if p == b:
			return dr[p]
		for k in AR: var n: Vector2i = p + AR[k]; if n.x >= 0 and n.x < 5 and n.y >= 0 and n.y < 3 and pt[n.y][n.x] != "#" and not dr.has(n): dr[n] = dr[p] + [k]; an.append(n)
	return []

func _acak(a: Array) -> void: for i in range(a.size() - 1, 0, -1): var j := _r.randi() % (i + 1); var t: Variant = a[i]; a[i] = a[j]; a[j] = t
