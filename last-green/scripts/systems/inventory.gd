class_name Inventory
extends RefCounted
## Tas dengan jumlah slot terbatas. Tiap slot memuat satu jenis barang sampai batas tumpukannya.

signal changed

var capacity := 16
var slots: Array[Dictionary] = []


## Slot terpakai. Barang cerita tidak dihitung, supaya tas penuh tidak pernah menghambat misi.
func used() -> int:
	var n := 0
	for s in slots:
		if DB.item(s.id).category != ItemData.Category.STORY:
			n += 1
	return n


## Menambah barang; mengembalikan sisa yang tidak muat. Barang wajib (must) selalu masuk walau tas penuh.
func add(id: StringName, amount: int, must := false) -> int:
	var data := DB.item(id)
	if data == null or amount <= 0:
		return amount
	var left := amount
	for s in slots:
		if left > 0 and s.id == id and s.n < data.stack_limit:
			var put := mini(left, data.stack_limit - int(s.n))
			s.n += put
			left -= put
	while left > 0 and (must or used() < capacity or data.category == ItemData.Category.STORY):
		var put := mini(left, data.stack_limit)
		slots.append({"id": id, "n": put})
		left -= put
	if left != amount:
		changed.emit()
	return left


## Jumlah barang ini yang masih muat. limit: batas slot lain bila bukan batas tas biasa.
func room_for(id: StringName, limit := -1) -> int:
	var data := DB.item(id)
	if data == null:
		return 0
	if data.category == ItemData.Category.STORY:
		return 99
	var room := maxi((capacity if limit < 0 else limit) - used(), 0) * data.stack_limit
	for s in slots:
		if s.id == id:
			room += data.stack_limit - int(s.n)
	return room


func remove(id: StringName, amount: int) -> bool:
	if count(id) < amount:
		return false
	var left := amount
	for i in range(slots.size() - 1, -1, -1):
		if left <= 0:
			break
		if slots[i].id == id:
			var take := mini(left, slots[i].n)
			slots[i].n -= take
			left -= take
			if slots[i].n <= 0:
				slots.remove_at(i)
	changed.emit()
	return true


func count(id: StringName) -> int:
	var n := 0
	for s in slots:
		if s.id == id:
			n += int(s.n)
	return n


func has_all(needs: Dictionary) -> bool:
	for id: Variant in needs:
		if count(StringName(str(id))) < int(needs[id]):
			return false
	return true


func sort_slots() -> void:
	slots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia := DB.item(a.id)
		var ib := DB.item(b.id)
		return ia.category < ib.category if ia.category != ib.category else String(a.id) < String(b.id))
	changed.emit()


func to_data() -> Array:
	var out := []
	for s in slots:
		out.append([String(s.id), int(s.n)])
	return out


func from_data(rows: Array) -> void:
	slots.clear()
	for row: Variant in rows:
		if row is Array and row.size() == 2 and DB.item(StringName(str(row[0]))) != null and slots.size() < capacity + 8:
			slots.append({"id": StringName(str(row[0])), "n": clampi(int(row[1]), 1, DB.item(StringName(str(row[0]))).stack_limit)})
	changed.emit()
