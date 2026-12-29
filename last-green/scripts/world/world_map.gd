class_name WorldMap
extends RefCounted
## Sambungan antar area. Dipakai penunjuk tujuan misi untuk menemukan pintu berikutnya.

const LINKS := {
	"rusun": ["distrik"], "minimarket": ["distrik"], "laundry": ["distrik"], "apotek": ["distrik"], "rumah2": ["distrik"], "bengkel": ["distrik"],
	"apt12": ["distrik"],
	"distrik": ["rusun", "minimarket", "laundry", "apotek", "rumah2", "bengkel", "apt12", "metro"],
	"metro": ["distrik", "taman"],
	"taman": ["metro", "rumah_kaca", "mal", "helix", "rumah_sakit"],
	"rumah_kaca": ["taman"], "mal": ["taman"], "rumah_sakit": ["taman"],
	"helix": ["taman", "inti"],
	"inti": ["helix", "reaktor"],
	"reaktor": ["inti"],
}


static func route(from: String, to: String) -> Array[String]:
	var prev := {from: ""}
	var queue: Array[String] = [from]
	while not queue.is_empty():
		var at: String = queue.pop_front()
		if at == to:
			break
		for n: String in LINKS.get(at, []):
			if not prev.has(n):
				prev[n] = at
				queue.append(n)
	var out: Array[String] = []
	if not prev.has(to):
		return out
	var c := to
	while c != from:
		out.push_front(c)
		c = prev[c]
	return out


static func next_step(from: String, to: String) -> String:
	var r := route(from, to)
	return r[0] if not r.is_empty() else ""
