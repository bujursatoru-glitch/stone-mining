class_name HalJeda
extends Halaman
## Menu jeda: ringkasan keadaan, simpan manual, dan jalan ke layar lain.


func _init() -> void:
	super()
	judul = Db.t("Permainan dijeda")
	ikon = "atur"


func isi() -> void:
	var c := Kit.card("kartu", 7)
	add_child(c)
	var h := Kit.row(9)
	c.add_child(h)
	h.add_child(Kit.framed(Setelan.rupa(), "biasa", 48))
	var v := Kit.col(1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Kit.title(s.farm_name, 16, Kit.GREEN))
	v.add_child(Kit.label("%s, %s" % [s.long_date(), Fmt.clock(s.hour)], 12))
	v.add_child(Kit.label("%s, %s" % [ui.world.area(), Fmt.rp(s.money)], 11, Kit.SOFT))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 5)
	add_child(g)
	for d in [
		[Db.t("Lanjutkan"), func(): _ke(Callable()), "Emas", "cek"], [Db.t("Simpan sekarang"), _simpan, "Hijau", "simpan"],
		[Db.t("Tas"), func(): _ke(ui.menu.bind("tas")), "Krem", "tas"], [Db.t("Misi"), func(): _ke(ui.menu.bind("misi")), "Krem", "misi"],
		[Db.t("Peta"), func(): _ke(ui.menu.bind("peta")), "Krem", "peta"], [Db.t("Pengaturan"), func(): _ke(ui.menu.bind("atur")), "Krem", "atur"],
		[Db.t("Cara bermain"), func(): _ke(ui.panduan), "Krem", "tanya"], [Db.t("Kredit"), func(): _ke(func(): ui.window([HalKredit.new()], 0, Vector2(480, 330))), "Krem", "hati"]]:
		var b := Kit.button(d[0], d[1], d[2], d[3])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 34
		g.add_child(b)
	add_child(Kit.button(Db.t("Ke layar judul"), HalAtur.ke_judul.bind(ui), "Merah", "rumah"))
	add_child(Kit.label(Db.t("Permainan juga tersimpan sendiri tiap 90 detik, tiap bangun tidur, dan saat aplikasi ditinggalkan."), 11, Kit.SOFT, true))


## Tutup jeda dulu, baru buka layar berikutnya.
func _ke(cb: Callable) -> void:
	ui.closed(ui.stack[-1])
	if cb.is_valid():
		cb.call()


func _simpan() -> void:
	coba(Game.save_now(), Db.t("Tersimpan di slot %d") % Game.slot, "simpan", "stempel")
