extends SceneTree
## Headless regression checks for the first location's collision and camera setup.

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	if packed_scene == null:
		_fail("Main scene could not be loaded.")
		return

	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await physics_frame

	var world := scene.get_node_or_null("World") as Node2D
	var player := scene.get_node_or_null("Player") as CharacterBody2D
	if world == null or player == null:
		_fail("World or Player node is missing.")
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

	# The outer map edge must stop the player.
	player.global_position = Vector2(16.0, 135.0)
	await physics_frame
	if not player.test_move(player.global_transform, Vector2(-24.0, 0.0)):
		_fail("Player can move through the western map boundary.")
		return

	# The northern ruin wall must block movement.
	player.global_position = Vector2(141.0, 60.0)
	await physics_frame
	if not player.test_move(player.global_transform, Vector2(0.0, 30.0)):
		_fail("Player can move through a ruin wall.")
		return

	# The southern doorway must remain wide enough to enter.
	player.global_position = Vector2(141.0, 145.0)
	await physics_frame
	if player.test_move(player.global_transform, Vector2(0.0, 20.0)):
		_fail("The ruin doorway is blocked by collision.")
		return

	print("WORLD_TESTS_PASSED: boundaries, ruin walls, doorway, debris and camera limits.")
	quit(0)

func _fail(message: String) -> void:
	push_error("WORLD_TEST_FAILED: " + message)
	quit(1)
