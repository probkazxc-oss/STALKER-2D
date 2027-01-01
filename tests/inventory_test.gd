extends SceneTree
## Regression tests for item definitions, inventory limits, consumables, pickups and save data.

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("Main scene could not be loaded.")
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	await physics_frame

	var player := scene.get_node_or_null("Player")
	var inventory := scene.get_node_or_null("Player/Inventory")
	var health := scene.get_node_or_null("Player/Health")
	var inventory_hud := scene.get_node_or_null("HUD/InventoryHUD")
	if player == null or inventory == null or health == null or inventory_hud == null:
		_fail("Player inventory, health component or inventory HUD is missing.")
		return
	if int(inventory_hud.get("mouse_filter")) != Control.MOUSE_FILTER_IGNORE:
		_fail("Inventory overlay must not block joystick or reload input while closed.")
		return
	if int(player.get("reserve_ammo")) != 48 or int(inventory.call("get_item_count", &"9mm_ammo")) != 48:
		_fail("Starting reserve ammunition must be stored in the inventory.")
		return

	var ammo_definition := inventory.call("get_item_definition", &"9mm_ammo") as ItemDefinition
	var medkit_definition := inventory.call("get_item_definition", &"medkit") as ItemDefinition
	if ammo_definition == null or medkit_definition == null:
		_fail("Default ammo and medkit definitions must be registered.")
		return
	if ammo_definition.max_stack != 120 or medkit_definition.health_restore != 35:
		_fail("Item definitions contain unexpected stack or healing values.")
		return

	if int(inventory.call("add_item", &"9mm_ammo", 1000)) != 72:
		_fail("Ammo stack should accept only the remaining space up to 120.")
		return
	if int(player.get("reserve_ammo")) != 120 or int(inventory.call("add_item", &"9mm_ammo", 1)) != 0:
		_fail("Ammo must respect its stack cap.")
		return
	if int(inventory.call("remove_item", &"9mm_ammo", 100)) != 100:
		_fail("Inventory should remove only the requested available amount.")
		return
	if int(inventory.call("get_item_count", &"9mm_ammo")) != 20:
		_fail("Ammo count after removal is incorrect.")
		return

	inventory.set("maximum_weight_kg", 0.5)
	if int(inventory.call("add_item", &"medkit", 1)) != 0:
		_fail("Inventory must reject an item that would exceed carry weight.")
		return
	inventory.set("maximum_weight_kg", 20.0)
	if int(inventory.call("add_item", &"medkit", 2)) != 2:
		_fail("Inventory should accept valid medkits under the weight limit.")
		return

	health.call("take_damage", 70)
	if int(health.get("current_health")) != 30:
		_fail("Damage setup for medkit test failed.")
		return
	if not bool(player.call("use_item", &"medkit")):
		_fail("A carried medkit should be usable while injured.")
		return
	if int(health.get("current_health")) != 65 or int(inventory.call("get_item_count", &"medkit")) != 1:
		_fail("Medkit use should restore 35 health and consume one kit.")
		return
	health.call("reset")
	if bool(player.call("use_item", &"medkit")) or int(inventory.call("get_item_count", &"medkit")) != 1:
		_fail("Using a medkit at full health must fail without consuming it.")
		return
	if bool(player.call("use_item", &"unknown_item")):
		_fail("Unknown items must not be usable.")
		return

	var valid_save := {"items": {"9mm_ammo": 24, "medkit": 2}}
	if not bool(inventory.call("restore_save_data", valid_save)):
		_fail("A valid inventory save payload should restore.")
		return
	if int(inventory.call("get_item_count", &"9mm_ammo")) != 24 or int(inventory.call("get_item_count", &"medkit")) != 2:
		_fail("Restored item counts do not match save data.")
		return
	var invalid_save := {"items": {"9mm_ammo": 30, "not_a_real_item": 1}}
	if bool(inventory.call("restore_save_data", invalid_save)):
		_fail("Save data containing an unknown item must be rejected.")
		return
	if int(inventory.call("get_item_count", &"9mm_ammo")) != 24 or int(inventory.call("get_item_count", &"medkit")) != 2:
		_fail("Rejected save data must leave the current inventory untouched.")
		return
	if bool(inventory.call("restore_save_data", {"items": {"medkit": 6}})):
		_fail("Save data exceeding an item's stack cap must be rejected.")
		return
	if bool(inventory.call("restore_save_data", {"items": []})):
		_fail("Save data with the wrong item container type must be rejected.")
		return

	var pickup_scene := load("res://scenes/item_pickup.tscn") as PackedScene
	if pickup_scene == null:
		_fail("Generic item pickup scene could not be loaded.")
		return
	var pickup := pickup_scene.instantiate() as Area2D
	pickup.set("item_id", &"medkit")
	pickup.set("amount", 5)
	pickup.position = player.position
	scene.add_child(pickup)
	for _i in range(3):
		await physics_frame
	if int(inventory.call("get_item_count", &"medkit")) != 5:
		_fail("Pickup should collect only the three available medkit stack slots.")
		return
	if not is_instance_valid(pickup) or int(pickup.get("_remaining_amount")) != 2:
		_fail("Pickup should remain in the world with its uncollected remainder.")
		return
	inventory.call("remove_item", &"medkit", 5)
	for _i in range(3):
		await physics_frame
	if int(inventory.call("get_item_count", &"medkit")) != 2 or get_nodes_in_group("item_pickups").size() != 0:
		_fail("A partially collected pickup should disappear once the remainder fits.")
		return

	inventory_hud.call("set_inventory_open", true)
	if not bool(inventory_hud.call("is_inventory_open")):
		_fail("Inventory HUD did not open.")
		return
	inventory_hud.call("set_inventory_open", false)
	if bool(inventory_hud.call("is_inventory_open")):
		_fail("Inventory HUD did not close.")
		return

	print("INVENTORY_TESTS_PASSED: definitions, stacking, carry weight, medkit use, generic pickup, save validation and HUD toggle.")
	quit(0)

func _fail(message: String) -> void:
	push_error("INVENTORY_TEST_FAILED: " + message)
	quit(1)
