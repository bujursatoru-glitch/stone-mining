class_name HalTempat
extends Halaman
## Halaman satu tempat umum. Layanannya dibaca dari data/tempat.json, jadi setiap pintu benar-benar berguna.

var id := ""
var qty := 1
var _isi := 0                      ## jumlah layanan yang tersusun, dipakai tes


func _init(id_: String) -> void:
	super()
	id = id_
	judul = Fmt.awal(Tempat.nama(id))
	ikon = Tempat.ikon(id)


func isi() -> void:
	var d := Tempat.def(id)
	_isi = 0
	var h := Kit.row(8)
	add_child(h)
	h.add_child(Kit.icon(ikon, 1.0 if Kit.sempit else 1.5))
	var v := Kit.col(1)
	h.add_child(v)
	v.add_child(Kit.label(d.get("umum", d.get("teks", "")), 12, Kit.INK, true))
	v.add_child(Kit.label(Db.t("Buka %s") % Tempat.jam_teks(id, s), 11, Kit.SOFT))
	var why := Tempat.tutup(s, id)
	if why != "":
		add_child(Kit.item(Kit.icon("kunci"), why, "", [], "kartu_mati"))
		return
	_pasien()
	_layanan(d)
	_kerja()
	_orang()


func _layanan(d: Dictionary) -> void:
	for l in d.get("layanan", []):
		call("_l_" + str(l[0]), l)
		_isi += 1


## Orang yang dirawat di sini sesudah kecelakaan bisa dijenguk, dengan atau tanpa buah tangan.
const BUAH_TANGAN := ["buah", "roti", "pisang", "susu"]


func _pasien() -> void:
	var k := Kejadian.pasien(s, id)
	if k.is_empty():
		return
	var o: Dictionary = Db.orang(k.korban)
	add_child(Kit.head(Db.t("Menjenguk")))
	var sudah := int(k.get("jenguk", 0)) == s.day
	var bisa := [Kit.button(Db.t("Temani"), _jenguk.bind(k, ""), "Hijau", "", "x" if sudah else "")]
	for b in BUAH_TANGAN:
		if s.bag.count(b) > 0 and bisa.size() < 2:
			bisa.append(Kit.button(Db.t("Beri %s") % (Db.items[b].nama as String).to_lower(), _jenguk.bind(k, b), "Emas", "", "x" if sudah else ""))
	add_child(Kit.item(Kit.framed(Db.rupa(k.korban), "senang" if sudah else "cemas", 40), o.nama, Db.t("Dirawat sesudah kecelakaan di %s. Lukanya ringan, tetapi harus istirahat sehari.") % Kejadian.lok(k).nama if not sudah else Db.t("Terima kasih sudah datang. Kata perawat besok sudah boleh jalan."), bisa))


func _jenguk(k: Dictionary, b: String) -> void:
	coba(Kejadian.jenguk(sim, k, b), Db.t("%s senang kamu datang") % Db.orang(k.korban).nama, "hati", "hati")


## Pekerjaan sampingan yang ditawarkan di sini.
func _kerja() -> void:
	var l := Kerja.di(id)
	if l.is_empty() or Tugas.ada(s):
		return
	var h := HalKerja.new(id)
	h.ui = ui
	h.sim = sim
	h.s = s
	add_child(Kit.head(Db.t("Kerja sampingan")))
	for d in l:
		add_child(h.kartu(d, 0 if Kerja.syarat(s, d.id) == "" else 2))
	h.visible = false
	add_child(h)


## Siapa yang sedang ada di dalam. Semuanya bisa disapa.
func _orang() -> void:
	if ui.world != null:
		_daftar_orang(ui.world.di_dalam(id))


func _daftar_orang(l: Array) -> void:
	if l.is_empty():
		return
	add_child(Kit.head(Db.t("Orang di sini")))
	var f := Kit.flow(5)
	add_child(f)
	for n: Warga in l:
		var b := Kit.button(n.def.nama, _sapa.bind(n), "Krem")
		if Art.has("potret/%s/biasa" % n.who):
			b.icon = Kit.face_tex(n.who, "biasa", 32)
		b.tooltip_text = NpcLogic.jabatan(n.def)
		f.add_child(b)


func _sapa(n: Warga) -> void:
	ui.stack[-1].close()
	ui.world.sapa(n)


# ---------------------------------------------------------------- belanja dan makan
func _l_beli(l: Array) -> void:
	add_child(Kit.head(Db.t("Belanja")))
	var h := Kit.flow(4)
	add_child(h)
	for n in ([10, 20] if l[0] == "grosir" else [1, 5, 10]):
		h.add_child(Kit.button("×%d" % n, _qty.bind(n), "Emas" if n == _n(l) else "Krem"))
	for b in l[1]:
		var it: Dictionary = Db.items[b]
		var satu: bool = b in Layanan.MILIK
		var punya: bool = satu and s.stat(b) > 0
		var n := 1 if satu else _n(l)
		var harga := Layanan.harga(s, id, b) * n
		add_child(Kit.item(HalTas._icon(b), it.nama, it.teks + ("" if satu else Db.t(" Punya %s.") % Fmt.num(s.bag.count(b))),
			[Kit.strong(Db.t("Sudah punya"), 12, Kit.GREEN)] if punya else [Kit.button(Fmt.rp(harga), _beli.bind(b, n), "Emas", "", "x" if s.money < harga else "")]))


func _l_grosir(l: Array) -> void:
	_l_beli(l)


func _n(l: Array) -> int:
	return maxi(10, qty) if l[0] == "grosir" else qty


func _qty(n: int) -> void:
	qty = n
	ulang()


func _beli(b: String, n: int) -> void:
	coba(Layanan.beli(sim, id, b, n), "%d %s %s" % [n, Db.items[b].nama, Db.t("masuk tas")], b if Art.has("ikon/" + b) else "tas")


func _l_makan(l: Array) -> void:
	add_child(Kit.head(Db.t("Makan di sini")))
	for m in l[1]:
		var full := s.energy >= s.max_energy() - 0.5
		add_child(Kit.item(Kit.icon(m[3]), m[0], Db.t("Dimakan di sini. Energi +%d.") % int(m[2]), [Kit.button(Fmt.rp(m[1]), _makan.bind(m), "Emas", "", "x" if full or s.money < int(m[1]) else "")]))


func _makan(m: Array) -> void:
	coba(sim.eat_out(id, int(m[1]), float(m[2])), Db.t("%s, energi +%d") % [m[0], int(m[2])], m[3], "makan")


func _l_jual_tbs(l: Array) -> void:
	var b: String = l[1]
	var by: Dictionary = Db.bal.pembeli[b]
	add_child(Kit.item(Kit.icon("timbang"), Db.t("Jual tandan"), Db.t("Harga tandan normal mutu B: %s/kg. Kuota tersisa %s.") % [Fmt.rp(Db.bal.pasar.harga_dasar * Economy.price_index(s) * by.faktor), Fmt.kg(maxf(0.0, Economy.kuota(s, b) - s.market.terjual.get(b, 0.0)))], [Kit.button(Db.t("Timbang"), _timbang.bind(b), "Emas")]))


func _timbang(b: String) -> void:
	ui.stack[-1].close()
	ui.world.minta.emit("jual", b)


func _l_jual_barang(l: Array) -> void:
	var mine: Array = (l[1] as Array).filter(func(b): return s.bag.count(b) > 0)
	add_child(Kit.head(Db.t("Jual barang")))
	if mine.is_empty():
		add_child(Kit.label(Db.t("Di sini laku: %s.") % ", ".join((l[1] as Array).map(func(b): return (Db.items[b].nama as String).to_lower())), 12, Kit.SOFT, true))
	for b in mine:
		var n := int(s.bag.count(b))
		var harga := int(round(Db.items[b].jual * float(l[2]) / 100.0)) * 100
		add_child(Kit.item(HalTas._icon(b), Db.t("%s, punya %d") % [Db.items[b].nama, n], Db.items[b].teks, [Kit.button(Db.t("Jual 1: %s") % Fmt.rp(harga), _jual.bind(b, 1, l[2]), "Hijau"), Kit.button(Db.t("Semua"), _jual.bind(b, n, l[2]), "Krem")]))


func _jual(b: String, n: int, k: float) -> void:
	var r := Layanan.jual(sim, b, n, k)
	coba("" if r > 0 else Db.t("Tidak bisa dijual"), "+%s" % Fmt.rp(r), "koin")


# ---------------------------------------------------------------- badan
func _l_klinik(l: Array) -> void:
	add_child(Kit.head(Db.t("Periksa kesehatan")))
	if s.sakit.is_empty():
		add_child(Kit.item(Kit.icon("kesehatan"), Db.t("Kamu sehat"), Db.t("Tensi normal. Pakai jas hujan saat hujan dan tidur cukup supaya tetap begitu.") + (Db.t(" Terlindung vitamin sampai hari ke-%d.") % s.vitamin if s.vitamin >= s.day else "")))
		return
	var biaya := int(snappedf(float(l[1]) * (Acara.efek(s, "klinik") * Cerita.tetap(s, "puskesmas") if id == "puskesmas" else Cerita.tetap(s, "berobat")), 500.0))
	add_child(Kit.item(Kit.icon("kesehatan"), Db.t("Demam") if s.sakit.jenis == "demam" else Db.t("Cedera ringan"), Db.t("Sembuh sendiri dalam %d hari. %s") % [int(s.sakit.sisa), Db.t("Dirawat sampai pulih sekarang juga.") if int(l[2]) == 0 else Db.t("Dengan obat puskesmas pulih besok pagi.")],
		[Kit.button(Fmt.rp(biaya) if biaya > 0 else Db.t("Gratis"), func(): coba(Layanan.berobat(sim, biaya, int(l[2])), Db.t("Sudah diperiksa dan diberi obat"), "kesehatan", "hati"), "Emas", "", "x" if s.money < biaya else "")]))


func _l_duduk(l: Array) -> void:
	var sudah := Layanan.sudah(s, "duduk_" + id)
	add_child(Kit.item(Kit.icon("energi"), l[1], Db.t("Setengah jam, energi +%d. Sekali sehari.") % int(l[2]), [Kit.button(Db.t("Duduk"), func(): coba(Layanan.duduk(sim, id, float(l[2])), Db.t("Segar lagi. Energi +%d") % int(l[2]), "energi", "naik"), "Hijau", "", "x" if sudah else "")]))


func _l_sedekah(_l: Array) -> void:
	add_child(Kit.item(Kit.icon("hati"), Db.t("Kotak amal"), Db.t("Rp10.000 untuk perbaikan dan air bersih. Seikhlasnya, sekali sehari."), [Kit.button(Db.t("Beri"), func(): coba(Layanan.sedekah(sim), Db.t("Semoga berkah"), "hati", "hati"), "Krem", "", "x" if Layanan.sudah(s, "sedekah") else "")]))


func _l_tidur(l: Array) -> void:
	if l[1] == "surau" and not Istirahat.malam(s):
		return
	add_child(Kit.item(Kit.icon("tidur"), Db.t("Bermalam di sini"), Db.t("Energi pulih sampai %d%%.") % int(100.0 * Istirahat.TEMPAT[l[1]]), [Kit.button(Db.t("Lihat"), func(): ui.stack[-1].close(); ui.window([HalSinggah.new(l[1])], 0, Vector2(470, 220)), "Emas")]))


func _l_latih(_l: Array) -> void:
	add_child(Kit.item(Kit.icon("tinju"), Db.t("Latihan samsak"), Db.t("Satu setengah jam, energi -24, Rp10.000. Stamina %d dari 20: energi terbanyakmu +%d.") % [int(s.tenaga), int(s.tenaga * 0.75)],
		[Kit.bar(s.tenaga, 20.0, "merah", 50), Kit.button(Db.t("Latihan"), func(): coba(Layanan.latih(sim), Db.t("Stamina naik"), "tinju", "bentur"), "Emas", "", "x" if Layanan.sudah(s, "latih") else "")]))


func _l_pangkas(l: Array) -> void:
	var biaya := int(l[1])
	add_child(Kit.item(Kit.icon("gunting"), Db.t("Potong rambut"), Db.t("Tiga hari tampil rapi. Orang yang kamu sapa lebih cepat akrab.") + (Db.t(" Masih rapi sampai hari ke-%d.") % s.rapi if s.rapi >= s.day else ""),
		[Kit.button(Fmt.rp(biaya), func(): coba(Layanan.pangkas(sim, biaya), Db.t("Rapi dan wangi"), "gunting", "sabit"), "Emas", "", "x" if s.money < biaya or s.rapi >= s.day + 2 else "")]))


func _l_baju(_l: Array) -> void:
	add_child(Kit.item(Kit.icon("lemari"), Db.t("Setelan, aksesori, dan gaya"), Db.t("Coba dulu di depan cermin, bayar kalau cocok."), [Kit.button(Db.t("Lihat"), func(): ui.window([HalLemari.new()], 0, Vector2(600, 340)), "Emas")]))
	add_child(Kit.head(Db.t("Baju kerja, %s selembar") % Fmt.rp(Layanan.HARGA_BAJU)))
	var g := Kit.flow(5)
	add_child(g)
	for i in Layanan.WARNA.size():
		var punya: bool = s.lemari.has(i)
		var c := Kit.item(_contoh(i), Db.t(Layanan.WARNA[i]), Db.t("Dipakai") if s.warna == i else (Db.t("Di lemari") if punya else ""), [] if s.warna == i else [Kit.button(Db.t("Pakai") if punya else Db.t("Beli"), _baju.bind(i), "Hijau" if punya else "Emas", "", "x" if not punya and s.money < Layanan.HARGA_BAJU else "")], "kartu_pilih" if s.warna == i else "kartu")
		c.custom_minimum_size.x = 176 if Kit.sempit else 200
		g.add_child(c)


## Contoh warna baju: ikon baju dengan warna pilihan.
func _contoh(i: int) -> Control:
	var t := Kit.icon("baju")
	t.material = Pemain.kain(i, true)
	return t


func _baju(i: int) -> void:
	coba(Layanan.ganti_baju(sim, i), Db.t("Baju baru langsung dipakai"), "baju", "naik")
	ui.world.player.pakai_baju()


# ---------------------------------------------------------------- uang
func _l_modal(l: Array) -> void:
	HalModal.sisip(self, l[1], l[2] if l.size() > 2 else "")


func _l_bank(_l: Array) -> void:
	add_child(Kit.head(Db.t("Tabungan")))
	add_child(Kit.item(Kit.icon("uang"), Db.t("Saldo %s") % Fmt.rp(s.tabungan), Db.t("Bunga permainan %s%% setiap tanggal 1. Uang di dompet %s.") % [Fmt.dec(float(Db.bal.layanan.bunga_tabungan) * 100.0), Fmt.rp(s.money)]))
	var h := Kit.flow(4)
	add_child(h)
	for n in [100000, 1000000, 10000000]:
		h.add_child(Kit.button(Db.t("Simpan %s") % Fmt.rp_short(n), _simpan.bind(n), "Hijau", "", "x" if s.money < n else ""))
	for n in [100000, 1000000]:
		h.add_child(Kit.button(Db.t("Tarik %s") % Fmt.rp_short(n), _tarik.bind(n), "Krem", "", "x" if s.tabungan < n else ""))
	h.add_child(Kit.button(Db.t("Tarik semua"), _tarik.bind(s.tabungan), "Krem", "", "x" if s.tabungan <= 0 else ""))


func _simpan(n: int) -> void:
	coba(Layanan.nabung(sim, n), Db.t("Masuk tabungan %s") % Fmt.rp(n), "uang")


func _tarik(n: int) -> void:
	coba(Layanan.tarik(sim, n), Db.t("Ditarik %s") % Fmt.rp(n), "uang")


func _l_asuransi(_l: Array) -> void:
	add_child(Kit.item(Kit.icon("percaya"), Db.t("Asuransi kebun"), Db.t("Mengganti 70%% kerugian pohon akibat api dan banjir selama sebulan. Aturan ini khusus permainan.") % [] + (Db.t(" Berlaku sampai hari ke-%d.") % s.asuransi if s.asuransi >= s.day else ""),
		[Kit.button(Fmt.rp(Layanan.premi(s)), func(): coba(Layanan.asuransi(sim), Db.t("Kebunmu terlindungi"), "percaya", "stempel"), "Emas", "", "x" if s.money < Layanan.premi(s) or s.asuransi > s.day + 2 else "")]))


func _l_emas(_l: Array) -> void:
	add_child(Kit.head(Db.t("Tabungan emas")))
	add_child(Kit.item(Kit.icon("koin"), Db.t("Emasmu %d gram") % s.emas, Db.t("Beli %s, jual %s per gram. Harganya bergerak pelan setiap hari.") % [Fmt.rp(Layanan.emas_harga(s, false)), Fmt.rp(Layanan.emas_harga(s, true))]))
	var h := Kit.flow(4)
	add_child(h)
	for n in [1, 5]:
		h.add_child(Kit.button(Db.t("Beli %d gram") % n, _emas.bind(n), "Emas", "", "x" if s.money < Layanan.emas_harga(s, false) * n else ""))
	h.add_child(Kit.button(Db.t("Jual 1 gram"), _emas.bind(-1), "Krem", "", "x" if s.emas < 1 else ""))
	h.add_child(Kit.button(Db.t("Jual semua"), _emas.bind(-s.emas), "Krem", "", "x" if s.emas < 1 else ""))


func _emas(n: int) -> void:
	coba(Layanan.emas(sim, n), Db.t("Emasmu sekarang %d gram") % (s.emas + 0), "koin")


# ---------------------------------------------------------------- kabar dan berkas
func _l_koran(_l: Array) -> void:
	add_child(Kit.head(Db.t("Suara Etam hari ini")))
	for t in berita():
		add_child(Kit.label("• " + t, 12, Kit.INK, true))


## Isi koran: kabar pagi, arah harga, cuaca besok, dan musim.
func berita() -> Array:
	var out := []
	for e in s.events:
		out.append(Db.get_def("event", e.id).teks)
	for n in s.news.slice(-3):
		if not out.has(n): out.append(n)
	var a: float = s.market.arah + (1.0 - s.market.d) * Db.bal.pasar.kembali
	out.append(Db.t("Pengamat pasar memperkirakan harga tandan besok %s.") % (Db.t("naik") if a > 0.012 else (Db.t("turun") if a < -0.012 else Db.t("bertahan"))))
	out.append(Db.t("Prakiraan cuaca besok: %s. %s.") % [(Db.weather.jenis[s.weather_next].nama as String).to_lower(), Musim.nama(s)])
	out.append(Db.t("Muka air Sungai Sotek %s, bahaya kebakaran lahan %s.") % [Musim.sungai_nama(s), Musim.bahaya_nama(Musim.bahaya_api(s))])
	return out


func _l_baca(_l: Array) -> void:
	add_child(Kit.item(Kit.icon("buku"), Db.t("Meja baca"), Db.t("Baca buku kebunmu selama satu jam: +70 XP. Sekali sehari."), [Kit.button(Db.t("Baca"), func(): coba(Layanan.baca(sim), Db.t("Ilmu bertambah, +70 XP"), "buku", "klik"), "Hijau", "", "x" if s.bag.count("buku") < 1 or Layanan.sudah(s, "baca") else "")]))


func _l_legalisir(_l: Array) -> void:
	add_child(Kit.item(Kit.icon("dokumen"), Db.t("Lengkapi berkas"), Db.t("Salinan rangkap tiga membuat satu berkas usaha selesai sehari lebih cepat."), [Kit.button(Fmt.rp(10000), func(): coba(Layanan.legalisir(sim), Db.t("Berkas lengkap. Selesai sehari lebih cepat."), "dokumen", "stempel"), "Emas")]))


# ---------------------------------------------------------------- bepergian dan menginap
func _l_angkutan(_l: Array) -> void:
	add_child(Kit.head(Db.t("Angkutan umum")))
	var j := Layanan.berangkat(s)
	add_child(Kit.label(Db.t("Berangkat berikutnya pukul %s.") % Fmt.clock(j) if j >= 0.0 else Db.t("Angkutan berhenti malam ini. Yang pertama berangkat pukul 05.00."), 12, Kit.INK, true))
	var g := Kit.flow(4)
	add_child(g)
	for t in Layanan.TUJUAN_ANGKUTAN:
		if t[0] == id:
			continue
		var bisa := Tempat.terjangkau(s, Tempat.titik(t[0]))
		g.add_child(Kit.button("%s %s" % [Db.t(t[1]), Fmt.rp_short(t[2])], _naik.bind(t), "Krem", "bus", "" if bisa and j >= 0.0 and s.money >= int(t[2]) else "x"))
	if not s.flags.get("jembatan", false):
		add_child(Kit.label(Db.t("Seberang sungai terbuka setelah jembatan diperbaiki."), 11, Kit.SOFT, true))


func _naik(t: Array) -> void:
	var why := Layanan.angkutan(sim, id, t)
	if why != "":
		coba(why, "")
		return
	Sfx.play("mesin")
	ui.world.pindah(s.player_pos)
	ui.stack[-1].close()
	ui.toast(Db.t("Sampai di %s") % Db.t(t[1]), "bus")


func _l_sewa(_l: Array) -> void:
	var aktif := s.sewa >= s.day
	add_child(Kit.item(Kit.icon("apartemen"), Db.t("Kamar lantai tiga"), Db.t("Sewa sepuluh hari. Bisa tidur di kota tanpa harus pulang.") + (Db.t(" Tersewa sampai hari ke-%d.") % s.sewa if aktif else ""),
		[Kit.button(Fmt.rp(Layanan.harga_sewa(s)), func(): coba(Layanan.sewa(sim), Db.t("Kunci kamar sudah di tangan"), "apartemen", "stempel"), "Emas", "", "x" if s.money < Layanan.harga_sewa(s) or s.sewa > s.day + 2 else "")]))
	if aktif:
		add_child(Kit.item(Kit.icon("tidur"), Db.t("Kamarmu"), Db.t("Kasur empuk dan jendela menghadap alun-alun."), [Kit.button(Db.t("Masuk"), func(): ui.stack[-1].close(); ui.window([HalSinggah.new("apartemen")], 0, Vector2(470, 220)), "Hijau")]))


func _l_servis(_l: Array) -> void:
	add_child(Kit.head(Db.t("Servis kendaraan")))
	var ada := false
	for v in s.garasi():
		var st: Dictionary = s.vehicles[v]
		if v != s.active_vehicle and Vector2(st.get("x", 1e6), st.get("y", 1e6)).distance_to(s.player_pos) > 460.0:
			continue
		ada = true
		var biaya := Business.service_cost(s, v)
		var def := Db.get_def("vehicle", v)
		add_child(Kit.item(Kit.picture("k/%s/4/0" % Pemain.varian_of(v, 0.0, false), 0.7), def.nama, Db.t("Kondisi %d%%") % int(st.kondisi), [Kit.button(Fmt.rp(biaya), func(): coba("" if Business.service(s, v) else Db.t("Uang belum cukup"), Db.t("%s selesai diservis") % def.nama, "kunci", "bangun"), "Emas", "", "x" if st.kondisi >= 98.5 or s.money < biaya else "")]))
	if not ada:
		add_child(Kit.label(Db.t("Bawa kendaraanmu ke depan bengkel ini supaya bisa diservis."), 12, Kit.SOFT, true))


# ---------------------------------------------------------------- pos penyuluh dan gapura
func _l_tanah(_l: Array) -> void:
	add_child(Kit.item(Kit.icon("daun"), Db.t("Nilai lestari kebunmu %d dari 100") % int(s.lestari), Db.t("Naikkan dengan memungut sampah sungai, menanam pohon sempadan, dan meremajakan sawit tua. Limbah pabrik dan pekerja yang kelelahan menurunkannya."), [Kit.bar(s.lestari, 100.0, "hijau", 50)]))
	add_child(Kit.head(Db.t("Uji tanah")))
	add_child(Kit.label(Db.t("Bawa segenggam tanah dari kebunmu. Selama hasilnya berlaku, takaran pupukmu pas dan kerjanya %d%% lebih kuat.") % roundi((Layanan.TANAH_MANJUR - 1.0) * 100.0), 12, Kit.INK, true))
	for pid in s.parcels:
		var sisa := Layanan.tanah(s, pid)
		var why := Db.t("Hasil uji yang lama masih berlaku") if sisa > 2 else (Db.t("Uang belum cukup") if s.money < Layanan.TANAH_HARGA else "")
		add_child(Kit.item(Kit.icon("subur" if sisa > 0 else "tanya"), Db.get_def("petak", pid).nama, (Layanan.saran_tanah(s, pid) + " " + Db.t("Berlaku %d hari lagi.") % sisa) if sisa > 0 else Db.t("Belum diuji."),
			[Kit.button(Fmt.rp(Layanan.TANAH_HARGA), func(): coba(Layanan.uji_tanah(sim, pid), Db.t("Hasil uji tanah sudah keluar"), "subur", "tabur"), "Emas", "", why)]))


const JAM := 40.0                    ## detik nyata untuk satu jam permainan
const ARAH := ["balai", "toko", "warung", "bengkel", "lapak", "pembibitan", "puskesmas", "kopdes", "pasar_baru", "sd", "masjid", "surau", "halte_desa", "dermaga_desa", "penyuluh", "spbu"]


## Papan arah di gerbang desa: seberapa jauh, ke mana, dan bukakah sekarang. Tombolnya menandai tujuan di peta.
func _l_arah(_l: Array) -> void:
	var asal := Tempat.titik(id)
	var l := ARAH.filter(func(t): return Tempat.terjangkau(s, Tempat.titik(t)))
	l.sort_custom(func(a, b): return Tempat.titik(a).distance_squared_to(asal) < Tempat.titik(b).distance_squared_to(asal))
	add_child(Kit.item(Kit.icon("kalender"), Db.t("Papan pengumuman"), Db.t("Acara desa yang akan datang."), [Kit.button(Db.t("Baca"), func(): ui.window([HalAgenda.new()], 0, Vector2(500, 300)), "Hijau")]))
	add_child(Kit.head(Db.t("Petunjuk arah")))
	for t: String in l:
		var p := Tempat.titik(t)
		var menit := maxi(1, roundi(asal.distance_to(p) * 1.15 / float(Db.bal.pemain.kecepatan) / JAM * 60.0))
		var ket := Db.t("Ke %s, sekitar %d menit jalan kaki.") % [mata_angin(p - asal), menit]
		var kunci := s.penanda == t
		add_child(Kit.item(Kit.icon(Tempat.ikon(t)), Tempat.nama(t), ket + " " + (Db.t("Sedang buka.") if Tempat.buka(s, t) else Db.t("Sedang tutup.")), [Kit.button(Db.t("Hapus tanda") if kunci else Db.t("Tandai"), _tandai.bind(t), "Krem" if kunci else "Hijau", "peta")]))


static func mata_angin(v: Vector2) -> String:
	match posmod(roundi(v.angle() / (PI / 4.0)), 8):
		0: return Db.t("arah timur")
		1: return Db.t("arah tenggara")
		2: return Db.t("arah selatan")
		3: return Db.t("arah barat daya")
		4: return Db.t("arah barat")
		5: return Db.t("arah barat laut")
		6: return Db.t("arah utara")
	return Db.t("arah timur laut")


func _tandai(t: String) -> void:
	s.penanda = "" if s.penanda == t else t
	if s.penanda != "":
		puas(Db.t("Ditandai di peta. Ikuti panah biru."), "peta")
	ulang()


# ---------------------------------------------------------------- lingkungan dan usaha
func _l_bersih(_l: Array) -> void:
	var n := int(s.stat("sampah") - s.stat("sampah_setor"))
	add_child(Kit.item(Kit.icon("sapu"), Db.t("Setor sampah terpilah"), Db.t("Sampah yang kamu pungut di sungai: %d kantong belum disetor. Dinas membayar Rp3.500 per kantong.") % n, [Kit.button(Db.t("Setor"), func(): var r := Layanan.setor_sampah(sim); coba("" if r > 0 else Db.t("Belum ada yang disetor"), "+%s" % Fmt.rp(r), "sapu"), "Emas", "", "x" if n <= 0 else "")]))


func _l_reklamasi(_l: Array) -> void:
	add_child(Kit.item(Kit.icon("pohon_hutan"), Db.t("Tanam pohon reklamasi"), Db.t("Lahan bekas galian ditimbun dan ditanami lagi. Satu setengah jam, upah Rp65.000. Sudah %d kali kamu ikut.") % int(s.stat("reklamasi")), [Kit.button(Db.t("Ikut"), func(): coba(Layanan.reklamasi(sim), Db.t("Satu baris pohon tertanam, +Rp65.000"), "pohon_hutan", "tanam"), "Emas", "", "x" if int(s.flags.get("reklamasi", 0)) + 2 > s.day else "")]))


func _l_restorasi(_l: Array) -> void:
	add_child(Kit.head(Db.t("Pemulihan hutan")))
	add_child(Kit.item(Kit.icon("daun"), Db.t("Petak bekas pembalakan pulih %d%%") % int(s.pulih_hutan), Db.t("Setiap bibit pohon yang kamu tanam memulihkan 2,5%. Butuh satu bibit dan sedikit tenaga."), [Kit.bar(s.pulih_hutan, 100.0, "hijau", 50), Kit.button(Db.t("Tanam"), func(): coba(Layanan.restorasi(sim), Db.t("Satu pohon lagi untuk hutan"), "daun", "tanam"), "Emas", "", "x" if s.bag.count("bibit_pohon") < 1 or s.pulih_hutan >= 100.0 else "")]))


func _l_mitra(l: Array) -> void:
	var siapa: String = l[1]
	add_child(Kit.head(Db.t("Kesepakatan pasokan")))
	if not s.mitra.is_empty():
		add_child(Kit.item(Kit.icon("jabat"), Db.t("%s: kurang %s dari %s") % [Db.bal.pembeli[s.mitra.siapa].nama, Fmt.kg(s.mitra.sisa), Fmt.kg(s.mitra.kg)], Db.t("Tenggat hari ke-%d, sekarang hari ke-%d. Mutu yang dihitung: %s.") % [int(s.mitra.tenggat), s.day, ", ".join((s.mitra.mutu as String).split(""))], [Kit.bar(s.mitra.kg - s.mitra.sisa, s.mitra.kg, "kuning", 60)]))
		return
	var t := Layanan.mitra_tawaran(s, siapa)
	var bonus := int(round(t.kg * Db.bal.pasar.harga_dasar * (float(t.bonus) - 1.0) / 1000.0)) * 1000
	add_child(Kit.item(Kit.icon("jabat"), Db.t("Antar %s dalam %d hari") % [Fmt.kg(t.kg), int(t.hari)], Db.t("Mutu %s ke gudangnya. Bonus %s kalau tuntas. Terlambat membuat hubungan merenggang, dan juragan saingannya ikut mencatat.") % [", ".join((t.mutu as String).split("")), Fmt.rp(bonus)], [Kit.button(Db.t("Sepakat"), func(): coba(Layanan.mitra_terima(sim, siapa), Db.t("Kesepakatan dicatat"), "jabat", "stempel"), "Emas", "", "x" if s.level < 3 or int(s.flags.get("mitra_jeda", 0)) > s.day else "")]))


func _l_cari_pekerja(_l: Array) -> void:
	add_child(Kit.item(Kit.icon("pekerja"), Db.t("Cari pekerja"), Db.t("Beberapa orang di barak ini sedang mencari kerja."), [Kit.button(Db.t("Lihat pelamar"), func(): ui.stack[-1].close(); ui.menu("pekerja"), "Krem")]))


const TAHAP := ["Pondasi", "Tembok", "Kuda-kuda atap", "Genting dan plester", "Siap dihuni"]


func _l_griya(_l: Array) -> void:
	add_child(Kit.head(Db.t("Kemajuan pembangunan")))
	var g := Kit.flow(5)
	add_child(g)
	for i in Griya.banyak():
		var t := Griya.tahap(s, i)
		g.add_child(Kit.tile(Db.t("Rumah %d") % (i + 1), Db.t(TAHAP[t]), "rumah" if t == Griya.JADI else "batu_bata", Kit.GREEN if t == Griya.JADI else Kit.INK))
	if Griya.jadi(s) == Griya.banyak():
		add_child(Kit.label(Db.t("Semua rumah sudah dihuni. Tukangnya tinggal merawat."), 12, Kit.INK, true))
	else:
		add_child(Kit.label(Db.t("Tukang bekerja setiap hari. Kalau kamu ikut, rumahnya selesai lebih cepat."), 12, Kit.INK, true))


func _l_stok_kopdes(_l: Array) -> void:
	Kopdes.siapkan(s)
	var k := Economy.kuota(s, "kopdes")
	add_child(Kit.item(Kit.icon("kotak"), Db.t("Isi gudang koperasi"), Db.t("Tandan anggota hari ini %s dari batas %s.") % [Fmt.kg(s.market.terjual.get("kopdes", 0.0)), Fmt.kg(k)], [Kit.bar(s.market.terjual.get("kopdes", 0.0), k, "hijau", 60)]))
	var f := Kit.flow(5)
	add_child(f)
	for id in Db.kopdes.stok:
		f.add_child(Kit.tile(Db.items[id].nama, "%d" % Kopdes.stok(s, id), "", Kit.INK if Kopdes.stok(s, id) > 5 else Kit.RED))
	add_child(Kit.label(Db.t("Kiriman berikutnya hari %s.") % Kopdes.hari_kirim(s), 11, Kit.SOFT, true))
