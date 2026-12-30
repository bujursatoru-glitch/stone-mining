extends LapanganUji
## Daftar periksa pembaruan besar: setiap fungsi membuktikan satu bagian dokumen permintaan, lewat data dan dunia yang berjalan.
## RINCI=1 mencetak buktinya. Kontrol, UI, dan simpanan lama diuji di tests/kontrol, muat, dan uji.
## godot --headless --path . res://tests/permintaan.tscn -- [nama]

const PETA := {
	"desa": {"rumah warga": ["rumah_a", "rumah_k", "rumah_vina"], "kantor desa": ["balai"], "warung": ["warung"], "lapangan": ["lapangan_desa", "lapangan"], "pos ronda": ["pos_ronda"], "pasar": ["los_desa"], "tempat ibadah": ["masjid", "surau"], "sekolah": ["sd_gerbang"], "puskesmas": ["puskesmas"], "kopdes": ["kopdes"]},
	"kota": {"pertokoan": ["toko_buku", "toko_baju", "elektronik"], "perkantoran": ["kantor_dinas", "kantor_tio", "kantor_bian"], "apartemen": ["apartemen"], "rumah makan": ["rumah_makan"], "bengkel": ["bengkel_kota"], "SPBU": ["spbu"], "terminal": ["terminal"], "kantor polisi": ["polisi"], "rumah sakit": ["rumah_sakit"], "pasar modern": ["swalayan"]},
	"perkebunan": {"kebun rakyat": ["kebun"], "perkebunan besar": ["kebun_riski", "kebun_bian2"], "gudang": ["gudang_riski", "gudang_bian"], "pabrik": ["pabrik"], "area timbang": ["timbang_riski", "lapak"], "garasi": ["garasi_riski", "garasi_bian"]},
	"alam": {"hutan": ["hutan"], "sungai": ["sungai"], "jembatan": ["jembatan"], "perbukitan": ["bukit_barat"], "konservasi": ["konservasi"], "pertanian": ["sawah_barat", "ladang"]}}
const TOKOH := {"vina": "ibu", "tio": "tambang", "afan": "rumah_sakit", "reza": "apartemen", "ariski": "polisi", "bian": "kebun_bian2", "riski": "kebun_riski", "geral": "sasana"}
const PROFESI := {"petani": ["petani_sawah", "petani_ladang"], "buruh": ["riski", "bian", "bian_rawat"], "sopir": ["sopir_angkot", "sopir_bus", "sopir_mbg"], "pedagang": ["pedagang_los", "pedagang_buah", "keliling_buah"], "guru": ["guru_sd", "guru_smp", "guru_sma"], "dokter": ["@afan"], "perawat": ["puskesmas", "rumah_sakit"], "polisi": ["polisi_jalan", "polisi_piket", "@ariski"], "pemadam": ["damkar"], "mekanik": ["mekanik", "@andi"], "penambang": ["tambang"], "pengusaha": ["@tio", "@reza", "@bian", "@riski"], "koperasi": ["kopdes", "gudang_kopdes"], "pegawai": ["pegawai_kab", "dinas"], "jurnalis": ["jurnalis"], "koki": ["koki_mbg", "jaga_makan"], "pabrik": ["pabrik"], "nelayan": ["nelayan"], "tukang": ["tukang", "tukang_desa"], "kebersihan": ["kebersihan", "kebersihan_desa"]}
const BERBAHAYA := ["tambang", "tambang_timbun", "kantor_tambang", "bengkel_tambang", "pabrik", "proyek", "pemecah", "kebun_riski", "kebun_riski2", "kebun_bian2", "gudang_riski", "gudang_bian", "garasi_riski", "garasi_bian", "timbang_riski", "pembalakan"]
const ANGKUTAN := {"motor": ["motor_desa", "motor_kota", "ojek"], "mobil pribadi": ["mobil_kota"], "pickup": ["pickup_joko", "kopdes"], "truk sawit": ["truk_riski", "truk_bian", "truk_tbs"], "mobil MBG": ["mbg"], "mobil polisi": ["polisi"], "ambulans": ["ambulans", "ambulans_desa"], "mobil pemadam": ["damkar", "damkar2"], "bus sekolah": ["bus_sekolah"], "kendaraan umum": ["angkot", "angkot2", "bus"], "traktor": ["traktor_sawah"], "kapal sungai": ["ces_hulu", "ces_nelayan"]}

var _bukti := {}


func bukti(apa: String, isi: Variant) -> void:
	if not _bukti.has(apa):
		_bukti[apa] = isi
		if OS.has_environment("RINCI"):
			print("      %-44s %s" % [apa, str(isi).left(210)])


func ada(apa: String) -> void:
	yes(_bukti.has(apa), "terlihat di dunia: " + apa)


## Semua tempat yang didatangi orang menurut jadwalnya -> daftar orang.
func _pengunjung() -> Dictionary:
	var out := {}
	for n in w.penduduk.semua:
		var p: Dictionary = n.def if n.tokoh or not n.def.has("peran") else Db.folk.profil[n.def.peran]
		for k in ["jadwal", "jadwal_libur", "jadwal_jembatan"]:
			for e in p.get(k, []):
				var at := NpcLogic.pokok(e[1])
				var isi: Array = [at] if not at in ["patroli", "keliling"] else Db.folk.patroli[(e[1] as String).get_slice(":", 1)]
				if at in ["dalam", "kendara"]: isi = [(e[1] as String).get_slice(":", 1)]
				for x in isi:
					if not out.has(x): out[x] = {}
					out[x][n.id] = true
	return out


# ---------------------------------------------------------------- 8. peta
func uji_peta() -> bool:
	await _dunia(9.0)
	var rumah := Tempat.titik("rumah")
	var datang := _pengunjung()
	for daerah in PETA:
		for apa in PETA[daerah]:
			for id in PETA[daerah][apa]:
				var at := Tempat.titik(id)
				yes(at != Vector2.INF, "%s: %s (%s) ada di peta" % [daerah, apa, id])
				if at == Vector2.INF: continue
				yes(w.penduduk.tersambung(rumah, w.grid.unstuck(at, Warga.BADAN)), "%s (%s) bisa didatangi dari rumah pemain" % [apa, id])
				var fungsi := w._sekitar(at).filter(func(t): return t.pos.distance_to(at) < 260.0).map(func(t): return "%s:%s" % [t.jenis, t.id])
				var orang: Array = datang.get(id, {}).keys()
				yes(not fungsi.is_empty() or orang.size() >= 2, "%s (%s) punya kegunaan" % [apa, id])
				bukti("%s: %s [%s]" % [daerah, apa, id], "%d orang, %s" % [orang.size(), fungsi.slice(0, 5)])
	yes(Db.map.jaringan.size() > 0 and Db.map.w * 32 > 11000, "satu dunia yang menyambung, %d x %d petak" % [Db.map.w, Db.map.h])
	return true


# ---------------------------------------------------------------- 9. sekolah
func uji_sekolah() -> bool:
	await _dunia(9.0)
	yes("fiksi" in (Db.sekolah.catatan as String).to_lower(), "ditandai sebagai latar fiksi")
	for sk in Db.sekolah.sekolah:
		for b in ["kelas", "lapangan", "kantin", "gerbang", "guru"]:
			yes(Tempat.titik(sk.id + "_" + b) != Vector2.INF, "%s: %s" % [sk.nama, b])
		var h: Array = Db.map.wilayah.filter(func(x): return x.nama == sk.nama)
		eq(h.size(), 1, sk.nama + ": halamannya bernama")
		var r := Rect2(h[0].rect[0], h[0].rect[1], h[0].rect[2], h[0].rect[3]).grow(24)
		var benda: Array = Db.map.benda.filter(func(b): return r.has_point(Vector2(b[1], b[2]))).map(func(b): return b[0])
		yes("rak_sepeda" in benda, sk.nama + ": tempat parkir")
		yes(benda.any(func(b): return b in ["ayunan", "perosotan", "ring_kiri", "gawang_kiri"]), sk.nama + ": area bermain")
		var murid: Array = Db.folk.orang.filter(func(o): return (o.get("peran", "") as String).begins_with("murid_" + sk.id))
		yes(murid.size() >= 6, "%s: %d murid" % [sk.nama, murid.size()])
		for o in sk.guru + [sk.kepsek, sk.satpam, sk.kantin]:
			yes(not Db.orang(o).is_empty() and w.penduduk.per_id.has(o), "%s: %s ada di dunia" % [sk.nama, o])
		# satu hari biasa: Selasa
		var s := w.sim.s
		s.day = 16
		var m: Dictionary = murid[0]
		var di := func(jam: float) -> String:
			s.hour = jam
			return NpcLogic.plan(s, m, false)[0]
		eq(di.call(6.4), sk.id + "_gerbang", sk.nama + ": pagi datang ke gerbang")
		eq(di.call(8.0), "dalam:%s_kelas" % sk.id, sk.nama + ": belajar di kelas")
		yes((di.call(9.7) as String).ends_with(":main"), sk.nama + ": istirahat bermain, " + di.call(9.7))
		var pulang: float = float(sk.pulang) + 0.3
		yes(not (di.call(pulang + 0.6) as String).begins_with("dalam:" + sk.id), "%s: pulang, pukul %.1f di %s" % [sk.nama, pulang + 0.6, di.call(pulang + 0.6)])
		var sore := murid.filter(func(o):
			for hr in [16, 17, 18, 19]:                    # Selasa sampai Jumat, tidak semua anak bermain tiap hari
				s.day = hr
				for j in [14.6, 15.2, 15.8, 16.4, 17.0]:
					s.hour = j
					if ":main" in NpcLogic.plan(s, o, false)[0]: return true
			return false)
		s.day = 16
		yes(sore.size() >= 2, "%s: %d murid bermain sesudah sekolah" % [sk.nama, sore.size()])
		yes(sk.ekskul.hari.size() > 0 and sk.ekskul.nama != "", sk.nama + ": ekstrakurikuler " + sk.ekskul.nama)
		yes(Db.acara.filter(func(a): return (a.id as String).ends_with("_" + sk.id)).size() >= 2, sk.nama + ": acara sekolah")
		bukti(sk.nama, "%d murid, urusan %s" % [murid.size(), sk.urusan.map(func(u): return u.nama)])
	# yang diminta: membantu guru, mengantar barang, kegiatan sekolah, barang hilang, kegiatan masyarakat
	var u: Array = Db.sekolah.sekolah.reduce(func(l, x): return l + x.urusan, [])
	for e in [["membantu guru", ["tamu", "alam", "tanah", "usaha"]], ["mengantar barang", ["antar_buku"]], ["kegiatan sekolah", ["ring", "bazar_kelas", "dongeng"]], ["menemukan barang hilang", ["topi", "botol", "dompet"]], ["kegiatan masyarakat", ["poster", "seberang"]]]:
		yes(u.any(func(x): return x.id in e[1] and x.langkah.size() >= 1), "urusan sekolah: " + e[0])
	return true


## Anak-anak tidak pernah berada di tempat berbahaya, tidak ikut aksi, dan malam hari sudah di rumah.
func uji_anak_aman() -> bool:
	var s := game().s
	s.flags["jembatan"] = true
	var anak: Array = Db.folk.orang.filter(func(o): return NpcLogic.gaya(o) in NpcLogic.ANAK)
	yes(anak.size() >= 25, "%d anak dan pelajar" % anak.size())
	var salah := {}
	for hari in range(1, 15):
		s.day = hari
		for j in 48:
			s.hour = j * 0.5
			s.weather = "cerah"
			for o in anak:
				var at := NpcLogic.plan(s, o, false)[0] as String
				var p := NpcLogic.pokok(at)
				if p in BERBAHAYA or at.begins_with("acara:aksi_"): salah[o.id + " " + at] = true
				if (s.hour >= 21.5 or s.hour < 5.0) and not at.begins_with("pulang:"): salah["%s malam di %s" % [o.id, at]] = true
	eq(salah.keys(), [], "anak-anak di tempat yang aman selama dua pekan")
	for k in Db.kejadian.jenis:
		for t in Db.kejadian.jenis[k].peran:
			for r in Db.kejadian.jenis[k].peran[t]:
				if "anak" in r.siapa: yes(r.get("at", "") == "pulang" or r.get("di", "") in ["kumpul", "tenda"], "%s/%s: anak-anak hanya diungsikan" % [k, t])
	for j in Db.jobs: yes(not NpcLogic.gaya(Db.orang(j.bos)) in NpcLogic.ANAK, j.id + ": pemberi kerjanya orang dewasa")
	return true


# ---------------------------------------------------------------- 10. dapur MBG
func uji_dapur_mbg() -> bool:
	await _dunia(4.4, true, 16)
	var s := w.sim.s
	w.player.pos = w.grid.unstuck(Vector2(200, 1424), Pemain.HALF)      # di tepi, bukan di tengah jalan
	eq(Db.mbg.tahap.map(func(t): return t.nama).size(), 5, "lima tahap kerja: %s" % [Db.mbg.tahap.map(func(t): return t.nama)])
	for e in [["koki", "koki_mbg"], ["petugas dapur dan distribusi", "bagi_mbg"], ["pengemudi", "sopir_mbg"]]:
		yes(Db.folk.orang.any(func(o): return o.get("peran", "") == e[1]), "ada " + e[0])
	for k in ["dapur_mbg", "dapur_muat"]: yes(Tempat.titik(k) != Vector2.INF, "bagian dapur: " + k)
	yes(Db.map.parkir.has("mbg") and Art.has("k/van_mbg/4/0"), "tempat parkir dan mobil MBG")
	for j in ["mbg", "mbg_antar", "mbg_gizi"]: yes(not Kerja.def(j).is_empty(), "pemain bisa ikut: " + j)
	# satu pagi: memasak, memuat, mengantar, lalu dimakan
	var van: Mobil = w.traffic.per_id["mbg"]
	var lihat := {}
	while s.hour < 12.4:
		s.hour += 0.1 / 40.0
		s.weather = "cerah"
		w.view = Rect2(Tempat.titik("dapur_mbg") - Vector2(320, 180), Vector2(640, 360)) if s.hour < 8.2 else Rect2(van.pos - Vector2(320, 180), Vector2(640, 360))
		w._t += 0.1
		w.penduduk.tick(0.1, w.view, true)
		w.traffic.tick(0.1, w.view)
		for n in w.penduduk.semua:
			if n.def.get("peran", "") in ["koki_mbg", "bagi_mbg", "sopir_mbg"] and not n.inside:
				lihat["%s %s" % [n.def.peran, n.anim if not n.naik else "di mobil"]] = snappedf(s.hour, 0.1)
		if van.st == "singgah": lihat["singgah " + str(van.henti[van.ke] if van.ke >= 0 and van.ke < van.henti.size() else "")] = snappedf(s.hour, 0.1)
	yes(lihat.has("koki_mbg aduk"), "koki terlihat memasak")
	yes(lihat.keys().any(func(k): return k.begins_with("koki_mbg kotak") or k.begins_with("bagi_mbg kotak")), "kotaknya diangkut ke mobil")
	yes(lihat.has("sopir_mbg di mobil") and lihat.has("bagi_mbg di mobil"), "sopir dan petugas distribusi ikut di mobil")
	for t in Mbg.tujuan(s): yes(float(s.mbg.tiba.get(t, -1.0)) > 8.0, "%s menerima makanan pukul %.1f" % [t, float(s.mbg.tiba.get(t, -1.0))])
	bukti("dapur MBG", lihat)
	return true


# ---------------------------------------------------------------- 11. Kopdes
func uji_kopdes() -> bool:
	await _dunia(9.0)
	var sim := w.sim
	var s := sim.s
	s.money = 5000000
	Kopdes.siapkan(s)
	for k in ["kopdes", "gudang_kopdes"]: yes(Db.has_def("bangunan", k), "bangunan " + k)
	eq(Kopdes.gabung(sim), "", "menjadi anggota")
	var uang := s.money
	eq(Kopdes.beli(sim, "beras", 2), "", "membeli kebutuhan sehari-hari")
	yes(s.money < uang and s.bag.count("beras") >= 2, "uang berkurang dan barangnya masuk tas")
	yes(Db.kopdes.stok.has("pupuk") and Db.kopdes.stok.has("pestisida"), "kebutuhan pertanian dijual: %s" % [Db.kopdes.stok.keys()])
	yes(Kopdes.harga_pangan(s, Db.kopdes.pangan.keys()[0]) > 0, "harga beli hasil kebun terlihat")
	s.bag.add("sayur", 5)
	yes(Kopdes.jual_pangan(sim, "sayur", 5) > 0, "menjual hasil kebun")
	var r := Kopdes.rencana(s, 1000000, 6)
	yes(not r.is_empty(), "ketentuan pinjaman ditampilkan: %s" % [r])
	yes(Db.kopdes.usul.size() >= 4 and Db.kopdes.has("pupuk") and Db.kopdes.has("bibit") and Db.kopdes.has("jemput"), "program koperasi")
	yes(w.penduduk.semua.filter(func(n): return n.gaya == "kopdes").size() >= 3, "pengurus koperasi")
	yes(Cerita.def("kopdes_gudang").langkah.size() > 3, "cerita ekonomi masyarakat")
	return true


# ---------------------------------------------------------------- 12. kunjungan
func uji_kunjungan() -> bool:
	yes("fiksi" in Kunjungan.catatan().to_lower() or "rekaan" in Kunjungan.catatan().to_lower(), "catatan fiksi: " + Kunjungan.catatan())
	var semua: Array = [Kunjungan.SIAP] + Kunjungan.ACARA
	var peran := {}
	var naskah := 0
	for id in semua:
		var a := Acara.def(id)
		yes(a.get("rekaan", false) == true and a.peran.size() >= 5, id + " ditandai rekaan")
		naskah += a.naskah.size()
		for p in a.peran:
			for o in p.siapa: peran[o] = true
	for e in [["pejabat", ["pak_kades", "pak_rahmat"]], ["protokol", ["protokol"]], ["polisi", ["ariski", "bripka_dodi"]], ["wartawan", ["laila"]], ["pengamanan", ["pengawal_1"]], ["masyarakat", ["vina", "bu_siti", "peran:ibu", "barat"]]]:
		yes(e[1].any(func(o): return peran.has(o)), "hadir: " + e[0])
	var siap := Acara.def(Kunjungan.SIAP)
	yes(siap.benda.size() >= 3 and siap.has("ikut"), "persiapan: bersih-bersih dan pemasangan hiasan bisa diikuti pemain")
	yes(Kunjungan.ACARA.all(func(id): return Acara.def(id).has("konvoi")), "rombongan kendaraan di setiap tempat")
	yes(naskah >= 12, "ada dialog dan dokumentasi: %d kalimat" % naskah)
	for t in Kunjungan.ACARA.reduce(func(l, id): return l + Acara.def(id).naskah, []):
		for buruk in ["pilih saya", "coblos", "partai", "kampanye", "pemilu"]:
			yes(not buruk in (t[1] as String).to_lower(), "tanpa ajakan politik: " + t[1])
	yes("tidak pernah terjadi" in FileAccess.get_file_as_string("res://ui/hal_kredit.gd").to_lower(), "halaman kredit menegaskan ini bukan peristiwa nyata")
	return true


# ---------------------------------------------------------------- 13. delapan tokoh
func uji_tokoh() -> bool:
	await _dunia(9.0)
	var s := w.sim.s
	for id in TOKOH:
		var d := Db.get_def("npc", id)
		yes(d.nama != "" and d.peran != "" and d.suka != "" and d.gaya != "", id + ": identitas dan kepribadian")
		yes(d.dialog.size() >= 10, "%s: %d kalimat" % [id, d.dialog.size()])
		yes(Db.folk.rumah.has(id) and Db.has_def("bangunan", Db.folk.rumah[id]), id + ": punya rumah")
		var kenal: Array = Db.talks.awal.keys().filter(func(k): return id in k.split("|"))
		yes(kenal.size() >= 2 or Db.talks.cakap.filter(func(c): return id in c.a or id in c.b).size() >= 4, "%s: hubungan dengan orang lain %s" % [id, kenal])
		var jenis := {}
		var lain := {}
		for c in Db.cerita.isi:
			if c.tokoh == id:
				jenis[c.jenis] = c.judul
				var isi := JSON.stringify(c)
				for x in TOKOH:
					if x != id and (('"%s"' % x) in isi or Db.get_def("npc", x).nama in isi): lain[x] = true
		for c in Db.cerita.isi:                         # muncul dalam cerita tokoh lain juga berarti terhubung
			if c.tokoh != id and TOKOH.has(c.tokoh) and (('"%s"' % id) in JSON.stringify(c) or d.nama in JSON.stringify(c)): lain[c.tokoh] = true
		for j in ["utama", "samping", "harian", "acara", "hubungan"]:
			yes(jenis.has(j), "%s: misi %s" % [id, j])
		yes(lain.size() >= 1, "%s: ceritanya terhubung dengan %s" % [id, lain.keys()])
		# tidak hanya berdiri menunggu: sehari berpindah tempat dan berganti kegiatan
		var tempat := {}
		var keg := {}
		var sehari := 99
		for h in 7:
			s.day = 15 + h
			var hari_ini := {}
			for j in 34:
				s.hour = 5.0 + j * 0.5
				var p := NpcLogic.plan(s, d)
				hari_ini[p[0]] = true
				keg[p[1]] = true
			sehari = mini(sehari, hari_ini.size())
			tempat.merge(hari_ini)
		yes(sehari >= 4 and tempat.size() >= 5 and keg.size() >= 3, "%s: paling sedikit %d tempat sehari, %d sepekan, kegiatan %s" % [id, sehari, tempat.size(), keg.keys()])
		bukti(d.nama, "%s | %s | terhubung %s | %s" % [d.peran, jenis.values(), lain.keys(), tempat.keys().slice(0, 7)])
	return true


# ---------------------------------------------------------------- 15. dua puluh profesi
func uji_profesi() -> bool:
	await _dunia(9.0, true, 16)
	var s := w.sim.s
	eq(PROFESI.size(), 20, "dua puluh profesi")
	yes(Db.jobs.size() >= 20, "%d kerja sampingan" % Db.jobs.size())
	for k in PROFESI:
		var j := Kerja.def(k)
		yes(not j.is_empty(), k + ": bisa dikerjakan pemain")
		if j.is_empty(): continue
		yes(Tempat.titik(j.tempat) != Vector2.INF and j.jam.size() == 2 and j.upah > 0 and j.seragam != "", "%s: tempat, jam, upah, seragam" % k)
		var macam := {}
		for g in j.giliran:
			for l in g.langkah: macam[l.k + ":" + str(l.get("anim", l.get("gim", "")))] = true
		yes(j.giliran.reduce(func(a, g): return a + g.langkah.size(), 0) >= 2 and (macam.size() >= 2 or macam.has("rute:") and j.giliran.size() >= 2), "%s: kegiatannya beragam %s" % [k, macam.keys()])
		var orang := []
		var kerja := {}
		for r: String in PROFESI[k]:
			var l: Array = [Db.get_def("npc", r.substr(1))] if r.begins_with("@") else Db.folk.orang.filter(func(o): return o.get("peran", "") == r)
			for o in l:
				orang.append(o.id)
				for h in 7:
					s.day = 15 + h
					for jam in 32:
						s.hour = 4.0 + jam * 0.5
						var p := NpcLogic.plan(s, o, r.begins_with("@"))
						if not (p[0] as String).begins_with("pulang:"): kerja[p[0] + "/" + p[1]] = true
		yes(orang.size() >= 1, k + ": ada orangnya")
		yes(kerja.size() >= 4 and kerja.keys().any(func(x): return not x.begins_with("dalam:") and not x.ends_with("/")), "%s: jadwal kerjanya %s" % [k, kerja.keys().slice(0, 6)])
		var g: String = NpcLogic.gaya(Db.orang(orang[0]))
		yes(Db.folk.ujar.has(g) or Db.has_def("npc", orang[0]), k + ": punya pokok bicara sendiri")
		yes(Db.talks.cakap.any(func(c): return g in c.a or g in c.b or orang.any(func(o): return o in c.a or o in c.b)), k + ": mengobrol tentang pekerjaannya")
		bukti(j.nama, "%s, %s, Rp%d, %d warga, %s" % [j.tempat, j.jam, j.upah, orang.size(), kerja.keys().slice(0, 4)])
	return true


# ---------------------------------------------------------------- 16. kejadian
## Setiap jenis musibah punya sebab, berkembang bertahap, mengganggu warga, lalu pulih walaupun pemain tidak ikut.
func uji_kejadian() -> bool:
	var tutup := {}
	for e in [["api", "api_pasar", ["asap", "api", "padam", "periksa", "pulih"]], ["laka", "laka_balai", ["baru", "tangani", "bersih", "rawat"]], ["jalan", "jalan_warung", ["rusak", "kerja"]], ["listrik", "listrik_desa", ["putus", "kerja"]], ["banjir", "banjir_pasar", ["siaga", "naik", "genang", "surut", "lumpur"]]]:
		var sim := game(5)
		var s := sim.s
		s.day = 16
		s.hour = 9.0
		s.level = 6
		s.money = 900000
		if e[0] == "banjir":
			s.sungai = 0.95
		var k := Kejadian.mulai(sim, e[0], e[1])
		var sebab: String = Db.kejadian.sebab[k.sebab].nama if k.jenis == "api" else Kejadian.karena(k).get("nama", "")
		yes(sebab != "", "%s: ada sebabnya (%s)" % [e[0], sebab])
		var lewat := {}
		var ganggu := {}
		var lapor := false
		for i in 24 * 40 * 12:
			if s.kejadian.is_empty(): break
			if s.kejadian[0].id != k.id: break
			lewat[k.tahap] = true
			lapor = lapor or Kejadian.umum(k)
			for t in ["los_desa", "kios3", "kios4", "warung", "toko", "masjid", "halte_desa"]:
				if Kejadian.tutup(s, t) != "": ganggu["tutup " + t] = true
			if Kejadian.gelap(s, Kejadian.pusat(k)): ganggu["padam"] = true
			if Kejadian.genangan(s, Kejadian.pusat(k)) > 0.0: ganggu["tergenang"] = true
			if not Kejadian.benda(s).is_empty(): ganggu["bekas di jalan"] = true
			sim.advance(0.0833, 99)
			sim.s.hour += 1.0 / 12.0
			if s.hour >= 24.0:
				s.hour = 6.0
				s.day += 1
			s.energy = 100.0
		yes(s.kejadian.is_empty() or s.kejadian[0].id != k.id, e[0] + ": pulih tanpa pemain")
		yes(lapor, e[0] + ": warga melapor sendiri")
		for t in e[2]:
			if t != "asap" and t != "siaga": yes(lewat.has(t), "%s: melewati tahap %s, yang terjadi %s" % [e[0], t, lewat.keys()])
		yes(not ganggu.is_empty(), "%s: warga terganggu %s" % [e[0], ganggu.keys()])
		bukti(Db.kejadian.jenis[e[0]].nama, "sebab %s, tahap %s, akibat %s" % [sebab, lewat.keys(), ganggu.keys()])
	yes(Db.kejadian.sebab.puntung.jenis == "orang" and Db.kejadian.lokasi.filter(func(l): return "puntung" in l.get("sebab", [])).size() >= 3, "puntung rokok sembarangan bisa memicu kebakaran")
	for a in ["gotong_royong", "aksi_desa", "aksi_kota", "musyawarah", "hari_tanam", "arisan"]:
		yes(not Acara.def(a).is_empty(), "kejadian sosial: " + a)
	yes(Db.kasus.rujuk.size() >= 3, "perselisihan yang bisa didamaikan")
	return true


# ---------------------------------------------------------------- 17. polisi dan pemadam
func uji_keamanan() -> bool:
	await _dunia(9.0, true, 16)
	for k in ["polisi", "damkar", "pos_ronda"]: yes(Db.has_def("bangunan", k), "bangunan " + k)
	for k in ["polisi", "motor_polisi", "damkar", "damkar2"]:
		yes(w.traffic.per_id.has(k), "kendaraan " + k)
		var v: String = w.traffic.per_id[k].node.varian
		yes(Art.frames("k/%s/4" % v) >= 2, "%s: rodanya beranimasi" % v)
	yes(w.penduduk.semua.filter(func(n): return n.gaya == "polisi").size() >= 4, "petugas polisi")
	yes(w.penduduk.semua.filter(func(n): return n.gaya == "damkar").size() >= 3, "petugas pemadam")
	yes(w.penduduk.semua.filter(func(n): return n.gaya == "ronda" or n.def.get("peran", "") == "ronda").size() >= 2, "warga ronda")
	# pemadam dipanggil: berangkat, tiba, memadamkan, lalu memeriksa
	var s := w.sim.s
	s.hour = 9.0
	w.player.pos = w.grid.unstuck(Tempat.titik("taman"), Pemain.HALF)
	s.player_pos = w.player.pos
	var k := Kejadian.mulai(w.sim, "api", "api_kota")
	var lihat := {}
	var mobil: Mobil = w.traffic.per_id["damkar"]
	for i in 7000:
		w.sim.advance(0.05)
		w._process(0.05)
		s.weather = "cerah"
		s.energy = 90.0
		if mobil.sirene != "" and mobil.st == "jalan": lihat["berangkat dengan sirene"] = true
		if k.tim.has("damkar") and str(k.tim.damkar.get("st", "")) != "jalan" or k.tahap == "api" and Kejadian.pemadaman(k) > 5.0: lihat["menyemprot"] = true
		lihat["tahap " + k.tahap] = true
		if k.tahap in ["periksa", "pulih"]: break
	yes(lihat.has("berangkat dengan sirene"), "pemadam berangkat: %s" % [lihat.keys()])
	yes(lihat.has("tahap padam"), "apinya dipadamkan petugas")
	yes(lihat.has("tahap periksa"), "penyebabnya diperiksa sesudah padam")
	bukti("pemadam", lihat.keys())
	return true


# ---------------------------------------------------------------- 18-19. pencurian, korupsi, pembalakan
func uji_perkara() -> bool:
	yes(Db.kasus.saksi.size() >= 2 and Db.kasus.temuan.size() >= 2, "saksi dan barang temuan")
	# menuduh tanpa bukti tidak pernah menghasilkan uang
	var sim := game(9)
	var s := sim.s
	s.level = 6
	var uang := s.money
	Bantu.kasus(sim, "hilang", "pemula")
	yes(Kasus.aktif(s), "pencurian terjadi")
	yes(Kasus.cukup(s) != "", "belum boleh menunjuk siapa pun: " + Kasus.cukup(s))
	Kasus.tuduh(sim, 0)
	yes(s.money <= uang, "menuduh tanpa bukti tidak menghasilkan uang")
	for id in ["laila_selisih", "ariski_truk", "riski_lahan"]:
		var c := Cerita.def(id)
		yes(c.langkah.values().filter(func(l): return l.k == "akhir").size() >= 3, "%s: %s punya beberapa akhir" % [id, c.judul])
	var isi := JSON.stringify(Cerita.def("laila_selisih")) + JSON.stringify(Cerita.def("ariski_truk"))
	yes("lapor" in isi.to_lower(), "jalan ceritanya melaporkan, bukan meniru")
	yes(not Acara.def("hari_tanam").is_empty() and Db.map.sempadan.size() > 10, "penanaman kembali di sempadan dan hutan")
	return true


# ---------------------------------------------------------------- 20. demonstrasi dan pajak
func uji_aksi_dan_pajak() -> bool:
	var topik := {}
	for a in ["aksi_desa", "aksi_kota"]:
		for t in Acara.def(a).topik:
			topik[t.id] = t.judul
			var pihak := {}
			for l in t.naskah: pihak[l[0]] = true
			yes(pihak.size() >= 2 and t.has("temu") and t.has("damai"), "%s: sudut pandang %s, bisa ditemui dan didamaikan" % [t.judul, pihak.keys()])
	yes(topik.size() >= 6, "enam alasan aksi: %s" % [topik.values()])
	bukti("alasan aksi", topik.values())
	var sim := game(4)
	var s := sim.s
	Buku.siap(s)
	yes("rekaan untuk permainan, bukan aturan pajak" in FileAccess.get_file_as_string("res://ui/hal_kas.gd"), "nilai pajak ditandai sebagai mekanik permainan")
	yes(Buku.pajak(100000000, 0) > Buku.pajak(100000000, 40000000), "biaya yang dicatat mengurangi pajak")
	yes(Db.kas.m.size() + Db.kas.k.size() > 25 if Db.kas.has("m") else Db.kas.size() > 25, "pemasukan dan pengeluaran digolongkan")
	return true


# ---------------------------------------------------------------- 21. misi
func uji_misi() -> bool:
	var macam := {}
	var pilihan := 0
	var akibat := {}
	for c in Db.cerita.isi:
		for l in c.langkah.values():
			if l.k == "tugas":
				for t in l.langkah: macam[t.k + ":" + str(t.get("gim", ""))] = true
			pilihan += l.get("pilihan", []).size()
			if l.k == "akhir":
				for k in l.get("efek", {}): akibat[k] = true
	yes(macam.size() >= 14, "%d macam kegiatan dalam misi: %s" % [macam.size(), macam.keys()])
	yes(pilihan >= 80, "%d pilihan bercabang" % pilihan)
	yes(akibat.size() >= 8, "keputusan berakibat: %s" % [akibat.keys()])
	var satu_jenis: Array = Db.cerita.isi.filter(func(c):
		var t := {}
		for l in c.langkah.values():
			if l.k == "tugas":
				for x in l.langkah: t[x.k] = true
		return t.size() == 1 and t.has("bawa"))
	eq(satu_jenis.map(func(c): return c.id), [], "tidak ada misi yang hanya ambil lalu antar")
	# penanda di peta dan pelacak tujuan
	var sim := game(6)
	sim.s.level = 12
	sim.s.flags["jembatan"] = true
	Cerita.mulai(sim, "vina_kabar")
	yes(not Cerita.pelacak(sim.s, "vina_kabar").is_empty(), "pelacak tujuan: %s" % [Cerita.pelacak(sim.s, "vina_kabar")])
	yes(not Cerita.tanda(sim.s).is_empty() or not Tugas.sasaran(sim.s).is_empty(), "penanda di peta")
	bukti("misi", "%d misi utama, %d cerita, %d pilihan, akibat %s" % [Db.quests.size(), Db.cerita.isi.size(), pilihan, akibat.keys()])
	return true


# ---------------------------------------------------------------- 22. kendaraan
func uji_kendaraan() -> bool:
	await _dunia(6.6, true, 16)
	var laju := {}
	for k in ANGKUTAN:
		for id in ANGKUTAN[k]:
			yes(w.traffic.per_id.has(id), "%s: %s" % [k, id])
			var m: Mobil = w.traffic.per_id[id]
			var v: String = m.varian if m.varian != "" else m.node.varian
			yes(ResourceLoader.exists("res://audio/latar_mesin_%s.ogg" % m.suara), "%s: punya suara mesin %s" % [k, m.suara])
			yes(k == "kapal sungai" or Art.frames("k/%s/4" % v) >= 2, "%s: roda %s beranimasi" % [k, v])
			laju[k] = m.wajar
	var beda := {}
	for k in laju: beda[laju[k]] = true
	yes(beda.size() >= 7, "kecepatannya berbeda-beda: %s" % [laju])
	bukti("laju kendaraan", laju)
	return true


# ---------------------------------------------------------------- 23. pedagang keliling
func uji_pedagang_keliling() -> bool:
	await _dunia(10.0, true, 16)
	var s := w.sim.s
	var gerobak := {}
	for e in [["makanan", "mang_ujang"], ["makanan", "mang_asep"], ["sayuran", "bude_warti"], ["buah", "acil_imah"], ["minuman", "mas_eko"], ["kebutuhan rumah tangga", "cak_rono"]]:
		var n: Warga = w.penduduk.per_id[e[1]]
		var jual := Dagang.isi(s, e[1])
		yes(jual.size() >= 3, "penjual %s: stok %s" % [e[0], jual.map(func(x): return x.get("nama", x.get("id", "")))])
		var j: Array = Db.folk.profil[n.def.peran].jadwal
		yes(j.any(func(x): return (x[1] as String).begins_with("keliling:")) and j[-1][1] == "rumah", "penjual %s: punya jadwal keliling dan pulang" % e[0])
		yes(n.gerobak != "" and Art.has("%s/%s/d/0" % [n.who, n.gerobak]), "penjual %s: gerobaknya %s" % [e[0], n.gerobak])
		gerobak[n.gerobak] = true
		# stok berkurang ketika dibeli dan terisi lagi esok harinya
		s.money = 500000
		s.energy = 10.0
		var awal := int(jual[0].get("sisa", -1))
		Dagang.beli(w.sim, e[1], 0)
		var kini := int(Dagang.isi(s, e[1])[0].get("sisa", -1))
		yes(kini == awal - 1, "penjual %s: stoknya %d menjadi %d" % [e[0], awal, kini])
		s.day += 7
		eq(int(Dagang.isi(s, e[1])[0].get("sisa", -1)), awal, "penjual %s: stoknya terisi lagi" % e[0])
		bukti("penjual " + e[0], "%s, %s, %s" % [n.def.nama, n.gerobak, j.map(func(x): return "%s %s" % [x[0], x[1]])])
	eq(gerobak.size(), 6, "enam gerobak berbeda")
	for a in ["gotong_royong", "pasar_malam", "festival_panen", "senam_desa", "bazar", "pentas_sd"]: yes(not Acara.def(a).is_empty(), "kegiatan warga: " + a)
	return true


# ---------------------------------------------------------------- 24. dialog dan hubungan
## Kalimat orang yang sama berubah menurut tujuh hal yang diminta.
func uji_dialog() -> bool:
	var s := game(8).s
	s.day = 9
	s.level = 8
	s.flags["jembatan"] = true
	var kata := func(id: String) -> Array:
		var out := []
		for x in NpcLogic.urutan(s, Db.get_def("npc", id)): out.append(x[1])
		return out
	var beda := func(apa: String, ubah: Callable, balik: Callable) -> void:
		var n := []
		for id in TOKOH:
			var a: Array = kata.call(id)
			ubah.call()
			var b: Array = kata.call(id)
			balik.call()
			if b.any(func(t): return not t in a): n.append(id)
		yes(n.size() >= 2, "dialog berubah menurut %s: %s" % [apa, n])
		bukti("dialog menurut " + apa, n)
	beda.call("waktu", func(): s.day = 12; s.hour = 17.0, func(): s.day = 9; s.hour = 6.0)
	beda.call("cuaca", func(): s.weather = "deras", func(): s.weather = "cerah")
	beda.call("hubungan", func(): for id in TOKOH: s.relations[id] = 80.0, func(): s.relations.clear())
	beda.call("peristiwa", func(): s.market.d = 1.5; s.events = [{"id": "festival", "sisa": 1}], func(): s.market.d = 1.0; s.events = [])
	beda.call("misi", func(): s.cerita = {"vina_kabar": {"st": "selesai", "l": "", "akhir": "akui", "hari": 8, "kali": 1, "pilih": [], "jejak": [], "v": {}}, "tio_debu": {"st": "selesai", "l": "", "akhir": "jalur", "hari": 8, "kali": 1, "pilih": [], "jejak": [], "v": {}}}, func(): s.cerita = {})
	var pindah := []
	for id in TOKOH:                                       # jam, hari, dan cuaca sama, hanya tempatnya yang berbeda
		var d := Db.get_def("npc", id)
		var di: Array = d.dialog.filter(func(x): return x.has("jika") and x.jika.has("di")).map(func(x): return x.jika.di[0])
		var a := NpcLogic.urutan(s, d, di[0]).map(func(x): return x[1])
		var b := NpcLogic.urutan(s, d, di[1]).map(func(x): return x[1])
		if a.any(func(t): return not t in b) and b.any(func(t): return not t in a): pindah.append(id)
	eq(pindah.size(), 8, "dialog kedelapan tokoh berubah menurut lokasi")
	bukti("dialog menurut lokasi", "%s, dan %d tempat untuk warga" % [pindah, Db.talks.sapaan_di.size()])
	# keputusan yang berbeda menghasilkan kenangan yang berbeda
	var ingat := {}
	for kode in ["akui", "bisik"]:
		s.cerita = {"vina_kabar": {"st": "selesai", "l": "", "akhir": kode, "hari": 8, "kali": 1, "pilih": [], "jejak": [], "v": {}}}
		ingat[kode] = Cerita.kenangan(s, "vina")
	s.cerita = {}
	yes(ingat.akui != ingat.bisik and not ingat.akui.is_empty(), "dialog menurut keputusan pemain: %s" % [ingat])
	# empat ukuran hubungan
	Hubungan.tambah(s, "vina", 5.0, 5.0)
	Hubungan.catat(s, "vina", "bantu", "$x")
	yes(Hubungan.teman(s, "vina") > 0.0 and Hubungan.percaya(s, "vina") > 20.0 and not s.riwayat.vina.is_empty() and s.rep.has("warga"), "pertemanan, kepercayaan, riwayat, dan reputasi")
	yes(Db.talks.cakap.size() >= 300 and Db.talks.cakap.filter(func(c): return c.has("tempat")).size() >= 40, "%d obrolan antarwarga" % Db.talks.cakap.size())
	return true


# ---------------------------------------------------------------- 26. simpanan
## Bilangan bulat dan pecahan disamakan supaya isinya bisa dibandingkan.
static func _rata(v: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(v, "", true, true)), "", true, true)


func uji_simpanan() -> bool:
	var sim := game(12)
	var s := sim.s
	s.level = 9
	s.money = 7654321
	s.day = 44
	s.hour = 13.25
	s.player_pos = Vector2(1234, 1500)
	s.bag.add("beras", 7)
	s.vehicles["motor"] = {"bbm": 3.5, "kondisi": 71.0, "mogok": false, "lots": [], "x": 900.0, "y": 1500.0, "arah": 4}
	s.relations["vina"] = 63.0
	s.percaya["vina"] = 58.0
	Hubungan.catat(s, "vina", "kenal")
	Cerita.mulai(sim, "vina_kabar")
	s.kerja["polisi"] = {"n": 4, "hari": 40, "bintang": 2}
	Acara.jadwalkan(s, "bazar", 50)
	Reputasi.add(s, "warga", 12.0)
	s.griya = 41.0
	var a := s.to_dict()
	var hasil := SaveCodec.decode(SaveCodec.encode(s))
	yes(hasil.ok, "simpanan terbaca kembali")
	if not hasil.ok: return true
	var b: GameState = hasil.state
	for e in [["posisi pemain", "pos"], ["hari", "day"], ["jam", "hour"], ["uang", "money"], ["tas", "bag"], ["kendaraan", "vehicles"], ["rumah dan perumahan", "griya"], ["pohon kebun", "palms"], ["hubungan", "relations"], ["kepercayaan", "percaya"], ["riwayat", "riwayat"], ["misi", "quests"], ["cerita", "cerita"], ["acara", "agenda"], ["reputasi", "rep"], ["pekerjaan", "kerja"]]:
		eq(_rata(b.to_dict()[e[1]]), _rata(a[e[1]]), "tersimpan: " + e[0])
	return true


# ---------------------------------------------------------------- 14, 22, 23. dunia berjalan sendiri
const KAMERA := [[5.4, "dapur_mbg"], [5.8, "masjid"], [6.1, "sd_gerbang"], [7.0, "lapangan_desa"], [7.3, "pasar_baru"], [7.9, "los_desa"], [8.6, "kopdes"], [9.3, "rumah_sakit"], [9.75, "smp_lapangan"], [10.1, "taman"], [10.6, "sawah_barat"], [11.4, "terminal"], [11.9, "barak_riski"], [12.5, "warung"],
	[13.2, "proyek"], [13.8, "tambang"], [14.6, "kampung_nelayan"], [15.3, "lapangan"], [15.8, "lapangan_desa"], [16.4, "warung"], [16.9, "taman"], [17.4, "masjid"], [18.2, "pos_ronda"], [19.0, "alun_alun"], [20.0, "taman"]]


## Kamera hanya berpindah menurut jam, seperti orang yang menonton. Pemain tidak menekan apa pun.
func _menonton(dari: float, sampai: float) -> void:
	seed(21)
	await _dunia(dari, true, 18)                       # Kamis: hari layanan Kopdes dan rumah sakit, petani ke los
	var s := w.sim.s
	eq(s.weekday(), 3, "hari Kamis")
	w.player.visible = false
	w.player.pos = Vector2(-3000, 5200)
	var p := w.penduduk
	var asal := {}
	var jauh := {}
	var singgah := {}
	var tabrak := {}
	var pasangan := {}
	for m in w.traffic.cars: asal[m.id] = m.pos
	var dt := 0.1
	var n_ := 0
	while s.hour < sampai:
		n_ += 1
		s.weather = "cerah"
		var di := ""
		for e in KAMERA:
			if s.hour >= e[0]: di = e[1]
		w.view = Rect2(Tempat.titik(di) - Vector2(320, 190), Vector2(640, 380))
		w.sim.advance(dt)
		w._t += dt
		p.tick(dt, w.view, true)
		p.balon._process(dt)
		w.traffic.tick(dt, w.view)
		var jam := Fmt.clock(s.hour)
		for c in p.obrolan.jalan:
			var a: Warga = c.a
			var b: Warga = c.b
			var g := [a.gaya, b.gaya]
			var ket := "%s %s: %s dan %s" % [jam, di, a.def.nama, b.def.nama]
			pasangan[a.id + "|" + b.id] = true
			if "vina" in [a.id, b.id] and "ibu" in [(b if a.id == "vina" else a).gaya]: bukti("Vina berbicara dengan ibu-ibu", ket)
			if "pedagang" in g and g[0] != g[1]: bukti("Pedagang menawarkan barang", ket)
			if "guru" in g and (g[0] in NpcLogic.ANAK or g[1] in NpcLogic.ANAK): bukti("Guru berbicara dengan murid", ket)
			if di == "warung": bukti("Warga berdiskusi di warung", ket)
			if "lansia" in g or "ibu" in g: bukti("Orang tua berbincang", ket)
		if n_ % 5: continue
		var main := {}
		for n in p.tampak:
			var at := NpcLogic.pokok(n.place)
			if n.mode == "main" and n.anak(): main[at] = main.get(at, 0) + 1
			if n.mode == "layan" and n.tamu != null and n.pos.distance_to(n.tamu.pos) < 34.0:
				bukti("Dokter menangani pasien" if n.gaya == "medis" or n.id == "afan" else "Pengurus koperasi melayani warga", "%s %s: %s dan %s" % [jam, di, n.def.nama, n.tamu.def.nama])
			if n.path.is_empty() and s.hour >= 11.7 and s.hour < 13.0 and n.gaya in ["kebun", "tambang", "tukang", "pabrik"] and n.anim == "duduk": bukti("Pekerja beristirahat", "%s %s: %s" % [jam, di, n.def.nama])
			if n._peti != null and n._peti.visible: bukti("Petani menjual hasil panen", "%s %s: %s" % [jam, di, n.def.nama])
			if n.path.is_empty() and n.anim in ["cangkul", "palu", "sapu", "panen", "sabit", "pupuk", "bawa", "kotak", "tanam"]: bukti("Warga bekerja", "%s %s: %s (%s)" % [jam, di, n.def.nama, n.anim])
			if n.anim == "gerobak" or n._dorong and n.gerobak != "": bukti("Orang berjualan keliling", "%s %s: %s" % [jam, di, n.def.nama])
			if at in ["pasar_baru", "swalayan", "kopdes"] and n.gaya in ["ibu", "dewasa"]: bukti("Warga berbelanja", "%s %s: %s" % [jam, di, n.def.nama])
			if di == "warung" and at == "warung" and n.anim == "duduk": bukti("Orang berkumpul di warung", "%s: %s" % [jam, n.def.nama])
		for at in main:
			if main[at] >= 3: bukti("Anak-anak bermain bersama", "%s %s: %d anak" % [jam, at, main[at]])
		for n in p.semua:
			if n.gaya == "polisi" and n.place.begins_with("patroli:"):
				jauh[n.id] = float(jauh.get(n.id, 0.0)) + n.pos.distance_to(asal.get(n.id, n.pos))
				asal[n.id] = n.pos
				if jauh[n.id] > 1500.0: bukti("Polisi berpatroli", "%s: %s sudah berkeliling %.0f px" % [jam, n.def.nama, jauh[n.id]])
			if n.def.id == "geral" and n.place == "patroli:lari" and n.anim == "lari": bukti("Warga berolahraga", "%s: %s berlari" % [jam, n.def.nama])
		for m in w.traffic.cars:
			var d := m.pos.distance_to(asal[m.id])
			jauh[m.id] = float(jauh.get(m.id, 0.0)) + d
			asal[m.id] = m.pos
			if m.st == "singgah" and m.ke >= 0 and m.ke < m.henti.size():
				if not singgah.has(m.id): singgah[m.id] = {}
				singgah[m.id][str(m.henti[m.ke])] = jam
			if m.st == "jalan" and m.dekat and w.grid.blocked(m.pos, Vector2(6, 4), m.def.has("sungai")): tabrak[m.id] = tabrak.get(m.id, 0) + 1
	for id in ["kopdes", "mbg", "truk_riski", "truk_tbs"]:
		if singgah.get(id, {}).size() >= 2: bukti("Sopir mengantar barang (%s)" % id, singgah[id])
	bukti("pasangan yang mengobrol %02d-%02d" % [int(dari), int(sampai)], pasangan.size())
	yes(pasangan.size() >= 12, "%d pasangan berbeda mengobrol" % pasangan.size())
	var diam := []
	for k in ANGKUTAN:
		for id in ANGKUTAN[k]:
			if not Db.traffic.tugas.filter(func(t): return t.id == id)[0].jam.any(func(j): return j[0] < sampai - 1.5 and j[1] > dari + 1.5): continue
			if float(jauh.get(id, 0.0)) < 2500.0: diam.append("%s %.0f" % [id, float(jauh.get(id, 0.0))])
	eq(diam, [], "semua kendaraan dinas dan angkutan benar-benar berjalan")
	eq(tabrak.keys().filter(func(k): return tabrak[k] > 8), [], "tidak ada kendaraan yang menembus bangunan %s" % [tabrak])


func uji_pagi_tanpa_pemain() -> bool:
	await _menonton(5.4, 13.0)
	for a in ["Pedagang menawarkan barang", "Anak-anak bermain bersama", "Polisi berpatroli", "Dokter menangani pasien", "Pekerja beristirahat", "Petani menjual hasil panen", "Pengurus koperasi melayani warga", "Sopir mengantar barang (kopdes)", "Sopir mengantar barang (mbg)", "Warga bekerja", "Warga berbelanja", "Orang tua berbincang"]:
		ada(a)
	return true


## Kamera mengikuti satu orang: dengan siapa ia mengobrol dan apa saja yang ia kerjakan.
func _mengikuti(siapa: String, hari: int, dari: float, sampai: float) -> Dictionary:
	seed(hari)
	await _dunia(dari, true, hari)
	var s := w.sim.s
	w.player.visible = false
	w.player.pos = Vector2(-3000, 5200)
	var n: Warga = w.penduduk.per_id[siapa]
	var out := {"gaya": {}, "gerak": {}}
	while s.hour < sampai:
		s.weather = "cerah"
		w.view = Rect2(n.pos - Vector2(320, 190), Vector2(640, 380))
		w.sim.advance(0.1)
		w._t += 0.1
		w.penduduk.tick(0.1, w.view, true)
		w.penduduk.balon._process(0.1)
		w.traffic.tick(0.1, w.view)
		out.gerak[n.anim] = out.gerak.get(n.anim, 0) + 1
		for c in w.penduduk.obrolan.jalan:
			if n in [c.a, c.b]:
				var b: Warga = c.b if c.a == n else c.a
				out.gaya["anak" if b.anak() else b.gaya] = "%s %s: %s" % [Fmt.clock(s.hour), NpcLogic.pokok(n.place), b.def.nama]
	return out


func uji_mengikuti_vina() -> bool:
	for h in [15, 18]:
		var v := await _mengikuti("vina", h, 6.6, 11.0)
		yes(v.gaya.has("ibu"), "hari %d Vina mengobrol dengan ibu-ibu: %s" % [h, v.gaya])
		bukti("Vina hari %d" % h, v)
	return true


func uji_mengikuti_guru() -> bool:
	for id in ["bu_ratna", "pak_hamdan"]:
		var g := await _mengikuti(id, 16, 6.0, 7.0)
		var h := await _mengikuti(id, 16, 11.4, 12.4)
		yes(g.gaya.has("anak") or h.gaya.has("anak"), "%s berbicara dengan murid: %s %s" % [id, g.gaya, h.gaya])
		yes(h.gerak.get("duduk", 0) + h.gerak.get("bicara", 0) > 60, "%s duduk makan siang bersama murid: %s" % [id, h.gerak])
		bukti("guru " + id, "%s %s" % [g.gaya, h.gaya])
	return true


func uji_mengikuti_geral() -> bool:
	var g := await _mengikuti("geral", 16, 5.0, 11.6)
	yes(g.gerak.get("lari", 0) > 200 and g.gerak.get("tinju", 0) > 200, "Geral berlari pagi lalu berlatih: %s" % [g.gerak])
	yes(g.gaya.has("petinju"), "ditemani petinju muda: %s" % [g.gaya])
	bukti("Geral", g)
	return true


func uji_sore_tanpa_pemain() -> bool:
	await _menonton(12.4, 21.0)
	for a in ["Warga berdiskusi di warung", "Orang berkumpul di warung", "Anak-anak bermain bersama", "Orang tua berbincang", "Warga bekerja", "Polisi berpatroli"]:
		ada(a)
	return true


## Berjalan lurus ke tiang, batang pohon, atau ujung bangku tidak membuat pemain macet. Dinding yang lebar tetap menghentikannya.
func uji_melipir() -> bool:
	_dunia(9.0)
	var p := w.player
	var lewat := 0
	var macet := []
	var ambil := 0
	for r: Array in Db.map.padat:
		if r[2] > 24 or r[3] > 24:
			continue
		ambil += 1
		if ambil % 5 != 0:
			continue
		var c := Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)
		var ukur := Vector2(r[2], r[3]) * 0.5 + p.half
		for arah: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var tepi := Vector2(arah.y, arah.x)
			var jauh := absf(ukur.dot(arah)) + 14.0
			var geser := absf(ukur.dot(tepi)) + 1.0
			var a := c - arah * jauh
			var lapang := false
			for sisi: float in [1.0, -1.0]:
				var bebas := true
				for k in 9:                               # jalur di samping bendanya, dari sebelum sampai sesudah
					if w.grid.blocked(a.lerp(c + arah * jauh, k / 8.0) + tepi * geser * sisi, p.half): bebas = false
				lapang = lapang or bebas
			if not lapang or w.grid.blocked(a, p.half):
				continue
			p.pos = a
			p.melipir = true
			for i in 60:
				p.tick(0.05, arah, false)
				if (p.pos - c).dot(arah) > jauh - 8.0: break
			if (p.pos - c).dot(arah) > jauh - 8.0: lewat += 1
			else: macet.append([r, arah, p.pos - c])
	yes(lewat > 500, "banyak benda tipis dicoba: %d" % lewat)
	yes(macet.size() * 100 < lewat, "hampir tidak pernah macet di benda tipis, sisanya terjepit dua benda: %d, %s" % [macet.size(), str(macet.slice(0, 5))])
	var b := Db.get_def("bangunan", "kopdes")
	p.pos = w.grid.unstuck(Vector2(b.pintu[0] - 46, b.pintu[1] + 26), p.half)
	for i in 30: p.tick(0.05, Vector2.UP, false)
	var di := p.pos
	for i in 40: p.tick(0.05, Vector2.UP, false)
	eq(p.pos, di, "dinding lebar tetap menghentikan pemain")
	bukti("melipir", "benda tipis yang dilewati: %d" % lewat)
	return true


## Orang yang bisa disapa berada tepat di balik sepeda yang diparkir: pemain berhenti sebentar di depannya, lalu bisa lewat kalau terus menekan arah.
func uji_melipir_di_depan_orang() -> bool:
	_dunia(6.3)
	var p := w.player
	var m: Mobil = w.traffic.per_id["w:pak_tani"]
	w.traffic._angkat(m)
	m.pos = Vector2(602, 1443)
	m.ang = 0.0
	w.traffic._parkirkan(m)
	var pak: Warga = w.penduduk.per_id["pak_tani"]
	for arah: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		p.pos = Vector2(602, 1445) - arah * 34.0
		Kendali.stick = arah
		var diam := 0
		var sasar := 0
		for i in 100:
			pak.pos = Vector2(602, 1452) + arah * 14.0
			var x := p.pos.x
			w._process(0.05)
			if absf(p.pos.x - x) < 0.05: diam += 1
			if w.target.get("id", "") == "pak_tani": sasar += 1
		Kendali.stick = Vector2.ZERO
		yes(sasar > 8, "Pak Tani sempat menjadi sasaran: %d" % sasar)
		yes((p.pos.x - 602.0) * arah.x > 60.0, "terus menekan arah berarti lewat: %s, tertahan %d gambar" % [p.pos, diam])
		p.pos = Vector2(602, 1445) - arah * 34.0
		p.face(arah)
		w.target = {}
		for i in 18:
			if i == 8: Kendali.stick = arah               # sempat berdiri dulu, supaya sasarannya sudah terbaca
			pak.pos = Vector2(602, 1452) + arah * 14.0
			w._process(0.05)
		yes((p.pos.x - 602.0) * arah.x < 0.0, "sebentar menekan arah berarti berhenti di depannya: %s" % p.pos)
		Kendali.stick = Vector2.ZERO
	return true
