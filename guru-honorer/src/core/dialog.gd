class_name Dialog
extends RefCounted
## Pembaca naskah bercabang (data/dialog/*.txt). Format ringkas agar penulis bisa menyunting tanpa kode:
##   # id                      awal bagian
##   tokoh(ekspresi,animasi): kalimat     "narasi:" untuk teks tanpa pembicara, "aku:" untuk pemain
##   > pilihan [syarat] {akibat} -> tujuan
##   @ akibat                  jalankan akibat
##   ? syarat -> tujuan        lompat bila benar
##   -> tujuan                 lompat ("selesai" mengakhiri)

static var naskah := {}

static func muat() -> void:
	naskah.clear()
	for f in ["harian", "utama", "sampingan", "murid"]:
		var p := "res://data/dialog/%s.txt" % f
		if FileAccess.file_exists(p): _urai(FileAccess.get_file_as_string(p), f)

static func _urai(t: String, f: String) -> void:
	var cur: Array = []; var n := 0
	for raw in t.split("\n"):
		n += 1; var l := raw.strip_edges()
		if l == "" or l.begins_with("//"): continue
		if l.begins_with("# "):
			var id := l.substr(2).strip_edges(); cur = []
			if naskah.has(id): push_error("%s:%d id ganda %s" % [f, n, id])
			naskah[id] = cur; continue
		if l.begins_with(">"): cur.append(_pilihan(l.substr(1)))
		elif l.begins_with("@"): cur.append({"k": "e", "e": l.substr(1).strip_edges()})
		elif l.begins_with("?"): var q := l.substr(1).split("->"); cur.append({"k": "if", "c": q[0].strip_edges(), "to": q[1].strip_edges()})
		elif l.begins_with("->"): cur.append({"k": "go", "to": l.substr(2).strip_edges()})
		else:
			var i := l.find(":"); if i < 0: push_error("%s:%d baris tak dipahami: %s" % [f, n, l]); continue
			var w := l.substr(0, i); var m := ""; var a := ""
			if "(" in w: var x := w.get_slice("(", 1).trim_suffix(")").split(","); m = x[0].strip_edges(); a = x[1].strip_edges() if x.size() > 1 else ""; w = w.get_slice("(", 0)
			cur.append({"k": "s", "w": w.strip_edges(), "m": m, "a": a, "t": l.substr(i + 1).strip_edges()})

static func _pilihan(s: String) -> Dictionary:
	var o := {"k": "o", "c": "", "e": "", "to": ""}; var t := s
	if "->" in t: o.to = t.get_slice("->", 1).strip_edges(); t = t.get_slice("->", 0)
	if "{" in t: o.e = t.substr(t.find("{") + 1, t.find("}") - t.find("{") - 1); t = t.substr(0, t.find("{")) + t.substr(t.find("}") + 1)
	if "[" in t: o.c = t.substr(t.find("[") + 1, t.find("]") - t.find("[") - 1); t = t.substr(0, t.find("[")) + t.substr(t.find("]") + 1)
	o.t = t.strip_edges(); return o
