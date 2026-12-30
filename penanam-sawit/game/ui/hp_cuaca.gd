class_name HpCuaca
extends Halaman
## Cuaca: keadaan sekarang, besok, kecenderungan bulan ini, peringatan, dan akibatnya untuk kebun.

const SARAN := {"cerah": "Hari baik untuk memupuk dan panen.", "hujan": "Tidak perlu menyiram. Jalan tanah mulai licin.", "deras": "Jangan memupuk, pupuknya hanyut. Kendaraan berjalan lebih pelan.", "petir": "Tunda pekerjaan di kebun terbuka sampai badai lewat.", "mendung": "Angkat jemuran dan selesaikan pemupukan sebelum rintik pertama.", "kabut": "Nyalakan lampu kendaraan. Daun lembap, jamur mudah muncul.", "kemarau": "Siram pohon muda pagi atau sore. Banyak minum.", "angin": "Jauhi pohon tua. Jangan menyalakan api sekecil apa pun."}

var hp: Ponsel


func _init() -> void:
	super()
	judul = Db.t("Cuaca")
	ikon = "w_cerah"


func isi() -> void:
	var j: Dictionary = Db.weather.jenis
	var c := Kit.card("kartu_pilih", 8)
	add_child(c)
	var h := Kit.row(10)
	c.add_child(h)
	h.add_child(Kit.icon(WeatherLogic.ikon(s), 2.0))
	var v := Kit.col(0)
	h.add_child(v)
	v.add_child(Kit.title("%d°C" % Hp.suhu(s), 24))
	v.add_child(Kit.strong(j[s.weather].nama, 13))
	v.add_child(Kit.label(Db.t(SARAN[s.weather]), 11, Kit.SOFT, true))
	if WeatherLogic.nanti(s) > 0.0:
		add_child(Kit.item(Kit.icon(j[s.langit.jenis].ikon), Db.t("%s sekitar pukul %s") % [j[s.langit.jenis].nama, Fmt.clock(WeatherLogic.nanti(s))], Db.t(SARAN[s.langit.jenis])))
	for p in Hp.peringatan(s):
		add_child(Kit.item(Kit.icon(p[0]), p[1], p[2], [], "kartu_pilih"))
	add_child(Kit.head(Db.t("Besok")))
	add_child(Kit.item(Kit.icon(j[s.weather_next].ikon), j[s.weather_next].nama, Db.t(SARAN[s.weather_next])))
	add_child(Kit.head(Db.t("Kecenderungan bulan ini")))
	var w: Dictionary = Musim.EKSTREM[s.ekstrem.id].cuaca if not s.ekstrem.is_empty() else Db.weather.peluang[s.month()]
	var total := 0.0
	for k in w: total += float(w[k])
	var urut := w.keys()
	urut.sort_custom(func(a, b): return float(w[a]) > float(w[b]))
	for k in urut:
		var r := Kit.row(6)
		r.add_child(Kit.icon(j[k].ikon, 0.7))
		var n := Kit.label(j[k].nama, 12)
		n.size_flags_horizontal = SIZE_EXPAND_FILL
		r.add_child(n)
		r.add_child(Kit.bar(float(w[k]), total, "biru", 80, 9))
		var q := Kit.strong("%d%%" % int(roundf(float(w[k]) / total * 100.0)), 11)
		q.custom_minimum_size.x = 32
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(q)
		add_child(r)
	add_child(Kit.head(Db.t("Keadaan lahan")))
	add_child(Kit.pair(Db.t("Tanah basah"), "%d%%" % int(s.basah * 100.0)))
	add_child(Kit.pair(Db.t("Kekeringan lahan"), "%d%%" % int(s.gersang * 100.0)))
	add_child(Kit.pair(Db.t("Sungai Sotek"), Musim.sungai_nama(s)))
	add_child(Kit.pair(Db.t("Bahaya kebakaran"), Musim.bahaya_nama(Musim.bahaya_api(s))))
