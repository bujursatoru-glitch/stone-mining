class_name Celoteh
extends RefCounted
## Suara bicara dalam adegan: satu alunan pendek per kalimat, dibunyikan alat musik tiruan yang seluruhnya dibuat sendiri (tools/audio/celoteh.py).
## Bukan rekaman dan tidak meniru suara siapa pun; kata-katanya dibaca dari balon dan takarir. Tiap orang punya alat dan tinggi nadanya sendiri,
## panjangnya mengikuti kalimat, dan yang baru berbicara memotong yang lama seperti orang berebut giliran.

const KHAS := {"auditore": ["trombon", 1.0], "ladesh": ["kazu", 1.0]}
const WANITA := ["bu_maya", "bu_sari", "gadis", "guru_b", "ibu_a", "ibu_b", "ibu_c", "jurnalis", "kantor_b", "kebersihan", "koki_a", "kopdes_b", "lisya", "murid_sma_p", "murid_smp_p", "pedagang_a", "pekerja_c", "pelayan", "perawat_a", "polisi_b", "remaja_b", "rina", "sopir_b", "vina", "warga_a"]
const TUA := ["kakek", "nenek", "pak_tani", "warga_c", "warga_d"]
const RAGAM := 2                   ## banyaknya alunan per panjang


## [alat, nada] milik orang ini.
static func suara_dari(n: Node2D) -> Array:
	if not n is Warga: return n.get_meta("suara", ["pria", 1.0])
	if KHAS.has(n.id): return KHAS[n.id]
	if n.def.has("suara"): return [n.def.suara, float(n.def.get("nada", 1.0))]
	var nada := 0.9 + float(absi(n.id.hash()) % 21) * 0.01
	if n.anak(): return ["anak", nada]
	if n.who in TUA: return ["tua", nada]
	return ["wanita" if n.who in WANITA else "pria", nada]


## Nama berkas untuk kalimat sepanjang ini.
static func alunan(alat: String, t: String) -> String:
	return "celoteh/%s_%s%d" % [alat, "a" if t.length() < 16 else ("b" if t.length() < 42 else "c"), absi(t.hash()) % RAGAM]


static func ucap(n: Node2D, t: String, keras: float) -> void:
	var v := keras * float(Settings.values.celoteh)
	if v < 0.03: return
	var e := suara_dari(n)
	Sfx.celoteh(alunan(e[0], t), v, e[1] * (1.06 if t.ends_with("?") else 1.0))
