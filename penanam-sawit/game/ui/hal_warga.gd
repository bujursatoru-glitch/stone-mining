class_name HalWarga
extends Halaman
## Orang-orang yang dikenal pemain: seberapa dekat, seberapa percaya, apa yang pernah terjadi, dan di mana mereka sekarang.

const PER_HALAMAN := 10
const SARING := [["semua", "Semua"], ["tokoh", "Tokoh"], ["akrab", "Akrab"]]
const SAAT := [["Pagi", 7.5], ["Siang", 12.5], ["Sore", 16.5]]

var orang := ""                     ## yang sedang dilihat, "" berarti daftar
var saring := "semua"
var lembar := 0


func _init() -> void:
	super()
	judul = Db.t("Warga")
	ikon = "teman"


func isi() -> void:
	if orang != "":
		_rinci()
	else:
		_daftar()


func _daftar() -> void:
	var l := s.relations.keys().filter(func(id): return not Db.orang(id).is_empty())
	var n := l.size()
	match saring:
		"tokoh": l = l.filter(func(id): return Db.has_def("npc", id))
		"akrab": l = l.filter(func(id): return Hubungan.teman(s, id) >= 40.0)
	l.sort_custom(func(a, b): return Hubungan.teman(s, a) > Hubungan.teman(s, b) if Hubungan.teman(s, a) != Hubungan.teman(s, b) else a < b)
	var h := Kit.flow(4)
	add_child(h)
	for e in SARING:
		h.add_child(Kit.button(Db.t(e[1]), _saring.bind(e[0]), "Emas" if saring == e[0] else "Krem"))
	h.add_child(Kit.label(Db.t("Kenal %d dari %d orang") % [n, Db.npcs.size() + Db.folk.orang.size()], 11, Kit.SOFT))
	if l.is_empty():
		add_child(Kit.label(Db.t("Belum ada. Sapa orang yang kamu temui di jalan, di pasar, atau di rumahnya."), 12, Kit.SOFT, true))
		return
	lembar = clampi(lembar, 0, (l.size() - 1) / PER_HALAMAN)
	for id in l.slice(lembar * PER_HALAMAN, (lembar + 1) * PER_HALAMAN):
		var d := Db.orang(id)
		var v := Kit.col(2)
		v.size_flags_horizontal = SIZE_SHRINK_END
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		for e in [["hati", Hubungan.teman(s, id), "merah"], ["percaya", Hubungan.percaya(s, id), "biru"]]:
			var r := Kit.row(3)
			r.add_child(Kit.icon(e[0], 0.7))
			r.add_child(Kit.bar(e[1], 100, e[2], 46, 8))
			v.add_child(r)
		add_child(Kit.item(Kit.framed(d.get("sprite", id), "biasa", 40), d.nama, "%s. %s" % [NpcLogic.jabatan(d), _di(id)], [v, Kit.button(Db.t("Lihat"), _lihat.bind(id), "Hijau")]))
	if l.size() > PER_HALAMAN:
		var b := Kit.row(6)
		b.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(b)
		b.add_child(Kit.button(Db.t("Sebelumnya"), _geser.bind(-1), "Krem", "", "x" if lembar == 0 else ""))
		b.add_child(Kit.label("%d/%d" % [lembar + 1, (l.size() - 1) / PER_HALAMAN + 1], 12, Kit.SOFT))
		b.add_child(Kit.button(Db.t("Berikutnya"), _geser.bind(1), "Krem", "", "x" if (lembar + 1) * PER_HALAMAN >= l.size() else ""))


func _di(id: String) -> String:
	if ui.world == null or not ui.world.penduduk.per_id.has(id):
		return ""
	var n: Warga = ui.world.penduduk.per_id[id]
	if n.inside and n.di == n.rumah:
		return Db.t("Sekarang di rumah.")
	return Db.t("Sekarang di %s.") % n.nama_tempat()


func _saring(k: String) -> void:
	saring = k
	lembar = 0
	ulang()


func _geser(n: int) -> void:
	lembar += n
	ulang()


func _lihat(id: String) -> void:
	orang = id
	ulang()


# ---------------------------------------------------------------- satu orang
func _rinci() -> void:
	var d := Db.orang(orang)
	var teman := Hubungan.teman(s, orang)
	var percaya := Hubungan.percaya(s, orang)
	var h := Kit.row(9)
	add_child(h)
	h.add_child(Kit.framed(d.get("sprite", orang), Sapaan.raut(s, orang), 80))
	var v := Kit.col(2)
	h.add_child(v)
	v.add_child(Kit.title(d.nama, 17, Kit.GREEN))
	v.add_child(Kit.label(NpcLogic.jabatan(d), 12, Kit.SOFT, true))
	for e in [["hati", teman, "merah", NpcLogic.bond_name(teman)], ["percaya", percaya, "biru", Hubungan.sebut_percaya(percaya)]]:
		var r := Kit.row(5)
		r.add_child(Kit.icon(e[0], 0.7))
		r.add_child(Kit.bar(e[1], 100, e[2], 90, 9))
		r.add_child(Kit.label(e[3], 11, Kit.SOFT))
		v.add_child(r)
	var hati := Batin.suasana(s, orang)
	var rasa := Kit.row(5)
	rasa.add_child(Kit.icon(hati[1], 0.7))
	rasa.add_child(Kit.label(hati[0], 11, Kit.SOFT))
	v.add_child(rasa)
	v.add_child(Kit.label(_di(orang) + " " + Db.t("Sekarang: %s.") % Batin.alasan(s, orang), 12, Kit.INK, true))
	var b := Kit.flow(5)
	add_child(b)
	var kunci := "orang:" + orang
	b.add_child(Kit.button(Db.t("Hapus tanda") if s.penanda == kunci else Db.t("Tandai di peta"), _tandai.bind(kunci), "Hijau", "peta"))
	b.add_child(Kit.button(Db.t("Semua warga"), _lihat.bind(""), "Krem"))
	for t in Db.cerita.tetap:
		if t.flag == "sahabat_" + orang and Cerita.berlaku(s, t.flag):
			add_child(Kit.item(Kit.icon(t.ikon), t.teks, Db.t("Tanda persahabatan. Berlaku seterusnya."), [], "kartu_pilih"))
	add_child(Kit.head(Db.t("Yang kamu tahu")))
	var suka := Hubungan.suka(orang)
	var tahu: bool = teman >= 40.0 or s.riwayat.get(orang, []).any(func(e): return e[1] == "hadiah" and e[2] == "$item:" + suka)
	add_child(Kit.pair(Db.t("Kesukaan"), Db.items[suka].nama if tahu else Db.t("belum tahu")))
	var pr := Batin.profil(orang)
	add_child(Kit.pair(Db.t("Umur"), Db.t("%d tahun") % pr.umur))
	add_child(Kit.pair(Db.t("Sifat"), ", ".join(pr.watak)))
	if teman >= 10.0:
		add_child(Kit.pair(Db.t("Hobi"), pr.hobi))
		add_child(Kit.pair(Db.t("Tidak suka"), pr.benci))
		add_child(Kit.pair(Db.t("Keadaan ekonomi"), pr.uang))
	if teman >= 20.0:
		add_child(Kit.pair(Db.t("Cita-cita"), pr.cita))
		if not pr.keluarga.is_empty():
			add_child(Kit.pair(Db.t("Serumah dengan"), ", ".join(pr.keluarga.map(func(i): return Db.orang(i).nama))))
	if teman >= 25.0:
		add_child(Kit.pair(Db.t("Biasanya"), _kebiasaan(d)))
	if teman >= 40.0:
		_hubungan()
	else:
		add_child(Kit.label(Db.t("Makin dekat, makin banyak yang diceritakannya: kebiasaan, teman, dan kesukaannya."), 11, Kit.SOFT, true))
	var l := Hubungan.riwayat(s, orang)
	if not l.is_empty():
		add_child(Kit.head(Db.t("Yang pernah terjadi")))
		for e in l:
			add_child(Kit.label(Db.t("Hari %d: %s") % [e[0], e[1]], 12, Kit.INK, true))


## Tempat yang biasa didatanginya pagi, siang, dan sore.
func _kebiasaan(d: Dictionary) -> String:
	var tokoh := Db.has_def("npc", d.id)
	var out := []
	for e in SAAT:
		var at: String = NpcLogic._entri(s, NpcLogic.jadwal(s, d, tokoh), e[1])[1]
		var n := Db.t("rumah") if at in ["rumah", "@rumah"] else (Db.t("jalan") if at.begins_with("patroli:") or at.begins_with("keliling:") or at.begins_with("kendara:") else Tempat.nama(NpcLogic.pokok(at.trim_prefix("dalam:"))))
		if n != "":
			out.append(Db.t(e[0]).to_lower() + " " + n)
	return ", ".join(out)


## Hubungannya dengan warga lain yang paling terasa: yang dekat di atas, yang sedang renggang di bawah beserta soalnya.
func _hubungan() -> void:
	var l := Sosial.terasa(s, orang, 5)
	if l.is_empty(): return
	add_child(Kit.head(Db.t("Hubungan dengan warga lain")))
	for e in l:
		var h: Array = Sosial.HUBUNGAN[e[1]]
		var teks := Db.t(h[0])
		if e[1] == "selisih": teks = "%s: %s" % [teks, Db.kampung.soal.get(Sosial.selisih(s, orang, e[0]).get("s", ""), "...")]
		var r := Kit.row(5)
		r.add_child(Kit.icon(h[1], 0.7))
		var p := Kit.pair(Db.orang(e[0]).nama, teks, Kit.RED if e[1] in ["musuh", "selisih"] else Kit.INK)
		p.size_flags_horizontal = SIZE_EXPAND_FILL
		r.add_child(p)
		add_child(r)


func _tandai(k: String) -> void:
	s.penanda = "" if s.penanda == k else k
	if s.penanda != "":
		puas(Db.t("%s ditandai. Ikuti panah biru.") % Db.orang(orang).nama, "seru")
	ulang()
