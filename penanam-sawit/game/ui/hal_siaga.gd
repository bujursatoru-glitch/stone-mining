class_name HalSiaga
extends HalTempat
## Kantor polisi, pos pemadam, dan pos ronda: melapor, menitipkan barang temuan, ikut ronda, berlatih memadamkan api, dan melihat keadaan desa.


func _layanan(_d: Dictionary) -> void:
	if id == "damkar":
		_api()
		_kesiapan()
		_kebun()
	else:
		_kasus()
		_titip()
		_aman()
		if id == "pos_ronda":
			_ronda()
	_berlangsung()
	_riwayat()


## Kemajuan dengan nama di kiri dan keterangan di kanan.
func _batang(nama: String, v: float, warna: String, teks: String) -> void:
	var h := Kit.row(7)
	h.add_child(Kit.strong(nama, 12, Kit.INK))
	var b := Kit.bar(v, 100.0, warna, 110, 10)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(b)
	h.add_child(Kit.strong(teks, 12, Kit.SOFT))
	add_child(h)


# ---------------------------------------------------------------- laporan
func _kasus() -> void:
	_isi += 1
	add_child(Kit.head(Db.t("Laporan")))
	if not Kasus.aktif(s):
		add_child(Kit.item(Kit.icon("dokumen"), Db.t("Tidak ada laporan atas namamu"), Db.t("Kalau tandan hilang dari kebun, periksa bekasnya lalu laporkan di sini.")))
		return
	var k := s.kasus
	var judul_ := Db.t("Tandan hilang dari %s") % Db.get_def("petak", k.petak).nama
	var rugi := Db.t("%s, sekitar %s.") % [Fmt.kg(k.kg), Fmt.rp(k.nilai)]
	match k.tahap:
		"hilang": add_child(Kit.item(Kit.icon("tbs_matang"), judul_, rugi + " " + Db.t("Belum dilaporkan."), [Kit.button(Db.t("Laporkan"), _lapor, "Emas", "lapor")], "kartu_pilih"))
		"selidik": add_child(Kit.item(Kit.icon("dokumen"), judul_, rugi + " " + Db.t("Berkasnya sudah dibuka. Bekas di kebun %d dari 3, saksi %d dari 3.") % [Kasus.ketemu(s), Kasus.ditanyai(s)], [Kit.button(Db.t("Buka berkas"), _berkas, "Emas", "dokumen")], "kartu_pilih"))
		"putusan": add_child(Kit.item(Kit.icon("putusan"), judul_, Db.t("Pelakunya sudah mengaku. Polisi menunggu pendapatmu."), [Kit.button(Db.t("Bahas penyelesaian"), _berkas, "Emas", "putusan")], "kartu_pilih"))
		"periksa": add_child(Kit.item(Kit.icon("jam"), judul_, Db.t("Polisi sedang memeriksa. Kabarnya besok pagi.")))
		"polisi": add_child(Kit.item(Kit.icon("jam"), judul_, Db.t("Polisi melanjutkan sendiri. Tunggu kabarnya.")))


func _lapor() -> void:
	coba(Kasus.lapor(sim), Db.t("Laporan diterima. Ariski memberi tiga nama orang yang terjaga malam itu."), "lapor", "stempel")


func _berkas() -> void:
	ui.window([HalKasus.new()], 0, Vector2(540, 320))


func _titip() -> void:
	var t := Siaga.temuan(s)
	if t.get("bawa", false):
		_isi += 1
		var b := Siaga.barang(t.jenis)
		add_child(Kit.item(Kit.icon(b.ikon), b.nama, Db.t("Milik %s. Petugas akan menghubungi orangnya.") % Db.orang(t.siapa).nama, [Kit.button(Db.t("Titipkan"), _titipkan, "Hijau")], "kartu_pilih"))


func _titipkan() -> void:
	coba(Siaga.titip(sim), Db.t("Barangnya dititipkan. Terima kasih sudah jujur."), "hati", "stempel")


# ---------------------------------------------------------------- keamanan
func _aman() -> void:
	_isi += 1
	var a := 100.0 - Kasus.rawan(s)
	add_child(Kit.head(Db.t("Keamanan kebun")))
	_batang(Db.t("Malam hari"), a, Kit.bar_color(a), Db.t("tenang") if a >= 70.0 else (Db.t("perlu waspada") if a >= 45.0 else Db.t("rawan")))
	add_child(Kit.label(Db.t("Ronda, patroli, dan kasus yang tuntas membuat malam lebih tenang. Tandan yang sudah matang jangan dibiarkan berhari-hari."), 11, Kit.SOFT, true))


func _ronda() -> void:
	_isi += 1
	var why := Siaga.bisa_ronda(s)
	add_child(Kit.head(Db.t("Ronda malam")))
	add_child(Kit.item(Kit.icon("senter"), Db.t("Ikut ronda malam ini"), why if why != "" else Db.t("Keliling empat titik bersama petugas ronda. Kebunmu ikut terjaga malam ini."), [Kit.button(Db.t("Ikut ronda"), _ikut, "Emas", "lonceng", "x" if why != "" else "")], "kartu_mati" if why != "" else "kartu_pilih"))


func _ikut() -> void:
	var why := Siaga.ronda(sim)
	if why != "":
		ui.toast(why, "lonceng")
		return
	Sfx.play("misi", 0.7)
	ui.stack[-1].close()


# ---------------------------------------------------------------- pemadam
func _api() -> void:
	_isi += 1
	var n := Musim.bahaya_api(s)
	add_child(Kit.head(Db.t("Bahaya kebakaran hari ini")))
	_batang(Fmt.awal(Musim.bahaya_nama(n)), 12.0 + n * 29.0, ["hijau", "kuning", "kuning", "merah"][n], Musim.nama(s))
	add_child(Kit.label([Db.t("Tanah lembap. Tetap matikan kompor sebelum pergi."), Db.t("Rumput mulai kering. Jangan membakar sampah di dekat kebun."), Db.t("Api kecil cepat membesar. Simpan ember berisi air di dekat rumah."), Db.t("Dilarang membakar apa pun di luar. Satu puntung cukup untuk satu hektare.")][n], 12, Kit.INK, true))


func _kesiapan() -> void:
	_isi += 1
	var v := Kejadian.siaga(s)
	add_child(Kit.head(Db.t("Kesiapan warga")))
	_batang(Db.t("Desa dan kota"), v, Kit.bar_color(v), "%d%%" % int(v))
	var why := Siaga.bisa_latih(s)
	add_child(Kit.item(Kit.icon("apar"), Db.t("Latihan memakai alat pemadam"), why if why != "" else Db.t("Danton Iwan menunjukkan urutannya, kamu yang mencoba. Warga yang siap memadamkan api lebih cepat."), [Kit.button(Db.t("Berlatih"), _latih, "Emas", "", "x" if why != "" else "")]))
	if s.bag.count("apar") == 0:
		add_child(Kit.label(Db.t("Alat pemadam ringan dijual di kios perkakas. Satu tabung cukup untuk api yang masih kecil."), 11, Kit.SOFT, true))


func _latih() -> void:
	Gim.buka(ui, "urut", "apar", func(nilai: float):
		var n := Siaga.latih(sim, nilai)
		if n > 0:
			puas(Db.t("Kesiapan warga +%d") % n, "apar")
			Sfx.play("tepuk", 0.7)
		ulang())


## Kebun pemain yang gulmanya tebal, sebelum benar-benar terbakar.
func _kebun() -> void:
	var l := Siaga.gulma(s)
	if l.is_empty():
		return
	add_child(Kit.head(Db.t("Kebunmu")))
	for e in l:
		add_child(Kit.item(Kit.icon("sabit" if e[1] >= 40.0 else "cek"), e[0], Db.t("Gulma rata-rata %d%%.") % int(e[1]) + " " + (Db.t("Mudah terbakar saat kering, bersihkan piringannya.") if e[1] >= 40.0 else Db.t("Aman dari api."))))


# ---------------------------------------------------------------- kejadian
func _berlangsung() -> void:
	var l := s.kejadian.filter(func(k): return not k.has("usai"))
	if l.is_empty():
		return
	add_child(Kit.head(Db.t("Sedang ditangani")))
	for k in l:
		add_child(Kit.item(Kit.icon(Kejadian.jenis(k).ikon), Kejadian.nama(k), Kejadian.jenis(k).tahap[k.tahap].nama, [Kit.button(Db.t("Lihat"), func(): ui.window([HalKejadian.new(k.id)], 0, Vector2(500, 300)), "Krem")]))


func _riwayat() -> void:
	var l: Array = s.lapor.get("riwayat", [])
	if id == "damkar":
		l = l.filter(func(r): return r.jenis == "api")
	if l.is_empty():
		return
	add_child(Kit.head(Db.t("Catatan sebelumnya")))
	for r in l.slice(0, 4):
		add_child(Kit.item(Kit.icon(Db.kejadian.jenis[r.jenis].ikon), Db.t("Hari %d") % int(r.hari), Kejadian.teks_akhir(r) + Kejadian.teks_sebab(r) + (" " + Db.t("Kamu ikut membantu.") if r.jasa else "")))
