class_name DramaWarga
extends RefCounted
## Otak drama antarwarga: adegan mana yang pantas untuk orang, tempat, jam, dan hubungan yang ada sekarang, lalu jedanya sesudah dimainkan.
## Panggungnya world/kampung.gd, naskahnya data/dramok_warga.json. Tiap adegan di sana menyebut sendiri pemicu, lokasi, peserta, kondisi awal,
## langkah, reaksi dan komentar orang sekitar, cara selesainya, dan jedanya.
##
## `s.kampung` = {nanti: {adegan: jam boleh lagi}, pasang: {"a|b": jam boleh lagi}, lihat: {adegan: banyaknya ditonton}, kabar: [adegan terakhir]}

const AWAL := {"nanti": {}, "pasang": {}, "lihat": {}, "kabar": []}
const JEDA_PASANG := 3.0           ## jam permainan sebelum dua orang yang sama beradegan lagi
const KABAR := 8
const TEMPAT := {"warung": "warung", "rumah_makan": "warung", "kantin": "warung", "warung_pantai": "warung", "kafe": "kafe", "pasar_desa": "pasar", "toko": "pasar", "lapak": "pasar", "pasar_kab": "pasar", "pasar_baru": "pasar", "pelelangan": "pasar", "swalayan": "pasar",
	"lapangan": "umum", "lapangan_desa": "umum", "taman": "umum", "taman_bukit": "umum", "alun_alun": "umum", "balai": "umum", "pos_ronda": "umum", "terminal": "umum", "pantai": "umum", "pantai2": "umum", "gapura": "umum", "sumur": "umum", "pembibitan": "kebun"}


static func siap(s: GameState) -> Dictionary:
	for k in AWAL:
		if typeof(s.kampung.get(k)) != typeof(AWAL[k]): s.kampung[k] = AWAL[k].duplicate()
	return s.kampung


static func rapikan(s: GameState) -> void:
	if s.kampung.is_empty(): return                # belum pernah ada drama: tidak ada yang perlu dirapikan
	var p := siap(s)
	for k in ["nanti", "lihat"]:
		for id in p[k].keys():
			if def(str(id)).is_empty() or not (p[k][id] is float or p[k][id] is int): p[k].erase(id)
	for k in p.pasang.keys():
		if not (p.pasang[k] is float or p.pasang[k] is int) or float(p.pasang[k]) < Kejadian.sekarang(s): p.pasang.erase(k)
	p.kabar = p.kabar.filter(func(x): return x is String and not def(x).is_empty())


static func def(id: String) -> Dictionary:
	for d in Db.kampung.adegan:
		if d.id == id: return d
	return {}


## Golongan tempat menurut rencana orangnya: warung, kafe, pasar, umum, kebun, rumah, atau jalan.
static func golongan(at: String, berjalan := false) -> String:
	if berjalan or at.begins_with("patroli:") or at.begins_with("keliling:"): return "jalan"
	if at.begins_with("pulang:") or at.begins_with("@"): return "rumah"
	var p := NpcLogic.pokok(at.trim_prefix("dalam:"))
	if TEMPAT.has(p): return TEMPAT[p]
	if p.begins_with("kebun") or p.begins_with("sawah") or p.begins_with("ladang") or p == "peron": return "kebun"
	if p.begins_with("rumah"): return "rumah"
	return "umum"


# ---------------------------------------------------------------- syarat
## Syarat satu peserta: anak, jual, sifat [nama, batas].
static func cocok(id: String, gaya: String, y: Dictionary) -> bool:
	if y.has("anak") and (gaya in NpcLogic.ANAK) != y.anak: return false
	if y.has("jual") and (gaya in Obrolan.PELAYAN) != y.jual: return false
	return not y.has("sifat") or Batin.sifat(id, y.sifat[0]) >= float(y.sifat[1])


## Kondisi awalnya terpenuhi untuk dua orang ini?
static func boleh(s: GameState, d: Dictionary, a: String, b: String, paksa := false) -> bool:
	var y: Dictionary = d.kondisi
	if y.has("hubungan") and not Sosial.status(s, a, b) in y.hubungan: return false
	if d.jenis != "damai" and Sosial.status(s, a, b) == "selisih": return false          # yang sedang berselisih tidak bercanda seolah tidak ada apa-apa
	if paksa: return true
	if y.has("jam") and not (s.hour >= y.jam[0] and s.hour < y.jam[1]): return false
	if y.has("kering") and (s.basah > 0.35 or WeatherLogic.is_wet(s.weather)): return false
	if s.weather in ["deras", "petir"]: return false
	var p := siap(s)
	var kini := Kejadian.sekarang(s)
	return kini >= float(p.nanti.get(d.id, -1.0)) and kini >= float(p.pasang.get(Sosial.kunci(a, b), -1.0))


## Makin sering dan makin baru terlihat, makin jarang terpilih lagi. Yang menuntaskan perselisihan didahulukan.
static func bobot(s: GameState, d: Dictionary) -> float:
	var p := siap(s)
	var b := (3.0 if d.jenis == "damai" else float(d.get("bobot", 1.0))) / (1.0 + 0.4 * float(p.lihat.get(d.id, 0)))
	var i: int = p.kabar.rfind(d.id)
	return b if i < 0 else b * 0.12 * (p.kabar.size() - i)


static func catat(s: GameState, id: String, a: String, b: String, ditonton: bool) -> void:
	var p := siap(s)
	var d := def(id)
	if d.is_empty(): return
	var kini := Kejadian.sekarang(s)
	p.nanti[id] = snappedf(kini + float(d.jeda), 0.01)
	p.pasang[Sosial.kunci(a, b)] = snappedf(kini + JEDA_PASANG, 0.01)
	if p.pasang.size() > 40:
		for k in p.pasang.keys():
			if float(p.pasang[k]) < kini: p.pasang.erase(k)
	p.kabar.append(id)
	while p.kabar.size() > KABAR: p.kabar.pop_front()
	if ditonton:
		p.lihat[id] = int(p.lihat.get(id, 0)) + 1
		s.bump("drama_warga")


static func ditonton(s: GameState) -> int:
	return siap(s).lihat.size()
