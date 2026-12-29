extends SceneTree
## Regression tests for bandit perception and finite pursuit behavior.

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var script := GDScript.new()
	script.source_code = FileAccess.get_file_as_string("res://scripts/bandit.gd")
	if script.source_code.is_empty() or script.reload() != OK:
		_fail("Bandit AI script could not be parsed.")
		return

	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("Main scene could not be loaded.")
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	await physics_frame

	var player := scene.get_node_or_null("Player") as CharacterBody2D
	var bandit := scene.get_node_or_null("Bandit") as CharacterBody2D
	if player == null or bandit == null:
		_fail("Player or Bandit node is missing from the main scene.")
		return
	bandit.set_physics_process(false)

	var patrol_points: Array = bandit.get("patrol_points")
	if patrol_points.size() < 2:
		_fail("The bandit needs at least two patrol points.")
		return
	var first_patrol_point: Vector2 = patrol_points[0]
	var second_patrol_point: Vector2 = patrol_points[1]
	var patrol_enters_player_vision := (
		first_patrol_point.distance_to(player.global_position) <= float(bandit.get("view_distance"))
		or second_patrol_point.distance_to(player.global_position) <= float(bandit.get("view_distance"))
	)
	if not patrol_enters_player_vision:
		_fail("The initial patrol route should bring the bandit within the player's starting-area vision range.")
		return

	bandit.global_position = Vector2(320.0, 135.0)
	player.global_position = Vector2(260.0, 135.0)
	bandit.set("facing_direction", Vector2.LEFT)
	await physics_frame
	if not bool(bandit.call("can_see_player")):
		_fail("Bandit should see a nearby player in its forward field of view.")
		return

	bandit.set("facing_direction", Vector2.RIGHT)
	if bool(bandit.call("can_see_player")):
		_fail("Bandit should not see a player behind its field of view.")
		return

	# The southern wall of the first ruin blocks sight at x=100; the doorway does not.
	bandit.global_position = Vector2(100.0, 130.0)
	player.global_position = Vector2(100.0, 170.0)
	bandit.set("facing_direction", Vector2.DOWN)
	await physics_frame
	if bool(bandit.call("can_see_player")):
		_fail("A solid ruin wall must block line of sight.")
		return

	# An open doorway must preserve visibility through the same wall line.
	bandit.global_position = Vector2(141.0, 130.0)
	player.global_position = Vector2(141.0, 170.0)
	await physics_frame
	if not bool(bandit.call("can_see_player")):
		_fail("The open ruin doorway should not block line of sight.")
		return

	# Seeing the player starts pursuit. Losing sight starts a bounded search.
	bandit.global_position = Vector2(320.0, 135.0)
	player.global_position = Vector2(260.0, 135.0)
	bandit.set("facing_direction", Vector2.LEFT)
	await physics_frame
	bandit.call("_update_ai", 0.12)
	if int(bandit.get("state")) != 1:
		_fail("Seeing the player should first make the bandit SUSPICIOUS.")
		return
	bandit.call("_update_ai", 0.12)
	if int(bandit.get("state")) != 3:
		_fail("Confirmed visibility must transition the bandit from SUSPICIOUS to CHASE.")
		return

	bandit.global_position = Vector2(100.0, 130.0)
	player.global_position = Vector2(100.0, 170.0)
	bandit.set("facing_direction", Vector2.DOWN)
	await physics_frame
	bandit.call("_update_ai", 2.5)
	if int(bandit.get("state")) != 4:
		_fail("Losing sight longer than the grace period must transition to SEARCH.")
		return
	var last_known: Vector2 = bandit.get("last_known_player_position")
	bandit.global_position = last_known
	bandit.call("_update_ai", 5.0)
	if int(bandit.get("state")) != 5:
		_fail("A completed search at the last known position must transition to RETURN.")
		return

	# Noise should create suspicion, then investigation, without omniscient pursuit.
	bandit.global_position = Vector2(320.0, 135.0)
	player.global_position = Vector2(700.0, 135.0)
	await physics_frame
	bandit.call("notify_noise", Vector2(350.0, 135.0), 0.8)
	bandit.call("_set_state", 0)
	bandit.call("_update_ai", 0.12)
	if int(bandit.get("state")) != 1:
		_fail("A nearby noise should make a patrolling bandit suspicious.")
		return
	bandit.call("_update_ai", 0.8)
	if int(bandit.get("state")) != 2:
		_fail("A suspicious bandit should investigate the noise source.")
		return

	# Footsteps can be heard through a wall, but the wall still blocks visual detection.
	bandit.global_position = Vector2(141.0, 50.0)
	player.global_position = Vector2(141.0, 110.0)
	bandit.set("state", 0)
	await physics_frame
	if bool(bandit.call("can_see_player")):
		_fail("A wall must block vision even when the player is close enough to be heard.")
		return
	player.call("_emit_footstep_noise")
	bandit.call("_update_ai", 0.12)
	if int(bandit.get("state")) != 1:
		_fail("Player footstep noise should alert a nearby patrolling bandit.")
		return
	player.global_position = Vector2(143.0, 116.0)
	player.call("_emit_footstep_noise")
	bandit.call("_update_ai", 0.12)
	var heard_position: Vector2 = bandit.get("last_known_player_position")
	if int(bandit.get("state")) != 1 or not heard_position.is_equal_approx(player.global_position):
		_fail("A bandit investigating nearby should update its lead when it hears new footsteps.")
		return

	print("BANDIT_AI_TESTS_PASSED: patrol, field of view, wall occlusion, doorway visibility, suspicion, chase, bounded search, return, noise and repeated footsteps.")
	quit(0)

func _fail(message: String) -> void:
	push_error("BANDIT_AI_TEST_FAILED: " + message)
	quit(1)
