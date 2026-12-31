class_name Paham
extends RefCounted
## Mengerti ketikan pemain tanpa jaringan: ejaan percakapan dibakukan, imbuhan dilonggarkan, lalu niatnya ditimbang dari kata dan rangkaian katanya.
## Kamusnya di data/paham.json. Hasilnya {niat, yakin, nada -1..1, tanya, tempat, orang, barang, kata}.

const SEBUTAN := {"kafe": "kafe", "koperasi": "kopdes", "kopdes": "kopdes", "laundry": "laundry", "cucian": "laundry", "warung": "warung", "pasar": "los_desa", "bengkel": "bengkel", "puskesmas": "puskesmas",
	"rumah sakit": "rumah_sakit", "masjid": "masjid", "polisi": "polisi", "pabrik": "pabrik", "spbu": "spbu", "bensin": "spbu", "pantai": "gerbang_pantai", "bank": "bank", "balai": "balai", "dapur": "dapur_mbg", "sekolah": "sd_gerbang", "timbangan": "lapak",
	"hutan": "hutan", "sungai": "sungai", "alun-alun": "alun_alun", "taman": "taman", "sumur": "sumur", "pelabuhan": "pelabuhan", "jembatan": "jembatan", "halte": "halte_desa", "tambang": "tambang", "sawah": "sawah"}
const AKHIRAN := ["nya", "lah", "kah", "pun", "kan", "in", "mu", "ku"]


## Huruf kecil, tanpa tanda baca, huruf yang diulang-ulang dirapikan, dan kata percakapan diganti bentuk bakunya.
static func baku(teks: String) -> String:
	var t := teks.to_lower().strip_edges()
	var bersih := ""
	for c in t:
		bersih += c if c == "-" or c == " " or (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else " "
	var alih: Dictionary = Db.paham.alih
	var out := []
	for k in bersih.split(" ", false):
		var a := k
		if not alih.has(a): a = _rapat(k)
		if not alih.has(a) and _tawa(a): a = "haha"
		if not alih.has(a):
			for s in AKHIRAN:
				if a.length() > s.length() + 3 and a.ends_with(s) and alih.has(a.trim_suffix(s)):
					a = a.trim_suffix(s)
					break
		out.append(alih.get(a, a))
	return " ".join(out)


## "baguuuus" -> "bagus"; huruf kembar yang wajar seperti "maaf" tetap.
static func _rapat(k: String) -> String:
	var out := ""
	var n := 0
	for i in k.length():
		n = n + 1 if i > 0 and k[i] == k[i - 1] else 1
		if n == 1 or n == 2 and _jumlah_sama(k, i) == 2: out += k[i]
	return out


static func _jumlah_sama(k: String, i: int) -> int:
	var a := i
	var b := i
	while a > 0 and k[a - 1] == k[i]: a -= 1
	while b < k.length() - 1 and k[b + 1] == k[i]: b += 1
	return b - a + 1


static func _tawa(k: String) -> bool:
	if k.length() < 4: return false
	for c in k:
		if not c in "hakwieo": return false
	return k.count("ha") + k.count("wk") + k.count("he") + k.count("hi") >= 2


## Kata kunci boleh menjadi awal kata yang lebih panjang, tetapi kata pendek harus sama persis supaya "pr" tidak kena "presiden".
static func _kena(t: String, k: String) -> bool:
	var at := t.find(k)
	while at >= 0:
		var awal := at == 0 or t[at - 1] == " "
		var ujung := at + k.length()
		if awal and (ujung == t.length() or t[ujung] == " " or k.length() >= 4 and t.substr(ujung).get_slice(" ", 0) in ["mu", "ku", "nya"] or k.length() >= 5 and t.find(" ", ujung) - ujung in [1, 2, 3] or k.length() >= 5 and t.find(" ", ujung) < 0 and t.length() - ujung <= 3):
			return true
		at = t.find(k, at + 1)
	return false


static func baca(teks: String) -> Dictionary:
	var t := baku(teks)
	var o := {"niat": "", "yakin": 0.0, "nada": 0.0, "tanya": teks.contains("?"), "tempat": "", "orang": "", "barang": "", "kata": t}
	if t == "":
		return o
	var kedua := 0.0
	for n: String in Db.paham.niat:
		var v := 0.0
		for k: String in Db.paham.niat[n]:
			if _kena(t, k): v += float(Db.paham.niat[n][k]) * (1.0 + 0.15 * k.count(" "))
		if v > o.yakin:
			kedua = o.yakin
			o.yakin = v
			o.niat = n
		elif v > kedua:
			kedua = v
	for k in Db.paham.tanya:
		if _kena(t, k): o.tanya = true
	for k in Db.paham.baik:
		if _kena(t, k): o.nada += -0.5 if _disangkal(t, k) else 0.5
	for k in Db.paham.buruk:
		if _kena(t, k): o.nada += 0.3 if _disangkal(t, k) else -0.7
	o.nada = clampf(o.nada, -1.0, 1.0)
	if o.niat == "puji" and o.nada < 0.0: o.niat = "kasar"
	if o.niat == "kasar" and o.nada > 0.0: o.niat = "puji"
	_sebutan(t, o)
	if o.tempat != "" and (o.tanya or o.niat == "jalan"): o.niat = "jalan"
	elif o.orang != "" and (o.niat in ["", "jalan", "gosip", "kabar"]): o.niat = "orang"
	return o


static func _disangkal(t: String, k: String) -> bool:
	var at := t.find(k)
	return t.substr(maxi(0, at - 13), mini(at, 13)).contains("tidak")


## Nama orang, tempat, dan barang yang disebut. Nama yang lebih panjang didahulukan supaya "Pak Tani" bukan sekadar "tani".
static func _sebutan(t: String, o: Dictionary) -> void:
	var paling := 0
	for d in Db.npcs + Db.folk.orang:
		var n: String = (d.nama as String).to_lower()
		for k in [n, n.trim_prefix("pak ").trim_prefix("bu ").trim_prefix("bang ").trim_prefix("kak ").trim_prefix("mbak ").trim_prefix("mas ").trim_prefix("tante ")]:
			if k.length() >= 3 and k.length() > paling and _kena(t, k):
				paling = k.length()
				o.orang = d.id
	for k in ["auditore", "ladesh", "gimank"]:              # dua sahabat itu sering disebut nama depannya atau belakangnya saja
		if paling < k.length() and _kena(t, k):
			paling = k.length()
			o.orang = "auditore" if k == "auditore" else "ladesh"
	paling = 0
	for id in Db.places:
		if Db.places[id] is Dictionary:
			var n := Tempat.nama(id).to_lower()
			if n.length() >= 4 and n.length() > paling and _kena(t, n):
				paling = n.length()
				o.tempat = id
	for k in SEBUTAN:
		if o.tempat == "" and _kena(t, k): o.tempat = SEBUTAN[k]
	paling = 0
	for id in Db.items:
		var n: String = (Db.items[id].nama as String).to_lower()
		if n.length() >= 4 and n.length() > paling and _kena(t, n):
			paling = n.length()
			o.barang = id


## Nada untuk komentar pendek: puji, lucu, tanya, kasar, atau biasa.
static func nada(teks: String) -> String:
	var p := baca(teks)
	if p.niat == "kasar" or p.nada <= -0.5: return "kasar"
	if p.niat == "lucu": return "lucu"
	if p.tanya: return "tanya"
	if p.niat in ["puji", "semangat", "terima_kasih", "cinta"] or p.nada >= 0.4: return "puji"
	return "biasa"
