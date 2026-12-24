class_name HalKasus
extends Halaman
## Berkas tandan yang hilang: bekas di kebun, keterangan saksi, dan empat orang yang diperiksa polisi. Pemain sendiri yang mencocokkannya.


func _init() -> void:
	super()
	judul = Db.t("Berkas kasus")
	ikon = "dokumen"


func isi() -> void:
	kaki = []
	if not Kasus.aktif(s):
		add_child(Kit.item(Kit.icon("cek"), Db.t("Tidak ada berkas terbuka"), Db.t("Kebunmu aman.")))
		return
	var k := s.kasus
	add_child(Kit.item(Kit.icon("tbs_matang"), Db.t("Kasus nomor %d: %s hilang") % [int(k.no), Fmt.kg(k.kg)], Db.t("%s, hari %d. Nilainya sekitar %s.") % [Db.get_def("petak", k.petak).nama, int(k.hari), Fmt.rp(k.nilai)]))
	if k.tahap == "putusan":
		_putusan(k)
		return
	_bukti(k)
	_saksi(k)
	if k.tahap == "selidik":
		_orang(k)
	elif k.tahap == "hilang":
		add_child(Kit.label(Db.t("Laporkan ke %s supaya polisi bisa memeriksa orangnya.") % Tempat.nama(Kasus.loket(s)), 12, Kit.INK, true))
	else:
		add_child(Kit.item(Kit.icon("jam"), Kasus.pelacak(s).papan[-1][0], ""))


func _bukti(k: Dictionary) -> void:
	add_child(Kit.head(Db.t("Bekas di kebun")))
	for i in 3:
		var ada := int(k.bukti[i]) == 1
		var nama: String = [Db.t("Bekas ban"), Db.t("Jejak kaki"), Db.t("Barang tertinggal")][i]
		add_child(Kit.item(Kit.icon("periksa" if ada else "tanya"), nama, Kasus.bekas(k, i) if ada else (Db.t("Belum diperiksa. Datangi kebunnya.") if Kasus.berbekas(s) else Db.t("Sudah hilang terinjak.")), [], "kartu" if ada else "kartu_mati"))


func _saksi(k: Dictionary) -> void:
	add_child(Kit.head(Db.t("Orang yang terjaga malam itu")))
	if k.tahap == "hilang":
		add_child(Kit.label(Db.t("Namanya diberikan polisi sesudah kamu melapor."), 12, Kit.SOFT, true))
		return
	for x in k.saksi:
		var o := Db.orang(x.id)
		var teks := Db.t("Belum ditanyai. Cari orangnya dan ajak bicara.")
		if x.tanya:
			teks = "\"%s\"" % Kasus.keterangan(s, x) + "\n" + (Db.t("Hanya kata orang.") if int(x.isi) == 2 else Db.t("Melihat sendiri."))
		add_child(Kit.item(Kit.framed(Db.rupa(x.id), "biasa", 32), o.nama, teks, [] if x.tanya or s.penanda == "orang:" + x.id else [Kit.button(Db.t("Tandai"), _tandai.bind(x.id), "Krem", "peta")], "kartu" if x.tanya else "kartu_mati"))


func _tandai(orang: String) -> void:
	s.penanda = "orang:" + orang
	puas(Db.t("%s ditandai. Ikuti panah biru.") % Db.orang(orang).nama, "seru")
	ulang()


## Empat orang yang diperiksa. Kecocokannya tidak dihitungkan: pemain membandingkan sendiri.
func _orang(k: Dictionary) -> void:
	add_child(Kit.head(Db.t("Yang diperiksa polisi")))
	var why := Kasus.cukup(s)
	if why != "":
		add_child(Kit.label(why, 11, Kit.SOFT, true))
	for i in k.orang.size():
		var o: Dictionary = k.orang[i]
		var c := Kit.card("kartu_mati" if o.bebas else "kartu")
		add_child(c)
		var v := Kit.col(3)
		c.add_child(v)
		var h := Kit.row(6)
		v.add_child(h)
		h.add_child(Kit.strong("%s, %s" % [Kasus.nama(o), Db.kasus.orang[int(o.o)].kerja], 13, Kit.INK, true))
		if o.bebas:
			h.add_child(Kit.strong(Db.t("Tidak terlibat"), 12, Kit.GREEN))
		elif why == "":
			h.add_child(Kit.button(Db.t("Ini orangnya"), _tuduh.bind(i), "Emas"))
		v.add_child(Kit.label(Db.t("Memakai %s dan %s. Ciri yang diingat orang: %s.") % [Kasus.sebut(0, o.ciri[0]), Kasus.sebut(1, o.ciri[1]), Kasus.sebut(2, o.ciri[2])], 12, Kit.INK, true))
		v.add_child(Kit.label(Kasus.alibi(o), 12, Kit.SOFT, true))
	kaki.append([Db.t("Biar polisi yang lanjutkan"), _serah, "Krem", "polisi"])


func _tuduh(i: int) -> void:
	ui.confirm(Db.t("Yakin %s orangnya? Tuduhan yang keliru melukai orang yang tidak bersalah.") % Kasus.nama(s.kasus.orang[i]), Db.t("Serahkan ke polisi"), func():
		var r := Kasus.tuduh(sim, i)
		var d := Dialog.new(ui, "ariski", [r.teks])
		d.raut = "senang" if r.benar else "cemas"
		Sfx.play("stempel" if r.benar else "salah", 0.7)
		ulang()
		ui.open(d))


func _serah() -> void:
	ui.confirm(Db.t("Polisi menuntaskan sendiri dalam tiga hari. Uang yang kembali biasanya lebih sedikit."), Db.t("Serahkan"), func():
		Kasus.serahkan(sim)
		ulang())


func _putusan(k: Dictionary) -> void:
	var o: Dictionary = k.orang[int(k.pelaku)]
	add_child(Kit.item(Kit.icon("polisi"), Db.t("%s mengaku") % Kasus.nama(o), Db.t("Tandannya sudah terjual. Menurutmu, bagaimana sebaiknya diselesaikan?"), [], "kartu_pilih"))
	for c in ["hukum", "damai"]:
		var a: Dictionary = Db.kasus.akhir[c]
		add_child(Kit.item(Kit.icon("polisi" if c == "hukum" else "jabat"), a.nama, a.teks + " " + Db.t("Ganti rugi sekitar %s.") % Fmt.rp(int(snappedf(float(k.nilai) * float(a.ganti), 1000.0))), [Kit.button(Db.t("Pilih"), _putus.bind(c), "Emas")]))


func _putus(c: String) -> void:
	var h := Kasus.putus(sim, c)
	Sfx.play("misi")
	ui.stack[-1].close()
	ui.window([HalHasil.new(h)], 0, Vector2(420, 200))
