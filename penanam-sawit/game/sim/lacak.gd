class_name Lacak
extends RefCounted
## Urusan yang sedang berjalan selain misi biasa: kasus, barang temuan, dan cerita bercabang.
## Papan misi, panah petunjuk, dan halaman Misi membacanya dari sini, jadi semuanya selalu sepakat.
## `s.tracked` berisi id misi, atau salah satu id di bawah ini. Cerita bercabang memakai "cerita:<id>".


## Semua urusan yang sedang berjalan, yang terbaru lebih dulu.
static func daftar(s: GameState) -> Array:
	var out := []
	if Latihan.aktif(s):
		out.append("latihan")
	if Kasus.aktif(s):
		out.append("kasus")
	if Siaga.temuan(s).get("bawa", false):
		out.append("temuan")
	if Kunjungan.aktif(s):
		out.append("kunjungan")
	var l := Cerita.aktif(s)
	l.reverse()
	return out + l.map(func(id): return "cerita:" + id)


static func aktif(s: GameState, id: String) -> bool:
	return id in daftar(s)


## {judul, ikon, papan: [[teks, selesai]], tuju: "" | tempat | "orang:x" | "@x,y"}
static func isi(s: GameState, id: String) -> Dictionary:
	match id:
		"latihan": return Latihan.pelacak(s)
		"kasus": return Kasus.pelacak(s)
		"temuan": return Siaga.pelacak(s)
		"kunjungan": return Kunjungan.pelacak(s)
	return Cerita.pelacak(s, id.substr(7)) if id.begins_with("cerita:") else {}


## Ikuti urusan ini. Yang tadinya diikuti diingat, supaya kembali sesudah urusannya selesai.
static func pasang(s: GameState, id: String) -> void:
	if s.tracked != id:
		if not aktif(s, s.tracked):
			s.flags["lacak"] = s.tracked
		s.tracked = id


static func lepas(s: GameState, id: String) -> void:
	if s.tracked != id:
		return
	var lama: String = s.flags.get("lacak", "")
	s.tracked = lama if s.quests.get(lama, {}).get("st", "") == "aktif" or aktif(s, lama) else ""
	if s.tracked == "":
		for q in s.quests:
			if s.quests[q].st == "aktif":
				s.tracked = q
				return
