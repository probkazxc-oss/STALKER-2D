extends SceneTree
## Headless regression checks for world collision, survival state and touch HUD wiring.

const SCRIPT_PATHS := [
	"res://scripts/player.gd",
	"res://scripts/world.gd",
	"res://scripts/touch_joystick.gd",
	"res://scripts/health.gd",
	"res://scripts/survival_hud.gd",
	"res://scripts/bandit.gd",
	"res://scripts/projectile.gd",
	"res://scripts/inventory.gd",
	"res://scripts/item_pickup.gd",
	"res://scripts/inventory_hud.gd"
]

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	for script_path in SCRIPT_PATHS:
		if not _validate_script_source(script_path):
			return

	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	if packed_scene == null:
		_fail("Main scene could not be loaded.")
		return

	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await physics_frame

	var world := scene.get_node_or_null("World") as Node2D
	var player := scene.get_node_or_null("Player") as CharacterBody2D
	var joystick := scene.get_node_or_null("HUD/Joystick") as Control
	var health := scene.get_node_or_null("Player/Health")
	var survival_hud := scene.get_node_or_null("HUD/SurvivalHUD")
	var bandit := scene.get_node_or_null("Bandit") as CharacterBody2D
	var reload_button := scene.get_node_or_null("HUD/ReloadButton") as Control
	var inventory := scene.get_node_or_null("Player/Inventory")
	var inventory_hud := scene.get_node_or_null("HUD/InventoryHUD")
	var field_medkit := scene.get_node_or_null("FieldMedkit") as Area2D
	if world == null or player == null or joystick == null or health == null or survival_hud == null or bandit == null or reload_button == null or inventory == null or inventory_hud == null or field_medkit == null:
		_fail("World, Player, Inventory, Health, HUD, Joystick, Bandit or ReloadButton node is missing.")
		return
	if scene.get_node_or_null("HUD/AimJoystick") != null or scene.get_node_or_null("HUD/FireButton") != null:
		_fail("The old aim joystick and fire button must be removed from the combat HUD.")
		return

	if world.get_script() == null or not world.has_method("_draw"):
		_fail("World controller script did not load.")
		return
	if player.get_script() == null or not player.has_method("_physics_process") or not player.has_method("_select_and_fire_at") or not player.has_method("add_inventory_item"):
		_fail("Player movement or tap-to-target controller did not load.")
		return
	if joystick.get_script() == null or not joystick.has_method("get_output"):
		_fail("Touch joystick script did not load.")
		return
	if survival_hud.get_script() == null or not survival_hud.has_method("_draw"):
		_fail("Survival HUD script did not load.")
		return
	if bandit.get_script() == null or not bandit.has_method("can_see_player") or not bandit.has_method("is_targetable"):
		_fail("Bandit AI or target selection API did not load.")
		return
	if not bandit.is_in_group("bandits") or get_nodes_in_group("bandits").size() != 1:
		_fail("Exactly one active bandit must register in the bandits group.")
		return
	if not reload_button.has_signal("reload_requested"):
		_fail("Reload control must expose a reload_requested signal.")
		return
	if int(player.get("collision_layer")) != 4 or int(bandit.get("collision_layer")) != 2:
		_fail("Player and bandit must use separate collision layers for safe projectile filtering.")
		return
	if StringName(field_medkit.get("item_id")) != &"medkit" or int(field_medkit.get("amount")) != 1:
		_fail("The starting field medkit pickup is missing or incorrectly configured.")
		return
	if int(inventory.call("get_item_count", &"9mm_ammo")) != 48:
		_fail("Player starting ammunition must be initialized inside Inventory.")
		return

	if get_nodes_in_group("world_bounds").size() != 4:
		_fail("Expected four map boundary colliders.")
		return
	if get_nodes_in_group("world_ruin_walls").size() != 15:
		_fail("Expected five wall colliders for each of the three ruins.")
		return
	if get_nodes_in_group("world_obstacles").size() != 5:
		_fail("Expected five solid debris obstacles.")
		return
	if get_nodes_in_group("world_collision").size() != 24:
		_fail("Unexpected total number of world colliders.")
		return

	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		_fail("Player camera is missing.")
		return
	if camera.limit_left != 0 or camera.limit_top != 0:
		_fail("Camera minimum limits do not match the map origin.")
		return
	if camera.limit_right != 960 or camera.limit_bottom != 540:
		_fail("Camera maximum limits do not match the map size.")
		return

	if int(health.get("current_health")) != 100 or int(health.get("maximum_health")) != 100:
		_fail("Player health must initialize at 100/100.")
		return
	if not player.call("apply_damage", 25) or int(health.get("current_health")) != 75:
		_fail("Player damage did not reduce health from 100 to 75.")
		return
	if not player.call("heal", 10) or int(health.get("current_health")) != 85:
		_fail("Healing did not restore 10 health.")
		return
	if not player.call("heal", 500) or int(health.get("current_health")) != 100:
		_fail("Healing must clamp health to its maximum.")
		return
	if player.call("heal", 1):
		_fail("Healing at full health should not change state.")
		return
	if not player.call("apply_damage", 100) or int(health.get("current_health")) != 0:
		_fail("Lethal damage did not reduce health to zero.")
		return
	if player.is_physics_processing():
		_fail("Player movement must stop on death.")
		return
	if player.call("apply_damage", 1) or player.call("heal", 1):
		_fail("A dead player must not receive damage or healing before respawn.")
		return

	player.call("respawn", Vector2(240.0, 135.0))
	if int(health.get("current_health")) != 100 or not player.is_physics_processing():
		_fail("Respawn must restore full health and re-enable movement.")
		return

	player.global_position = Vector2(16.0, 135.0)
	await physics_frame
	if not player.test_move(player.global_transform, Vector2(-24.0, 0.0)):
		_fail("Player can move through the western map boundary.")
		return

	player.global_position = Vector2(141.0, 60.0)
	await physics_frame
	if not player.test_move(player.global_transform, Vector2(0.0, 30.0)):
		_fail("Player can move through a ruin wall.")
		return

	player.global_position = Vector2(141.0, 145.0)
	await physics_frame
	if player.test_move(player.global_transform, Vector2(0.0, 20.0)):
		_fail("The ruin doorway is blocked by collision.")
		return

	print("SURVIVAL_TESTS_PASSED: health, damage, healing, death, respawn, HUD, mobile controls, boundaries, ruin walls and doorway.")
	quit(0)

func _validate_script_source(script_path: String) -> bool:
	var source := FileAccess.get_file_as_string(script_path)
	if source.is_empty():
		_fail("Could not read script: " + script_path)
		return false

	var script := GDScript.new()
	script.source_code = source
	var parse_result: Error = script.reload()
	if parse_result != OK:
		_fail("GDScript compilation failed for " + script_path + ": " + error_string(parse_result))
		return false
	return true

func _fail(message: String) -> void:
	push_error("SURVIVAL_TEST_FAILED: " + message)
	quit(1)
