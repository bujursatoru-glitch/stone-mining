class_name Meja
extends Control
## Layar kerja & ekonomi: bahan ajar, masak, warung, jurnal, berkas, ikan, tagihan malam, ringkasan hari.

signal usai(r: Variant)
var u: Node
var bot := false
var _batal := Callable()        # dijalankan tombol kembali Android; kosong bila layar ini wajib diselesaikan
const WARUNG := [["Beras 1 kg", 15000, "tas.beras:+3", "Tiga kali masak"], ["Telur 3 butir", 7500, "tas.lauk:+2", "Dua kali lauk"], ["Tempe dan sayur", 9000, "tas.lauk:+2", "Dua kali lauk"], ["Bekal roti dan air", 8000, "tas.bekal:+1", "Disimpan di Tas, dimakan kapan saja"], ["Nasi bungkus", 13000, "energi:+26;stres:-3;flag:makan_malam", "Dimakan sekarang"], ["Kopi seduh", 3000, "energi:+8", "Kepala lebih ringan"], ["Bensin 1 botol", 12000, "bensin:+34", "Kira-kira dua hari pulang pergi"], ["Kerupuk untuk kelas", 5000, "flag:kerupuk", "Kejutan kecil untuk VIII-B"]]
const IKON_WARUNG := ["beras", "mangkuk", "mangkuk", "tas", "mangkuk", "mangkuk", "bensin", "kotak"]
const TAGIHAN := [{"id": "obat", "n": "Obat Ibu", "h": 120000, "dari": 1, "k": "Persediaan di kampung tinggal beberapa hari."}, {"id": "listrik", "n": "Token listrik", "h": 22500, "dari": 1, "k": "Meteran rumah kontrakan sudah berbunyi."}, {"id": "sewa", "n": "Sisa sewa kontrakan", "h": 150000, "dari": 2, "k": "Pemilik rumah sudah dua kali bertanya baik-baik."}]
const BERKAS := {"pilah": [{"judul": "Berkas penilaian administrasi", "p": "Letakkan tiap dokumen ke map yang benar.", "b": ["Pembelajaran", "Kesiswaan", "Keuangan"], "i": [["Modul ajar kelas VIII", 0], ["Daftar hadir VIII-B", 1], ["Kuitansi kapur dan spidol", 2], ["Jurnal mengajar minggu ini", 0], ["Surat izin Putri", 1], ["Rekap honor bulan berjalan", 2], ["Kisi-kisi ulangan", 0], ["Buku catatan wali kelas", 1]]}, {"judul": "Map lama di lemari", "p": "Yang ini dari tahun-tahun lalu. Tetap harus rapi.", "b": ["Pembelajaran", "Kesiswaan", "Keuangan"], "i": [["Usulan perbaikan atap (ketiga)", 2], ["Data alamat murid", 1], ["Program semester", 0], ["Tagihan listrik sekolah", 2], ["Prestasi voli tingkat kecamatan", 1], ["Catatan supervisi Bu Indah", 0]]}]}
const IKAN := {"pilah": [{"judul": "Memilah ikan", "p": "25 cm ke atas dijual, 10 sampai 24 cm dijemur, di bawah 10 cm dilepas lagi.", "b": ["Dijual", "Dijemur", "Dilepas"], "i": [["Haruan 34 cm", 0], ["Sepat 14 cm", 1], ["Anak haruan 7 cm", 2], ["Baung 41 cm", 0], ["Papuyu 12 cm", 1], ["Sepat 8 cm", 2], ["Haruan 25 cm", 0]]}, {"judul": "Keranjang kedua", "p": "Aturannya sama. Pengepul datang sebentar lagi.", "b": ["Dijual", "Dijemur", "Dilepas"], "i": [["Baung 24 cm", 1], ["Papuyu 9 cm", 2], ["Haruan 29 cm", 0], ["Sepat 16 cm", 1], ["Baung 52 cm", 0], ["Anak baung 6 cm", 2]]}]}

func siapkan(utama: Node) -> void: u = utama; set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Ui.tema(); mouse_filter = MOUSE_FILTER_IGNORE; visible = false
func _buka(c: Control, batal := Callable()) -> void:
	Ui.bersih(self); add_child(c); visible = true; _batal = batal
	if not Setelan.sentuh():
		var b := u.menu._tombol_pertama(c) as Button
		if b: Ui.fokus(b)
func _tutup(r: Variant = null) -> void: Ui.bersih(self); visible = false; _batal = Callable(); usai.emit(r)
func kembali() -> void: if visible and _batal.is_valid(): _batal.call()
func _tunggu(ot: Callable) -> Variant:
	if bot: _bot(ot)
	return await usai
func _bot(ot: Callable) -> void: await get_tree().process_frame; await get_tree().process_frame; ot.call()
func _lembar(j: String, sub: String, lebar := 720, batal := Callable()) -> VBoxContainer:
	## susunan baru dari layar yang sama tidak memudar lagi, supaya tidak berkedip tiap kali disentuh
	var p := Ui.panel(26); p.custom_minimum_size.x = lebar; var v := Ui.vbox(12); p.add_child(v); v.add_child(Ui.judul(j)); if sub: v.add_child(Ui.label(sub, 17, Ui.REDUP, "Jakarta-Regular", true))
	_buka(Ui.tengah(p, .5, not visible), batal); return v

func daftar_tagihan() -> Array: return TAGIHAN.filter(func(t): return Game.S.hari >= t.dari and not Game.S.tagihan.get(t.id, false))

# ---------- pagi: bahan ajar ----------
func bahan_ajar() -> void:
	var m: Dictionary = u.mapel_data(); var s := {"topik": (int(Game.S.hari) - 1) % m.topik.size(), "media": 0, "fokus": 0}
	var media := [["Papan tulis saja", "Gratis, selalu bisa diandalkan"], ["Lembar latihan fotokopi", "Perlu 1 paket (kamu punya %d)" % int(Game.S.tas.fotokopi)], ["Benda dari rumah dan halaman", "Energi -6, murid lebih tertarik"]]; var fokus := [["Contoh dari kehidupan murid", "Minat naik"], ["Rangkuman yang ringkas", "Pemahaman lebih merata"], ["Soal bertingkat", "Umpan balik lebih tajam"]]
	var g := {}
	g.f = func():
		var v := _lembar("Menyiapkan bahan ajar", "%s kelas VIII-B. %s" % [Game.mapel(), m.tujuan], 820, func(): _tutup(false)); v.add_child(Ui.mini("Topik hari ini")); var h := Ui.hbox(8); v.add_child(h)
		for i in m.topik.size(): h.add_child(Ui.isi(_pil(m.topik[i], func(): s.topik = i; g.f.call(), s.topik == i)))
		for z in [["Media", media, "media"], ["Pendekatan", fokus, "fokus"]]:
			v.add_child(Ui.mini(z[0])); var h2 := Ui.hbox(8); v.add_child(h2)
			for i in 3: var b := _pil("%s\n%s" % z[1][i], func(): s[z[2]] = i; g.f.call(), s[z[2]] == i); b.disabled = z[2] == "media" and i == 1 and Game.S.tas.fotokopi < 1; h2.add_child(Ui.isi(b))
		var hb := Ui.hbox(); v.add_child(hb); hb.add_child(Ui.isi(Ui.tombol("Nanti saja", func(): _tutup(false)))); hb.add_child(Ui.isi(Ui.tombol("Siapkan (25 menit)", func(): _tutup(true), true)))
	g.f.call(); var ok: bool = await _tunggu(func(): _tutup(true))
	if not ok: return
	if s.media == 1: Game.S.tas.fotokopi -= 1
	Game.S.siap = {"hari": Game.S.hari, "topik": s.topik, "media": s.media, "fokus": s.fokus}; await u.lewat_waktu(25, "Kamu menulis rencana mengajar di bawah lampu.", "sit_write"); Game.ubah("energi", -4.0 - (6.0 if s.media == 2 else 0.0)); Game.ubah("mengajar", 1); Game.notif.emit("Bahan ajar siap: " + str(m.topik[s.topik]), "baik")
	if Game.S.aktif == "hari1": Game.misi_ke("hari1", 1)

func _pil(t: String, cb: Callable, on: bool) -> Button:
	var b := Ui.opsi(t, cb)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size", 16)
	if on:
		b.add_theme_stylebox_override("normal", Ui.kotak(Color(Ui.KUNYIT, .20), 12, 12, Ui.KUNYIT, 2))
		b.add_theme_stylebox_override("hover", Ui.kotak(Color(Ui.KUNYIT, .26), 12, 12, Ui.KUNYIT, 2))
	return b

# ---------- masak ----------
func masak() -> void:
	var t: Dictionary = Game.S.tas; var v := _lembar("Dapur", "Beras untuk %d kali masak, lauk untuk %d kali makan." % [int(t.beras), int(t.lauk)], 560, func(): _tutup(-1))
	for x in [["Nasi dan lauk", t.beras > 0 and t.lauk > 0, 0, "Energi +30"], ["Nasi dan sambal saja", t.beras > 0, 1, "Energi +17"], ["Minum air putih lalu tidur-tiduran", true, 2, "Energi +4, pikiran lebih berat"]]: var b := Ui.tombol("%s   (%s)" % [x[0], x[3]], func(): _tutup(x[2])); b.disabled = not x[1]; v.add_child(b)
	v.add_child(Ui.tombol("Batal", func(): _tutup(-1))); var r: int = await _tunggu(func(): _tutup(0 if t.beras > 0 and t.lauk > 0 else 1 if t.beras > 0 else 2))
	if r < 0: return
	if r < 2: t.beras -= 1
	if r == 0: t.lauk -= 1
	await u.lewat_waktu(20 if r < 2 else 8, ["Nasi hangat, lauk sederhana. Cukup.", "Sambalnya pedas. Nasinya jadi terasa banyak.", "Air putih juga mengisi, sebentar."][r], ""); Game.ubah("energi", [30, 17, 4][r]); Game.ubah("stres", [-4, 0, 4][r]); Game.set_flag("makan_%d_%s" % [Game.S.hari, "pagi" if Game.S.jam < 12 else "malam"])

# ---------- warung ----------
func warung() -> void:
	var g := {}; var sk := [0, null]      # letak gulir daftar dagangan, dipertahankan sesudah membeli
	g.f = func():
		var v := _lembar("Warung Acil Imah", "Uangmu %s. Beras %d, lauk %d, bensin %d%%." % [Game.rp(Game.S.uang), int(Game.S.tas.beras), int(Game.S.tas.lauk), int(Game.S.bensin)], 700, func(): _tutup()); var b := Ui.vbox(6); var s := Ui.gulir(b); s.custom_minimum_size.y = 380; v.add_child(s); sk[1] = s
		for x in WARUNG:
			var h := Ui.hbox(14)
			b.add_child(h)
			var ik := Ui.Ikon.new(IKON_WARUNG[WARUNG.find(x)], 28, Ui.KUNYIT)
			ik.size_flags_vertical = SIZE_SHRINK_CENTER
			h.add_child(ik)
			var vv := Ui.vbox(0)
			h.add_child(Ui.isi(vv))
			vv.add_child(Ui.label(x[0], 18, Ui.KERTAS, "Jakarta-SemiBold"))
			vv.add_child(Ui.mini(x[3]))
			var t := Ui.tombol(Game.rp(x[1]), func():
				sk[0] = s.scroll_vertical
				if Game.uang(-x[1], x[0]): Game.jalankan(x[2])
				g.f.call()); t.custom_minimum_size.x = 150; t.disabled = Game.S.uang < x[1]; h.add_child(t)
		v.add_child(Ui.tombol("Selesai belanja", func(): _tutup(), true))
		if sk[0] > 0: s.get_v_scroll_bar().changed.connect(func(): s.scroll_vertical = sk[0], CONNECT_ONE_SHOT)
	g.f.call()
	await _tunggu(func():
		if Game.S.uang > 60000: Game.uang(-7500, "Telur 3 butir"); Game.jalankan("tas.lauk:+2")
		_tutup()); Game.waktu(6)

# ---------- jurnal ----------
func jurnal() -> void:
	var r: Dictionary = Game.S.hasil.get(str(int(Game.S.hari)), {}); if r.is_empty(): Game.notif.emit("Belum ada pelajaran untuk dicatat hari ini.", "info"); return
	var n := {"hadir": 0, "izin": 0, "alpa": 0}; var g := {}; var ct := ["Anak-anak aktif, tetapi beberapa masih perlu dibantu di bagian awal.", "Pelajaran berjalan sesuai rencana.", "Kelas belum tuntas. Saya perlu mengulang dengan contoh lain."]; var s := {"c": -1}
	g.f = func():
		var p := Ui.kertas(30); p.custom_minimum_size.x = 780; var v := Ui.vbox(10); p.add_child(v); v.add_child(Ui.label("Jurnal Mengajar", 30, Ui.TINTA, "Lora-SemiBold")); v.add_child(Ui.label("%s, hari ke-%d   |   %s   |   VIII-B" % [Game.nama_hari(), Game.S.hari, Game.mapel()], 17, Color("55604f"))); v.add_child(Ui.label("Topik: %s.  Metode: %s." % [r.topik, r.metode], 24, Ui.TINTA, "Kalam", true)); v.add_child(Ui.label("Isi jumlah murid sesuai presensi tadi pagi (total 10).", 16, Color("55604f"))); var h := Ui.hbox(20); v.add_child(h)
		for k: String in n:
			var hh := Ui.hbox(6)
			h.add_child(hh)
			hh.add_child(Ui.label(k.capitalize(), 19, Ui.TINTA, "Jakarta-SemiBold"))
			for d: int in [-1, 1]:
				if d == 1:
					var l := Ui.label(str(n[k]), 28, Color("a33c2a"), "Kalam")
					l.custom_minimum_size.x = 38
					l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					hh.add_child(l)
				var b := Ui.tombol("+" if d > 0 else "-", func(): n[k] = clampi(n[k] + d, 0, 10); g.f.call()); b.custom_minimum_size = Vector2(52, 48); hh.add_child(b)
		v.add_child(Ui.label("Catatan", 16, Color("55604f"))); for i in 3: v.add_child(_pil(ct[i], func(): s.c = i; g.f.call(), s.c == i))
		var ck := Ui.tombol("Tanda tangan", func():
			if n.hadir + n.izin + n.alpa != 10: Game.notif.emit("Jumlahnya belum 10.", "buruk"); return
			if s.c < 0: Game.notif.emit("Pilih catatan yang paling jujur.", "buruk"); return
			_tutup(true), true); var hj := Ui.hbox(); v.add_child(hj); hj.add_child(Ui.isi(Ui.tombol("Nanti saja", func(): _tutup(false)))); hj.add_child(Ui.isi(ck)); ck.size_flags_stretch_ratio = 1.8; _buka(Ui.tengah(p, .55, not visible), func(): _tutup(false))
	g.f.call(); var tulis: bool = await _tunggu(func(): n.hadir = r.hadir; n.izin = r.izin; n.alpa = r.alpa; s.c = 0; _tutup(true))
	if not tulis: return
	var pas: bool = n.hadir == r.hadir and n.izin == r.izin and n.alpa == r.alpa; var jujur: bool = (s.c == 1 and r.skor >= .75) or (s.c == 0 and r.skor >= .45) or (s.c == 2 and r.skor < .6)
	Game.S.jurnal.append({"hari": Game.S.hari, "topik": r.topik, "metode": r.metode, "hadir": n.hadir, "izin": n.izin, "alpa": n.alpa, "catatan": ct[s.c]}); await u.lewat_waktu(20, "", "sit_write"); Game.ubah("reputasi", (4 if pas else -3) + (2 if jujur else 0), false); Game.ubah("energi", -4)
	if not pas: Game.notif.emit("Angka hadir tidak cocok dengan presensi. Bu Ratna akan bertanya.", "buruk"); Game.ubah_rel("ratna", -2)
	else: Game.ubah_rel("ratna", 1)
	Game.set_flag("jurnal_%d" % Game.S.hari)

func pilah(d: Dictionary) -> float:
	var a := Aktivitas.buat("pilah", d, 7 + int(Game.S.hari)); _buka(a); a.mouse_filter = MOUSE_FILTER_STOP; if bot: u.bot_aktivitas(a)
	var s: float = await a.selesai; _tutup(); return s

# ---------- malam ----------
func malam() -> void:
	var s := {"bayar": {}, "koreksi": true}; var r: Dictionary = Game.S.hasil.get(str(int(Game.S.hari)), {}); var bisa: bool = not r.is_empty() and not Game.flag("koreksi_%d" % Game.S.hari); s.koreksi = bisa and Game.S.energi > 12; var g := {}
	g.f = func():
		var tot := 0; for t in daftar_tagihan(): if s.bayar.get(t.id, false): tot += t.h
		var v := _lembar("Meja kerja, %s" % Game.jam_teks(), "Uangmu %s. Honor yang belum dibayar %s." % [Game.rp(Game.S.uang), Game.rp(int(Game.S.honor.tertunda))], 760, func(): _tutup(false)); if bisa: v.add_child(_pil("Periksa latihan anak-anak   (30 menit, energi -8, pemahaman kelas naik)", func(): s.koreksi = not s.koreksi; g.f.call(), s.koreksi))
		var tg := daftar_tagihan(); v.add_child(Ui.label("Yang harus dipikirkan", 19, Ui.KUNYIT, "Jakarta-Bold")); if tg.is_empty(): v.add_child(Ui.mini("Tidak ada tagihan. Malam yang jarang."))
		for t in tg: var on: bool = s.bayar.get(t.id, false); var b := _pil("%s   %s   %s\n%s" % [t.n, Game.rp(t.h), "BAYAR SEKARANG" if on else "tunda", t.k], func(): s.bayar[t.id] = not on; g.f.call(), on); b.disabled = not on and Game.S.uang - tot < t.h; v.add_child(b)
		v.add_child(Ui.label("Sisa setelah malam ini: %s" % Game.rp(Game.S.uang - tot), 22, Ui.KERTAS, "Jakarta-Bold")); var h := Ui.hbox(); v.add_child(h); h.add_child(Ui.isi(Ui.tombol("Nanti", func(): _tutup(false)))); h.add_child(Ui.isi(Ui.tombol("Kerjakan", func(): _tutup(true), true)))
	g.f.call()
	var ok: bool = await _tunggu(func():
		for t in daftar_tagihan(): if t.id != "sewa" and Game.S.uang > t.h + 25000: s.bayar = {t.id: true}
		_tutup(true))
	if not ok: return
	for t in daftar_tagihan():
		if s.bayar.get(t.id, false) and Game.uang(-t.h, t.n): Game.S.tagihan[t.id] = true; Game.set_flag("bayar_" + t.id); Game.ubah("stres", -5); if t.id == "obat": Game.set_flag("obat_terkirim"); Game.pesan("ibu", "Uangnya sudah sampai, Nak. Ibu beli obatnya sekarang. Kamu sudah makan?")
	if s.koreksi:
		await u.lewat_waktu(30, "Sepuluh buku. Tulisan Sari paling kecil, jawaban Dimas paling panjang.", "sit_write"); Game.ubah("energi", -8); Game.ubah("mengajar", 2); Game.set_flag("koreksi_%d" % Game.S.hari); for m in Game.MURID: Game.S.murid[m].paham = minf(100, Game.S.murid[m].paham + 1.5)
		Game.notif.emit("Latihan selesai diperiksa.", "baik")
	Game.set_flag("malam_%d" % Game.S.hari)

func ringkasan() -> void:
	var S := Game.S
	var ma := 0
	var ke := 0
	for b in S.buku:
		if int(b[0]) == S.hari:
			if b[2] > 0:
				ma += int(b[2])
			else: ke += int(b[2])
	var r: Dictionary = S.hasil.get(str(int(S.hari)), {}); var v := _lembar("Hari ke-%d selesai" % S.hari, r.get("kenangan", "Hari ini tidak ada pelajaran yang sempat kamu berikan."), 640); var g := Ui.grid(2, 8); v.add_child(g)
	for x in [["Uang masuk", Game.rp(ma)], ["Uang keluar", Game.rp(ke)], ["Sisa di dompet", Game.rp(S.uang)], ["Honor belum dibayar", Game.rp(int(S.honor.tertunda))], ["Suasana kelas", ["Belum mengajar", "Perlu diulang", "Cukup baik", "Hidup dan hangat"][0 if r.is_empty() else (1 if r.skor < .5 else 2 if r.skor < .78 else 3)]], ["Rata-rata pemahaman", "%d dari 100" % int(rata("paham"))], ["Tagihan tertunda", str(daftar_tagihan().size())]]: g.add_child(Ui.isi(Ui.label(x[0], 18, Ui.REDUP))); var l := Ui.label(x[1], 19, Ui.KERTAS, "Jakarta-SemiBold"); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; g.add_child(Ui.isi(l))
	v.add_child(Ui.tombol("Lanjut", func(): _tutup(), true)); await _tunggu(func(): _tutup())

func rata(k: String) -> float:
	var t := 0.0
	for m in Game.MURID:
		t += float(Game.S.murid[m][k])
	return t / Game.MURID.size()
