class_name HalSinggah
extends Halaman
## Tempat bermalam selain rumah: pos hutan, serambi surau, losmen. Mutu istirahatnya berbeda.

const ISI := {
	"pos_hutan": {"nama": "Pos Jaga Hutan", "ikon": "pohon", "harga": 0, "teks": "Balai papan dan kelambu tipis. Penjaga hutan membolehkan orang yang kemalaman menumpang."},
	"surau": {"nama": "Serambi surau", "ikon": "rumah", "harga": 0, "teks": "Tikar pandan di serambi. Cukup untuk musafir yang tidak sempat pulang."},
	"losmen": {"nama": "Losmen Etam", "ikon": "tidur", "harga": 60000, "teks": "Kamar bersih, kipas angin, dan sarapan nasi kuning."},
	"apartemen": {"nama": "Kamar apartemen", "ikon": "apartemen", "harga": 0, "teks": "Kasur empuk dan jendela menghadap alun-alun."},
	"vila": {"nama": "Vila Bukit Kencana", "ikon": "vila", "harga": 0, "teks": "Kamar atas dengan jendela selebar dinding. Ombaknya terdengar pelan."}}

var tempat := ""


func _init(id: String) -> void:
	super()
	tempat = id
	judul = Db.t(ISI[id].nama)
	ikon = ISI[id].ikon


func isi() -> void:
	var d: Dictionary = ISI[tempat]
	add_child(Kit.label(Db.t(d.teks), 12, Kit.INK, true))
	var harga := _harga()
	var why := Istirahat.tolak(s)
	if why == "" and s.money < harga:
		why = Db.t("Uang belum cukup")
	var k := Kit.button(Db.t("Tidur") if harga == 0 else Fmt.rp(harga), _tidur, "Emas", "", "x" if why != "" else "")
	add_child(Kit.item(Kit.icon("tidur"), Db.t("Tidur sampai pagi"), why if why != "" else Db.t("Energi pulih sampai %d%%.") % int(100.0 * Istirahat.TEMPAT[tempat]), [k]))
	if tempat == "pos_hutan":
		add_child(Kit.label(Db.t("Hari ini %s. Sampah terkumpul %d kantong, pohon sempadan hidup %d batang.") % [(Db.weather.jenis[s.weather].nama as String).to_lower(), int(s.stat("sampah")), s.bank.size()], 12, Kit.SOFT, true))


func _harga() -> int:
	return int(ISI[tempat].harga * (Cerita.tetap(s, "losmen") if tempat == "losmen" else 1.0))


func _tidur() -> void:
	var harga := _harga()
	if harga > 0 and not Economy.pay(s, harga, "Lain-lain"):
		coba(Db.t("Uang belum cukup"), "")
		return
	ui.tidur.emit(tempat)
