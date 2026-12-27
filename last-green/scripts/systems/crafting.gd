class_name Crafting
extends RefCounted
## Aturan merakit: semua bahan dipotong dan hasil diberikan sekaligus, atau tidak sama sekali.


## Alasan resep belum bisa dibuat, sebagai [kunci teks, isian]. Kosong berarti siap dirakit.
static func reason(r: RecipeData, station: int) -> Array:
	if r.unlock_flag != &"" and not Game.flag(r.unlock_flag):
		return ["rakit.terkunci", ""]
	if r.station != RecipeData.Station.FIELD and r.station != station:
		return ["rakit.butuh_%d" % r.station, ""]
	for id: StringName in r.ingredients:
		var lack := r.ingredients[id] - Game.bag.count(id)
		if lack > 0:
			return ["rakit.kurang", "%d %s" % [lack, DB.item(id).display_name()]]
	return []


static func craft(r: RecipeData, station: int) -> bool:
	if not reason(r, station).is_empty():
		return false
	var before := Game.bag.to_data()
	# Tas bisa sedang melebihi batas karena barang wajib. Merakit hanya ditolak bila slotnya bertambah lagi.
	var limit := maxi(Game.bag.capacity, Game.bag.used())
	var saved := &""
	if Game.skill("hemat_suku") and r.ingredients.size() > 1:
		# Hemat: satu bahan acak yang jumlahnya lebih dari satu dikurangi satu.
		for id: StringName in r.ingredients:
			if r.ingredients[id] > 1:
				saved = id
	for id: StringName in r.ingredients:
		Game.bag.remove(id, r.ingredients[id] - (1 if id == saved else 0))
	var n := r.amount
	if Game.skill("rangkai_ganda") and DB.item(r.result).category == ItemData.Category.GADGET:
		n += 1
	# Perabot rumah aman memberi hasil tambahan di tempatnya.
	if (Game.flag("rumah_meja") and r.station == RecipeData.Station.WORKBENCH and DB.item(r.result).category == ItemData.Category.GADGET) or (Game.flag("rumah_dapur") and r.station == RecipeData.Station.KITCHEN):
		n += 1
	if DB.item(r.result).category != ItemData.Category.UPGRADE and Game.bag.room_for(r.result, limit) < n:
		Game.bag.from_data(before)
		Events.toast.emit(Game.tr("ui.tas_penuh"), &"i_tas")
		return false
	Game.give(r.result, n, false, true)
	Game.stats.rakit += 1
	Game.set_flag(StringName("rakit_" + r.result))
	return true
