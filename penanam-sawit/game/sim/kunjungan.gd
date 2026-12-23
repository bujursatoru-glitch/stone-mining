class_name Kunjungan
extends RefCounted
## Kunjungan tamu negara ke Desa Sotek, sekali dalam satu permainan. Seluruhnya rekaan untuk cerita game, bukan peristiwa nyata, dan
## tidak memuat janji, dukungan, atau pernyataan politik: tamunya hanya memberi salam dan bertanya. Titipan warga dicatat petugas
## protokol lalu ditindaklanjuti dinas kabupaten (topik "titip" di data/acara.json).
## `s.flags.kunjungan` = hari kunjungannya.

const LEVEL := 5
const MULAI := 20
const SIAP := "kunjungan_siap"
const ACARA := ["kunjungan_kopdes", "kunjungan_sawit", "kunjungan_dialog"]


static func hari_ke(s: GameState) -> int:
	return int(s.flags.get("kunjungan", 0))


static func catatan() -> String:
	return Db.t("Acara ini rekaan untuk cerita game, bukan peristiwa nyata.")


## Setiap pagi: umumkan, ingatkan, dan kabarkan sesudahnya.
static func hari(sim: Sim) -> Array:
	var s := sim.s
	var d := hari_ke(s)
	if d == 0:
		if s.day < MULAI or s.level < LEVEL or not s.flags.get("jembatan", false) or not Suara.rencana(s).is_empty() or sim.rng.randf() > 0.3:
			return []
		return jadwalkan(s)
	match s.day - d:
		-1: return [Db.t("Besok rombongan Presiden singgah di Desa Sotek. Pagi ini warga menyiapkan halaman Kopdes.") + " " + catatan()]
		0:
			if WeatherLogic.is_wet(s.weather):               # langitnya kebetulan bersahabat
				s.weather = "cerah"
			return [Db.t("Hari kunjungan: Kopdes pagi ini, kebunmu menjelang siang, lalu dialog warga di lapangan desa.") + " " + catatan()]
		1: return [Db.t("Koran pagi ini memuat foto dialog di lapangan desa. Ditulis Laila, dibaca Vina tiga kali.")]
	return []


## Pilih hari kerja yang lengang, paling cepat tiga hari lagi supaya warga sempat bersiap.
static func jadwalkan(s: GameState) -> Array:
	for h in range(s.day + 3, s.day + 20):
		if (h - 1) % 7 > 4 or (h - 1) % 7 == 0 or not Acara.lengang(s, SIAP, h - 1) or not ACARA.all(func(id): return Acara.lengang(s, id, h, true)):
			continue
		s.flags["kunjungan"] = h
		Acara.jadwalkan(s, SIAP, h - 1)
		for id in ACARA:
			Acara.jadwalkan(s, id, h)
		Sosial.kabar(s, "kunjungan", ["@pak_kades"], "pak_kades")
		return [Db.t("Pak Kades menerima surat: rombongan Presiden dijadwalkan singgah di Desa Sotek hari ke-%d.") % h + " " + catatan()]
	return []


## Sedang dalam persiapan atau hari kunjungannya, dan masih ada bagian yang belum lewat.
static func aktif(s: GameState) -> bool:
	var d := hari_ke(s)
	return d > 0 and (s.day == d - 1 and s.hour < Acara.def(SIAP).jam[1] or s.day == d and s.hour < Acara.def(ACARA[-1]).jam[1])


static func pelacak(s: GameState) -> Dictionary:
	var papan := []
	var tuju := ""
	for id in ([SIAP] if s.day < hari_ke(s) else ACARA):
		var a := Acara.def(id)
		var beres: bool = Acara.sudah(s, id) or s.hour >= a.jam[1]
		papan.append([Db.t("%s, pukul %s") % [a.nama, Fmt.clock(a.jam[0])], beres])
		if tuju == "" and not beres:
			var c := Acara.pusat(a)
			tuju = "@%d,%d" % [c.x, c.y]
	return {"judul": Db.t("Menyambut tamu (rekaan)"), "ikon": "bendera", "papan": papan, "tuju": tuju}
