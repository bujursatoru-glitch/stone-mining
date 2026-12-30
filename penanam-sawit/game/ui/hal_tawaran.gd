class_name HalTawaran
extends Halaman
## Nama petani mirip nama seorang presiden: perlihatkan setelannya dulu, lalu pemain yang memutuskan memakainya atau tidak.

var id := ""
var selesai := Callable()


func _init(id_: String, sesudah := Callable()) -> void:
	super()
	id = id_
	selesai = sesudah
	judul = Db.t("Namamu mengingatkan pada seseorang")
	ikon = "bintang"
	kaki = [[Db.t("Pakai setelan ini"), _jawab.bind(true), "Emas", "cek"], [Db.t("Tetap setelan sekarang"), _jawab.bind(false), "Krem", ""]]


## Tawarkan kalau memang ada yang cocok. Selalu memanggil `sesudah`, juga kalau tidak ada tawaran.
static func tawarkan(ui_: Antarmuka, sesudah := Callable()) -> bool:
	var x := Setelan.tawaran(Game.sim.s)
	if x == "":
		if sesudah.is_valid(): sesudah.call()
		return false
	var l := Layar.new(ui_, [HalTawaran.new(x, sesudah)], 0, Vector2(540, 330))
	l.can_close = false                                # harus dijawab salah satu
	ui_.later(l)
	return true


func isi() -> void:
	Art.muat("pratinjau")
	var d := Setelan.def(id)
	var h := Kit.row(10)
	add_child(h)
	var c := Kit.card("kartu", 6)
	c.size_flags_horizontal = SIZE_SHRINK_BEGIN
	c.size_flags_vertical = SIZE_SHRINK_BEGIN
	h.add_child(c)
	var p := Peraga.new(id, 0, {}, 150.0)
	c.add_child(p)
	p.peragakan(d.gaya.anim, 60.0)
	var v := Kit.col(5)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(v)
	var a := Kit.row(8)
	v.add_child(a)
	var f := PanelContainer.new()
	f.add_theme_stylebox_override("panel", Kit.box("bingkai", [4], [3]))
	f.size_flags_vertical = SIZE_SHRINK_CENTER
	f.add_child(HalLemari.muka(id, "senang", 64))
	a.add_child(f)
	var n := Kit.col(1)
	n.size_flags_horizontal = SIZE_EXPAND_FILL
	a.add_child(n)
	n.add_child(Kit.title(d.nama, 17, Kit.GREEN))
	n.add_child(Kit.label(d.tokoh, 12, Kit.INK, true))
	v.add_child(Kit.label(Db.t("Yang dikenal: %s") % d.dikenal, 12, Kit.INK, true))
	v.add_child(Kit.label(d.teks, 12, Kit.SOFT, true))
	v.add_child(Kit.label(Db.t("Gaya khas: %s") % d.gaya.nama, 12, Kit.GREEN, true))
	v.add_child(Kit.label(Db.skin.catatan, 11, Kit.SOFT, true))


func _jawab(mau: bool) -> void:
	Setelan.jawab(s, id, mau)
	if mau: Sfx.play("hati")
	Art.sisakan(Setelan.kini(s))
	sim.after()
	if ui.world != null: ui.world.player.pakai_skin()
	if ui.hud != null: ui.hud.wajah()
	var cb := selesai
	ui.closed(ui.stack[-1])
	if mau: ui.toast(Db.t("%s siap ke kebun") % Setelan.def(id).nama, "bintang")
	if cb.is_valid(): cb.call()
