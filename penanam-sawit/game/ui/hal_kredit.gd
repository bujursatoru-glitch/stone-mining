class_name HalKredit
extends Halaman


func _init() -> void:
	super()
	judul = Db.t("Tentang")
	ikon = "hati"


func isi() -> void:
	add_child(Kit.title("Aku Sang Penanam Sawit", 20, Kit.GREEN))
	for t in [Db.t("Dari petani kecil di Desa Sotek menjadi legenda perkebunan Indonesia."),
		Db.t("Desa Sotek, Kota Kabupaten, Pabrik Borneo Lestari, dan semua tokoh di sini fiksi. Kesamaan nama dengan tempat, orang, atau perusahaan sungguhan tidak menggambarkan keadaan mereka."),
		Db.t("Harga, pajak, izin, sertifikat ISPO, umur tanaman, dan proses pabrik disederhanakan supaya enak dimainkan. Jangan dipakai sebagai nasihat pertanian, pajak, atau hukum."),
		Db.t("Mutasi sawit hanya ada di permainan ini. Tidak ada pembelian dengan uang sungguhan dan tidak ada data yang dikirim ke internet."),
		Db.t("Gambar, musik, dan efek suara dibuat khusus untuk permainan ini."),
		Db.t("Huruf: Pixelify Sans (Stefie Justprince) dan Atkinson Hyperlegible (Braille Institute), keduanya berlisensi SIL Open Font License. Mesin: Godot Engine, lisensi MIT.")]:
		add_child(Kit.label(t, 12, Kit.INK, true))
