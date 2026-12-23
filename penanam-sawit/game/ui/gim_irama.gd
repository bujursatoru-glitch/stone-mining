class_name GimIrama
extends Gim
## Jarum bergerak bolak-balik. Tekan saat jarum berada di bagian hijau, lebih bagus lagi di garis emasnya.

var t := 0.0
var pita := 0.5
var jarum := 0.0
var _papan: Control


func _cara() -> String:
	return Db.t("Ketuk tombol besar.") if Settings.use_touch() else Db.t("Tekan Spasi atau klik tombolnya.")


func _atur() -> void:
	n = int(d.ronde)
	t = rng.randf() * TAU
	_kata(d.petunjuk, Kit.SOFT)


func _ronde() -> void:
	var lama := pita
	while absf(pita - lama) < 0.14:
		pita = rng.randf_range(0.2, 0.8)


func _meja() -> void:
	var h := Kit.row(8)
	add_child(h)
	if not Kit.sempit: h.add_child(orang())
	_papan = Control.new()
	_papan.custom_minimum_size = Vector2(0 if Kit.sempit else 300, 84)
	_papan.size_flags_horizontal = SIZE_EXPAND_FILL
	_papan.size_flags_vertical = SIZE_SHRINK_CENTER
	_papan.mouse_filter = MOUSE_FILTER_IGNORE
	_papan.draw.connect(_gambar)
	h.add_child(_papan)
	tombol_besar(Db.t("Sekarang!"), ikon)


func tekan() -> void:
	if not jalan():
		return
	_gerak = 0.0
	Sfx.play(d.suara, 0.8)
	var jauh := absf(jarum - pita) / (float(d.lebar) * 0.5)
	if jauh <= 0.4: catat(1.0, Db.t("Pas sekali!"))
	elif jauh <= 1.0: catat(0.82, Db.t("Bagus."))
	elif jauh <= 1.8: catat(0.4, Db.t("Hampir."))
	else: catat(0.0, Db.t("Meleset."))


func _process(delta: float) -> void:
	super(delta)
	if jalan():
		t += delta * float(d.laju) * (1.0 + 0.07 * hasil.size()) * 2.5
		jarum = 0.5 - 0.5 * cos(t)
	if _papan != null and is_instance_valid(_papan):
		_papan.queue_redraw()


func _gambar() -> void:
	var c := _papan
	var w := c.size.x - 12.0
	var r := Rect2(6, 34, w, 24)
	c.draw_rect(r.grow(3), Color("3a2a1c"))
	c.draw_rect(r.grow(2), Color("8a641f"))
	c.draw_rect(r, Color("4b3826"))
	for i in 21:
		c.draw_rect(Rect2(roundf(r.position.x + w * i / 20.0), r.end.y - (7 if i % 5 == 0 else 4), 1, 7 if i % 5 == 0 else 4), Color("8c7350"))
	var lebar := float(d.lebar) * w
	var x := roundf(r.position.x + pita * w)
	c.draw_rect(Rect2(x - lebar * 0.9, r.position.y, lebar * 1.8, 24), Color("a9782e", 0.55))
	c.draw_rect(Rect2(x - lebar * 0.5, r.position.y, lebar, 24), Color("4c9a62"))
	c.draw_rect(Rect2(x - lebar * 0.5, r.position.y, lebar, 5), Color("7cc48a"))
	c.draw_rect(Rect2(x - lebar * 0.2, r.position.y, lebar * 0.4, 24), Color("ffd84d"))
	var j := roundf(r.position.x + jarum * w)
	c.draw_colored_polygon(PackedVector2Array([Vector2(j, 34), Vector2(j - 9, 18), Vector2(j + 9, 18)]), Color("2a1c14"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(j, 30), Vector2(j - 6, 20), Vector2(j + 6, 20)]), Color("d9482f"))
	c.draw_rect(Rect2(j - 1, 34, 3, 26), Color("2a1c14"))
	c.draw_rect(Rect2(j, 34, 1, 25), Color("fff3d6"))
