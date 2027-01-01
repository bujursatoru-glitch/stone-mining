class_name GameState
extends RefCounted
## Seluruh keadaan permainan yang disimpan. Hanya data: aturan ada di berkas sim lain.

const VERSION := 7

var player_name := "Petani"
var farm_name := "Kebun Sotek"
var seed_value := 0
var rng_state := 0
var play_seconds := 0.0

var day := 1               ## hari ke-1, 2, 3, ... sejak mulai
var hour := 6.0            ## 0..24
var weather := "cerah"
var weather_next := "cerah"
var weather_prev := "cerah"
var langit := {}               ## rencana hujan hari ini: {jenis, mulai, reda, turun}. Kosong kalau tidak ada hujan
var basah := 0.0           ## kebasahan tanah 0..1
var sungai := 0.6          ## muka air sungai 0..1
var gersang := 0.1         ## kekeringan lahan 0..1, menentukan warna rumput dan bahaya api
var ekstrem := {}          ## masa cuaca ekstrem: {id, sisa}
var jaga := 0.0            ## jam terjaga sejak bangun
var utang := 0.0           ## utang tidur 0..3
var rehat := 0             ## hari terakhir istirahat siang
var sakit := {}            ## {jenis: "demam"|"cedera", sisa: hari, ringan: sudah diobati}
var vitamin := 0           ## terlindung dari demam sampai hari ini
var tenaga := 0.0          ## hasil latihan di sasana 0..20, menambah energi terbanyak
var rapi := 0              ## rambut rapi sampai hari ini: orang lebih ramah
var warna := 0             ## warna baju yang dipakai
var lemari: Array = [0]    ## warna baju yang dimiliki
var sekali := {}           ## kegiatan sekali sehari -> hari terakhir dilakukan

var money := 0
var tabungan := 0
var emas := 0              ## gram
var asuransi := 0          ## kebun diasuransikan sampai hari ini
var sewa := 0              ## kamar apartemen tersewa sampai hari ini
var mitra := {}            ## kesepakatan pasokan dengan juragan: {siapa, kg, sisa, tenggat, bonus, mutu}
var pulih_hutan := 0.0     ## pemulihan petak bekas pembalakan 0..100
var energy := 100.0
var xp := 0
var level := 1
var reputation := 30.0          ## rata-rata lima unsur di `rep`
var rep := {"mutu": 30.0, "patuh": 30.0, "warga": 25.0, "pekerja": 40.0, "alam": 30.0}
var mutu_jual := 55.0          ## rata-rata berjalan mutu tandan yang dijual, 0..100
var karier := 0                ## jenjang di data/karier.json
var jenjang: Array = [1]       ## hari setiap jenjang dicapai
var putusan: Array = []        ## persoalan yang menunggu: {id, sisa}
var jejak: Array = []          ## keputusan yang pernah diambil: {h, id, i}
var tunda: Array = []          ## akibat yang belum jatuh tempo: {id, i, h}
var tiket: Array = []          ## 24 nota timbang terakhir
var no_tiket := 0
var harian: Array = []         ## catatan 40 hari terakhir untuk grafik: {h, u, m, k, p}
var lestari := 35.0

var bag := Inventory.new()
var store := Inventory.new()     ## gudang
var tools := {}                  ## id alat -> tingkat (0..)
var parcels: Array = []          ## id lahan yang dimiliki
var spots := {}                  ## "lahan:titik" -> 0 semak, 1 siap tanam, 2 ada pohon
var palms := {}                  ## "lahan:titik" -> Palm
var next_palm_id := 1

var market := {"d": 1.0, "arah": 0.0, "riwayat": [], "terjual": {}, "jenuh": {}, "cpo": 1.0}
var events: Array = []           ## {id, sisa}
var contract := {}               ## {kg, sisa, tenggat, bonus}
var offer := {}                  ## tawaran kontrak hari ini
var facilities := {}             ## id -> {lv, kondisi, mogok}
var workers: Array = []
var candidates: Array = []
var settings_work := {"jual_ke": "", "rawat": true, "pupuk": true}
var docs := {}                   ## id -> 0 selesai, >0 hari tersisa
var tax := {"omzet": 0, "tagihan": 0, "tenggat": 0, "tunggakan": 0, "pokok": 0, "denda": 0, "telat": 0, "tanda": {}, "lalu": {}, "arsip": []}      ## lihat Buku

var vehicles := {}               ## id -> {bbm, kondisi, mogok, x, y, arah, lots}
var active_vehicle := ""

var quests := {}                 ## id -> {st: "aktif"|"selesai", dasar: {}, serah: {}, temui: []}
var tracked := "u1"
var stats := {}
var flags := {}
var relations := {}              ## npc -> 0..100
var talked := {}                 ## npc -> hari terakhir disapa
var gifted := {}
var dex := {}                    ## mutasi -> {hari, n, kg}
var combos := {}                 ## kombinasi -> hari
var achievements := {}
var ledger: Array = []           ## {h, k, n} 60 catatan terakhir
var ledger_month := {}           ## kategori -> jumlah bulan berjalan
var ledger_last := {}

var forage: Array = []           ## titik hutan yang berisi: {i, id}
var trash: Array = []            ## indeks titik sampah yang terisi
var bank := {}                   ## indeks sempadan -> hari ditanam
var player_pos := Vector2.ZERO
var news: Array = []
var penanda := ""          ## tempat yang ditandai pemain di peta: id tempat atau "@x,y"
var percaya := {}          ## orang -> kepercayaan 0..100
var riwayat := {}          ## orang -> [[hari, kunci, isi]]
var dengar := {}           ## tokoh -> kunci kalimat yang terakhir didengar pemain, terbaru di belakang
var akrab := {}            ## "a|b" -> keakraban antarwarga -100..100, hanya yang sudah berubah
var gosip: Array = []      ## kabar yang beredar: {k, a, h, n, t}
var cerita := {}           ## cerita bercabang -> {st, l, h, v, pilih}
var kejadian: Array = []   ## kejadian yang belum pulih
var agenda: Array = []     ## acara warga yang dijadwalkan: {id, hari}
var kerja := {}            ## pekerjaan sampingan -> {n, hari, bintang}
var kopdes := {}           ## keanggotaan, simpanan, dan pinjaman koperasi
var laku := {}             ## dagangan warga yang sudah terjual hari ini: {hari, x: {"orang:urutan": jumlah}}
var lapor := {}            ## catatan pos siaga desa: ember, kesiagaan, rencana, dan riwayat kejadian
var kasus := {}            ## tandan yang dicuri dan penyelidikannya, lihat sim/kasus.gd
var griya := 0.0           ## kemajuan perumahan Griya Etam, lihat sim/griya.gd
var acara := {}            ## acara hari ini dan yang pernah diikuti, lihat sim/acara.gd
var bedeng := {}           ## bedengan sayur -> {jenis, umur, air, kering}
var sekolah := {}          ## sekolah -> {dekat, buku, hari, n}
var mbg := {}              ## dapur makan bergizi: menu, bahan, dan kepuasan murid
var tugas := {}            ## tugas lapangan yang sedang dikerjakan, lihat sim/tugas.gd

const PLAIN := ["player_name", "farm_name", "seed_value", "rng_state", "play_seconds", "day", "hour", "weather", "weather_next", "weather_prev", "langit", "basah", "sungai", "gersang", "ekstrem", "jaga", "utang", "rehat", "sakit", "vitamin", "tenaga", "rapi", "warna", "lemari", "sekali",
	"tabungan", "emas", "asuransi", "sewa", "mitra", "pulih_hutan", "money", "energy", "xp", "level", "reputation", "rep", "mutu_jual", "karier", "jenjang", "putusan", "jejak", "tunda", "tiket", "no_tiket", "harian", "lestari", "tools", "parcels", "spots", "next_palm_id", "market", "events", "contract", "offer",
	"facilities", "workers", "candidates", "settings_work", "docs", "tax", "vehicles", "active_vehicle", "quests", "tracked", "stats", "flags",
	"relations", "talked", "gifted", "dex", "combos", "achievements", "ledger", "ledger_month", "ledger_last", "forage", "trash", "bank", "news", "penanda",
	"percaya", "riwayat", "akrab", "gosip", "cerita", "kejadian", "agenda", "kerja", "kopdes", "laku", "lapor", "kasus", "tugas", "griya", "acara", "bedeng", "sekolah", "mbg", "dengar", "kredit", "aset", "batin", "ingatan", "hp", "ternak", "latihan", "dunia", "tanah", "badan", "skin", "toktok", "dramok", "relasi", "kampung", "meme"]

var kredit := {}                   ## pinjaman bank, lihat Kredit
var aset := {}                     ## properti, modal usaha, dan armada sewaan, lihat Properti
var relasi := {}                   ## "a|b" -> jasa dan perselisihan dua warga, lihat Sosial
var kampung := {}                  ## adegan warga yang pernah ditonton dan jedanya, lihat DramaWarga
var meme := {}                     ## Semesta Meme: yang sudah ditemukan, boneka monyet, jeda, lihat MemeLogic
var batin := {}                    ## kebutuhan dan perasaan warga, lihat Batin
var ingatan := []                  ## kejadian penting yang diingat bersama, lihat Batin
var hp := {}                       ## pesan, kontak, dan album ponsel, lihat Hp
var toktok := {}                   ## unggahan, suka, dan pengikut di TokTok, lihat Toktok
var dramok := {}                   ## persahabatan Reza Auditore dan Ladesh Gimank, lihat Dramok
var skin := {}                     ## setelan, aksesori, dan gaya, lihat Setelan
var ternak := {}                   ## hewan peliharaan di kandang, lihat Ternak
var latihan := {}                  ## kemajuan tutorial, lihat Latihan
var dunia := {}                    ## peristiwa dunia: jeda, riwayat, dan yang sedang berlangsung, lihat Dunia
var badan := {}                    ## kebutuhan tubuh, baju, dan pesanan laundry, lihat Badan
var tanah := {}                    ## mutu tanah setiap petak, lihat Tanah


func to_dict() -> Dictionary:
	var d := {"v": VERSION}
	for f in PLAIN:
		var v: Variant = get(f)
		d[f] = v.duplicate(true) if (v is Dictionary or v is Array) else v
	d["rng_state"] = str(rng_state)      # 64 bit tidak muat di angka JSON
	d["bag"] = bag.to_dict()
	d["store"] = store.to_dict()
	d["pos"] = [snappedf(player_pos.x, 0.1), snappedf(player_pos.y, 0.1)]
	var ps := []
	for k in palms:
		ps.append(palms[k].to_dict())
	d["palms"] = ps
	return d


func month() -> int:
	return int((day - 1) / int(Db.bal.waktu.hari_per_bulan)) % 12


func date() -> int:
	return (day - 1) % int(Db.bal.waktu.hari_per_bulan) + 1


func year() -> int:
	return int((day - 1) / (int(Db.bal.waktu.hari_per_bulan) * 12)) + 1


func date_text() -> String:
	return "%d %s" % [date(), Db.weather.bulan[month()]]


## Nama hari dalam pekan tujuh hari. Hari pertama permainan jatuh pada hari Senin.
func weekday() -> int:
	return (day - 1) % 7


func weekday_name() -> String:
	return Db.t(["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"][weekday()])


func long_date() -> String:
	return "%s, %s %s" % [weekday_name(), date_text(), Db.t("Tahun %d") % year()]


func stat(id: String) -> float:
	return stats.get(id, 0)


func bump(id: String, n: float = 1) -> void:
	stats[id] = stats.get(id, 0) + n


## Kendaraan milik sendiri. Kendaraan dinas yang sedang dipinjam tidak dihitung.
func garasi() -> Array:
	return vehicles.keys().filter(func(id): return not vehicles[id].get("dinas", false))


func has_doc(id: String) -> bool:
	return docs.has(id) and int(docs[id]) == 0


func fac(id: String) -> Dictionary:
	return facilities.get(id, {})


func has_fac(id: String) -> bool:
	return facilities.has(id)


func max_energy() -> float:
	return (Db.get_def("fac", "rumah").kapasitas[int(fac("rumah").get("lv", 0))] + tenaga * 0.75 + 6.0 * (Cerita.tetap(self, "energi") - 1.0)) * (1.0 - 0.09 * utang) * (1.0 if sakit.is_empty() else (0.88 if sakit.get("ringan", false) else 0.76))


## Keadaan badan pemain untuk HUD: segar, lelah, letih, kuyup, atau sakit.
func condition() -> String:
	if not sakit.is_empty() and not sakit.get("ringan", false):
		return "sakit"
	if WeatherLogic.is_wet(weather) and stat("jas_hujan") < 1:
		return "kuyup"
	var k := energy / max_energy()
	if k > 0.2 and Badan.butuh(self) != "":
		return Badan.butuh(self)
	return "segar" if k > 0.5 else ("lelah" if k > 0.2 else "letih")


func palm_count(f: Callable) -> int:
	var n := 0
	for p: Palm in palms.values():
		n += int(f.call(p))
	return n


func capacity() -> float:
	var c: float = Db.bal.pemain.kapasitas_dasar + Db.tools.angkut.tingkat[int(tools.get("angkut", 0))].kapasitas
	if active_vehicle != "":
		c += Db.get_def("vehicle", active_vehicle).muatan
	return c


func store_capacity() -> float:
	return 0.0 if not has_fac("gudang") else float(Db.get_def("fac", "gudang").kapasitas[int(fac("gudang").lv)])


func dex_count() -> int:
	var n := 0
	for id in dex:
		if id != "normal":
			n += 1
	return n


func event_effect(k: String) -> float:
	var f := 1.0
	for e in events:
		f *= Db.get_def("event", e.id).get("efek", {}).get(k, 1.0)
	return f * Acara.efek(self, k) * Cerita.pengali(self, k)
