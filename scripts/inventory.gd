extends Node
## Authoritative item storage. Gameplay systems query and mutate this component,
## while item definitions remain data-only Resources.

signal changed

const DEFAULT_DEFINITIONS = [
	preload("res://items/9mm_ammo.tres"),
	preload("res://items/medkit.tres")
]

@export_range(0.1, 100.0, 0.1) var maximum_weight_kg := 20.0
@export var item_definitions: Array[ItemDefinition] = []

var _definitions: Dictionary = {}
var _items: Dictionary = {}

func _ready() -> void:
	for definition in DEFAULT_DEFINITIONS:
		register_definition(definition as ItemDefinition)
	for definition in item_definitions:
		register_definition(definition)

func register_definition(definition: ItemDefinition) -> bool:
	if definition == null or String(definition.item_id).strip_edges().is_empty():
		push_warning("Inventory ignored an item definition with no item_id.")
		return false
	if definition.max_stack < 1 or definition.weight_kg < 0.0:
		push_warning("Inventory ignored an invalid item definition: " + String(definition.item_id))
		return false
	if _definitions.has(definition.item_id):
		push_warning("Inventory ignored duplicate item definition: " + String(definition.item_id))
		return false
	_definitions[definition.item_id] = definition
	return true

func get_item_definition(item_id: StringName) -> ItemDefinition:
	return _definitions.get(item_id) as ItemDefinition

func get_item_count(item_id: StringName) -> int:
	return int(_items.get(item_id, 0))

func has_item(item_id: StringName, amount: int = 1) -> bool:
	return amount > 0 and get_item_count(item_id) >= amount

func add_item(item_id: StringName, amount: int) -> int:
	if amount <= 0:
		return 0
	var definition := get_item_definition(item_id)
	if definition == null:
		return 0

	var current := get_item_count(item_id)
	var stack_space := maxi(0, definition.max_stack - current)
	if stack_space == 0:
		return 0

	var weight_space := amount
	if definition.weight_kg > 0.0:
		var free_weight := maxf(0.0, maximum_weight_kg - get_total_weight_kg())
		weight_space = maxi(0, floori((free_weight + 0.00001) / definition.weight_kg))
	var accepted := mini(amount, mini(stack_space, weight_space))
	if accepted <= 0:
		return 0

	_items[item_id] = current + accepted
	changed.emit()
	return accepted

func remove_item(item_id: StringName, amount: int) -> int:
	if amount <= 0:
		return 0
	var current := get_item_count(item_id)
	var removed := mini(current, amount)
	if removed <= 0:
		return 0

	var remaining := current - removed
	if remaining == 0:
		_items.erase(item_id)
	else:
		_items[item_id] = remaining
	changed.emit()
	return removed

func get_total_weight_kg() -> float:
	var total := 0.0
	for item_id in _items:
		var definition := get_item_definition(item_id)
		if definition != null:
			total += definition.weight_kg * int(_items[item_id])
	return total

func get_item_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var sorted_ids: Array = _items.keys()
	sorted_ids.sort_custom(func(left: Variant, right: Variant) -> bool:
		return String(left) < String(right)
	)
	for item_id in sorted_ids:
		var definition := get_item_definition(item_id)
		if definition == null:
			continue
		entries.append({
			"item_id": String(item_id),
			"amount": int(_items[item_id]),
			"definition": definition
		})
	return entries

func clear() -> void:
	if _items.is_empty():
		return
	_items.clear()
	changed.emit()

func to_save_data() -> Dictionary:
	var saved_items: Dictionary = {}
	for item_id in _items:
		saved_items[String(item_id)] = int(_items[item_id])
	return {"items": saved_items}

func restore_save_data(data: Dictionary) -> bool:
	var raw_items: Variant = data.get("items", null)
	if typeof(raw_items) != TYPE_DICTIONARY:
		return false

	var restored_items: Dictionary = {}
	var restored_weight := 0.0
	for raw_id in raw_items.keys():
		var item_id := StringName(str(raw_id))
		var definition := get_item_definition(item_id)
		var raw_amount: Variant = raw_items[raw_id]
		if definition == null:
			return false
		if typeof(raw_amount) != TYPE_INT and typeof(raw_amount) != TYPE_FLOAT:
			return false
		var amount := int(raw_amount)
		if amount < 1 or float(raw_amount) != float(amount) or amount > definition.max_stack:
			return false
		restored_items[item_id] = amount
		restored_weight += definition.weight_kg * amount

	if restored_weight > maximum_weight_kg + 0.0001:
		return false
	_items = restored_items
	changed.emit()
	return true
