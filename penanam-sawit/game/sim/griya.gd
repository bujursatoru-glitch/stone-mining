class_name Griya
extends RefCounted
## Griya Etam, perumahan murah yang dibangun Reza. Rumahnya bertambah jadi selama permainan berjalan, lebih cepat kalau pemain ikut bekerja.
## `s.griya` = kemajuan seluruh proyek. Satu rumah punya empat tahap sesudah pondasi: tembok, kuda-kuda, genteng, lalu siap dihuni.

const JADI := 4
const SELANG := 3                   ## rumah berikutnya mulai sebelum yang sebelumnya selesai
const HARIAN := 0.16
const KERJA := 0.34


static func banyak() -> int:
	return Db.map.proyek.size()


static func tahap(s: GameState, i: int) -> int:
	return clampi(int(s.griya) - i * SELANG, 0, JADI)


## Jumlah rumah yang sudah siap dihuni.
static func jadi(s: GameState) -> int:
	return range(banyak()).filter(func(i): return tahap(s, i) == JADI).size()


static func gambar(s: GameState, i: int) -> String:
	var t := tahap(s, i)
	return "proyek%d" % t if t < JADI else str(Db.map.proyek[i][2])


## Majukan pembangunan. Kembali kabar kalau ada rumah yang baru selesai.
static func maju(s: GameState, n: float) -> String:
	var lama := jadi(s)
	s.griya = minf(s.griya + n, float((banyak() - 1) * SELANG + JADI))
	var baru := jadi(s)
	if baru <= lama:
		return ""
	if baru == banyak():
		return Db.t("Rumah terakhir Griya Etam selesai. Reza membagikan kuncinya sendiri.")
	return Db.t("Satu rumah Griya Etam siap dihuni. Tinggal %d lagi.") % (banyak() - baru)
