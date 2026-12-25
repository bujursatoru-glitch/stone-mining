class_name HalAcara
extends Halaman
## Satu acara yang sedang berlangsung: ceritanya, bagian yang bisa dikerjakan pemain, jajanan, permainan, dan siapa saja yang datang.

var id := ""


func _init(id_: String) -> void:
	super()
	id = id_
	var d := Acara.def(id)
	judul = d.nama
	ikon = d.ikon


func isi() -> void:
	var a := Acara.lengkap(s, id)
	var h := Kit.row(9)
	add_child(h)
	var o := Db.orang(a.get("pemimpin", ""))
	var rupa: String = o.get("sprite", a.get("pemimpin", ""))
	if Art.has("potret/%s/biasa" % rupa):
		h.add_child(Kit.framed(rupa, "senang", 56))
	var v := Kit.col(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Kit.label(a.get("teks", ""), 12, Kit.INK, true))
	v.add_child(Kit.label(Db.t("Pukul %s sampai %s, %s.") % [Fmt.clock(a.jam[0]), Fmt.clock(a.jam[1]), Acara.di(a)], 11, Kit.SOFT, true))
	if a.get("rekaan", false):
		add_child(Kit.label(Kunjungan.catatan(), 11, Kit.SOFT, true))
	if a.has("rancang"):
		add_child(Kit.item(Kit.icon(a.bahas.ikon), a.bahas.judul, a.bahas.teks, [], "kartu_pilih"))
	elif a.has("bahas"):
		var ket := Db.t("Yang dibahas bulan ini. Keputusannya berlaku mulai besok.")
		if a.get("aksi", false):
			ket = Db.t("Yang disuarakan warga. Kesepakatannya berlaku mulai besok, selama sebulan.")
		elif a.get("rekaan", false):
			ket = Db.t("Titipan warga dicatat petugas protokol. Tindak lanjutnya terasa mulai besok.")
		add_child(Kit.item(Kit.icon(a.bahas.ikon), a.bahas.judul, ket, [], "kartu_pilih"))
	var t := Acara.tambahan(s, id)
	if not t.is_empty():
		add_child(Kit.item(Kit.icon(t.ikon), Db.t("Berkat bantuanmu"), t.teks, [], "kartu_pilih"))
	_bagian(a)
	_lomba(a)
	_jajan(a)
	_permainan(a)
	_tamu(a)


## Yang bisa dikerjakan pemain di acara ini.
func _bagian(a: Dictionary) -> void:
	kaki = []
	if not a.has("ikut"):
		return
	add_child(Kit.head(Db.t("Bagianmu")))
	for l in (a.bahas.langkah if a.get("bahas", {}).has("langkah") else a.ikut.langkah):
		var h := Kit.row(6)
		h.add_child(Kit.icon(l.ikon, 0.7))
		h.add_child(Kit.label(l.teks, 12, Kit.INK, true))
		add_child(h)
	var why := Acara.bisa(s, id)
	var biaya := int(a.ikut.get("biaya", 0))
	add_child(Kit.label(why if why != "" else Db.t("Energi %d.") % int(a.ikut.get("energi", 0)) + (" " + Db.t("Iuran %s.") % Fmt.rp(biaya) if biaya > 0 else ""), 11, Kit.RED if why != "" and not Acara.sudah(s, id) else Kit.SOFT, true))
	if why == "":
		kaki = [[Db.t("Ikut, %s") % Fmt.rp(biaya) if biaya > 0 else Db.t("Ikut"), _ikut, "Emas", "cek"]]


func _ikut() -> void:
	var why := Acara.ikut(sim, id)
	if why != "":
		coba(why, "")
		return
	Sfx.play("misi", 0.7)
	while ui.busy():
		ui.closed(ui.stack[-1])


## Lomba tandan: papan nilai peserta dan tombol untuk mengikutkan tandan terbaik di tas.
func _lomba(a: Dictionary) -> void:
	if not a.has("lomba"):
		return
	var lomba := Acara.lomba(s, id)
	add_child(Kit.head(lomba.judul))
	add_child(Kit.label(lomba.teks, 11, Kit.SOFT, true))
	var papan := Acara.papan_lomba(s, id)
	for i in papan.size():
		var aku: bool = papan[i][0] == ""
		add_child(Kit.item(Kit.framed(Db.rupa(papan[i][0]), "senang" if i == 0 else "biasa", 28), "%d. %s" % [i + 1, s.player_name if aku else Db.orang(papan[i][0]).nama], Db.t("Nilai %s") % Fmt.dec(papan[i][1]), [Kit.icon("piala" if i == 0 else "medali")] if i < lomba.hadiah.size() else [], "kartu_pilih" if aku else "kartu"))
	if Acara.juara(s, id) > 0 or not Acara.berlangsung(s, id):
		return
	var l := Acara.tandan(s)
	var teks := Db.t("Bawa tandan hasil panenmu dulu.")
	if not l.is_empty():
		teks = Db.t("Terbaik di tasmu: %s, mutu %s, nilai %s") % [Mutation.label(l.m), l.q, Fmt.dec(Acara.nilai_tandan(l))]
	add_child(Kit.item(Kit.icon("tbs_matang"), Db.t("Ikutkan tandanmu"), teks, [Kit.button(Db.t("Ikutkan"), _ikutkan, "Emas", "piala", "x" if l.is_empty() else "")], "kartu_pilih"))


func _ikutkan() -> void:
	var why := Acara.ikut_lomba(sim, id)
	if why != "":
		coba(why, "")
		return
	var j := Acara.juara(s, id)
	Sfx.play("misi" if j <= 3 else "betul", 0.7)
	ui.toast(Db.t("Juara %d! Hadiahnya sudah masuk.") % j if j <= Acara.lomba(s, id).hadiah.size() else Db.t("Peringkat %d. Jurinya bilang tahun depan lebih galak lagi.") % j, "piala")
	ulang()


func _jajan(a: Dictionary) -> void:
	if not a.has("jajan"):
		return
	add_child(Kit.head(Db.t("Jajanan")))
	var f := Kit.flow(5)
	add_child(f)
	for i in a.jajan.size():
		var j: Array = a.jajan[i]
		var harga := Acara.harga_jajan(s, id, i)
		f.add_child(Kit.button("%s  %s" % [Db.items[j[0]].nama, Fmt.rp(harga)], _beli.bind(i), "Krem", j[0] if Art.has("ikon/" + j[0]) else "makan", "x" if s.money < harga else ""))


func _beli(i: int) -> void:
	var j: Array = Acara.def(id).jajan[i]
	coba(Acara.jajan(sim, id, i), Db.t("%s masuk tas") % Db.items[j[0]].nama, j[0] if Art.has("ikon/" + j[0]) else "tas")


func _permainan(a: Dictionary) -> void:
	if not a.has("main"):
		return
	var m: Dictionary = a.main
	var sisa := Acara.sisa_main(s, id)
	add_child(Kit.head(m.judul))
	add_child(Kit.item(Kit.icon("piala"), Db.t("Hadiah: %s") % ", ".join(m.hadiah.map(func(e): return (Db.items[e[1]].nama as String).to_lower())), "%s %s" % [m.teks, Db.t("Sisa %d kali.") % sisa],
		[Kit.button(Db.t("Main %s") % Fmt.rp(m.harga), _main, "Emas", "", "x" if sisa <= 0 or s.money < int(m.harga) else "")]))


func _main() -> void:
	var why := Acara.main(sim, id)
	if why != "":
		coba(why, "")
		return
	var m: Dictionary = Acara.def(id).main
	Gim.buka(ui, m.gim, m.isi, func(n: float):
		var h := Acara.hadiah(sim, id, n)
		if h.is_empty():
			ui.toast(Db.t("Nyaris. Kata penjaganya, semua orang juga bilang begitu."), "seru")
		else:
			Sfx.play("misi", 0.7)
			ui.toast(Db.t("Menang %d %s!") % [h[1], Db.items[h[0]].nama], h[0] if Art.has("ikon/" + h[0]) else "piala")
		if is_inside_tree():
			ulang())


## Wajah-wajah yang datang hari ini.
func _tamu(a: Dictionary) -> void:
	var l: Array = Acara.peserta(s, a).keys()
	if l.is_empty():
		return
	add_child(Kit.head(Db.t("Yang datang: %d orang") % l.size()))
	var f := Kit.flow(4)
	add_child(f)
	for i in l.slice(0, 14):
		var o := Db.orang(i)
		var rupa: String = o.get("sprite", i)
		if Art.has("potret/%s/biasa" % rupa):
			var p := Kit.framed(rupa, "senang" if Hubungan.teman(s, i) >= 40.0 else "biasa", 32)
			p.tooltip_text = o.nama
			p.mouse_filter = MOUSE_FILTER_STOP
			f.add_child(p)
