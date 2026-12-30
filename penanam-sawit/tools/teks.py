#!/usr/bin/env python3
"""Daftar teks Indonesia di kode dan data yang belum ada di game/data/en.json. Keluar dengan kode 1 kalau ada.

    python3 tools/teks.py            daftar singkat
    python3 tools/teks.py --json     objek JSON kosong yang siap diisi
"""
import ast, json, pathlib, re, sys

G = pathlib.Path(__file__).resolve().parent.parent / "game"
EN = json.loads((G / "data/en.json").read_text())
KODE = set(re.search(r"const CODE_KEYS := (\[.*?\])", (G / "core/db.gd").read_text(), re.S)[1].replace('"', "").strip("[]").replace(" ", "").split(","))
LEWAT = {"en", "map", "paham"}
lost = {}


def data(v, key, f):
    if isinstance(v, str):
        if key not in KODE and (" " in v or v[:1] != v[:1].lower()) and v not in EN: lost.setdefault(v, f)
    elif isinstance(v, list):
        for x in v: data(x, key, f)
    elif isinstance(v, dict):
        for k, x in v.items(): data(x, k, f)


for p in sorted((G / "data").glob("*.json")):
    if p.stem not in LEWAT: data(json.loads(p.read_text()), "", p.name)
m = json.loads((G / "data/map.json").read_text())
for a in m["wilayah"] + m["petak"] + m["bangunan"]:
    if a.get("nama") and a["nama"] not in EN: lost.setdefault(a["nama"], "map.json")
for b in m["bangunan"]:
    for k in b.get("toko", []):
        if k[1] not in EN: lost.setdefault(k[1], "map.json")
lit = re.compile(r'Db\.t\(\s*("(?:[^"\\]|\\.)*")')
for d in ("ui", "sim", "core", "world", "."):
    for p in sorted((G / d).glob("*.gd")):
        for q in lit.findall(p.read_text()):
            s = ast.literal_eval(q)
            if s not in EN: lost.setdefault(s, p.name)
        # golongan buku kas ditampilkan lewat Db.t(peubah)
        for baris in re.findall(r"Economy\.(?:pay|earn|pindah)\(.*", p.read_text()):
            for s in re.findall(r'"([A-Z][^"%.]+)"', re.sub(r'Db\.t\("[^"]*"\)', "", baris)):
                if s not in EN: lost.setdefault(s, p.name)
        # tabel tetap: isi "nama", "teks", dan "judul" ditampilkan lewat Db.t(peubah)
        for s in re.findall(r'"(?:nama|teks|judul)": "((?:[^"\\\\]|\\\\.)*)"', p.read_text()):
            if s and s[0].isupper() and s not in EN: lost.setdefault(s, p.name)
# daftar tetap di kode yang diterjemahkan lewat peubah
for f, nm in (("ui/hal_peta.gd", "STOPS"), ("ui/hal_warung.gd", "MENU"), ("ui/hal_pohon.gd", "RAWAT"), ("core/settings.gd", "ACTIONS"), ("sim/layanan.gd", "WARNA"), ("sim/layanan.gd", "TUJUAN_ANGKUTAN"), ("sim/hubungan.gd", "CATATAN"), ("ui/hal_warga.gd", "SARING"), ("ui/hal_warga.gd", "SAAT"), ("ui/hal_tempat.gd", "TAHAP"), ("sim/kejadian.gd", "NAMA_TIM"), ("ui/ponsel.gd", "APLIKASI"), ("ui/hp_cuaca.gd", "SARAN"), ("ui/hp_peta.gd", "SARING")):
    isi = re.search(r"const " + nm + r" := (.*?)\n(?=\n|const|var)", (G / f).read_text(), re.S)[1]
    for s in (ast.literal_eval(x) for x in re.findall(r'"(?:[^"\\]|\\.)+"', isi)):
        if s[0].isupper() and s not in EN: lost.setdefault(s, f)
# nama orang, tingkat kelangkaan, dan pencapaian memang ditulis sama di kedua bahasa
load = lambda n: json.loads((G / f"data/{n}.json").read_text())
sama = {x["nama"] for n in ("npcs", "achievements", "mutations") for x in load(n)} | {x["rarity"] for x in load("mutations")} | {x["nama"] for x in load("warga")["orang"]} | {"CPO", "April", "September", "November", "Pickup", "SAWITDEX"}
sama |= set(load("workers")["nama"])
lost = {k: f for k, f in lost.items() if k not in sama}
if "--json" in sys.argv: print(json.dumps({k: "" for k in lost}, ensure_ascii=False, indent=0))
else:
    for k, f in lost.items(): print(f"{f}: {k}")
sys.exit(1 if lost else 0)
