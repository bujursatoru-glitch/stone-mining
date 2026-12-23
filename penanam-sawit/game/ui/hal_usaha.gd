class_name HalUsaha
extends Halaman
## Perusahaan: jenjang karier, reputasi, keuangan bulan ini, bangunan, dan kontrak.

var only := ""                    ## id bangunan bila dibuka dari lahannya
var bangunan_saja := false         ## di bengkel Andi hanya daftar bangunannya yang perlu
var induk: Halaman                ## halaman lain yang meminjam satu kartu dari sini


func _init(id := "") -> void:
	super()
	only = id
	judul = Db.t("Perusahaan") if id == "" else Db.get_def("fac", id).nama
	ikon = "usaha"


var _why := ""                    ## unsur reputasi yang rinciannya sedang dibuka


func isi() -> void:
	if bangunan_saja:
		judul = Db.t("Bangunan")
		for f in Db.facilities:
			add_child(kartu(f.id))
		return
	if only != "":
		add_child(kartu(only))
		if s.has_fac(only):
			add_child(Kit.label(_status(only), 12, Kit.SOFT, true))
		return
	add_child(Kit.title(s.farm_name, 18, Kit.GREEN))
	var sum := Kit.flow(12)
	add_child(sum)
	for e in [["bintang", Db.t("Reputasi %d") % int(s.reputation)], ["daun", Db.t("Lestari %d") % int(s.lestari)], ["kebun", Db.t("%d lahan, %d pohon") % [s.parcels.size(), s.palms.size()]], ["pekerja", Db.t("%d pekerja") % s.workers.size()]]:
		var r := Kit.row(3)
		r.add_child(Kit.icon(e[0], 0.7))
		r.add_child(Kit.strong(e[1]))
		sum.add_child(r)
	_career()
	_rep()
	_money()
	_contract()
	add_child(Kit.head(Db.t("Bangunan")))
	for f in Db.facilities:
		add_child(kartu(f.id))


func _career() -> void:
	add_child(Kit.head(Db.t("Perjalanan karier")))
	var c := Kit.card("kartu_pilih", 8)
	add_child(c)
	var v := Kit.col(4)
	c.add_child(v)
	var h := Kit.row(8)
	v.add_child(h)
	h.add_child(Kit.icon("karier", 1.0 if Kit.sempit else 2.0))
	var w := Kit.col(1)
	h.add_child(w)
	var now := Karier.now(s)
	w.add_child(Kit.title(now.nama, 14 if Kit.sempit else 17, Kit.GREEN))
	w.add_child(Kit.label(now.teks, 11, Kit.SOFT, true))
	var dots := Kit.row(3)
	w.add_child(dots)
	for i in Db.career.size():
		var d := ColorRect.new()
		d.custom_minimum_size = Vector2(16, 6)
		d.color = Color("3a8064") if i < s.karier else (Color("dcab45") if i == s.karier else Color("c7b286"))
		d.mouse_filter = MOUSE_FILTER_PASS
		d.tooltip_text = Db.career[i].nama
		dots.add_child(d)
	var nx := Karier.next(s)
	if nx.is_empty():
		v.add_child(Kit.label(Db.t("Kamu sudah di jenjang tertinggi."), 12, Kit.INK, true))
		return
	v.add_child(Kit.strong(Db.t("Berikutnya: %s") % nx.nama, 12, Kit.INK, true))
	for e in Karier.progress(s):
		var r := Kit.row(6)
		r.add_child(Kit.icon("cek" if e[1] >= e[2] else "misi", 0.7))
		r.add_child(Kit.label(e[0], 11, Kit.SOFT if e[1] >= e[2] else Kit.INK, true))
		r.add_child(Kit.bar(e[1], e[2], "hijau" if e[1] >= e[2] else "kuning", 40 if Kit.sempit else 70, 8))
		r.add_child(Kit.label("%s/%s" % [Fmt.num(e[1]), Fmt.num(e[2])], 10, Kit.SOFT))
		v.add_child(r)
	var n := Karier.unlock_names(nx)
	if not n.is_empty():
		v.add_child(Kit.label(Db.t("Membuka: %s.") % ", ".join(n), 11, Kit.SOFT, true))


## Reputasi terdiri dari lima unsur. Ketuk satu unsur untuk melihat asal nilainya.
func _rep() -> void:
	add_child(Kit.head(Db.t("Reputasi usaha")))
	for k in Reputasi.UNSUR:
		var v: float = s.rep.get(k, 30.0)
		var goal := Reputasi.target(s, k)
		var right := [Kit.bar(v, 100, Kit.bar_color(v), 40 if Kit.sempit else 84), Kit.strong("%d" % int(round(v)), 12)]
		if not Kit.sempit: right.append(Kit.icon("naik" if goal > v + 1.5 else ("turun" if goal < v - 1.5 else "cek"), 0.7))
		right.append(Kit.button(Db.t("Rincian"), func(): _why = "" if _why == k else k; ulang(), "Krem"))
		add_child(Kit.item(Kit.icon(Reputasi.ikon(k)), Reputasi.nama(k), "", right, "kartu_pilih" if _why == k else "kartu"))
		if _why == k:
			var c := Kit.card("kartu", 7)
			add_child(c)
			var w := Kit.col(1)
			c.add_child(w)
			for e in Reputasi.alasan(s, k):
				w.add_child(Kit.pair(e[0], Fmt.sign(snappedf(e[1], 0.1)), Kit.GREEN if e[1] > 0 else Kit.RED))
			w.add_child(Kit.pair(Db.t("Menuju nilai"), "%d" % int(round(goal)), Kit.INK, true))
			w.add_child(Kit.label(Db.t("Nilai bergerak pelan menuju angka ini setiap hari."), 10, Kit.SOFT, true))


## Siapkan tanpa menyusun isi, supaya halaman lain bisa meminjam `kartu()`.
func pasang_diam(u: Antarmuka) -> void:
	ui = u
	sim = Game.sim
	s = sim.s


func ulang() -> void:
	if induk != null:
		induk.ulang()
	else:
		super()


func _money() -> void:
	add_child(Kit.head(Db.t("Buku kas bulan %s") % Db.weather.bulan[s.month()]))
	if s.ledger_month.is_empty():
		add_child(Kit.label(Db.t("Belum ada catatan bulan ini."), 12, Kit.SOFT))
		return
	var keys: Array = s.ledger_month.keys()
	keys.sort_custom(func(a, b): return s.ledger_month[a] > s.ledger_month[b])
	var total := 0
	var c := Kit.card()
	add_child(c)
	var v := Kit.col(1)
	c.add_child(v)
	for k in keys:
		var n := int(s.ledger_month[k])
		total += n
		var h := Kit.row()
		h.add_child(Kit.label(Db.t(k), 12, Kit.INK, true))
		h.add_child(Kit.label(("+" if n > 0 else "") + Fmt.rp(n), 12, Kit.GREEN if n > 0 else Kit.RED))
		v.add_child(h)
	var t := Kit.row()
	t.add_child(Kit.strong(Db.t("Untung bulan ini") if total >= 0 else Db.t("Rugi bulan ini"), 13, Kit.INK, true))
	t.add_child(Kit.strong(Fmt.rp(total), 13, Kit.GREEN if total >= 0 else Kit.RED))
	v.add_child(t)


func _contract() -> void:
	if not s.contract.is_empty():
		var done: float = s.contract.kg - s.contract.sisa
		add_child(Kit.item(Kit.icon("dokumen"), Db.t("Kontrak pabrik: %s dari %s") % [Fmt.kg(done), Fmt.kg(s.contract.kg)], Db.t("Tenggat hari ke-%d, sekarang hari ke-%d. Kirim ke Pabrik Borneo Lestari.") % [int(s.contract.tenggat), s.day], [Kit.bar(done, s.contract.kg, "kuning", 70)]))


func kartu(id: String) -> Control:
	var f := Db.get_def("fac", id)
	var own: bool = s.has_fac(id) or id == "rumah"
	var why := Business.fac_block(s, id)
	var top := why == Db.t("Sudah maksimal")
	var right := []
	if id != "rumah" and s.has_fac(id) and s.fac(id).kondisi < 99.5:
		right.append(Kit.button(Db.t("Rawat %s") % Fmt.rp_short(Business.repair_cost(s, id)), _fix.bind(id), "Krem"))
	if not top:
		right.append(Kit.button((Db.t("Naikkan ") if own else Db.t("Bangun ")) + Fmt.rp_short(Business.fac_price(s, id)), _build.bind(id), "Emas", "", why))
	var sub: String = f.teks
	if own and id != "rumah":
		sub = Db.t("Tingkat %d, kondisi %d%%%s. %s") % [int(s.fac(id).lv) + 1, int(s.fac(id).kondisi), Db.t(", MOGOK") if s.fac(id).mogok else "", f.teks]
	elif id == "rumah":
		sub = Db.t("Energi maksimum %d. %s") % [int(s.max_energy()), f.teks]
	if int(f.operasi) > 0:
		sub += Db.t(" Biaya %s per hari.") % Fmt.rp(f.operasi)
	if why != "" and not top:
		sub += "\n" + why
	return Kit.item(Kit.icon("rumah" if id == "rumah" else "usaha"), f.nama, sub, right, "kartu" if own or why == "" else "kartu_mati")


func _status(id: String) -> String:
	match id:
		"gudang": return Db.t("Isi %s dari %s.") % [Fmt.kg(s.store.total_kg()), Fmt.kg(s.store_capacity())]
		"pabrik_mini": return Db.t("Setiap malam pabrik mengolah tandan normal di gudang sampai batas kapasitas. Dari 100 kg tandan keluar 22 kg CPO dan 5 kg inti sawit. Angka ini penyederhanaan untuk permainan.")
	return ""


func _build(id: String) -> void:
	var ok := sim.build(id)
	coba("" if ok else Business.fac_block(s, id), Db.t("%s selesai dibangun") % Db.get_def("fac", id).nama, "usaha", "bangun")
	if ok:
		ui.world.refresh_lots()


func _fix(id: String) -> void:
	coba("" if Business.repair(s, id) else Db.t("Uang belum cukup"), Db.t("%s kembali prima") % Db.get_def("fac", id).nama, "usaha", "bangun")
