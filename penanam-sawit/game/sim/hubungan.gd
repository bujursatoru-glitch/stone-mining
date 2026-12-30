class_name Hubungan
extends RefCounted
## Hubungan pemain dengan setiap orang: pertemanan (0..100), kepercayaan (0..100), dan riwayat hal yang pernah terjadi di antara mereka.
## Pertemanan tumbuh dari menyapa dan memberi; kepercayaan hanya tumbuh dari menepati janji dan membantu.

const PERCAYA_AWAL := 20.0
const RIWAYAT_MAKS := 10
const CATATAN := {
	"kenal": "Berkenalan.",
	"hadiah": "Kamu memberinya %s.",
	"misi": "Kamu menyelesaikan \"%s\" untuknya.",
	"bantu": "Kamu membantunya: %s.",
	"janji": "Kamu menepati janji: %s.",
	"ingkar": "Kamu mengingkari janji: %s.",
	"kecewa": "Dia kecewa: %s.",
	"tinggal": "Kamu meninggalkan pekerjaan di tengah jalan: %s.",
	"beli": "Kamu membeli dagangannya.",
	"kerja": "Kalian bekerja bersama: %s.",
	"cerita": "Dia bercerita tentang hidupnya.",
	"sahabat": "Kalian menjadi sahabat.",
	"hibur": "Kamu menemaninya saat hatinya berat.",
	"maaf": "Kamu meminta maaf, dan dia menerimanya.",
	"ganggu": "Kamu mengganggunya sampai dia marah.",
}
## Hadiah kesukaan menurut golongan, untuk warga yang tidak punya kesukaan khusus.
const SUKA := {"murid_sd": "susu", "kecil": "susu", "murid_smp": "roti", "murid_sma": "roti", "guru": "buku", "satpam": "kopi", "kantin": "bumbu", "mbg": "sayur", "kopdes": "kopi", "medis": "vitamin", "petani": "kopi", "ibu": "bumbu", "lansia": "madu", "pedagang": "nasi", "ronda": "kopi", "kebun": "nasi", "tambang": "nasi", "pabrik": "kopi", "nelayan": "beras", "tukang": "kopi", "bersih": "nasi", "polisi": "kopi", "damkar": "telur", "pegawai": "kopi", "jurnalis": "kopi", "sopir": "kopi", "toko": "roti", "remaja": "roti", "alam": "madu", "petinju": "telur", "kafe": "roti", "kreator": "kopi"}


static func percaya(s: GameState, id: String) -> float:
	return float(s.percaya.get(id, PERCAYA_AWAL))


static func teman(s: GameState, id: String) -> float:
	return float(s.relations.get(id, 0.0))


static func suka(id: String) -> String:
	var d := Db.orang(id)
	return d.get("suka", SUKA.get(NpcLogic.gaya(d), "kopi"))


static func tambah(s: GameState, id: String, teman_ := 0.0, percaya_ := 0.0) -> void:
	var lama := teman(s, id)
	if teman_ != 0.0:
		s.relations[id] = clampf(lama + teman_, 0.0, 100.0)
		if lama < 75.0 and s.relations[id] >= 75.0:
			catat(s, id, "sahabat")
	if percaya_ != 0.0:
		s.percaya[id] = clampf(percaya(s, id) + percaya_, 0.0, 100.0)


## Simpan satu kejadian dalam riwayat. `arg` berupa rujukan (lihat Sosial.sebut), jadi ikut berganti bahasa.
static func catat(s: GameState, id: String, kunci: String, arg := "") -> void:
	if Batin.PERINTAH.has(kunci):
		Batin.ingat(s, id, Batin.PERINTAH[kunci], arg, 0.7)
	elif kunci == "hadiah":
		Batin.rasa(s, id, "senang", 0.6)
	if not s.riwayat.has(id):
		s.riwayat[id] = []
	var l: Array = s.riwayat[id]
	if not l.is_empty() and l[-1][1] == kunci and l[-1][2] == arg:
		l[-1][0] = s.day
		return
	l.append([s.day, kunci, arg])
	while l.size() > RIWAYAT_MAKS:
		l.remove_at(1 if l[0][1] == "kenal" else 0)


## Riwayat sebagai [hari, kalimat], terbaru lebih dulu.
static func riwayat(s: GameState, id: String) -> Array:
	var out := []
	for e in s.riwayat.get(id, []):
		var t: String = CATATAN.get(e[1], "")
		if t == "":
			continue
		t = Db.t(t)
		out.push_front([int(e[0]), t % Sosial.sebut(s, str(e[2])) if t.contains("%s") else t])
	return out


static func sebut_percaya(v: float) -> String:
	return Db.t("Sangat percaya") if v >= 75.0 else (Db.t("Percaya") if v >= 50.0 else (Db.t("Mulai percaya") if v >= 30.0 else (Db.t("Belum yakin") if v >= 12.0 else Db.t("Curiga"))))


static func kenal(s: GameState, id: String) -> bool:
	return s.relations.has(id)
