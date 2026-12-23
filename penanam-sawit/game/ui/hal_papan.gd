class_name HalPapan
extends Halaman
## Papan di depan lahan yang dijual.

var id := ""


func _init(pid: String) -> void:
	super()
	id = pid
	judul = Db.get_def("petak", pid).nama
	ikon = "kebun"


func isi() -> void:
	if s.parcels.has(id):
		add_child(Kit.label(Db.t("Lahan ini milikmu. Bersihkan titik semak, lalu tanam bibit di lubangnya."), 13, Kit.INK, true))
		return
	var k := HalKebun.new()
	k.ui = ui; k.sim = sim; k.s = s
	add_child(k.kartu_lahan(id))
	k.queue_free()
	var b := find_children("*", "Button", true, false)
	if not b.is_empty() and not b[0].disabled:
		for c in b[0].pressed.get_connections():
			b[0].pressed.disconnect(c.callable)
		b[0].pressed.connect(_buy)
	add_child(Kit.label(Db.t("Suratnya bersih: bekas lahan kebun, bukan kawasan hutan. Pak Rahmat mencatat pembeliannya."), 12, Kit.SOFT, true))


func _buy() -> void:
	var ok := sim.buy_plot(id)
	coba("" if ok else Business.plot_block(s, id), Db.t("%s sekarang milikmu") % judul, "kebun", "naik_level")
	if ok:
		ui.world.refresh_everything()
