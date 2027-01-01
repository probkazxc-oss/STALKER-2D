extends Resource
class_name ItemDefinition
## Data-only definition shared by inventory, pickups and future world interactions.

enum Category { AMMO, CONSUMABLE, MATERIAL, QUEST }

@export var item_id: StringName = &""
@export var display_name := ""
@export_multiline var description := ""
@export var category: Category = Category.MATERIAL
@export_range(1, 999, 1) var max_stack := 1
@export_range(0.0, 100.0, 0.01) var weight_kg := 0.0
@export_range(0, 100, 1) var health_restore := 0
