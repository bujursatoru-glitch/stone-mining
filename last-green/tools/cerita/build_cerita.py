#!/usr/bin/env python3
"""Mengubah naskah (*.naskah) menjadi data/dialogue/*.json dan localization/cerita.csv.

Jalankan dari folder last-green:  python3 tools/cerita/build_cerita.py
"""
import csv, json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
HERE = pathlib.Path(__file__).resolve().parent
EXPR = {"neutral", "happy", "worried", "angry", "sad", "surprised", "determined"}


def pair(text, where):
    if "||" not in text:
        sys.exit(f"{where}: terjemahan belum ada")
    a, b = (t.strip() for t in text.split("||", 1))
    return a, b


def compile_file(path, table):
    out, rows, dlg, n = {}, None, "", 0
    for ln, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        s, where = raw.strip(), f"{path.name}:{ln}"
        if not s or s.startswith("#"):
            continue
        if s.startswith("=="):
            dlg, rows, n = s[2:].strip(), [], 0
            out[dlg] = rows
            continue
        row = {}
        m = re.match(r"\[([^\]]+)\]\s*(.*)", s)
        if m:
            row["if"], s = m.group(1), m.group(2)
        if s.startswith("*"):
            m = re.match(r"\*\s*(.*?)\s*->\s*(\w+)\s*(?:\{([^}]*)\})?$", s)
            if not m:
                sys.exit(f"{where}: pilihan salah tulis")
            n += 1
            key = f"d.{dlg}.{n}"
            table[key] = pair(m.group(1), where)
            c = {"t": key, "goto": m.group(2)}
            if m.group(3):
                c["set"] = {f.strip(): True for f in m.group(3).split(",")}
            if rows and "choices" in rows[-1]:
                rows[-1]["choices"].append(c)
            else:
                rows.append({"choices": [c]})
            continue
        if s.startswith("@"):
            cmd, _, arg = s[1:].partition(" ")
            arg = arg.strip()
            if cmd == "set":
                row["set"] = {arg: True}
            elif cmd == "clear":
                row["set"] = {arg: False}
            elif cmd == "go":  # pindah area setelah dialog selesai
                row["go"] = arg.split()
            elif cmd in ("give", "take"):
                item, _, cnt = arg.partition(" ")
                row[cmd] = {item: int(cnt or 1)}
            elif cmd == "heal":
                row["heal"] = int(arg)
            elif cmd == "quest":
                row["quest"] = [arg]
            elif cmd in ("bg", "sfx", "goto", "label", "open"):
                row[cmd] = arg
            else:
                sys.exit(f"{where}: perintah tak dikenal {cmd}")
            rows.append(row)
            continue
        m = re.match(r"(-|\w+)(?:/(\w+))?:\s*(.*)", s)
        if not m:
            sys.exit(f"{where}: baris tidak dimengerti")
        who, e = m.group(1), m.group(2) or "neutral"
        if e not in EXPR:
            sys.exit(f"{where}: ekspresi tak dikenal {e}")
        n += 1
        key = f"d.{dlg}.{n}"
        table[key] = pair(m.group(3), where)
        row["t"] = key
        if who != "-":
            row["who"], row["e"] = who, e
        rows.append(row)
    for d, rows in out.items():
        labels = {r["label"] for r in rows if "label" in r}
        gotos = {r["goto"] for r in rows if "goto" in r} | {c["goto"] for r in rows for c in r.get("choices", [])}
        if gotos - labels:
            sys.exit(f"{path.name}: {d}: label hilang {gotos - labels}")
    return out


def main():
    table = {}
    for f in sorted(HERE.glob("*.naskah")):
        data = compile_file(f, table)
        (ROOT / "data/dialogue" / (f.stem + ".json")).write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print(f.stem, len(data), "dialog")
    with open(HERE / "tambahan.csv", encoding="utf-8", newline="") as fh:
        for r in list(csv.reader(fh))[1:]:
            table[r[0]] = (r[1], r[2])
    with open(ROOT / "localization/cerita.csv", "w", encoding="utf-8", newline="") as fh:
        w = csv.writer(fh, lineterminator="\n")
        w.writerow(["keys", "id", "en"])
        for k, (a, b) in table.items():
            w.writerow([k, a, b])
    print(len(table), "teks")


main()
