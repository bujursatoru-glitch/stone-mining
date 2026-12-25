class_name HalModal
extends Halaman
## Pinjaman bank, properti, modal usaha, armada sewaan, dan ruang pamer kendaraan. Dipakai di gedungnya dan di ponsel.

var mode := ""
var arg := ""
var jumlah := {}                  ## pinjaman yang sedang dipilih: jenis -> rupiah
var kali := {}                    ## jenis atau kendaraan -> banyak angsuran


func _init(m: String, a := "") -> void:
	super()
	mode = m
	arg = a
	judul = {"kredit": Db.t("Pinjaman"), "properti": Db.t("Properti"), "modal": Db.t("Modal usaha"), "armada": Db.t("Sewa armada"), "pamer": Db.t("Ruang pamer")}[m]
	ikon = {"kredit": "pinjam", "properti": "rumah", "modal": "usaha", "armada": "truk", "pamer": "kendaraan"}[m]


## Sisipkan sebagai bagian halaman lain.
static func sisip(h: Halaman, m: String, a := "") -> void:
	var n := HalModal.new(m, a)
	n.ui = h.ui
	n.sim = h.sim
	n.s = h.s
	h.add_child(n)
	n.isi()


func isi() -> void:
	call("_" + mode)


# ---------------------------------------------------------------- pinjaman
func _kredit() -> void:
	add_child(Kit.head(Db.t("Pinjaman Bank Etam")))
	var f := Kit.flow(5)
	add_child(f)
	f.add_child(Kit.tile(Db.t("Utang sekarang"), Fmt.rp(Kredit.utang(s)), "pinjam", Kit.RED if Kredit.utang(s) > 0 else Kit.INK))
	f.add_child(Kit.tile(Db.t("Batas utang"), Fmt.rp(Kredit.batas(s)), "uang"))
	f.add_child(Kit.tile(Db.t("Riwayat bayar"), "%d/100" % int(Kredit.siap(s).skor), "percaya", Kit.GREEN if float(s.kredit.skor) >= 50.0 else Kit.RED))
	add_child(Kit.label(Db.t("Batas utang mengikuti jenjang usaha, uang masukmu, dan riwayat bayar. Angsuran ditagih setiap %d hari.") % int(Kredit.d().selang), 11, Kit.SOFT, true))
	for j in Db.modal.pinjaman:
		var p := Kredit.ambil(s, j.id)
		if not p.is_empty():
			_berjalan(j, p)
		elif j.id == "kendaraan":
			var why := Kredit.syarat(s, j.id)
			add_child(Kit.item(Kit.icon(j.ikon), j.nama, "%s %s" % [j.teks, why if why != "" else Db.t("Pilih kendaraannya di Etam Motor, kawasan timur.")], [], "kartu" if why == "" else "kartu_mati"))
		else:
			_tawaran(j)
	add_child(Kit.label(Db.t("Bank dan aturannya rekaan untuk permainan. Pinjaman koperasi tersedia di Kopdes bagi anggota."), 11, Kit.SOFT, true))


func _tawaran(j: Dictionary) -> void:
	var why := Kredit.syarat(s, j.id)
	if why != "":
		add_child(Kit.item(Kit.icon("kunci"), j.nama, "%s\n%s" % [j.teks, why], [], "kartu_mati"))
		return
	var maks := Kredit.maks(s, j.id)
	var pilihan := []
	for n in [int(j.min), int(maks / 4.0 / 50000.0) * 50000, int(maks / 2.0 / 50000.0) * 50000, maks]:
		if n >= int(j.min) and not n in pilihan:
			pilihan.append(n)
	if not jumlah.get(j.id, 0) in pilihan:
		jumlah[j.id] = pilihan[0]
	kali[j.id] = kali.get(j.id, int(j.tenor[0]))
	var c := Kit.card("kartu_pilih", 8)
	add_child(c)
	var v := Kit.col(3)
	c.add_child(v)
	var h := Kit.row(7)
	v.add_child(h)
	h.add_child(Kit.icon(j.ikon))
	var t := Kit.col(0)
	h.add_child(t)
	t.add_child(Kit.strong(j.nama, 13))
	t.add_child(Kit.label(j.teks, 11, Kit.SOFT, true))
	var a := Kit.flow(4)
	v.add_child(a)
	for n in pilihan:
		a.add_child(Kit.button(Fmt.rp_short(n), func(): jumlah[j.id] = n; ulang(), "Emas" if n == jumlah[j.id] else "Krem"))
	_tenor(v, j, j.id)
	var r := Kredit.rencana(s, j.id, jumlah[j.id], kali[j.id])
	v.add_child(Kit.pair(Db.t("Yang kamu terima"), Fmt.rp(r.terima)))
	_rincian(v, j, r)
	var b := Kit.button(Db.t("Ajukan pinjaman"), func(): ui.confirm(Db.t("Kamu menerima %s dan mengembalikan %s dalam %d angsuran sampai hari ke-%d. Setuju?") % [Fmt.rp(r.terima), Fmt.rp(r.total), int(r.kali), int(r.akhir)], Db.t("Saya paham dan setuju"), func(): coba(Kredit.pinjam(sim, j.id, int(r.pokok), int(r.kali)), Db.t("Pinjaman cair %s") % Fmt.rp(r.terima), "uang", "stempel")), "Emas", "dokumen")
	b.size_flags_horizontal = SIZE_SHRINK_END
	v.add_child(b)


func _tenor(v: Control, j: Dictionary, kunci: String) -> void:
	var b := Kit.flow(4)
	v.add_child(b)
	for t in j.tenor:
		b.add_child(Kit.button(Db.t("%d× angsuran") % int(t), func(): kali[kunci] = int(t); ulang(), "Emas" if int(t) == int(kali[kunci]) else "Krem"))


func _rincian(v: Control, j: Dictionary, r: Dictionary) -> void:
	v.add_child(Kit.pair(Db.t("Biaya administrasi"), Fmt.rp(r.admin)))
	v.add_child(Kit.pair(Db.t("Bunga %d hari") % (int(r.kali) * int(Kredit.d().selang)), Fmt.rp(r.jasa)))
	v.add_child(Kit.pair(Db.t("Yang kamu kembalikan"), Fmt.rp(r.total), Kit.GOLD, true))
	v.add_child(Kit.pair(Db.t("Setiap %d hari") % int(Kredit.d().selang), "%d × %s" % [int(r.kali), Fmt.rp(r.angsur)]))
	v.add_child(Kit.label(Db.t("Terlambat lebih dari sehari kena denda 2%% angsuran per hari. Lewat %d hari dianggap macet. %s Melunasi lebih awal boleh, bunga yang belum berjalan tidak ditagih.") % [int(Kredit.d().macet), j.macet], 11, Kit.SOFT, true))


func _berjalan(j: Dictionary, p: Dictionary) -> void:
	var telat := s.day - int(p.jatuh)
	var teks := Db.t("Jatuh tempo hari ke-%d, sekarang hari ke-%d.") % [int(p.jatuh), s.day]
	if int(p.denda) > 0:
		teks += Db.t(" Denda %s.") % Fmt.rp(p.denda)
	if p.get("macet", false):
		teks += " " + j.macet
	var bayar := Kredit.tagihan(p)
	var lunas := Kredit.pelunasan(p)
	var nama: String = j.nama if p.barang == "" else "%s, %s" % [j.nama, Db.get_def("vehicle", p.barang).nama]
	add_child(Kit.item(Kit.icon("seru" if telat > 0 else j.ikon), Db.t("%s: sisa %s, angsuran ke-%d dari %d") % [nama, Fmt.rp(p.sisa), int(p.bayar) + 1, int(p.kali)], teks, [
		Kit.button(Db.t("Bayar %s") % Fmt.rp_short(bayar), func(): coba(Kredit.angsur(sim, j.id), Db.t("Angsuran diterima"), "uang"), "Emas", "", "x" if s.money < bayar else ""),
		Kit.button(Db.t("Lunasi %s") % Fmt.rp_short(lunas), func(): coba(Kredit.lunasi(sim, j.id), Db.t("Pinjaman lunas"), "medali", "stempel"), "Hijau", "", "x" if s.money < lunas else "")], "kartu_pilih"))


# ---------------------------------------------------------------- ruang pamer
func _pamer() -> void:
	var j := Kredit.jenis("kendaraan")
	for v in Db.vehicles:
		if float(v.harga) < 2000000.0 or v.get("air", false):
			continue
		if s.vehicles.has(v.id):
			add_child(Kit.item(HalKendaraan.rupa(v.id, 0.7), v.nama, Db.t("Milikmu. Kondisi %d%%.") % int(s.vehicles[v.id].kondisi), []))
			continue
		var tunai := ""
		if s.level < int(v.level): tunai = Db.t("Butuh level %d") % int(v.level)
		elif Karier.block(s, "vehicle", v.id) != "": tunai = Karier.block(s, "vehicle", v.id)
		elif v.has("perlu") and not s.has_fac(v.perlu): tunai = Db.t("Butuh ") + Db.get_def("fac", v.perlu).nama
		elif s.money < int(v.harga): tunai = Db.t("Uang belum cukup")
		var cicil := Kredit.kendaraan_block(s, v.id)
		add_child(Kit.item(HalKendaraan.rupa(v.id, 0.7), v.nama, Db.t("%s Muatan %s, laju %d km/jam.") % [v.teks, Fmt.kg(v.muatan), int(v.laju / 4.0)] + ("\n" + tunai if tunai != "" else "") + ("\n" + Db.t("Kredit: %s") % cicil if cicil != "" and cicil != tunai else ""), [
			Kit.button(Db.t("Cicil, muka %s") % Fmt.rp_short(Kredit.muka(v.id)), _cicil.bind(v), "Krem", "", cicil),
			Kit.button(Fmt.rp_short(v.harga), _tunai.bind(v.id), "Emas", "", tunai)], "kartu" if tunai == "" or cicil == "" else "kartu_mati"))
	add_child(Kit.label(Kredit.jenis("kendaraan").teks + " " + Db.t("Kendaraan yang dibeli menunggu di depan bengkel Andi, atau panggil layanan antar dari ponsel."), 11, Kit.SOFT, true))
	kali["kendaraan"] = kali.get("kendaraan", int(j.tenor[0]))


func _tunai(id: String) -> void:
	var why := Business.buy_vehicle(s, id)
	if why == "":
		sim.after()
		_parkir()
	coba(why, Db.t("%s menunggu di depan bengkel") % Db.get_def("vehicle", id).nama, "kendaraan", "naik_level")


func _parkir() -> void:
	if ui.world != null:
		ui.world.refresh_parked()


func _cicil(v: Dictionary) -> void:
	ui.window([Cicil.new(v)], 0, Vector2(460, 300))


## Lembar persetujuan kredit kendaraan.
class Cicil extends HalModal:
	var v: Dictionary

	func _init(v_: Dictionary) -> void:
		super("kredit")
		v = v_
		judul = Db.t("Kredit %s") % v.nama
		ikon = "kendaraan"
		kali = {"k": 6}

	func isi() -> void:
		var j := Kredit.jenis("kendaraan")
		var n := int(v.harga) - Kredit.muka(v.id)
		var c := Kit.card("kartu_pilih", 8)
		add_child(c)
		var k := Kit.col(3)
		c.add_child(k)
		_tenor(k, j, "k")
		var r := Kredit.rencana(s, "kendaraan", n, kali.k)
		k.add_child(Kit.pair(Db.t("Harga"), Fmt.rp(v.harga)))
		k.add_child(Kit.pair(Db.t("Uang muka dibayar sekarang"), Fmt.rp(Kredit.muka(v.id))))
		_rincian(k, j, r)
		var why := Kredit.kendaraan_block(s, v.id)
		var b := Kit.button(Db.t("Saya paham dan setuju"), _ya, "Emas", "dokumen", why)
		b.size_flags_horizontal = SIZE_SHRINK_END
		k.add_child(b)

	func _ya() -> void:
		var why := Kredit.kendaraan(sim, v.id, kali.k)
		if why == "":
			_parkir()
			Sfx.play("naik_level")
			puas(Db.t("%s menunggu di depan bengkel") % v.nama, "kendaraan")
			ui.stack[-1].close()
			var l: Variant = ui.stack.back() if not ui.stack.is_empty() else null
			if l is Layar:
				l.pages[l.index].ulang()
		else:
			coba(why, "")


# ---------------------------------------------------------------- properti
func _properti() -> void:
	add_child(Kit.head(Db.t("Properti")))
	for d in Db.modal.properti:
		if arg != "" and arg != d.id and not (arg == "ruko" and d.id == "kontrakan"):
			continue
		if arg == "" and not Properti.punya(s, d.id):
			continue
		if Properti.punya(s, d.id):
			var p: Dictionary = s.aset.properti[d.id]
			var b := Properti.biaya_rawat(s, d.id)
			add_child(Kit.item(Kit.icon(d.ikon), d.nama, Db.t("Milikmu. Kondisi %d%%. Perkiraan sewa hari ini %s, sudah menghasilkan %s.") % [int(p.kondisi), Fmt.rp(Properti.sewa(s, d.id)), Fmt.rp(int(p.total))], [
				Kit.button(Db.t("Rawat %s") % Fmt.rp_short(b), func(): coba(Properti.rawat(sim, d.id), Db.t("Kembali seperti baru"), "kunci", "bangun"), "Krem", "", "x" if b <= 0 or s.money < b else ""),
				Kit.button(Db.t("Jual"), func(): ui.confirm(Db.t("Jual %s seharga %s? Uang sewanya berhenti.") % [d.nama, Fmt.rp(Properti.harga_jual(s, d.id))], Db.t("Jual"), func(): coba(Properti.jual(sim, d.id), Db.t("Terjual"), "uang")), "Merah")], "kartu_pilih"))
			if d.id == "vila" and arg != "":
				add_child(Kit.item(Kit.icon("tidur"), Db.t("Bermalam di sini"), Db.t("Energi pulih sampai %d%%.") % int(100.0 * Istirahat.TEMPAT.vila), [Kit.button(Db.t("Lihat"), func(): ui.stack[-1].close(); ui.window([HalSinggah.new("vila")], 0, Vector2(470, 220)), "Emas")]))
			continue
		var why := Properti.alasan(s, d.id)
		add_child(Kit.item(Kit.icon(d.ikon), d.nama, Db.t("%s Sewa sekitar %s sehari.") % [d.teks, Fmt.rp(d.sewa)] + ("\n" + why if why != "" else ""), [Kit.button(Fmt.rp_short(d.harga), func(): coba(Properti.beli(sim, d.id), Db.t("%s sekarang milikmu") % d.nama, d.ikon, "naik_level"), "Emas", "", why)], "kartu" if why == "" else "kartu_mati"))
	if arg == "" and Properti.siap(s).properti.is_empty():
		add_child(Kit.label(Db.t("Belum punya properti. Kontrakan dan ruko dijual di Graha Iky, vila di Bukit Kencana."), 12, Kit.SOFT, true))


# ---------------------------------------------------------------- modal usaha
func _modal() -> void:
	add_child(Kit.head(Db.t("Modal usaha")))
	add_child(Kit.label(Db.t("Iky memilih usahanya, kamu memilih risikonya. Modal bisa kembali lebih banyak, bisa juga berkurang. Semakin ia percaya padamu, semakin jujur nasihatnya."), 11, Kit.SOFT, true))
	for u in Db.modal.modal:
		var m := Properti.berjalan(s, u.id)
		var teks := Db.t("%s Hasil %d sampai %d%% dalam %d hari. Peluang rugi sekitar %d%%.") % [u.teks, int(u.hasil[0] * 100), int(u.hasil[1] * 100), int(u.hari), int(round(Properti.risiko(s, u.id) * 100.0))]
		if not m.is_empty():
			add_child(Kit.item(Kit.icon(u.ikon), u.nama, Db.t("Modalmu %s, hasilnya keluar %d hari lagi.") % [Fmt.rp(int(m.n)), maxi(0, int(m.sampai) - s.day)], [], "kartu_pilih"))
			continue
		var kanan := []
		for n in [int(u.min), int(u.maks)]:
			kanan.append(Kit.button(Fmt.rp_short(n), func(): ui.confirm(Db.t("Tanam %s di %s? Uangnya tidak bisa ditarik selama %d hari.") % [Fmt.rp(n), u.nama, int(u.hari)], Db.t("Tanam modal"), func(): coba(Properti.tanam(sim, u.id, n), Db.t("Modalmu mulai bekerja"), u.ikon, "stempel")), "Emas", "", "x" if s.money < n else ""))
		add_child(Kit.item(Kit.icon(u.ikon), u.nama, teks, kanan))


# ---------------------------------------------------------------- armada
func _armada() -> void:
	add_child(Kit.head(Db.t("Sewa armada")))
	add_child(Kit.label(Db.t("Bayu Energi kekurangan kendaraan. Titipkan kendaraanmu sehari, besok pagi pulang bersama bayarannya. Kondisinya berkurang %d%%.") % int(Db.modal.armada.aus), 11, Kit.SOFT, true))
	var ada := false
	for id in Db.modal.armada:
		if id == "aus" or not s.vehicles.has(id):
			continue
		ada = true
		var why := Properti.armada_block(s, id)
		add_child(Kit.item(HalKendaraan.rupa(id, 0.7), Db.get_def("vehicle", id).nama, why if why != "" else Db.t("Kondisi %d%%") % int(s.vehicles[id].kondisi), [Kit.button("+" + Fmt.rp(Properti.upah_armada(s, id)), func(): _titip(id), "Emas", "", why)], "kartu" if why == "" else "kartu_mati"))
	if not ada:
		add_child(Kit.label(Db.t("Yang dicari: pickup, truk, traktor, atau mobil operasional. Kamu belum punya satu pun."), 12, Kit.SOFT, true))


func _titip(id: String) -> void:
	var why := Properti.sewakan(sim, id)
	if why == "":
		_parkir()
	coba(why, Db.t("Sopir Bayu Energi membawa kendaraanmu"), "truk", "mesin")
