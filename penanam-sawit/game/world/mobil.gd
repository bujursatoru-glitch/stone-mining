class_name Mobil
extends RefCounted
## Satu kendaraan lalu lintas: badan, lintasan, dan tugasnya. Geraknya diatur Lalin.

var id := ""                       ## id tugas di data/lalin.json, atau "w:<id warga>" untuk kendaraan pribadi
var def := {}
var node: Kendaraan
var varian := ""                   ## gambar saat berjalan
var diam := ""                     ## gambar saat terparkir tanpa pengendara
var isi := ""                      ## gambar saat membawa muatan
var suara := ""
var wajar := 130.0                 ## laju wajar di jalan bagus, px per detik
var badan := Vector2(24, 12)       ## setengah panjang dan setengah lebar

var st := "luar"                   ## luar, parkir, jalan, singgah, pinjam
var pos := Vector2.ZERO
var ang := 0.0
var v := 0.0
var line := PackedVector2Array()
var jarak := PackedFloat32Array()  ## jarak dari awal lintasan sampai setiap titik
var batas := PackedFloat32Array()  ## laju terbesar di setiap titik: tikungan dan akhir lintasan
var lampu := []                    ## [jarak garis henti, tegak]
var at := 0.0
var seg := 1

var henti := []                    ## tempat singgah pada perjalanan ini
var ke := 0                        ## urutan singgah yang sedang dituju; -1 berarti pulang
var pulang := Vector2.INF          ## tempat parkirnya
var pulang_ang := 0.0
var wait := 0.0
var selesai := -1                  ## hari dan jendela jam yang sudah dijalani, untuk tugas sekali jalan
var dekat := false                 ## cukup dekat dengan layar: geraknya dihitung lengkap
var lewat := 0.0
var lekat := 0.0                     ## sampai detik ini tetap dihitung penuh walau di luar layar
var cek := 0.0
var solid := Rect2()

var celah := INF                   ## jarak bebas di depan
var penghalang := ""               ## pemain, orang, mobil, benda
var di_depan: Mobil                ## kendaraan yang menghalangi, kalau ada
var orang: Warga                   ## orang yang menghalangi, kalau ada
var antre := false                 ## menunggu lampu merah, atau di belakang yang menunggu
var pinggir := -1.0                ## sejauh ini menepi dari lajurnya saat singgah; -1 = ukuran bawaan
var ujung := 0.0                   ## berhenti sekian px sebelum akhir lintasan karena tempat singgahnya terisi
var macet := 0.0
var tahan := 0.0                  ## lama tertahan tanpa sungguh maju. Tidak terulang saat ia mencoba sisi lain
var klakson := 0.0
var salip := 0.0                   ## geseran ke kanan saat mendahului, negatif saat menepi
var mau_salip := 0.0
var salip_sampai := 0.0
var nekat := 0.0

var selip := 0.0                   ## detik tersisa saat ekornya terayun di jalan becek
var sirene := ""                   ## polisi, ambulans, atau damkar saat bertugas darurat
var sela := false                  ## menepi sebentar karena diminta, sesudahnya meneruskan ke tempat yang sama
var perintah := {}                 ## {ke: Vector2, sampai: Callable} dari pusat laporan
var penumpang: Array[Warga] = []
var muatan := false


func depan() -> Vector2:
	return Vector2.from_angle(ang)


## Kotak alas kendaraan di tanah menurut arahnya.
func kotak(at_ := pos, a := ang) -> Rect2:
	var c := absf(cos(a))
	var s := absf(sin(a))
	var h := Vector2(c * badan.x + s * badan.y, (s * badan.x * 0.7 + c * badan.y * 0.8))
	return Rect2(at_ - h, h * 2.0)


func bergerak() -> bool:
	return st == "jalan" or st == "singgah"


## Pasang lintasan baru dan hitung batas lajunya dari ujung ke pangkal.
func pasang(l: PackedVector2Array, rem: float) -> void:
	line = l
	var n := l.size()
	jarak.resize(n)
	batas.resize(n)
	jarak[0] = 0.0
	for i in range(1, n):
		jarak[i] = jarak[i - 1] + l[i].distance_to(l[i - 1])
	for i in n:
		batas[i] = 999.0
		if i > 0 and i < n - 1:
			var belok := absf((l[i] - l[i - 1]).angle_to(l[i + 1] - l[i]))
			if belok > 0.05:
				batas[i] = clampf(sqrt((jarak[i + 1] - jarak[i - 1]) * 0.5 / belok * 230.0), 30.0, 999.0)
	batas[n - 1] = 8.0
	for i in range(n - 2, -1, -1):
		batas[i] = minf(batas[i], sqrt(batas[i + 1] * batas[i + 1] + 1.3 * rem * (jarak[i + 1] - jarak[i])))
	at = 0.0
	seg = 1
	ujung = 0.0
	lampu = []


## Titik dan arah lintasan pada jarak s dari awal, mulai mencari dari potongan `dari`.
func titik(s: float, dari := 1) -> Array:
	var i := clampi(dari, 1, line.size() - 1)
	while i < line.size() - 1 and s > jarak[i]:
		i += 1
	var a := line[i - 1]
	var d := line[i] - a
	var p := maxf(0.001, jarak[i] - jarak[i - 1])
	return [a + d * clampf((s - jarak[i - 1]) / p, 0.0, 1.0), d / p, i]


func sisa() -> float:
	return jarak[-1] - at
