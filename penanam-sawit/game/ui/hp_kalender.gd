class_name HpKalender
extends HalKalender
## Kalender di ponsel: janji, tagihan, dan perkiraan panen di atas kalender desa.

var hp: Ponsel


func isi() -> void:
	var l := Hp.agenda(s)
	for t in Kredit.jadwal(s):
		l.append([int(t[2]), 23.0, "%s, %s" % [t[0], Fmt.rp(int(t[1]))], "pinjam"])
	l.sort_custom(func(a, b): return a[0] * 24.0 + a[1] < b[0] * 24.0 + b[1])
	if not l.is_empty():
		add_child(Kit.head(Db.t("Jadwalmu")))
		for e in l:
			add_child(Kit.item(Kit.icon(e[3]), e[2], HalAgenda.nama_hari(s, e[0]) + ("" if e[1] >= 21.0 else ", " + Fmt.clock(e[1])) if e[0] >= s.day else Db.t("Terlambat %d hari.") % (s.day - e[0]), [], "kartu_pilih" if e[0] <= s.day else "kartu"))
	add_child(Kit.head(Db.t("Jadwal panen")))
	var p := Hp.panen(s)
	if p.is_empty():
		add_child(Kit.label(Db.t("Belum ada pohon yang berbuah. Rawat bibitmu sampai menjadi tanaman produktif."), 12, Kit.SOFT, true))
	for e in p.slice(0, 5):
		add_child(Kit.pair(Db.t("Siap sekarang") if e[0] == s.day else HalAgenda.nama_hari(s, e[0]), Db.t("%d pohon") % e[1], Kit.GREEN if e[0] == s.day else Kit.INK))
	super()
