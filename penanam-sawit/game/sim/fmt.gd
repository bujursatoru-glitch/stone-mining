class_name Fmt
extends RefCounted
## Format angka gaya Indonesia.


static func num(n: float) -> String:
	var neg := n < 0
	var t := str(int(absf(round(n))))
	var out := ""
	while t.length() > 3:
		out = "." + t.right(3) + out
		t = t.left(t.length() - 3)
	return ("-" if neg else "") + t + out


static func rp(n: float) -> String:
	return ("-Rp" if n < 0 else "Rp") + num(absf(n))


## Rp1,2 jt untuk ruang sempit.
static func rp_short(n: float) -> String:
	var a := absf(n)
	var s := "-" if n < 0 else ""
	if a >= 1e9:
		return s + "Rp" + dec(a / 1e9) + " M"
	if a >= 1e6:
		return s + "Rp" + dec(a / 1e6) + " jt"
	return rp(n)


static func dec(x: float, digits := 1) -> String:
	var t := ("%." + str(digits) + "f") % x
	if t.contains("."):
		t = t.rstrip("0").rstrip(".")
	return t.replace(".", ",")


static func kg(x: float) -> String:
	return (num(x / 1000.0) + " ton") if x >= 100000.0 else ((dec(x / 1000.0) + " ton") if x >= 10000.0 else (num(x) if x >= 100.0 else dec(x)) + " kg")


static func times(k: float) -> String:
	return "×" + (num(k) if k >= 100.0 else dec(k, 2))


static func pct(x: float) -> String:
	var p := x * 100.0
	return (dec(p, 1) if p >= 1.0 else dec(p, 3)) + "%"


static func clock(h: float) -> String:
	return "%02d.%02d" % [int(h) % 24, int(fposmod(h, 1.0) * 6.0) * 10]
