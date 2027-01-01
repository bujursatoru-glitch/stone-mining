class_name Kampung
extends Panggung
## Generator drama warga. Beberapa kali semenit ia melihat siapa saja yang benar-benar ada di sekitar pemain, di mana, sedang apa, dan
## bagaimana hubungan mereka, lalu memilih satu adegan yang pemicunya terpenuhi. Pelakunya warga itu sendiri, bukan orang khusus; sesudahnya
## mereka kembali ke jadwalnya, dan akibatnya tinggal: makin akrab, atau berselisih sampai ada yang mengalah.

const JEDA_ADEGAN := [20.0, 44.0]
const JANGKAU := 380.0             ## sejauh ini dari pemain pelakunya dicari
const CALON := 11                  ## paling banyak orang yang ditimbang sekali cari
const TAK_IKUT := ["tamu", "damkar", "medis"]           ## yang sedang bertugas resmi tidak diajak melawak

var _terganggu := false
var _tempat_kini := ""


func siapkan(world: World) -> void:
	super(world)
	saluran = "kampung"
	folder = "komedi"
	_jeda = 14.0


func boleh_menonton(n: Warga) -> bool:
	return not n.gaya in ["tamu"]


func _tempat(k: String) -> Vector2:
	if k == "pintu": return Tempat.pintu(kini.peran.a.rumah)
	return super(k)


# ---------------------------------------------------------------- setiap bingkai
func tick(delta: float) -> void:
	_menonton(delta, tengah().distance_to(w.player.pos) if not kini.is_empty() else 999.0)
	if not kini.is_empty():
		if not _utuh():
			batal()
			return
		_umur += delta
		if _terlihat(): _lihat += delta
		_diganggu()
		_jalankan(delta)
		return
	_jeda -= delta
	_cek -= delta
	if _cek > 0.0: return
	_cek = 1.3
	if _jeda > 0.0 or not luang() or w.beradegan(self) or w.duo.giliran() or not w.control or w.player.vehicle != "": return
	if coba() == "": _jeda = 3.0


## Pelakunya masih bisa bermain dan tidak ditinggal jauh.
func _utuh() -> bool:
	for n: Warga in kini.orang:
		if n.naik or n.talking > 0.0: return false
		if n.pos.distance_to(w.player.pos) > 900.0: return false
	return true


## Pemain menerobos di tengah adegan: sekali saja salah satunya menegur, lalu adegannya diteruskan.
func _diganggu() -> void:
	if _terganggu or w.player.vehicle != "" or w.player.speed_now < 30.0 or _umur < 2.0: return
	for n: Warga in kini.orang:
		if n.visible and n.pos.distance_to(w.player.pos) < 15.0:
			_terganggu = true
			w.penduduk.balon.diam(n)
			w.penduduk.balon.emot(n, "kaget")
			ucapkan(n, Db.kampung.ganggu[randi() % Db.kampung.ganggu.size()])
			return


# ---------------------------------------------------------------- mencari peran
func _bisa(n: Warga) -> bool:
	return n.visible and not n.gaya in TAK_IKUT and not n.id in Dramok.DUO and not n.def.has("resmi") and n.bebas() and not n.mode in ["hadir", "baris", "pimpin"]


## Sedang berjalan biasa dan boleh dihentikan sebentar.
func _lewat(n: Warga) -> bool:
	return n.visible and not n.gaya in TAK_IKUT and not n.id in Dramok.DUO and not n.path.is_empty() and not n.cakap and n.tugas.is_empty() and n.talking <= 0.0 and n._aksi_sisa <= 0.0 and n.mode in ["", "patroli"] and not n.ke_mobil and not n._membawa and not n._dorong \
		and w.penduduk.jalan.luar_lajur(n.pos).distance_squared_to(n.pos) < 4.0


## Orang-orang di sekitar yang bisa bermain: [yang diam, yang berjalan], yang terdekat lebih dulu.
func _sekitar() -> Array:
	var l := w.penduduk.tampak.filter(func(n): return n.pos.distance_to(w.player.pos) < JANGKAU)
	l.sort_custom(func(a, b): return a.pos.distance_squared_to(w.player.pos) < b.pos.distance_squared_to(w.player.pos))
	return [l.filter(_bisa).slice(0, CALON), l.filter(_lewat).slice(0, CALON)]


## Pasangan (a, b) yang memenuhi pemicu adegan ini.
func _pasangan(d: Dictionary, diam: Array, lewat: Array) -> Array:
	var out := []
	var jarak := float(d.pemicu.jarak)
	match d.pemicu.jenis:
		"papasan":
			for b: Warga in lewat:
				for a: Warga in diam + lewat:
					if a != b and a.pos.distance_to(b.pos) < jarak and not a.terpaku(): out.append([a, b])
		"tamu":                                      # b bertandang ke rumah a; a sedang di dalam rumahnya atau di halamannya
			for b: Warga in diam:
				if b.terpaku(): continue
				for id in w._dekat_rumah():
					if not Tempat.hunian(id) or id == b.rumah or Tempat.pintu(id).distance_to(b.pos) > jarak: continue
					for a: Warga in w.penghuni(id):
						if a != b and not a.naik and a.tugas.is_empty() and not a.cakap and not a.id in Dramok.DUO and not a.gaya in TAK_IKUT and (a.inside and a.di == id or a in diam): out.append([a, b])
		_:
			for a: Warga in diam:
				for b: Warga in diam:
					if a != b and a.pos.distance_to(b.pos) < jarak: out.append([a, b])
	return out


## Lokasi pasangan ini termasuk yang disebut naskahnya?
func _di(d: Dictionary, a: Warga, b: Warga) -> String:
	if d.pemicu.jenis == "tamu": return "rumah"
	var g := DramaWarga.golongan(b.place if d.pemicu.jenis != "papasan" else a.place, not (a if d.pemicu.jenis == "papasan" else b).path.is_empty())
	return g if g in d.lokasi else ""


## Cari pemeran untuk satu adegan. Kembali {} atau {a, b, c?, di}.
func peran_untuk(d: Dictionary, paksa := false) -> Dictionary:
	var l := _sekitar()
	var pasang := _pasangan(d, l[0], l[1])
	pasang.shuffle()
	var s := w.sim.s
	for e in pasang.slice(0, 60):
		var a: Warga = e[0]
		var b: Warga = e[1]
		if not DramaWarga.cocok(a.id, a.gaya, d.peserta.a) or not DramaWarga.cocok(b.id, b.gaya, d.peserta.b) or not DramaWarga.boleh(s, d, a.id, b.id, paksa): continue
		var di := _di(d, a, b)
		if di == "": continue
		var out := {"a": a, "b": b}
		if d.peserta.has("c"):
			for c: Warga in l[0]:
				if c != a and c != b and not c.terpaku() and c.pos.distance_to(b.pos) < 260.0 and DramaWarga.cocok(c.id, c.gaya, d.peserta.c):
					out["c"] = c
					break
			if not out.has("c"): continue
		return {"peran": out, "di": di}
	return {}


## Mulai satu adegan yang cocok dengan keadaan sekarang. `paksa` menyebut adegannya. Kembali id-nya, atau "".
func coba(paksa := "") -> String:
	var s := w.sim.s
	var calon: Array = Db.kampung.adegan.filter(func(d): return d.id == paksa) if paksa != "" else Db.kampung.adegan.map(func(d): return [pow(randf(), 1.0 / maxf(0.01, DramaWarga.bobot(s, d))), d])
	if paksa == "":
		calon.sort_custom(func(x, y): return x[0] > y[0])
		calon = calon.map(func(x): return x[1])
	for d in calon:
		if paksa == "" and not _mungkin(s, d): continue
		var p := peran_untuk(d, paksa != "")
		if p.is_empty(): continue
		main(d, p.peran, p.di)
		return d.id
	return ""


## Saringan murah sebelum mencari orangnya.
func _mungkin(s: GameState, d: Dictionary) -> bool:
	if Kejadian.sekarang(s) < float(DramaWarga.siap(s).nanti.get(d.id, -1.0)): return false
	return not d.kondisi.has("jam") or s.hour >= d.kondisi.jam[0] and s.hour < d.kondisi.jam[1]


func main(d: Dictionary, peran: Dictionary, di: String) -> void:
	_terganggu = false
	_tempat_kini = di
	var pelaku := peran.values()
	for n: Warga in pelaku:
		if not n.path.is_empty(): n.path = PackedVector2Array()
	if not peran.b.inside: w.penduduk.obrolan.beri_panggung(peran.b.pos)
	var soal := Sosial.selisih(w.sim.s, peran.a.id, peran.b.id)
	mainkan(d, peran, pelaku)
	kini["tempat"] = NpcLogic.pokok(peran.b.place.trim_prefix("pulang:").trim_prefix("dalam:")) if not peran.b.place.begins_with("@") and not peran.b.place.contains("patroli") else ""
	kini.nama["soal"] = Db.kampung.soal.get(soal.get("s", ""), "")


func _selesai() -> void:
	var id: String = kini.id
	var a: Warga = kini.peran.a
	var b: Warga = kini.peran.b
	var lihat := _lihat >= _umur * 0.5
	super()
	w.penduduk.obrolan.panggung = Vector2.INF
	DramaWarga.catat(w.sim.s, id, a.id, b.id, lihat)
	_jeda = randf_range(JEDA_ADEGAN[0], JEDA_ADEGAN[1])


func batal() -> void:
	_tunda(DramaWarga.siap)
	if not kini.is_empty(): w.penduduk.obrolan.panggung = Vector2.INF
	super()
	_jeda = maxf(_jeda, 9.0)
