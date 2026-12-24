class_name Reputasi
extends RefCounted
## Nama baik usaha, tersusun dari lima unsur. Setiap unsur bergerak pelan menuju nilai yang pantas
## menurut keadaan usaha yang sebenarnya, dan bisa melompat karena keputusan pemain.

const UNSUR := ["mutu", "patuh", "warga", "pekerja", "alam"]


static func nama(k: String) -> String:
	return {"mutu": Db.t("Mutu usaha"), "patuh": Db.t("Kepatuhan"), "warga": Db.t("Hubungan warga"), "pekerja": Db.t("Kesejahteraan pekerja"), "alam": Db.t("Lingkungan")}[k]


static func ikon(k: String) -> String:
	return {"mutu": "timbang", "patuh": "dokumen", "warga": "hati", "pekerja": "pekerja", "alam": "daun"}[k]


static func add(s: GameState, k: String, n: float) -> void:
	s.rep[k] = clampf(float(s.rep.get(k, 30.0)) + n, 0.0, 100.0)
	recount(s)


static func recount(s: GameState) -> void:
	var t := 0.0
	for k in UNSUR:
		t += float(s.rep.get(k, 30.0))
	s.reputation = snappedf(t / UNSUR.size(), 0.01)


## Rincian nilai yang pantas: [[alasan, poin]]. Jumlahnya adalah sasaran unsur itu.
static func alasan(s: GameState, k: String) -> Array:
	var out := []
	match k:
		"mutu":
			out.append([Db.t("Mutu tandan yang dijual"), s.mutu_jual * 0.8])
			out.append([Db.t("%d kontrak selesai") % int(s.stat("kontrak")), minf(20.0, s.stat("kontrak") * 5.0)])
			if s.has_fac("timbang"): out.append([Db.t("Timbangan sendiri yang ditera"), 8.0])
			if s.dex_count() > 0: out.append([Db.t("Catatan SAWITDEX"), minf(8.0, s.dex_count() * 1.5)])
		"patuh":
			out.append([Db.t("Usaha tercatat"), 25.0])
			var n := 0
			for d in s.docs: n += int(int(s.docs[d]) == 0)
			out.append([Db.t("%d dokumen lengkap") % n, n * 12.0])
			if Buku.menunggak(s): out.append([Db.t("Pajak menunggak"), -45.0])
			elif s.stat("pajak_dibayar") > 0: out.append([Db.t("Pajak dibayar"), 20.0])
			var arsip: Array = s.tax.get("arsip", [])
			if not arsip.is_empty() and int(arsip[-1].r) > 0: out.append([Db.t("Buku kas rapi"), 8.0])
		"warga":
			var dekat := s.relations.values()
			dekat.sort()
			var t := 0.0
			for i in mini(10, dekat.size()): t += float(dekat[-1 - i])          # sepuluh orang terdekat
			out.append([Db.t("Kedekatan dengan warga"), t / 10.0 * 0.7])
			out.append([Db.t("%d misi dan bantuan") % int(s.stat("misi")), minf(40.0, s.stat("misi") * 3.0)])
			if s.flags.get("jembatan", false): out.append([Db.t("Jembatan desa"), 12.0])
			if s.stat("sumbangan") > 0: out.append([Db.t("Sumbangan desa"), minf(12.0, s.stat("sumbangan") * 3.0)])
		"pekerja":
			if s.workers.is_empty():
				out.append([Db.t("Belum mempekerjakan orang"), 45.0])
			else:
				var e := 0.0
				var late := 0
				for w in s.workers:
					e += w.tenaga
					late += int(w.get("tunggak", 0))
				out.append([Db.t("Upah tepat waktu") if late == 0 else Db.t("Upah menunggak"), 40.0 if late == 0 else -20.0])
				out.append([Db.t("Tenaga dan waktu istirahat"), e / s.workers.size() * 0.4])
				if s.has_fac("mess"): out.append([Db.t("Mess yang layak"), 18.0])
				if s.flags.get("jaminan", false): out.append([Db.t("Jaminan kerja"), 14.0])
		"alam":
			out.append([Db.t("Nilai lestari"), s.lestari * 0.9])
			if s.has_doc("ispo"): out.append([Db.t("Sertifikat lestari"), 10.0])
			if s.trash.size() > 5: out.append([Db.t("Sampah di sungai"), -6.0])
	return out


static func target(s: GameState, k: String) -> float:
	var t := 0.0
	for e in alasan(s, k):
		t += e[1]
	return clampf(t, 0.0, 100.0)


static func day(s: GameState) -> void:
	for k in UNSUR:
		s.rep[k] = snappedf(lerpf(float(s.rep.get(k, 30.0)), target(s, k), Db.bal.reputasi.gerak), 0.001)
	recount(s)
