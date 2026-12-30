class_name GimRing
extends Gim
## Latihan tanding: baca gerak lawan, lalu menghindar, menangkis, atau membalas. Yang dinilai ketenangannya.

const HINDAR := 0                   ## jawaban untuk pukulan lurus
const TANGKIS := 1                  ## jawaban untuk ayunan dari samping
const BALAS := 2                    ## jawaban saat lawan lengah

var gerak := 0                      ## gerak lawan sekarang, senomor dengan jawabannya
var fase := "siaga"                 ## siaga (menunggu), isyarat (harus menjawab), usai
var sisa := 0.0                     ## sisa waktu fase ini
var lama := 1.0
var jawab := -1
var _t := 0.0
var _papan: Control                 ## ring dan penonton
var _atas: Control                  ## isyarat dan sisa waktu, di depan kedua petarung
var _aku: TextureRect
var _lawan: TextureRect

const PENONTON := ["bapak_a", "ibu_b", "remaja_a", "kakek", "pedagang_a", "gadis", "pekerja_a", "ibu_c", "bapak_b", "remaja_b", "warga_d"]


func _cara() -> String:
	return Db.t("Pukulan lurus: hindari. Ayunan samping: tangkis. Lengah: balas.")


func _atur() -> void:
	n = int(d.ronde)
	_kata(d.petunjuk, Kit.SOFT)


func _ronde() -> void:
	gerak = rng.randi_range(0, 2)
	jawab = -1
	fase = "siaga"
	sisa = rng.randf_range(0.55, 1.25)
	_t = 0.0


func _meja() -> void:
	_papan = Control.new()
	_papan.custom_minimum_size = Vector2(0, 126)
	_papan.size_flags_horizontal = SIZE_EXPAND_FILL
	_papan.mouse_filter = MOUSE_FILTER_IGNORE
	_papan.clip_contents = true
	_papan.draw.connect(_gambar)
	add_child(_papan)
	_aku = _petarung(false)
	_lawan = _petarung(true)
	if s != null:
		_aku.material = Pemain.kain(s.warna, false, s.tugas.get("warna", ""))
	_atas = Control.new()
	_atas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_atas.mouse_filter = MOUSE_FILTER_IGNORE
	_atas.draw.connect(_gambar_atas)
	_papan.add_child(_atas)
	var h := Kit.row(6)
	add_child(h)
	for i in 3:
		var b := Kit.button([Db.t("Hindari"), Db.t("Tangkis"), Db.t("Balas")][i], pilih.bind(i), ["Krem", "Hijau", "Emas"][i], ["lari", "helm", "tinju"][i])
		b.custom_minimum_size.y = 40
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.focus_mode = FOCUS_NONE
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		h.add_child(b)


## Waktu menjawab makin pendek setiap kali, tetapi tidak pernah di bawah setengah detik lebih.
func _tempo() -> float:
	return maxf(0.7, float(d.tempo) * (1.0 - 0.035 * hasil.size()))


func maju(delta: float) -> void:
	_t += delta
	sisa -= delta
	if sisa > 0.0:
		return
	if fase == "siaga":
		fase = "isyarat"
		lama = _tempo()
		sisa = lama
		_t = 0.0
		Sfx.play("klik", 0.5)
	elif fase == "isyarat":
		fase = "usai"
		catat(0.0, [Db.t("Kena. Kepalamu diam di tempat."), Db.t("Kena. Angkat tanganmu."), Db.t("Lewat. Lawan sudah siap lagi.")][gerak], 0.75)


func pilih(i: int) -> void:
	if not jalan() or i >= 3:
		return
	if fase == "siaga":
		_kata(Db.t("Tunggu geraknya dulu."), Kit.GOLD)
		ulang()
		return
	if fase != "isyarat":
		return
	jawab = i
	fase = "usai"
	_t = 0.0
	Sfx.play("tinju", 0.8)
	if i != gerak:
		catat(0.0, [Db.t("Pukulan lurus seharusnya dihindari."), Db.t("Ayunan samping seharusnya ditangkis."), Db.t("Tadi lawan lengah. Itu saatnya membalas.")][gerak], 0.9)
	elif sisa > lama * 0.42:
		catat(1.0, Db.t("Tenang dan tepat!"), 0.6)
	else:
		catat(0.8, Db.t("Tepat, walau agak telat."), 0.6)


func tekan() -> void:
	if fase == "isyarat":                               # tombol aksi sama dengan membalas
		pilih(BALAS)


func _unhandled_input(e: InputEvent) -> void:
	if jalan() and e.is_pressed() and not e.is_echo() and is_visible_in_tree():
		for k in [["kiri", HINDAR], ["bawah", TANGKIS], ["kanan", BALAS]]:
			if e.is_action(k[0]):
				pilih(k[1])
				get_viewport().set_input_as_handled()
				return
	super(e)


func _process(delta: float) -> void:
	super(delta)
	if jalan():
		maju(minf(delta, 0.05))
	elif babak == "main":
		_t += delta
	if babak == "main" and _papan != null and is_instance_valid(_papan):
		_gerakkan()
		_papan.queue_redraw()
		_atas.queue_redraw()


func _petarung(balik: bool) -> TextureRect:
	var r := TextureRect.new()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.flip_h = balik
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = MOUSE_FILTER_IGNORE
	_papan.add_child(r)
	return r


## Letak dan gerak kedua petarung menurut fasenya.
func _gerakkan() -> void:
	var tengah := roundf(_papan.size.x * 0.5)
	var k := clampf(_t / 0.4, 0.0, 1.0)
	var serang := gerak != BALAS
	var m := maxi(1, Art.frames("%s/tinju/s" % d.lawan))
	var gambar_ := "%s/tinju/s/0" % d.lawan
	var x := 0.0
	if fase == "isyarat":
		x = -8.0 if serang else 10.0
		gambar_ = "%s/tinju/s/%d" % [d.lawan, 1 % m] if serang else "%s/diam/s/0" % d.lawan
	elif fase == "usai" and serang:
		x = -40.0 * sin(k * PI)
		gambar_ = "%s/tinju/s/%d" % [d.lawan, mini(m - 1, int(k * m))]
	_pasang(_lawan, gambar_, Vector2(tengah + 58.0 + x, 121))
	var mk := maxi(1, Art.frames(_siapa + "/tinju/s"))
	x = 0.0
	var ku := 0
	if fase == "usai" and jawab == HINDAR:
		x = -48.0 * sin(k * PI)
	elif fase == "usai" and jawab == BALAS:
		x = 28.0 * sin(k * PI)
		ku = mini(mk - 1, int(k * mk))
	_pasang(_aku, "%s/tinju/s/%d" % [_siapa, ku], Vector2(tengah - 58.0 + x, 121))


func _pasang(r: TextureRect, nama: String, kaki_: Vector2) -> void:
	if not Art.has(nama):
		return
	r.texture = Art.tex(nama)
	r.size = r.texture.get_size() * 2.0
	var o := Art.offset(nama) * 2.0
	if r.flip_h:
		o.x = -o.x - r.size.x
	r.position = (kaki_ + o).round()


func _gambar() -> void:
	var c := _papan
	var w := c.size.x
	c.draw_rect(Rect2(0, 0, w, 126), Color("1b1412"))
	c.draw_rect(Rect2(2, 2, w - 4, 122), Color("263340"))
	for i in 5:                                         # cahaya lampu dari atas
		c.draw_rect(Rect2(2, 2 + i * 9, w - 4, 9), Color(1.0, 0.93, 0.72, 0.13 - i * 0.025))
	for i in PENONTON.size():                           # penonton di belakang tali, bertepuk setiap ada pukulan
		var m := Art.frames("%s/tepuk/d" % PENONTON[i])
		var n_ := "%s/tepuk/d/%d" % [PENONTON[i], (int(_t * 9.0) + i) % m if fase == "usai" and m > 0 else 0]
		if Art.has(n_):
			var x := roundf(26.0 + i * (w - 52.0) / (PENONTON.size() - 1.0))
			c.draw_texture(Art.tex(n_), Vector2(x, 88 + (i * 5) % 7) + Art.offset(n_), Color(0.52, 0.56, 0.68))
	c.draw_rect(Rect2(2, 84, w - 4, 40), Color("b9ad8c"))
	c.draw_rect(Rect2(2, 84, w - 4, 3), Color("e8dfc4"))
	c.draw_rect(Rect2(2, 87, w - 4, 2), Color("8d8268"))
	for y in [50, 63, 76]:
		c.draw_rect(Rect2(2, y + 2, w - 4, 1), Color("1b1412", 0.5))
		c.draw_rect(Rect2(2, y, w - 4, 2), Color("d9482f") if y != 63 else Color("fbf0d2"))
	for e in [[8.0, Color("c23b2c")], [w - 20.0, Color("2f6fa8")]]:      # tiang sudut merah dan biru
		c.draw_rect(Rect2(e[0], 38, 12, 52), Color("1b1412"))
		c.draw_rect(Rect2(e[0] + 1, 39, 10, 50), e[1])
		c.draw_rect(Rect2(e[0] + 2, 39, 3, 50), (e[1] as Color).lightened(0.3))
	for x in [-58.0, 58.0]:                             # bayangan kaki
		c.draw_set_transform(Vector2(roundf(w * 0.5) + x, 120), 0.0, Vector2(1.0, 0.22))
		c.draw_circle(Vector2.ZERO, 24, Color("1b1412", 0.28))
	c.draw_set_transform(Vector2.ZERO)


## Isyarat gerak lawan (panah lurus, panah melengkung, atau sasaran terbuka) dan sisa waktunya.
func _gambar_atas() -> void:
	var c := _atas
	var tengah := roundf(c.size.x * 0.5)
	if fase == "usai" and jawab == TANGKIS:
		c.draw_arc(Vector2(tengah - 24, 66), 27, -1.1, 1.1, 14, Color("bfe3f5"), 4.0)
	if fase != "isyarat":
		return
	var p := Vector2(tengah, 24)
	c.draw_circle(p, 17, Color("1b1412"))
	c.draw_circle(p, 15, [Color("d9482f"), Color("c9821c"), Color("3f8f58")][gerak])
	var w := Color("fff6dc")
	match gerak:
		HINDAR:
			c.draw_line(p + Vector2(9, 0), p + Vector2(-6, 0), w, 4.0)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-11, 0), p + Vector2(-3, -7), p + Vector2(-3, 7)]), w)
		TANGKIS:
			c.draw_arc(p + Vector2(0, 3), 8, -PI * 0.95, 0.0, 10, w, 4.0)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-13, 2), p + Vector2(-3, 2), p + Vector2(-8, 9)]), w)
		BALAS:
			c.draw_arc(p, 8, 0.0, TAU, 16, w, 2.0)
			c.draw_circle(p, 3.5, w)
	var k := clampf(sisa / lama, 0.0, 1.0)
	c.draw_rect(Rect2(tengah - 41, 44, 82, 7), Color("1b1412"))
	c.draw_rect(Rect2(tengah - 40, 45, roundf(80 * k), 5), Color("57b06f") if k > 0.42 else Color("dc9a2e"))
