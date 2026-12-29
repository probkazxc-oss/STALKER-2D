extends SceneTree
## Headless regression checks for world collision, player survival state and HUD wiring.

const SCRIPT_PATHS := [
	"res://scripts/player.gd",
	"res://scripts/world.gd",
	"res://scripts/touch_joystick.gd",
	"res://scripts/health.gd",
	"res://scripts/survival_hud.gd",
	"res://scripts/bandit.gd"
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
	if world == null or player == null or joystick == null or health == null or survival_hud == null or bandit == null:
		_fail("World, Player, Health, SurvivalHUD, Joystick or Bandit node is missing.")
		return

	if world.get_script() == null or not world.has_method("_draw"):
		_fail("World controller script did not load.")
		return
	if player.get_script() == null or not player.has_method("_physics_process"):
		_fail("Player controller script did not load.")
		return
	if joystick.get_script() == null or not joystick.has_method("get_output"):
		_fail("Touch joystick script did not load.")
		return
	if survival_hud.get_script() == null or not survival_hud.has_method("_draw"):
		_fail("Survival HUD script did not load.")
		return
	if bandit.get_script() == null or not bandit.has_method("can_see_player"):
		_fail("Bandit AI script did not load.")
		return
	if not bandit.is_in_group("bandits") or get_nodes_in_group("bandits").size() != 1:
		_fail("Exactly one active bandit must register in the bandits group.")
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

	# Clear sight must detect the player, while a solid ruin wall must block vision.
	bandit.global_position = Vector2(240.0, 135.0)
	player.global_position = Vector2(300.0, 135.0)
	bandit.set("facing_direction", Vector2.RIGHT)
	await physics_frame
	if not bool(bandit.call("can_see_player")):
		_fail("Bandit failed to detect a player in clear view.")
		return
	bandit.call("_update_ai", 0.12)
	if int(bandit.get("state")) != 1:
		_fail("Bandit should enter SUSPICIOUS before committing to a chase.")
		return
	bandit.call("_update_ai", 0.12)
	if int(bandit.get("state")) != 3:
		_fail("Bandit did not transition from SUSPICIOUS to CHASE.")
		return

	bandit.global_position = Vector2(141.0, 60.0)
	player.global_position = Vector2(141.0, 145.0)
	bandit.set("facing_direction", Vector2.DOWN)
	await physics_frame
	if bool(bandit.call("can_see_player")):
		_fail("Bandit vision must be blocked by a solid ruin wall.")
		return
	for _i in range(24):
		bandit.call("_update_ai", 0.12)
	if int(bandit.get("state")) != 4:
		_fail("Bandit should enter SEARCH after losing sight beyond its memory window.")
		return
	bandit.call("_update_ai", 8.0)
	if int(bandit.get("state")) != 4:
		_fail("Search timer must not expire before the bandit reaches the last known position.")
		return

	# Footsteps can be heard through a wall, but the bandit receives only the noise position.
	bandit.global_position = Vector2(141.0, 50.0)
	player.global_position = Vector2(141.0, 110.0)
	bandit.set("state", 0)
	await physics_frame
	if bool(bandit.call("can_see_player")):
		_fail("A solid wall must still block vision during a noise investigation.")
		return
	player.call("_emit_footstep_noise")
	bandit.call("_update_ai", 0.12)
	if int(bandit.get("state")) != 1:
		_fail("Player footsteps should place a nearby patrolling bandit into SUSPICIOUS.")
		return

	print("SURVIVAL_AND_BANDIT_TESTS_PASSED: health, respawn, collisions, sight, wall occlusion, suspicion, chase memory, search and footsteps.")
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
