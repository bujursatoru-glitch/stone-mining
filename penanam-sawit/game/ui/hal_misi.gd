class_name HalMisi
extends Halaman
## Semua urusan pemain: misi kebun, cerita bercabang, kasus, dan janji. Dibagi tiga: yang berjalan, yang bisa diambil, dan yang sudah tuntas.

const WARNA := {"utama": Color("b5842a"), "samping": Color("3f7d4a"), "hubungan": Color("b0484f"), "warga": Color("3d6f94"), "acara": Color("7a5aa8"), "harian": Color("6d6249")}

static var bagian := 0


func _init() -> void:
	super()
	judul = Db.t("Misi")
	ikon = "misi"


func isi() -> void:
	var jalan := s.quests.keys().filter(func(q): return s.quests[q].st == "aktif")
	jalan.sort_custom(func(a, b): return a == s.tracked and b != s.tracked)
	var urusan := Lacak.daftar(s)
	var buka := Db.quests.filter(func(q): return Quests.available(s, q))
	var tawar := Cerita.tersedia(s)
	tawar.sort_custom(func(a, b): return Cerita.URUT.find(Cerita.def(a).jenis) < Cerita.URUT.find(Cerita.def(b).jenis))
	var tuntas := Db.quests.filter(func(q): return s.quests.get(q.id, {}).get("st", "") == "selesai")
	var kisah := s.cerita.keys().filter(func(id): return Cerita.usai(s, id) and Cerita.def(id).jenis != "harian")
	var h := Kit.row(5)
	add_child(h)
	for i in 3:
		var n: int = [jalan.size() + urusan.size(), buka.size() + tawar.size(), tuntas.size() + kisah.size()][i]
		var b := Kit.button("%s (%d)" % [[Db.t("Berjalan"), Db.t("Tersedia"), Db.t("Tuntas")][i], n], _pindah.bind(i), "Hijau" if i == bagian else "Krem")
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(b)
	match bagian:
		0: _berjalan(jalan, urusan)
		1: _tersedia(buka, tawar)
		2: _tuntas(tuntas, kisah)


func _pindah(i: int) -> void:
	bagian = i
	ulang()


# ---------------------------------------------------------------- yang berjalan
func _berjalan(jalan: Array, urusan: Array) -> void:
	if jalan.is_empty() and urusan.is_empty():
		add_child(Kit.label(Db.t("Tidak ada misi aktif. Warga dengan tanda tanya punya permintaan."), 12, Kit.SOFT, true))
		add_child(Kit.button(Db.t("Lihat yang tersedia"), _pindah.bind(1), "Emas", "tanya"))
	urusan.sort_custom(func(a, b): return a == s.tracked and b != s.tracked)
	for id in urusan:
		_urusan(id)
	for id in jalan:
		_misi(id)


## Kasus, barang temuan, dan cerita yang sedang berjalan.
func _urusan(id: String) -> void:
	var u := Lacak.isi(s, id)
	var kisah := id.substr(7) if id.begins_with("cerita:") else ""
	var c := Kit.card("kartu_pilih" if id == s.tracked else "kartu")
	add_child(c)
	var v := Kit.col(3)
	c.add_child(v)
	var h := Kit.row()
	v.add_child(h)
	h.add_child(Kit.icon(u.ikon, 0.8))
	h.add_child(Kit.strong(u.judul, 13, Kit.INK, true))
	if kisah != "":
		h.add_child(_cap(Cerita.def(kisah).jenis))
	if kisah != "" and Cerita.def(kisah).has("ringkas"):
		v.add_child(Kit.label(Cerita.def(kisah).ringkas, 11, Kit.SOFT, true))
	for l in u.papan:
		var r := Kit.row(5)
		r.add_child(Kit.icon("cek" if l[1] else "misi", 0.55))
		r.add_child(Kit.label(l[0], 12, Kit.GREEN if l[1] else Kit.INK, true))
		v.add_child(r)
	var f := Kit.flow(5)
	f.alignment = FlowContainer.ALIGNMENT_END
	if id == "latihan":
		f.add_child(Kit.button(Db.t("Lewati latihan"), func(): ui.confirm(Db.t("Lewati latihan? Kamu bisa mengulangnya kapan saja dari halaman Cara bermain."), Db.t("Lewati"), func(): Latihan.lewati(s); ulang()), "Krem", "tutup"))
	if id == "kasus":
		f.add_child(Kit.button(Db.t("Berkas"), func(): ui.window([HalKasus.new()], 0, Vector2(540, 320)), "Krem"))
	if kisah != "" and Cerita.langkah(s, kisah).k == "tugas":
		if Tugas.dari(s, "cerita") == kisah:
			f.add_child(Kit.strong(Db.t("Sedang dikerjakan"), 11, Kit.GREEN))
		else:
			f.add_child(Kit.button(Db.t("Kerjakan"), _kerjakan.bind(kisah), "Emas", "cek", Cerita.belum(s, kisah)))
			if Cerita.belum(s, kisah) != "":
				v.add_child(Kit.label(Cerita.belum(s, kisah), 11, Kit.RED, true))
	if u.tuju != "":
		f.add_child(Kit.button(Db.t("Tandai di peta"), _tandai.bind(u.tuju), "Krem", "peta"))
	if id != s.tracked:
		f.add_child(Kit.button(Db.t("Lacak"), _track.bind(id), "Hijau", "petunjuk"))
	if f.get_child_count() > 0:
		v.add_child(f)
	else:
		f.free()


func _misi(id: String) -> void:
	var d := Db.get_def("quest", id)
	var c := Kit.card("kartu_pilih" if id == s.tracked else "kartu")
	add_child(c)
	var v := Kit.col(2)
	c.add_child(v)
	var h := Kit.row()
	v.add_child(h)
	h.add_child(Kit.icon("seru" if Quests.ready_to_finish(s, id) else "misi", 0.8))
	h.add_child(Kit.strong(d.judul, 13, Kit.INK, true))
	if id != s.tracked:
		h.add_child(Kit.button(Db.t("Lacak"), _track.bind(id), "Hijau", "petunjuk"))
	v.add_child(Kit.label(Db.t("Dari %s. Hadiah: %s") % [Db.get_def("npc", d.pemberi).nama, reward(d.hadiah)], 11, Kit.SOFT, true))
	if Quests.ready_to_finish(s, id):
		v.add_child(Kit.strong(Db.t("Selesai. Temui %s untuk mengambil hadiah.") % Db.get_def("npc", d.pemberi).nama, 12, Kit.GREEN, true))
		return
	for i in d.langkah.size():
		var p := Quests.progress(s, id, i)
		var r := Kit.row(5)
		r.add_child(Kit.icon("cek" if p[0] >= p[1] else "kunci", 0.55))
		r.add_child(Kit.label(d.langkah[i].teks, 12, Kit.INK, true))
		r.add_child(Kit.label("%s/%s" % [Fmt.num(p[0]), Fmt.num(p[1])], 12, Kit.SOFT))
		v.add_child(r)


# ---------------------------------------------------------------- yang bisa diambil
func _tersedia(buka: Array, tawar: Array) -> void:
	for q in buka:
		add_child(Kit.item(Kit.icon("tanya"), q.judul, Db.t("Bicara dengan %s") % Db.get_def("npc", q.pemberi).nama, [Kit.button(Db.t("Tandai"), _tandai.bind("orang:" + q.pemberi), "Krem", "peta")]))
	var lalu := ""
	for id in tawar:
		var d := Cerita.def(id)
		if d.jenis != lalu:
			lalu = d.jenis
			add_child(Kit.head(Cerita.jenis(lalu)))
		var why := _seberang(d.tokoh)
		add_child(Kit.item(Kit.framed(Db.rupa(d.tokoh), "biasa", 34) if Art.has("potret/%s/biasa" % Db.rupa(d.tokoh)) else Kit.icon(d.ikon), d.judul, why if why != "" else Db.t("Bicara dengan %s") % Db.orang(d.tokoh).nama, [Kit.button(Db.t("Tandai"), _tandai.bind("orang:" + d.tokoh), "Krem", "peta", why)]))
	var next := Db.quests.filter(func(q): return q.get("utama", false) and not s.quests.has(q.id) and not Quests.available(s, q))
	if not next.is_empty() and (not next[0].has("setelah") or s.quests.get(next[0].setelah, {}).get("st", "") == "selesai"):
		add_child(Kit.item(Kit.icon("kunci"), next[0].judul, Db.t("Terbuka di level %d") % int(next[0].level), [], "kartu_mati"))
	if buka.is_empty() and tawar.is_empty():
		add_child(Kit.label(Db.t("Belum ada yang baru. Berkenalanlah dengan warga: makin mereka percaya, makin banyak yang mereka ceritakan."), 12, Kit.SOFT, true))


## Orangnya tinggal di seberang sungai dan jembatannya masih putus.
func _seberang(orang: String) -> String:
	return Db.t("%s ada di seberang sungai.") % Db.orang(orang).nama if not s.flags.get("jembatan", false) and Tempat.timur(Tempat.titik(Acara.rumah(orang))) else ""


# ---------------------------------------------------------------- yang sudah tuntas
func _tuntas(tuntas: Array, kisah: Array) -> void:
	var buah := Cerita.buah(s)
	if not buah.is_empty():
		add_child(Kit.head(Db.t("Buah dari ceritamu")))
		for b in buah:
			add_child(Kit.item(Kit.icon(b[0]), b[1], Db.t("Berlaku seterusnya") if b[2] == 0 else Db.t("Sampai hari ke-%d") % b[2], [], "kartu_pilih"))
		add_child(Kit.head(Db.t("Cerita yang tuntas")))
	kisah.sort_custom(func(a, b): return int(s.cerita[a].hari) > int(s.cerita[b].hari))
	for id in kisah:
		var d := Cerita.def(id)
		var l := Cerita.penutup(id, s.cerita[id].akhir)
		add_child(Kit.item(Kit.icon(d.ikon), d.judul, "%s. %s" % [l.get("nama", ""), Db.t("Tuntas hari ke-%d bersama %s.") % [int(s.cerita[id].hari), Db.orang(d.tokoh).nama]], [_cap(d.jenis)]))
	if not tuntas.is_empty():
		add_child(Kit.head(Db.t("Misi kebun")))
		add_child(Kit.label(", ".join(tuntas.map(func(q): return q.judul)), 12, Kit.SOFT, true))
	if kisah.is_empty() and tuntas.is_empty():
		add_child(Kit.label(Db.t("Belum ada yang tuntas."), 12, Kit.SOFT, true))


# ---------------------------------------------------------------- bagian kecil
## Cap kecil jenis misi.
func _cap(k: String) -> Control:
	var l := Kit.strong(Cerita.jenis(k), 10, WARNA[k])
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


static func reward(h: Dictionary) -> String:
	var out := []
	if h.has("uang"): out.append(Fmt.rp(h.uang))
	if h.has("xp"): out.append("%d XP" % int(h.xp))
	for id in h.get("item", {}): out.append("%d %s" % [int(h.item[id]), Db.items[id].nama])
	if h.has("rep"): out.append(Db.t("reputasi +%d") % int(h.rep))
	return ", ".join(out)


func _kerjakan(id: String) -> void:
	Lacak.pasang(s, "cerita:" + id)
	var why := Cerita.kerjakan(sim, id)
	if why != "":
		coba(why, "")
		return
	Sfx.play("misi", 0.7)
	ui.stack[-1].close()


func _tandai(tuju: String) -> void:
	s.penanda = tuju
	Sfx.play("klik")
	puas(Db.t("Ditandai di peta. Ikuti panah biru."), "peta")


func _track(id: String) -> void:
	if Lacak.aktif(s, id):
		Lacak.pasang(s, id)
	else:
		s.tracked = id
	ulang()
