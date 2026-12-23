class_name HalKredit
extends Halaman


func _init() -> void:
	super()
	judul = "Tentang"
	ikon = "hati"


func isi() -> void:
	add_child(Kit.title("Aku Sang Penanam Sawit", 20, Kit.GREEN))
	for t in ["Dari petani kecil di Desa Sotek menjadi legenda perkebunan Indonesia.",
		"Desa Sotek, Kota Kabupaten, Pabrik Borneo Lestari, dan semua tokoh di sini fiksi. Kesamaan nama dengan tempat, orang, atau perusahaan sungguhan tidak menggambarkan keadaan mereka.",
		"Harga, pajak, izin, sertifikat ISPO, umur tanaman, dan proses pabrik disederhanakan supaya enak dimainkan. Jangan dipakai sebagai nasihat pertanian, pajak, atau hukum.",
		"Mutasi sawit hanya ada di permainan ini. Tidak ada pembelian dengan uang sungguhan dan tidak ada data yang dikirim ke internet.",
		"Gambar, musik, dan efek suara dibuat khusus untuk permainan ini.",
		"Huruf: Pixelify Sans (Stefie Justprince) dan Atkinson Hyperlegible (Braille Institute), keduanya berlisensi SIL Open Font License. Mesin: Godot Engine, lisensi MIT."]:
		add_child(Kit.label(t, 12, Kit.INK, true))
