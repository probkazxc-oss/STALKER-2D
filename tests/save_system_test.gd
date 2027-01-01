extends SceneTree
## Regression tests for local persistence, round-trip restore and backup recovery.

const SAVE_PATH := "user://save_system_test.json"

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("Main scene could not be loaded.")
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	await process_frame
	await physics_frame
	var player := scene.get_node_or_null("Player")
	var state := scene.get_node_or_null("Player/PlayerSaveState")
	var inventory := scene.get_node_or_null("Player/Inventory")
	var health := scene.get_node_or_null("Player/Health")
	var manager := scene.get_node_or_null("SaveManager")
	if player == null or state == null or inventory == null or health == null or manager == null:
		_fail("Save system nodes are missing from the main scene.")
		return
	manager.set("save_path", SAVE_PATH)
	_cleanup_files()

	player.global_position = Vector2(310.0, 205.0)
	health.call("take_damage", 23)
	player.set("current_ammo", 7)
	if not bool(inventory.call("restore_save_data", {"items": {"9mm_ammo": 33, "medkit": 2}})):
		_fail("Could not prepare inventory state for persistence test.")
		return
	if not bool(manager.call("save_game", state)):
		_fail("Valid player state failed to save: " + String(manager.get("last_error")))
		return

	player.global_position = Vector2(500.0, 400.0)
	health.call("take_damage", 40)
	player.set("current_ammo", 2)
	inventory.call("clear")
	if not bool(manager.call("load_game", state)):
		_fail("Saved player state failed to load: " + String(manager.get("last_error")))
		return
	if not player.global_position.is_equal_approx(Vector2(310.0, 205.0)):
		_fail("Player position did not survive a save/load round trip.")
		return
	if int(health.get("current_health")) != 77 or int(player.get("current_ammo")) != 7:
		_fail("Health or magazine count did not survive a save/load round trip.")
		return
	if int(inventory.call("get_item_count", &"9mm_ammo")) != 33 or int(inventory.call("get_item_count", &"medkit")) != 2:
		_fail("Inventory contents did not survive a save/load round trip.")
		return

	# A second save rotates the first known-good save into the backup slot.
	player.global_position = Vector2(260.0, 180.0)
	health.call("take_damage", 17)
	player.set("current_ammo", 4)
	if not bool(manager.call("save_game", state)):
		_fail("Second save failed before backup recovery test.")
		return
	var corrupt_file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if corrupt_file == null:
		_fail("Could not open primary save to simulate corruption.")
		return
	corrupt_file.store_string("{not valid json")
	corrupt_file.close()

	player.global_position = Vector2(700.0, 450.0)
	health.call("take_damage", 20)
	player.set("current_ammo", 1)
	if not bool(manager.call("load_game", state)):
		_fail("Corrupt primary save should fall back to backup: " + String(manager.get("last_error")))
		return
	if not player.global_position.is_equal_approx(Vector2(310.0, 205.0)) or int(health.get("current_health")) != 77 or int(player.get("current_ammo")) != 7:
		_fail("Backup recovery did not restore the last known good player state.")
		return

	_cleanup_files()
	var bad_file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if bad_file == null:
		_fail("Could not create malformed save fixture.")
		return
	bad_file.store_string("{broken")
	bad_file.close()
	player.global_position = Vector2(333.0, 222.0)
	var health_before := int(health.get("current_health"))
	var ammo_before := int(player.get("current_ammo"))
	if bool(manager.call("load_game", state)):
		_fail("Malformed JSON must not be accepted as a valid save.")
		return
	if not player.global_position.is_equal_approx(Vector2(333.0, 222.0)) or int(health.get("current_health")) != health_before or int(player.get("current_ammo")) != ammo_before:
		_fail("Rejected save data partially changed player state.")
		return

	_cleanup_files()
	print("SAVE_SYSTEM_TESTS_PASSED: round-trip, backup recovery and non-mutating rejection.")
	quit(0)

func _cleanup_files() -> void:
	for path in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _fail(message: String) -> void:
	push_error("SAVE_SYSTEM_TEST_FAILED: " + message)
	quit(1)
