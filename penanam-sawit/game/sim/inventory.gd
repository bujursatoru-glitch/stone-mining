class_name Inventory
extends RefCounted
## Tas atau gudang: barang satuan dan lot TBS. Semua perubahan lewat fungsi yang memeriksa dulu, baru mengubah.

var items := {}          ## id -> jumlah (float hanya untuk cpo dan kernel)
var lots: Array = []     ## {m: [mutasi], q: "A".."C", kg, n}


func count(id: String) -> float:
	return items.get(id, 0)


func add(id: String, n: float) -> void:
	if n <= 0:
		return
	items[id] = items.get(id, 0) + n


## Ambil n barang. Kembali false tanpa perubahan kalau tidak cukup.
func take(id: String, n: float) -> bool:
	if n <= 0 or items.get(id, 0) < n:
		return false
	items[id] -= n
	if items[id] <= 0.0001:
		items.erase(id)
	return true


static func lot_key(l: Dictionary) -> String:
	return Mutation.combo_key(l.m) + "|" + l.q


func add_lot(l: Dictionary) -> void:
	if l.is_empty() or l.kg <= 0.0:
		return
	var k := lot_key(l)
	for e in lots:
		if lot_key(e) == k:
			e.kg = snappedf(e.kg + l.kg, 0.1)
			e.n += l.n
			return
	lots.append({"m": l.m.duplicate(), "q": l.q, "kg": snappedf(l.kg, 0.1), "n": int(l.n)})
	lots.sort_custom(func(a, b): return Mutation.multiplier(a.m) > Mutation.multiplier(b.m) if a.m != b.m else a.q < b.q)


## Keluarkan sampai kg dari lot berindeks i. Kembali lot yang keluar.
func take_lot(i: int, kg: float = INF) -> Dictionary:
	if i < 0 or i >= lots.size() or kg <= 0.0:
		return {}
	var l: Dictionary = lots[i]
	if kg >= l.kg - 0.05:
		lots.remove_at(i)
		return l
	var out := {"m": l.m.duplicate(), "q": l.q, "kg": snappedf(kg, 0.1), "n": maxi(1, int(round(l.n * kg / l.kg)))}
	l.kg = snappedf(l.kg - out.kg, 0.1)
	l.n = maxi(1, l.n - out.n)
	return out


func total_kg() -> float:
	var t := 0.0
	for l in lots:
		t += l.kg
	return snappedf(t, 0.1)


func to_dict() -> Dictionary:
	return {"items": items.duplicate(), "lots": lots.duplicate(true)}


static func from_dict(d: Dictionary) -> Inventory:
	var inv := Inventory.new()
	var src: Dictionary = d.get("items", {})
	for id in src:
		if Db.items.has(id) and float(src[id]) > 0.0:
			var fractional: bool = Db.items[id].get("satuan", "") == "kg"
			inv.items[id] = float(src[id]) if fractional else int(src[id])
	for l in d.get("lots", []):
		var m: Array = (l.get("m", []) as Array).filter(func(x): return Db.has_def("mut", str(x)))
		var kg := float(l.get("kg", 0.0))
		if kg > 0.0 and is_finite(kg):
			inv.add_lot({"m": m, "q": str(l.get("q", "B")) if str(l.get("q", "B")) in ["A", "B", "C"] else "B", "kg": kg, "n": maxi(1, int(l.get("n", 1)))})
	return inv
