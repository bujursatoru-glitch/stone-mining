class_name HalAgenda
extends Halaman
## Papan kegiatan desa: apa yang akan berlangsung sepuluh hari ke depan, di mana, dan keputusan musyawarah yang sedang berlaku.

const HARI := 10


func _init() -> void:
	super()
	judul = Db.t("Papan kegiatan")
	tab = Db.t("Kegiatan")
	ikon = "kalender"


func isi() -> void:
	add_child(Kit.label(Db.t("Semua boleh datang. Acara di luar ruangan berhenti dulu kalau hujan deras."), 12, Kit.INK, true))
	for e in Acara.berlaku(s):
		add_child(Kit.item(Kit.icon("putusan"), Db.t("Sedang berlaku: %s") % e.nama, e.kabar, [], "kartu_pilih"))
	var hari := 0
	for e in Acara.mendatang(s, HARI):
		if int(e[0]) != hari:
			hari = e[0]
			add_child(Kit.head(nama_hari(s, hari)))
		add_child(baris(self, hari, e[1]))


static func nama_hari(st: GameState, h: int) -> String:
	if h == st.day: return Db.t("Hari ini")
	if h == st.day + 1: return Db.t("Besok")
	return "%s, %d" % [Db.t(["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"][(h - 1) % 7]), (h - 1) % int(Db.bal.waktu.hari_per_bulan) + 1]


## Satu baris acara dengan jam, tempat, dan tombol untuk menandainya di peta. Dipakai juga oleh kalender.
static func baris(h: Halaman, hari: int, a: Dictionary) -> Control:
	var st := h.s
	var at := Acara.pusat(a)
	var tanda := "@%d,%d" % [int(at.x), int(at.y)]
	var kanan := []
	var lewat: bool = hari == st.day and st.hour >= a.jam[1]
	if lewat:
		kanan.append(Kit.label(Db.t("Sudah selesai"), 11, Kit.SOFT))
	elif Tempat.terjangkau(st, at):
		kanan.append(Kit.button(Db.t("Hapus tanda") if st.penanda == tanda else Db.t("Tandai"), func():
			st.penanda = "" if st.penanda == tanda else tanda
			Sfx.play("klik")
			if st.penanda != "":
				h.puas(Db.t("%s ditandai. Ikuti panah biru.") % a.nama, "peta")
			h.ulang(), "Krem", "peta"))
	else:
		kanan.append(Kit.label(Db.t("Di seberang sungai"), 11, Kit.SOFT))
	var kini: bool = hari == st.day and Acara.berlangsung(st, a.id)
	var t := "%s-%s, %s" % [Fmt.clock(a.jam[0]), Fmt.clock(a.jam[1]), Acara.di(a)]
	if a.get("rekaan", false):
		t += ". " + Db.t("Cerita rekaan.")
	if kini:
		t = Db.t("Sedang berlangsung") + ". " + t
	elif hari == st.day and Acara.tertunda(st, a) and not lewat:
		t = Db.t("Menunggu hujan reda") + ". " + t
	return Kit.item(Kit.icon(a.ikon), a.nama, t, kanan, "kartu_pilih" if kini else ("kartu_mati" if lewat else "kartu"))
