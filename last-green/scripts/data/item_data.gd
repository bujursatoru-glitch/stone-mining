class_name ItemData
extends Resource
## Definisi satu barang. File .tres-nya ada di data/items/.

enum Category { MATERIAL, FOOD, MEDICINE, TOOL, WEAPON, GADGET, UPGRADE, STORY }

@export var id: StringName
@export var icon: Texture2D
@export var category := Category.MATERIAL
@export_range(1, 99) var stack_limit := 10
## Resep yang menghasilkan barang ini (id di data/recipes/), kosong bila tidak bisa dirakit.
@export var recipe: StringName
@export_group("Saat dipakai")
@export var health := 0.0
@export var hunger := 0.0
@export var thirst := 0.0
@export var stamina := 0.0
## Mengurangi paparan spora.
@export var cleanse := 0.0
## Menurunkan Instability.
@export var calm := 0.0
## Efek sementara: "hangat" (stamina pulih lebih cepat) atau "mual".
@export var effect: StringName
@export var effect_time := 0.0
@export_group("Perlengkapan")
@export var damage := 0.0
@export var stun := 0.0
@export var armor := 0.0
@export var bag_slots := 0
@export_group("Alat")
@export var radius := 0.0
@export var duration := 0.0


func display_name() -> String:
	return TranslationServer.translate("item.%s" % id)


func description() -> String:
	return TranslationServer.translate("item.%s.d" % id)


func is_usable() -> bool:
	return category == Category.FOOD or category == Category.MEDICINE


func is_quick() -> bool:
	return is_usable() or category == Category.GADGET
