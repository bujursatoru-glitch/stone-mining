class_name HpPesan
extends Halaman
## Pesan: percakapan dengan warga dan lembaga, balasan pilihan, dan tautan ke aplikasi lain.

const TAMPIL := 14

var hp: Ponsel
var dari := ""


func _init() -> void:
	super()
	judul = Db.t("Pesan")
	ikon = "pesan"


func mundur() -> bool:
	if dari == "":
		return false
	dari = ""
	ulang()
	return true


func lihat(o: String) -> void:
	dari = o
	for m in Hp.isi_dari(s, o): m.b = true
	ulang()
	hp.ke_bawah()


func isi() -> void:
	if dari != "": _percakapan()
	else: _daftar()


static func muka(s_: GameState, o: String, px: int) -> Control:
	return Kit.icon(Hp.pengirim(o).ikon) if Db.hp.pengirim.has(o) else Kit.framed(Db.rupa(o), Sapaan.raut(s_, o), px)


static func waktu(s_: GameState, m: Dictionary) -> String:
	return Fmt.clock(m.j) if int(m.h) == s_.day else (Db.t("Kemarin") if int(m.h) == s_.day - 1 else Db.t("Hari ke-%d") % int(m.h))


func _daftar() -> void:
	var l := Hp.percakapan(s)
	if l.is_empty():
		add_child(Kit.label(Db.t("Belum ada pesan. Teman yang nomornya kamu simpan akan mengirim kabar, undangan, atau permintaan."), 12, Kit.SOFT, true))
		return
	for o in l:
		var m: Dictionary = Hp.isi_dari(s, o)[-1]
		var n := Hp.belum_dibaca(s, o)
		var t := Hp.teks(s, m)
		var kanan: Array = [Ponsel.Lencana.new(n)] if n > 0 else []
		kanan.append(Kit.button("", lihat.bind(o), "Hijau" if n > 0 else "Krem", "pesan"))
		add_child(Kit.item(muka(s, o, 32), "%s, %s" % [Hp.nama(o), waktu(s, m)], t if t.length() < 58 else t.left(55) + "...", kanan, "kartu_pilih" if n > 0 else "kartu"))


func _percakapan() -> void:
	var h := Kit.row(6)
	add_child(h)
	h.add_child(muka(s, dari, 32))
	var nm := Kit.strong(Hp.nama(dari), 13, Kit.GREEN, true)
	h.add_child(nm)
	if not Db.hp.pengirim.has(dari):
		h.add_child(Kit.button("", func():
			var id := dari
			hp.buka("kontak")
			hp.halaman().lihat(id), "Hijau", "telepon"))
	var l := Hp.isi_dari(s, dari)
	if l.is_empty():
		add_child(Kit.label(Db.t("Belum ada pesan dari %s. Telepon saja kalau perlu.") % Hp.nama(dari), 12, Kit.SOFT, true))
		return
	var hari := -1
	for m in l.slice(-TAMPIL):
		if int(m.h) != hari:
			hari = int(m.h)
			var t := Kit.label(HalAgenda.nama_hari(s, hari) if hari >= s.day else (Db.t("Kemarin") if hari == s.day - 1 else Db.t("Hari ke-%d") % hari), 10, Kit.SOFT)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			add_child(t)
		_balon(Hp.teks(s, m), Fmt.clock(m.j), false)
		if int(m.r) >= 0:
			var b: Array = Hp.def(m.k).balas[int(m.r)]
			_balon(b[0], "", true)
			_balon(b[1], "", false)
		var app: String = Hp.def(m.k).get("buka", "")
		if app != "" and m == l[-1]:
			var a: Array = Ponsel.APLIKASI.filter(func(e): return e[0] == app)[0]
			add_child(Kit.button(Db.t("Buka %s") % Db.t(a[1]), func(): hp.buka(app), "Emas", a[2]))
	for i in Hp.balasan(s, l[-1]).size():
		var b := Kit.button(Hp.balasan(s, l[-1])[i][0], _balas.bind(l[-1], i), "Emas" if i == 0 else "Krem")
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 190
		b.size_flags_horizontal = SIZE_SHRINK_END
		add_child(b)


func _balas(m: Dictionary, i: int) -> void:
	Hp.balas(sim, m, i)
	Sfx.play("ketik", 0.8)
	ulang()
	hp.ke_bawah()


## Balon ucapan: kiri untuk mereka, kanan untuk pemain.
func _balon(teks: String, jam: String, kanan: bool) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ponsel._gaya(Color("cfe3bd") if kanan else Color("fffaf0"), 8, 1, Color("a9c190") if kanan else Color("d8c8a2"), 6))
	p.size_flags_horizontal = SIZE_SHRINK_END if kanan else SIZE_SHRINK_BEGIN
	p.mouse_filter = MOUSE_FILTER_PASS
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var l := Kit.label(teks, 12, Kit.INK, true)
	var lebar := l.get_theme_font("font").get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 4.0
	l.custom_minimum_size.x = minf(212.0, maxf(30.0, lebar))
	v.add_child(l)
	if jam != "":
		var j := Kit.label(jam, 9, Kit.SOFT)
		j.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_child(j)
	add_child(p)
