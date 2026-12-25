extends Node
## Autoload "Game": seluruh keadaan permainan, aturan sederhana, dan simpan/muat aman.

signal notif(teks: String, jenis: String)
signal berubah(kunci: String)
signal misi_berubah
const VERSI := 3
const SLOT := 4   # 0 = autosave, 1..3 manual
const HARI := ["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"]
const MAPEL := ["Matematika", "Bahasa Indonesia", "Bahasa Inggris", "IPA", "IPS", "PPKn", "PJOK", "Seni Budaya", "Informatika"]
const NPC := {"syahrani": "Pak Syahrani", "ratna": "Bu Ratna", "bayu": "Pak Bayu", "lestari": "Bu Lestari", "imah": "Acil Imah", "dullah": "Paman Dullah", "karim": "Pak Karim", "nabila": "Nabila", "rangga": "Rangga", "sari": "Sari", "dimas": "Dimas", "yohanes": "Yohanes", "putri": "Putri", "fajar": "Fajar", "melati": "Melati", "aisyah": "Aisyah", "bagas": "Bagas", "ibu": "Ibu"}
const MURID := ["nabila", "rangga", "sari", "dimas", "yohanes", "putri", "fajar", "melati", "aisyah", "bagas"]
var S: Dictionary = {}
var dir := "user://simpan"
var misi_def: Dictionary = {}

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(dir); misi_def = baca_json("res://data/misi.json"); S = baru()

static func baca_json(p: String) -> Dictionary:
	if not FileAccess.file_exists(p): push_error("Data hilang: " + p); return {}
	var j = JSON.parse_string(FileAccess.get_file_as_string(p)); return j if j is Dictionary else {}

func baru() -> Dictionary:
	var mur := {}
	var dasar := {"nabila": [68, 80, "Rajin, ingin jadi perawat. Suka duduk di depan."], "rangga": [44, 40, "Cepat menangkap, tetapi sering terlambat dan mengantuk."], "sari": [58, 62, "Pendiam. Tulisannya rapi, jarang bertanya."], "dimas": [50, 55, "Suka bercanda. Mudah terdistraksi, mudah juga diajak kembali."], "yohanes": [62, 66, "Kapten kelas, jago voli. Pelan membaca, tekun."], "putri": [64, 70, "Suka menggambar di pinggir buku."], "fajar": [47, 58, "Sering bilang tidak bisa sebelum mencoba."], "melati": [60, 64, "Kritis. Pertanyaannya sering menohok."], "aisyah": [66, 72, "Suka menolong teman sebangku."], "bagas": [49, 48, "Diam-diam merakit radio bekas di rumah."]}
	for m in MURID: mur[m] = {"paham": dasar[m][0], "minat": dasar[m][1], "sifat": dasar[m][2], "hadir": 0, "absen": 0, "nilai": [], "catatan": []}
	return {"ver": VERSI, "nama": "", "gender": "p", "rupa": {"tone": 1, "rambut": 0, "kepala": false, "kacamata": false, "baju": "hitamputih"}, "mapel": 0, "hari": 1, "jam": 5.75, "uang": 187000, "energi": 78.0, "stres": 28.0, "mengajar": 32.0, "reputasi": 50.0, "rel": {}, "murid": mur, "flag": {}, "misi": {}, "aktif": "", "pesan": [], "buku": [], "jurnal": [], "honor": {"per_bulan": 500000, "tertunda": 500000, "diterima": 0}, "bensin": 35.0, "motor": [-147.0, 0, 14.6, 100.0], "pos": [], "tas": {"beras": 2, "lauk": 1, "fotokopi": 0}, "siap": {}, "hasil": {}, "tagihan": {}, "galeri": [], "main_detik": 0.0, "titik": "", "cuaca": "cerah"}

# ---------- angka ----------
func sapaan() -> String: return "Pak" if S.gender == "l" else "Bu"
func mapel() -> String: return MAPEL[S.mapel]
func rp(n: int) -> String:
	var s := str(absi(n)); var o := ""
	for i in s.length(): o += s[i] + ("." if (s.length() - i - 1) % 3 == 0 and i < s.length() - 1 else "")
	return ("-" if n < 0 else "") + "Rp" + o
func jam_teks(j := -1.0) -> String: var x: float = S.jam if j < 0 else j; var m := int(round(x * 60)); return "%02d.%02d" % [(m / 60) % 24, m % 60]
func nama_hari(h := -1) -> String: return HARI[(int(S.hari if h < 0 else h) + 6) % 7]
func isi(t: String) -> String:
	var kepada: String = S.nama if S.nama else "Guru"
	return t.replace("{nama}", kepada).replace("{sapa}", sapaan()).replace("{anda}", "Bapak" if S.gender == "l" else "Ibu").replace("{sapa_kecil}", sapaan().to_lower()).replace("{mapel}", mapel()).replace("{uang}", rp(S.uang)).replace("{honor}", rp(int(S.honor.tertunda)))

func uang(n: int, ket: String, diam := false) -> bool:
	if n < 0 and S.uang + n < 0: notif.emit("Uang tidak cukup untuk %s." % ket.to_lower(), "buruk"); return false
	S.uang += n; S.buku.append([S.hari, S.jam, n, ket, S.uang])
	if S.buku.size() > 120: S.buku.pop_front()
	if not diam: notif.emit("%s  %s%s" % [ket, "+" if n > 0 else "", rp(n)], "uang")
	berubah.emit("uang"); return true

func ubah(k: String, n: float, diam := true) -> void:
	S[k] = clampf(S[k] + n, 0, 100); berubah.emit(k)
	if not diam and absf(n) >= 1: notif.emit("%s %s" % [{"energi": "Energi", "stres": "Beban pikiran", "mengajar": "Kemampuan mengajar", "reputasi": "Reputasi"}[k], "naik" if n > 0 else "turun"], "baik" if (n > 0) != (k == "stres") else "buruk")

func rel(n: String) -> int: return int(S.rel.get(n, 20))
func ubah_rel(n: String, d: int) -> void:
	S.rel[n] = clampi(rel(n) + d, 0, 100); berubah.emit("rel")
	if absi(d) >= 3: notif.emit("%s %s" % [NPC.get(n, n), "akan mengingat ini." if d > 0 else "tampak kecewa."], "baik" if d > 0 else "buruk")

func flag(f: String) -> bool: return bool(S.flag.get(f, false))
func set_flag(f: String, x := true) -> void: S.flag[f] = x; berubah.emit("flag")

func waktu(menit: float) -> void:
	S.jam = minf(S.jam + menit / 60.0, 23.9); berubah.emit("jam")

func pesan(dari: String, teks: String) -> void:
	S.pesan.append({"d": dari, "t": teks, "h": S.hari, "j": S.jam, "b": false}); notif.emit("Pesan baru: " + NPC.get(dari, dari), "pesan"); berubah.emit("pesan")
	if S.pesan.size() > 80: S.pesan.pop_front()

# ---------- misi ----------
func misi_mulai(id: String) -> void:
	if S.misi.has(id): return
	S.misi[id] = {"tahap": 0, "selesai": false}
	if misi_def[id].get("utama", false): S.aktif = id
	notif.emit("Tugas baru: " + str(misi_def[id].judul), "misi"); misi_berubah.emit()

func misi_ke(id: String, tahap: int) -> void:
	if not S.misi.has(id): misi_mulai(id)
	var m: Dictionary = S.misi[id]
	if m.selesai or m.tahap >= tahap: return
	m.tahap = tahap
	if tahap >= misi_def[id].tahap.size():
		m.selesai = true; notif.emit("Selesai: " + str(misi_def[id].judul), "baik")
		if S.aktif == id: S.aktif = ""
		for q in S.misi: if not S.misi[q].selesai and S.aktif == "": S.aktif = q
	misi_berubah.emit()

func tahap(id: String) -> int: return int(S.misi[id].tahap) if S.misi.has(id) else -1
func misi_selesai(id: String) -> bool: return S.misi.has(id) and S.misi[id].selesai
func tujuan() -> Dictionary:
	var id: String = S.aktif
	if id == "" or not S.misi.has(id) or S.misi[id].selesai: return {}
	var d: Dictionary = misi_def[id]; var t: Dictionary = d.tahap[int(S.misi[id].tahap)]
	return {"id": id, "judul": d.judul, "teks": isi(t.t), "di": t.get("di", ""), "utama": d.get("utama", false)}

# ---------- syarat & akibat (dipakai dialog, misi, kejadian) ----------
func cek(s: String) -> bool:
	for p in s.split("&", false):
		if not _cek1(p.strip_edges()): return false
	return true

func _cek1(p: String) -> bool:
	if p.begins_with("!"): return not _cek1(p.substr(1))
	for op: String in [">=", "<=", "==", ">", "<"]:
		if op in p:
			var a: float = nilai(p.get_slice(op, 0).strip_edges()); var b := float(p.get_slice(op, 1))
			return a >= b if op == ">=" else a <= b if op == "<=" else is_equal_approx(a, b) if op == "==" else a > b if op == ">" else a < b
	return flag(p)

func nilai(k: String) -> float:
	if k.begins_with("rel."): return rel(k.substr(4))
	if k.begins_with("misi."): return float(tahap(k.substr(5)))
	if k.begins_with("tas."): return float(S.tas.get(k.substr(4), 0))
	if k.begins_with("murid."): return float(S.murid[k.get_slice(".", 1)][k.get_slice(".", 2)])
	return float(S.get(k, 0)) if not (S.get(k) is bool) else (1.0 if S[k] else 0.0)

func jalankan(e: String) -> bool:
	var ok := true
	for p in e.split(";", false):
		var a := p.strip_edges().split(":", true, 2); var c := a[0].strip_edges(); var x := a[1].strip_edges() if a.size() > 1 else ""; var y := a[2].strip_edges() if a.size() > 2 else ""
		if c in ["energi", "stres", "mengajar", "reputasi"]: ubah(c, float(x), false)
		elif c.begins_with("rel."): ubah_rel(c.substr(4), int(x))
		elif c.begins_with("murid."): var m: Dictionary = S.murid[c.get_slice(".", 1)]; var k := c.get_slice(".", 2); m[k] = clampf(m[k] + float(x), 0, 100)
		elif c.begins_with("tas."): S.tas[c.substr(4)] = int(S.tas.get(c.substr(4), 0)) + int(x)
		elif c == "uang": ok = uang(int(x), isi(y)) and ok
		elif c == "flag": set_flag(x)
		elif c == "hapus": S.flag.erase(x)
		elif c == "waktu": waktu(float(x))
		elif c == "misi": misi_ke(x, int(y)) if y != "" else misi_mulai(x)
		elif c == "pesan": pesan(x, isi(y))
		elif c == "bensin": S.bensin = clampf(S.bensin + float(x), 0, 100); berubah.emit("bensin")
		elif c == "honor": S.honor.tertunda = maxi(0, int(S.honor.tertunda) - int(x)); S.honor.diterima += int(x); ok = uang(int(x), y if y else "Honor mengajar") and ok
		elif c == "catat": S.murid[x].catatan.append([S.hari, isi(y)])
		elif c == "notif": notif.emit(isi(x), "info")
		elif c != "": push_error("Akibat tak dikenal: " + p)
	return ok

# ---------- simpan / muat ----------
var potret: Image          # tangkapan layar kecil untuk kartu simpanan
func path_potret(slot: int) -> String: return "%s/slot%d.jpg" % [dir, slot]
func _path(slot: int, bak := false) -> String: return "%s/slot%d%s" % [dir, slot, ".bak" if bak else ".json"]

func simpan(slot: int) -> bool:
	S.ver = VERSI; S["waktu_simpan"] = Time.get_datetime_string_from_system(false, true); var isi_ := JSON.stringify(S); var bungkus := JSON.stringify({"v": VERSI, "crc": isi_.md5_text(), "isi": isi_})
	var tmp := _path(slot) + ".tmp"; var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: notif.emit("Gagal menyimpan: penyimpanan tidak bisa ditulis.", "buruk"); return false
	f.store_string(bungkus); f.flush(); var err := f.get_error(); f.close()
	if err != OK or _baca(tmp).is_empty(): notif.emit("Gagal menyimpan: ruang penyimpanan mungkin penuh.", "buruk"); return false
	if not _baca(_path(slot)).is_empty(): DirAccess.copy_absolute(_path(slot), _path(slot, true))
	if DirAccess.rename_absolute(tmp, _path(slot)) != OK: notif.emit("Gagal menyimpan berkas.", "buruk"); return false
	if potret: potret.save_jpg(path_potret(slot), .82)
	return true

func _baca(p: String) -> Dictionary:
	if not FileAccess.file_exists(p): return {}
	var js := JSON.new()
	if js.parse(FileAccess.get_file_as_string(p)) != OK or not js.data is Dictionary: return {}
	var b: Dictionary = js.data
	if not b.has("isi") or str(b.isi).md5_text() != b.get("crc", ""): return {}
	var j2 := JSON.new()
	return j2.data if j2.parse(b.isi) == OK and j2.data is Dictionary else {}

func info(slot: int) -> Dictionary:
	## {} kosong; {"rusak": true} bila berkas dan cadangan sama-sama tidak terbaca
	var d := _baca(_path(slot))
	if d: return d
	d = _baca(_path(slot, true))
	if d: d["dari_cadangan"] = true; return d
	return {"rusak": true} if FileAccess.file_exists(_path(slot)) else {}

func muat(slot: int) -> bool:
	var d := info(slot)
	if d.is_empty() or d.has("rusak"): return false
	var pulih: bool = d.has("dari_cadangan"); d.erase("dari_cadangan"); S = _gabung(baru(), d)
	for k in ["hari", "uang", "mapel"]: S[k] = int(S[k])
	if pulih: notif.emit("Berkas utama rusak. Dipulihkan dari cadangan.", "info")
	misi_berubah.emit(); berubah.emit("semua"); return true

func _gabung(dasar: Dictionary, d: Dictionary) -> Dictionary:
	for k in d:
		if dasar.has(k) and dasar[k] is Dictionary and d[k] is Dictionary: dasar[k] = _gabung(dasar[k], d[k])
		elif not dasar.has(k) or dasar[k] == null or typeof(dasar[k]) == typeof(d[k]) or (dasar[k] is int and d[k] is float) or (dasar[k] is float and d[k] is int): dasar[k] = d[k]
	return dasar

func hapus(slot: int) -> void:
	for p in [_path(slot), _path(slot, true), path_potret(slot)]: if FileAccess.file_exists(p): DirAccess.remove_absolute(p)

func terakhir() -> int:
	var b := -1; var t := ""
	for i in SLOT:
		var d := info(i)
		if d.has("waktu_simpan") and str(d.waktu_simpan) > t: t = d.waktu_simpan; b = i
	return b

func galeri_buka(id: String) -> void:
	if not id in S.galeri: S.galeri.append(id)
	var c := ConfigFile.new(); c.load("user://galeri.cfg"); c.set_value("g", id, true); c.save("user://galeri.cfg")
func galeri_ada(id: String) -> bool: var c := ConfigFile.new(); c.load("user://galeri.cfg"); return c.get_value("g", id, false)
