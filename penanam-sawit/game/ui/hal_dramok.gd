class_name HalDramok
extends Halaman
## Koleksi adegan yang pernah ditonton langsung di dunia: duo Reza dan Ladesh, drama antarwarga, dan Semesta Meme. Yang belum pernah
## terlihat hanya berupa petunjuk kapan dan di mana ia bisa muncul.

const DI := {"halaman": "halaman mereka", "kafe": "Kopi Senja", "warung": "warung", "jalan": "jalan desa", "rumah": "dekat rumah mereka"}
const DI_WARGA := {"jalan": "jalan desa", "warung": "warung", "kafe": "kafe", "kebun": "kebun", "rumah": "rumah warga", "pasar": "pasar", "umum": "tempat ramai"}
const DI_MEME := {"padang": "padang rumput utara Toko Sari", "kafe_meme": "samping Kopi Senja", "pasar_meme": "depan pasar", "lapangan_meme": "lapangan desa", "warung_meme": "depan warung", "jodoh": "rumput dekat gapura desa", "sumur": "sumur desa", "duo_halaman": "halaman rumah Reza dan Ladesh", "kebun": "kebunmu", "lapak": "lapak pasar"}
const BAGIAN := [["duo", "Reza & Ladesh", "tawa"], ["warga", "Warga kampung", "teman"], ["meme", "Semesta Meme", "bintang"]]

var bagian := "duo"


func _init(mulai := "duo") -> void:
	super()
	bagian = mulai
	judul = Db.t("Dramok & Meme")
	tab = Db.t("Dramok")
	ikon = "tawa"


func isi() -> void:
	var b := Kit.flow(4)
	add_child(b)
	for e in BAGIAN:
		b.add_child(Kit.button(Db.t(e[1]), _ganti.bind(e[0]), "Emas" if bagian == e[0] else "Krem", e[2]))
	match bagian:
		"duo": _duo()
		"warga": _warga()
		"meme": _meme()


func _ganti(k: String) -> void:
	bagian = k
	ulang()


## Satu baris koleksi: judul dan berapa kali ditonton, atau "???" dan petunjuknya.
func _baris(f: Node, judul_: String, n: int, petunjuk_: String) -> void:
	f.add_child(Kit.pair(judul_ if n > 0 else "???", Db.t("%d kali") % n if n > 0 else petunjuk_, Kit.INK if n > 0 else Kit.SOFT))


# ---------------------------------------------------------------- Reza dan Ladesh
func _duo() -> void:
	var p := Dramok.siap(s)
	var semua: Array = Db.dramok.adegan
	var h := Kit.row(8)
	h.add_child(Kit.framed("auditore", "senang", 48))
	h.add_child(Kit.framed("ladesh", "senang", 48))
	var v := Kit.col(3)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_child(Kit.strong(Db.t("Ditonton %d dari %d adegan") % [Dramok.ditonton(s), semua.size()], 13, Kit.INK, true))
	v.add_child(Kit.label({"akur": Db.t("Hari ini mereka akur. Mencurigakan."), "biasa": Db.t("Hari ini mereka seperti biasa: ribut, tapi sayang."), "ngambek": Db.t("Mereka sedang saling mendiamkan. Coba datangi, lalu lerai atau hibur.")}[Dramok.suasana(s)], 12, Kit.SOFT, true))
	v.add_child(Kit.label(Db.t("Skor debat: Reza %d, Ladesh %d") % [p.skor.r, p.skor.l], 12, Kit.SOFT))
	h.add_child(v)
	add_child(h)
	for g in [["gimmick", Db.t("Dramok")], ["harian", Db.t("Keseharian")], ["rahasia", Db.t("Rahasia dan langka")]]:
		add_child(Kit.head(g[1]))
		var f := Kit.col(3)
		for d in semua:
			if d.jenis == g[0]: _baris(f, d.judul, int(p.lihat.get(d.id, 0)), petunjuk(d))
		add_child(f)


## Petunjuk singkat untuk adegan yang belum pernah terlihat.
static func petunjuk(d: Dictionary) -> String:
	var di: Array = d.get("di", [])
	var t := Db.t(DI[di[0]]) if di.size() == 1 else Db.t("di mana saja")
	var y: Dictionary = d.get("syarat", {})
	if y.has("jam"): t += ", " + "%s-%s" % [Fmt.clock(y.jam[0]), Fmt.clock(y.jam[1])]
	if d.has("sendiri"): t = Db.t("saat ia sendirian")
	elif y.has("saksi"): t += Db.t(", ramai orang")
	return t


# ---------------------------------------------------------------- warga kampung
func _warga() -> void:
	var p := DramaWarga.siap(s)
	add_child(Kit.strong(Db.t("Ditonton %d dari %d adegan") % [DramaWarga.ditonton(s), Db.kampung.adegan.size()], 13, Kit.INK, true))
	add_child(Kit.label(Db.t("Drama antarwarga terjadi sendiri di dekatmu. Siapa yang bermain bergantung pada watak dan hubungan mereka hari itu."), 12, Kit.SOFT, true))
	var ribut := []
	for k: String in s.relasi:
		var a := k.get_slice("|", 0)
		var b := k.get_slice("|", 1)
		if not Db.orang(a).is_empty() and not Db.orang(b).is_empty() and not Sosial.selisih(s, a, b).is_empty(): ribut.append([a, b, s.relasi[k].get("s", "")])
	if not ribut.is_empty():
		add_child(Kit.head(Db.t("Sedang berselisih")))
		var f := Kit.col(3)
		for e in ribut.slice(0, 6):
			f.add_child(Kit.pair("%s, %s" % [Db.orang(e[0]).nama, Db.orang(e[1]).nama], Db.kampung.soal.get(e[2], e[2]), Kit.RED))
		add_child(f)
		add_child(Kit.label(Db.t("Mereka berbaikan sendiri, atau lebih cepat kalau kamu melerai saat bertemu mereka."), 11, Kit.SOFT, true))
	for j in Db.kampung.jenis:
		add_child(Kit.head(Db.kampung.jenis[j]))
		var f := Kit.col(3)
		for d in Db.kampung.adegan:
			if d.jenis == j: _baris(f, d.judul, int(p.lihat.get(d.id, 0)), petunjuk_warga(d))
		add_child(f)


static func petunjuk_warga(d: Dictionary) -> String:
	var t := ", ".join(d.lokasi.slice(0, 2).map(func(x): return Db.t(DI_WARGA[x])))
	if d.kondisi.has("jam"): t += ", %s-%s" % [Fmt.clock(d.kondisi.jam[0]), Fmt.clock(d.kondisi.jam[1])]
	return t


# ---------------------------------------------------------------- Semesta Meme
func _meme() -> void:
	var p := MemeLogic.siap(s)
	add_child(Kit.strong(Db.t("Bertemu %d dari %d, ditonton %d dari %d adegan") % [p.temu.size(), MemeLogic.kelompok().size(), p.lihat.size(), Db.meme.adegan.size()], 13, Kit.INK, true))
	for k in MemeLogic.kelompok():
		var kenal: bool = p.temu.has(k.id)
		var di := MemeLogic.di(s, k.id)
		var kabar := Db.t("Sekarang di %s.") % Db.t(DI_MEME[di]) if di != "" else Db.t("Sekarang sedang tidak keluar.")
		var gambar := Kit.picture("%s/%s/d/0" % [k.muka, "gaya" if Art.has(k.muka + "/gaya/d/0") else "diam"], 0.8)
		gambar.custom_minimum_size.x = 40
		if not kenal: gambar.modulate = Color(0.1, 0.09, 0.08, 0.8)
		add_child(Kit.item(gambar, k.nama if kenal else "???", (k.teks + " " if kenal else Db.t("Ada yang aneh di sekitar sana.") + " ") + kabar, [], "kartu" if kenal else "kartu_mati"))
		if not kenal: continue
		var f := Kit.col(3)
		for d in MemeLogic.adegan_milik(k.id):
			_baris(f, d.judul, int(p.lihat.get(d.id, 0)), petunjuk_meme(d))
		add_child(f)
		if k.id == "kera":
			var r := Kit.row(5)
			r.add_child(Kit.icon("hati", 0.7))
			r.add_child(Kit.bar(float(p.sayang), 100.0, "merah", 90, 9))
			r.add_child(Kit.label({"": Db.t("Si Perca ada di pelukannya."), "hilang": Db.t("Si Perca hilang! Coba cari di sekitar desa."), "bawa": Db.t("Si Perca ada di tanganmu. Kembalikan ke Cimol.")}[MemeLogic.keadaan_boneka(s)], 11, Kit.SOFT, true))
			add_child(r)


static func petunjuk_meme(d: Dictionary) -> String:
	if d.has("episode"): return Db.t("episode %d") % int(d.episode)
	if d.get("pancing", false): return Db.t("dekati dan ajak")
	return Db.t("tunggu di dekatnya")
