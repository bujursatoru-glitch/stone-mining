class_name HalMisi
extends Halaman


func _init() -> void:
	super()
	judul = Db.t("Misi")
	ikon = "misi"


func isi() -> void:
	var act := s.quests.keys().filter(func(q): return s.quests[q].st == "aktif")
	act.sort_custom(func(a, b): return a == s.tracked and b != s.tracked)
	for id in Lacak.daftar(s):
		_urusan(id)
	if act.is_empty() and Lacak.daftar(s).is_empty():
		add_child(Kit.label(Db.t("Tidak ada misi aktif. Warga dengan tanda tanya punya permintaan."), 12, Kit.SOFT, true))
	for id in act:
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
			h.add_child(Kit.button(Db.t("Lacak"), _track.bind(id), "Krem"))
		v.add_child(Kit.label(Db.t("Dari %s. Hadiah: %s") % [Db.get_def("npc", d.pemberi).nama, reward(d.hadiah)], 11, Kit.SOFT, true))
		if Quests.ready_to_finish(s, id):
			v.add_child(Kit.strong(Db.t("Selesai. Temui %s untuk mengambil hadiah.") % Db.get_def("npc", d.pemberi).nama, 12, Kit.GREEN, true))
		else:
			for i in d.langkah.size():
				var p := Quests.progress(s, id, i)
				var r := Kit.row(5)
				r.add_child(Kit.icon("cek" if p[0] >= p[1] else "kunci", 0.55))
				r.add_child(Kit.label(d.langkah[i].teks, 12, Kit.INK, true))
				r.add_child(Kit.label("%s/%s" % [Fmt.num(p[0]), Fmt.num(p[1])], 12, Kit.SOFT))
				v.add_child(r)
	var open := Db.quests.filter(func(q): return Quests.available(s, q))
	if not open.is_empty():
		add_child(Kit.head(Db.t("Menunggu diambil")))
		for q in open:
			add_child(Kit.item(Kit.icon("tanya"), q.judul, Db.t("Bicara dengan %s") % Db.get_def("npc", q.pemberi).nama))
	var next := Db.quests.filter(func(q): return q.get("utama", false) and not s.quests.has(q.id) and not Quests.available(s, q))
	if not next.is_empty() and (not next[0].has("setelah") or s.quests.get(next[0].setelah, {}).get("st", "") == "selesai"):
		add_child(Kit.item(Kit.icon("kunci"), next[0].judul, Db.t("Terbuka di level %d") % int(next[0].level), [], "kartu_mati"))
	var done := Db.quests.filter(func(q): return s.quests.get(q.id, {}).get("st", "") == "selesai")
	if not done.is_empty():
		add_child(Kit.head(Db.t("Selesai (%d)") % done.size()))
		add_child(Kit.label(", ".join(done.map(func(q): return q.judul)), 12, Kit.SOFT, true))


## Kasus, barang temuan, dan cerita yang sedang berjalan.
func _urusan(id: String) -> void:
	var u := Lacak.isi(s, id)
	var c := Kit.card("kartu_pilih" if id == s.tracked else "kartu")
	add_child(c)
	var v := Kit.col(2)
	c.add_child(v)
	var h := Kit.row()
	v.add_child(h)
	h.add_child(Kit.icon(u.ikon, 0.8))
	h.add_child(Kit.strong(u.judul, 13, Kit.INK, true))
	if id == "kasus":
		h.add_child(Kit.button(Db.t("Berkas"), func(): ui.window([HalKasus.new()], 0, Vector2(540, 320)), "Krem"))
	if id != s.tracked:
		h.add_child(Kit.button(Db.t("Lacak"), _track.bind(id), "Krem"))
	for l in u.papan:
		var r := Kit.row(5)
		r.add_child(Kit.icon("cek" if l[1] else "misi", 0.55))
		r.add_child(Kit.label(l[0], 12, Kit.GREEN if l[1] else Kit.INK, true))
		v.add_child(r)


static func reward(h: Dictionary) -> String:
	var out := []
	if h.has("uang"): out.append(Fmt.rp(h.uang))
	if h.has("xp"): out.append("%d XP" % int(h.xp))
	for id in h.get("item", {}): out.append("%d %s" % [int(h.item[id]), Db.items[id].nama])
	if h.has("rep"): out.append(Db.t("reputasi +%d") % int(h.rep))
	return ", ".join(out)


func _track(id: String) -> void:
	if Lacak.aktif(s, id):
		Lacak.pasang(s, id)
	else:
		s.tracked = id
	ulang()
