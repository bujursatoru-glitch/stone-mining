class_name Crafting
extends RefCounted
## Aturan merakit: semua bahan dipotong dan hasil diberikan sekaligus, atau tidak sama sekali.


static func craft(r: RecipeData, station: int) -> bool:
	if r.station != RecipeData.Station.FIELD and r.station != station:
		return false
	if not Game.bag.has_all(r.ingredients):
		return false
	var before := Game.bag.to_data()
	for id: StringName in r.ingredients:
		Game.bag.remove(id, r.ingredients[id])
	if Game.give(r.result, r.amount) > 0:
		Game.bag.from_data(before)
		return false
	Game.stats.rakit += 1
	Game.set_flag(StringName("rakit_" + r.result))
	return true
