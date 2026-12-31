class_name HalKredit
extends Halaman
## Kredit. Bergulir sendiri pelan-pelan, dan langsung menurut begitu pemain menggulung.

const NAMA := "Samsuri Al Aziz"

var _jalan := 1.2                  ## detik diam sebelum mulai bergulir
var _y := 0.0


func _init() -> void:
	super()
	judul = Db.t("Kredit")
	ikon = "hati"
	add_theme_constant_override("separation", 4)


func isi() -> void:
	_ruang(8)
	_pusat(Kit.title("AKU SANG PENANAM SAWIT", 24, Kit.GREEN))
	_pusat(Kit.strong("Created & Developed by Samsuri Al Aziz.", 13, Kit.GOLD, true))
	_ruang(4)
	_kutip(Db.t("Game ini merupakan karya yang lahir dari imajinasi, kreativitas, dan semangat untuk menghadirkan kehidupan masyarakat Indonesia ke dalam dunia permainan."))
	_ruang(6)
	_bagian("Developer", [NAMA.to_upper()])
	_bagian("Game Design", [NAMA])
	_bagian("Programming", [NAMA])
	_bagian("Art Direction", [NAMA])
	_kutip(Db.t("Setiap perjalanan dimulai dari langkah kecil. Dari seorang petani sederhana, menuju mimpi yang lebih besar."))
	_ruang(6)
	_bagian("Special Thanks", [Db.t("Para petani sawit rakyat"), Db.t("Masyarakat Kalimantan Timur dan Penajam Paser Utara"), Db.t("Guru, tenaga kesehatan, dan petugas yang menjaga desa"), Db.t("Keluarga dan teman yang ikut mencoba permainan ini")])
	_bagian("Asset Credits", [Db.t("Gambar, peta, dan animasi: karya asli untuk permainan ini"), Db.t("Huruf Jersey 15: Sarah Cadigan-Fried, SIL Open Font License"), Db.t("Huruf Atkinson Hyperlegible: Braille Institute, SIL Open Font License"), Db.t("Mesin permainan: Godot Engine, lisensi MIT")])
	_bagian("Audio Credits", [Db.t("Musik, suara alam, dan efek suara: karya asli untuk permainan ini"), Db.t("Suara Reza Auditore dan Ladesh Gimank: suara parodi buatan komputer, bukan rekaman orang sungguhan") if Db.suara_asli.is_empty() else Db.t("Suara Reza Auditore dan Ladesh Gimank: potongan rekaman dari video yang disediakan pembuat permainan")])
	_kutip(Db.t("Terima kasih kepada semua pemain yang telah mendukung perjalanan pengembangan game ini."))
	_ruang(8)
	add_child(Kit.head(Db.t("Catatan")))
	for t in [Db.t("Permainan ini fiksi. Desa Sotek, kota, sekolah, perusahaan, pejabat, dan semua tokohnya tidak menggambarkan orang, lembaga, atau kejadian sungguhan."),
		Db.t("Nama sekolah dipakai sebagai latar cerita. Denah dan bangunannya rekaan, bukan tiruan resmi sekolah mana pun."),
		Db.t("Kunjungan Presiden adalah alur cerita rekaan. Tidak pernah terjadi, bukan dukungan politik, dan bukan promosi pihak mana pun."),
		Db.t("Reza Auditore dan Ladesh Gimank adalah tokoh parodi rekaan. Dialognya karangan, bukan ucapan siapa pun, dan tidak ada kreator yang terlibat atau mendukung permainan ini.") if Db.suara_asli.is_empty() else Db.t("Reza Auditore dan Ladesh Gimank adalah tokoh parodi rekaan. Ceritanya karangan, dan pemilik suara dalam rekamannya tidak terlibat atau mendukung permainan ini."),
		Db.t("Harga, pajak, pinjaman, izin, umur tanaman, dan proses pabrik adalah mekanik permainan. Jangan dipakai sebagai nasihat pertanian, pajak, atau hukum."),
		Db.t("Mutasi sawit hanya ada di permainan ini. Tidak ada pembelian dengan uang sungguhan dan tidak ada data yang dikirim ke internet.")]:
		add_child(Kit.label(t, 11, Kit.SOFT, true))
	_ruang(10)


func _pusat(l: Label) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(l)


func _ruang(h: int) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	add_child(c)


func _kutip(t: String) -> void:
	_pusat(Kit.label("\"%s\"" % t, 12, Kit.INK, true))


func _bagian(kepala: String, isi_: Array) -> void:
	_pusat(Kit.title(kepala, 15, Kit.GOLD))
	for i in isi_:
		_pusat(Kit.strong(i, 13 if i.to_lower() == NAMA.to_lower() else 12, Kit.INK, true))
	_ruang(7)


func _process(d: float) -> void:
	var sc := get_parent().get_parent() as ScrollContainer
	if sc == null or _jalan < -0.5:
		return
	if _jalan > 0.0:
		_jalan -= d
		_y = sc.scroll_vertical
		return
	if absf(sc.scroll_vertical - _y) > 3.0 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_jalan = -1.0                               # pemain menggulung sendiri
		return
	_y += d * 16.0
	sc.scroll_vertical = int(_y)
	if _y > sc.scroll_vertical + 2.0:
		_jalan = -1.0
