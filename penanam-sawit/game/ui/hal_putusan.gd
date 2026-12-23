class_name HalPutusan
extends Halaman
## Persoalan yang menunggu keputusan. Cerita fiksi dan fakta umum selalu dipisahkan dalam kotak yang berbeda.

var pick := ""
var done := {}                     ## hasil pilihan terakhir: {pesan, hasil, fakta}


func _init(id := "") -> void:
	super()
	pick = id
	judul = Db.t("Keputusan")
	ikon = "putusan"


func isi() -> void:
	if not done.is_empty():
		_result()
		return
	if s.putusan.is_empty():
		add_child(Kit.label(Db.t("Tidak ada persoalan yang menunggu. Nikmati harimu."), 13, Kit.SOFT, true))
		return
	if not s.putusan.any(func(x): return x.id == pick):
		pick = s.putusan[0].id
	if s.putusan.size() > 1:
		var f := Kit.flow(4)
		add_child(f)
		for x in s.putusan:
			f.add_child(Kit.button(Db.get_def("putusan", x.id).judul, func(): pick = x.id; ulang(), "Emas" if x.id == pick else "Krem"))
	var d := Db.get_def("putusan", pick)
	var left := int(s.putusan.filter(func(x): return x.id == pick)[0].sisa)
	var h := Kit.row(10)
	add_child(h)
	var who := Db.get_def("npc", d.dari)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 1)
	h.add_child(pv)
	if Art.has("potret/%s/biasa" % d.dari):
		pv.add_child(Kit.framed(d.dari, "cemas", 72))
	var nm := Kit.strong(who.get("nama", ""), 10, Kit.SOFT)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(nm)
	var v := Kit.col(3)
	h.add_child(v)
	v.add_child(Kit.title(d.judul, 17, Kit.GREEN))
	v.add_child(Kit.label(d.teks, 12, Kit.INK, true))
	v.add_child(Kit.strong(Db.t("Harus diputuskan hari ini") if left <= 0 else Db.t("Bisa ditunda %d hari lagi. Membiarkannya juga ada akibatnya.") % left, 11, Kit.RED if left <= 0 else Kit.GOLD, true))
	for i in d.pilihan.size():
		add_child(_option(d.pilihan[i], i))
	if d.get("fakta", "") != "":
		add_child(fakta(d.fakta))


func _option(p: Dictionary, i: int) -> Control:
	var why := Putusan.block(s, p)
	var c := Kit.card("kartu" if why == "" else "kartu_mati", 6)
	var h := Kit.row(8)
	c.add_child(h)
	var v := Kit.col(2)
	h.add_child(v)
	v.add_child(Kit.strong(p.teks, 12, Kit.INK, true))
	var f := Kit.flow(8)
	var tags := []
	if int(p.get("biaya", 0)) > 0: tags.append(["koin", Fmt.rp(p.biaya)])
	if p.has("energi"): tags.append(["energi", Db.t("%d energi") % int(p.energi)])
	if p.has("jam"): tags.append(["w_cerah", Db.t("%s jam") % Fmt.num(p.jam)])
	for b in p.get("barang", {}): tags.append([b, "%d %s" % [int(p.barang[b]), Db.items[b].nama]])
	for t in tags:
		var r := Kit.row(3)
		r.add_child(Kit.icon(t[0] if Art.has("ikon_k/" + t[0]) else "tas", 0.7))
		r.add_child(Kit.label(t[1], 11, Kit.SOFT))
		f.add_child(r)
	if not tags.is_empty(): v.add_child(f)
	if why != "": v.add_child(Kit.label(why, 11, Kit.RED, true))
	h.add_child(Kit.button(Db.t("Pilih"), _choose.bind(i), "Emas", "", why))
	return c


## Kotak keterangan umum, sengaja berbeda warna dan berjudul supaya tidak tercampur dengan cerita.
static func fakta(teks: String) -> Control:
	var c := Kit.card("gelap", 8)
	var h := Kit.row(8)
	c.add_child(h)
	h.add_child(Kit.icon("dokumen"))
	var v := Kit.col(0)
	h.add_child(v)
	v.add_child(Kit.strong(Db.t("Fakta di dunia nyata"), 11, Color("ffd76a")))
	v.add_child(Kit.label(teks, 11, Kit.CREAM, true))
	v.add_child(Kit.label(Db.t("Tokoh dan peristiwa di atas hanya cerita permainan."), 10, Kit.MIST, true))
	return c


func _choose(i: int) -> void:
	var r := sim.decide(pick, i)
	if not r.ok:
		coba(r.pesan, "")
		return
	Sfx.play("stempel")
	done = {"pesan": r.pesan, "hasil": r.hasil, "id": pick, "i": i}
	ui.world.refresh_everything()
	ulang()


func _result() -> void:
	var d := Db.get_def("putusan", done.id)
	add_child(Kit.title(d.judul, 17, Kit.GREEN))
	add_child(Kit.strong(d.pilihan[done.i].teks, 12, Kit.SOFT, true))
	add_child(Kit.label(done.pesan, 13, Kit.INK, true))
	var f := Kit.flow(5)
	add_child(f)
	for e in done.hasil:
		var c := Kit.card("kartu", 5)
		c.size_flags_horizontal = SIZE_SHRINK_BEGIN
		var h := Kit.row(4)
		c.add_child(h)
		h.add_child(Kit.icon(e[0] if Art.has("ikon_k/" + e[0]) else "tas", 0.7))
		h.add_child(Kit.strong(e[1], 12, Kit.GREEN if e[2] else Kit.RED))
		f.add_child(c)
	if d.pilihan[done.i].has("tunda"):
		add_child(Kit.label(Db.t("Kelanjutannya akan terdengar beberapa hari lagi."), 11, Kit.SOFT, true))
	if d.get("fakta", "") != "":
		add_child(fakta(d.fakta))
	var more := not s.putusan.is_empty()
	var b := Kit.button(Db.t("Persoalan berikutnya") if more else Db.t("Mengerti"), func():
		done = {}
		if more: ulang()
		else: ui.stack[-1].close(), "Emas", "cek")
	b.size_flags_horizontal = SIZE_SHRINK_END
	add_child(b)
