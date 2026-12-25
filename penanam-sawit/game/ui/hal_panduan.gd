class_name HalPanduan
extends Halaman
## Cara bermain. Isinya mengikuti profil kontrol: papan ketik untuk PC, analog dan tombol untuk Android.

var pc := true


func _init() -> void:
	super()
	pc = not Settings.use_touch()
	judul = Db.t("Cara bermain")
	ikon = "tanya"
	kaki = [[Db.t("Mengerti"), func(): ui.stack[-1].close(), "Emas", "cek"]]


func isi() -> void:
	Settings.values["panduan_pc" if pc else "panduan_sentuh"] = true
	Settings.save()
	if pc:
		add_child(_tengah(Kit.title(Db.t("SELAMAT DATANG DI VERSI PC"), 20, Kit.GREEN)))
		var K := Settings.key_name
		_baris([[K.call("atas"), K.call("kiri"), K.call("bawah"), K.call("kanan")]], Db.t("Gunakan WASD untuk bergerak."))
		_baris([[K.call("kanan"), K.call("kanan")]], Db.t("Tekan dua kali tombol arah untuk berlari."))
		_baris([[K.call("interaksi")]], Db.t("Tekan E untuk berinteraksi dengan NPC dan objek."))
		_baris([[K.call("tas")]], Db.t("Tekan I untuk membuka inventory."))
		_baris([[K.call("peta")]], Db.t("Tekan M untuk melihat peta."))
		_baris([[K.call("menu")]], Db.t("Tekan ESC untuk membuka menu."))
		add_child(Kit.head(Db.t("Tombol lain")))
		_baris([[Db.t("Spasi")]], Db.t("Pakai alat pada pohon di dekatmu. Di kendaraan: klakson."))
		_baris([[K.call("lari")]], Db.t("Tahan untuk berlari."))
		_baris([[K.call("kendaraan")]], Db.t("Naik atau turun kendaraan."))
		_baris([[K.call("misi")]], Db.t("Buka daftar misi."))
		_baris([["1"], ["8"]], Db.t("Pilih alat."))
		add_child(Kit.label(Db.t("Tetikus hanya untuk menu dan untuk mengeklik benda yang sudah terjangkau. Semua tombol bisa diganti di Pengaturan."), 11, Kit.SOFT, true))
	else:
		add_child(_tengah(Kit.title(Db.t("SELAMAT DATANG"), 20, Kit.GREEN)))
		for d in [["joy", Db.t("Geser analog di kiri bawah untuk berjalan.")], ["lari", Db.t("Ketuk tombol lari untuk terus berlari, atau tahan selama kamu mau.")], ["bicara", Db.t("Tombol besar untuk bicara, membuka pintu, dan membaca papan.")],
			["cangkul", Db.t("Tombol alat menggarap pohon di dekatmu. Tahan untuk memilih alat.")], ["kendaraan", Db.t("Tombol kendaraan untuk naik dan turun.")], ["tas", Db.t("Tombol tas membuka barang bawaan. Peta kecil di kanan atas bisa disentuh.")]]:
			var c := Kit.card("kartu", 5)
			var h := Kit.row(8)
			c.add_child(h)
			if d[0] == "joy":
				var j := Kit.picture("ui/joy_alas", 0.4)
				j.custom_minimum_size = Vector2(30, 30)
				h.add_child(j)
			else:
				h.add_child(Kit.icon(d[0]))
			h.add_child(Kit.label(d[1], 12, Kit.INK, true))
			add_child(c)
	if Game.sim != null and ui.world != null:
		_latihan()


## Empat belas langkah bersama Pak Tani, yang sudah dan yang belum. Bisa diulang kapan saja.
func _latihan() -> void:
	var st := Game.sim.s
	add_child(Kit.head(Db.t("Latihan bersama Pak Tani")))
	var i := 0
	var jalan := Latihan.aktif(st)
	for l in Latihan.langkah():
		var c := Kit.card("kartu_pilih" if jalan and i == int(st.latihan.i) else "kartu", 5)
		var h := Kit.row(8)
		c.add_child(h)
		h.add_child(Kit.icon("cek" if st.latihan.get("tamat", false) or jalan and i < int(st.latihan.i) else l.ikon, 0.8))
		var v := Kit.col(0)
		h.add_child(v)
		v.add_child(Kit.strong("%d. %s" % [i + 1, l.judul], 12))
		v.add_child(Kit.label(Latihan.cara(l, not pc, Settings.key_name), 11, Kit.SOFT, true))
		add_child(c)
		i += 1
	if not jalan:
		add_child(Kit.button(Db.t("Mulai latihan dari awal"), func():
			Latihan.mulai(st)
			ulang(), "Hijau", "tanya"))


func _tengah(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	return l


func _baris(caps: Array, text: String) -> void:
	var h := Kit.row(8)
	var k := Kit.row(3)
	k.custom_minimum_size.x = 104
	k.alignment = BoxContainer.ALIGNMENT_END
	for i in caps.size():
		if i > 0:
			k.add_child(Kit.label("-", 12, Kit.SOFT))
		for n in caps[i]:
			var c := PanelContainer.new()
			c.add_theme_stylebox_override("panel", Kit.box("tombol_krem", [4], [6, 1, 6, 4]))
			c.mouse_filter = MOUSE_FILTER_IGNORE
			c.add_child(Kit.strong(n, 11))
			k.add_child(c)
	h.add_child(k)
	h.add_child(Kit.label(text, 12, Kit.INK, true))
	add_child(h)
