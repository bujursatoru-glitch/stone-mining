class_name RecipeData
extends Resource
## Resep rakitan atau masakan. File .tres-nya ada di data/recipes/.

enum Station { FIELD, WORKBENCH, KITCHEN, RESEARCH }

@export var id: StringName
@export var result: StringName
@export var amount := 1
## Barang yang dibutuhkan: id -> jumlah.
@export var ingredients: Dictionary[StringName, int] = {}
@export var station := Station.FIELD
## Bila diisi, resep baru muncul setelah penanda cerita ini aktif.
@export var unlock_flag: StringName
