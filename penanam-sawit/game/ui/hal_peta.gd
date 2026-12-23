class_name HalPeta
extends Halaman
## Peta wilayah dan ojek ke tempat yang sudah bisa dicapai.

const STOPS := [["rumah", "Rumah"], ["balai", "Balai Desa"], ["lapak", "Lapak Pak Joko"], ["pembibitan", "Pembibitan"], ["kebun_barat", "Perkebunan"], ["hutan", "Hutan Lindung"], ["kantor_kab", "Kantor Kabupaten"], ["pasar_kab", "Pasar Kabupaten"], ["pabrik", "Pabrik"], ["pelabuhan", "Pelabuhan"], ["lahan_timur", "Lahan Timur"]]


func _init() -> void:
	super()
	judul = Db.t("Peta")
	ikon = "peta"


func isi() -> void:
	var p := Peta.new(ui, false)
	var w := minf(448.0, ui.root.size.x - 60.0)
	if ui.root.size.x > ui.root.size.y:
		w = minf(384.0, w - 118.0)
	p.custom_minimum_size = Vector2(w, w * Db.map.h / Db.map.w).round()
	p.size_flags_horizontal = SIZE_SHRINK_CENTER
	add_child(p)
	for a in Db.map.wilayah:
		var l := Kit.outline(Kit.label(a.nama, 10, Kit.CREAM), Color("12211f"), 4)
		p.add_child(l)
		var r: Array = a.rect
		var m := l.get_minimum_size()
		l.position = (Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5) / 32.0 * (w / Db.map.w) - m * 0.5).clamp(Vector2(3, 3), p.custom_minimum_size - m - Vector2(3, 3)).round()
	add_child(Kit.label(Db.t("Titik merah: kamu. Titik kuning: warga dengan misi. Lingkaran: tujuan misi."), 11, Kit.SOFT, true))
	add_child(Kit.head(Db.t("Ojek Desa, %s sekali jalan") % Fmt.rp(Db.bal.ojek.harga)))
	var g := Kit.flow(4)
	add_child(g)
	var bridge: bool = s.flags.get("jembatan", false)
	for st in STOPS:
		var far: bool = st[0] in ["kantor_kab", "pasar_kab", "pabrik", "pelabuhan", "lahan_timur"]
		if far and not bridge:
			continue
		g.add_child(Kit.button(Db.t(st[1]), _go.bind(st[0], st[1]), "Krem"))
	if not bridge:
		add_child(Kit.label(Db.t("Seberang sungai terbuka setelah jembatan diperbaiki."), 11, Kit.SOFT, true))


func _go(id: String, name_: String) -> void:
	if not sim.ojek(id):
		coba(Db.t("Uang belum cukup"), "")
		return
	Sfx.play("mesin")
	ui.world.player.pos = ui.world.grid.unstuck(s.player_pos, ui.world.player.half)
	ui.world.player.stop()
	ui.world._camera(0.0, true)
	ui.stack[-1].close()
	ui.toast(Db.t("Sampai di %s") % Db.t(name_), "peta")
