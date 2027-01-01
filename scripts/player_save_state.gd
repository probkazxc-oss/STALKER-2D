extends Node
## Adapts the live player, health and inventory components to a validated save payload.

var _player: CharacterBody2D
var _health: Node
var _inventory: Node

func _ready() -> void:
	_player = get_parent() as CharacterBody2D
	if _player != null:
		_health = _player.get_node_or_null("Health")
		_inventory = _player.get_node_or_null("Inventory")

func to_save_data() -> Dictionary:
	return {
		"position": {"x": _player.global_position.x, "y": _player.global_position.y},
		"health": int(_health.get("current_health")),
		"magazine": int(_player.get("current_ammo")),
		"inventory": _inventory.call("to_save_data")
	}

func validate_save_data(data: Dictionary) -> bool:
	if _player == null or _health == null or _inventory == null:
		return false
	var position_data: Variant = data.get("position", null)
	var health_value: Variant = data.get("health", null)
	var magazine_value: Variant = data.get("magazine", null)
	var inventory_data: Variant = data.get("inventory", null)
	if typeof(position_data) != TYPE_DICTIONARY or not _is_integer_number(health_value) or not _is_integer_number(magazine_value) or typeof(inventory_data) != TYPE_DICTIONARY:
		return false
	var raw_x: Variant = position_data.get("x", null)
	var raw_y: Variant = position_data.get("y", null)
	if (typeof(raw_x) != TYPE_INT and typeof(raw_x) != TYPE_FLOAT) or (typeof(raw_y) != TYPE_INT and typeof(raw_y) != TYPE_FLOAT):
		return false
	var x := float(raw_x)
	var y := float(raw_y)
	if not is_finite(x) or not is_finite(y) or x < 8.0 or x > 952.0 or y < 8.0 or y > 532.0:
		return false
	if int(health_value) < 1 or int(health_value) > int(_health.get("maximum_health")):
		return false
	var magazine_capacity := int(_player.get("magazine_capacity"))
	if int(magazine_value) < 0 or int(magazine_value) > magazine_capacity:
		return false
	return _validate_inventory(inventory_data)

func restore_save_data(data: Dictionary) -> bool:
	if not validate_save_data(data):
		return false
	if not bool(_inventory.call("restore_save_data", data["inventory"])):
		return false

	var position_data: Dictionary = data["position"]
	_player.global_position = Vector2(float(position_data["x"]), float(position_data["y"]))
	_player.velocity = Vector2.ZERO
	_player.set("current_ammo", int(data["magazine"]))
	_player.set("_reload_time_remaining", 0.0)
	_player.set("_weapon_cooldown_remaining", 0.0)
	if _player.has_method("_clear_selected_target"):
		_player.call("_clear_selected_target")
	_health.set("current_health", int(data["health"]))
	_health.emit_signal("health_changed", int(data["health"]), int(_health.get("maximum_health")))
	_player.set_physics_process(true)
	if _player.has_method("_emit_ammo_changed"):
		_player.call("_emit_ammo_changed")
	return true

func _is_integer_number(value: Variant) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number := float(value)
	return is_finite(number) and number == floorf(number)

func _validate_inventory(data: Dictionary) -> bool:
	var raw_items: Variant = data.get("items", null)
	if typeof(raw_items) != TYPE_DICTIONARY:
		return false
	var total_weight := 0.0
	for raw_id in raw_items:
		var definition: ItemDefinition = _inventory.call("get_item_definition", StringName(str(raw_id)))
		var raw_amount: Variant = raw_items[raw_id]
		if definition == null or not _is_integer_number(raw_amount):
			return false
		var amount := int(raw_amount)
		if amount < 1 or amount > definition.max_stack:
			return false
		total_weight += definition.weight_kg * amount
	return total_weight <= float(_inventory.get("maximum_weight_kg")) + 0.0001
