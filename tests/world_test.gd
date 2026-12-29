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
	var joystick := scene.get_node_or_null("HUD/Joystick") as Control
	if world == null or player == null or joystick == null:
		_fail("World, Player or Joystick node is missing.")
		return

	# A scene can instantiate even if one of its attached GDScript files failed to parse.
	# Check the controllers explicitly so parser errors cannot produce a false green test.
	if world.get_script() == null or not world.has_method("_draw"):
		_fail("World controller script did not load.")
		return
	if player.get_script() == null or not player.has_method("_physics_process"):
		_fail("Player controller script did not load.")
		return
	if joystick.get_script() == null or not joystick.has_method("get_output"):
		_fail("Touch joystick script did not load.")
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

	print("WORLD_TESTS_PASSED: scripts, boundaries, ruin walls, doorway, debris and camera limits.")
	quit(0)

func _fail(message: String) -> void:
	push_error("WORLD_TEST_FAILED: " + message)
	quit(1)
