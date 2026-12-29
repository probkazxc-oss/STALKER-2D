extends SceneTree
## Combat regression checks: player projectiles, cover, bandit return fire and death.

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

	var player := scene.get_node_or_null("Player") as CharacterBody2D
	var bandit := scene.get_node_or_null("Bandit") as CharacterBody2D
	var fire_button := scene.get_node_or_null("HUD/FireButton") as Control
	if player == null or bandit == null or fire_button == null:
		_fail("Player, bandit or mobile fire button is missing.")
		return
	if not fire_button.has_signal("fired"):
		_fail("Mobile fire button must expose a fired signal.")
		return
	bandit.set_physics_process(false)

	var bandit_health := bandit.get_node_or_null("Health")
	var player_health := player.get_node_or_null("Health")
	if bandit_health == null or player_health == null:
		_fail("Combatants must both have health components.")
		return

	# A player projectile damages a bandit in a clear lane.
	player.global_position = Vector2(300.0, 300.0)
	bandit.global_position = Vector2(370.0, 300.0)
	player.set("_facing", Vector2.RIGHT)
	player.set("_weapon_cooldown_remaining", 0.0)
	if not bool(player.call("fire_weapon")):
		_fail("Player weapon did not fire.")
		return
	if bool(player.call("fire_weapon")):
		_fail("Player weapon cooldown must prevent an immediate second shot.")
		return
	for _i in range(24):
		await physics_frame
	if int(bandit_health.get("current_health")) != 75:
		_fail("A projectile should deal exactly 25 damage to a bandit.")
		return
	if not bool(bandit.get("_noise_pending")):
		_fail("Gunfire should alert nearby bandits through the noise system.")
		return

	# A solid ruin wall blocks the projectile.
	bandit_health.call("reset")
	player.global_position = Vector2(100.0, 110.0)
	bandit.global_position = Vector2(100.0, 170.0)
	player.set("_facing", Vector2.DOWN)
	player.set("_weapon_cooldown_remaining", 0.0)
	if not bool(player.call("fire_weapon")):
		_fail("Player could not fire the cover test shot.")
		return
	for _i in range(24):
		await physics_frame
	if int(bandit_health.get("current_health")) != 100:
		_fail("A projectile must not pass through a solid ruin wall.")
		return

	# Bandit return fire damages the player, but cooldown prevents rapid repeated hits.
	bandit.global_position = Vector2(320.0, 300.0)
	player.global_position = Vector2(400.0, 300.0)
	bandit.set("facing_direction", Vector2.RIGHT)
	bandit.set("_noise_pending", false)
	bandit.call("_set_state", 0)
	await physics_frame
	bandit.call("_update_ai", 0.12)
	if int(bandit.get("state")) != 1:
		_fail("Bandit should become suspicious when it sees the player.")
		return
	bandit.call("_update_ai", 0.12)
	if int(bandit.get("state")) != 3:
		_fail("Bandit should enter CHASE after confirming the player.")
		return
	bandit.set("_attack_cooldown_remaining", 0.0)
	bandit.call("_move_toward_current_goal", 0.016)
	if int(player_health.get("current_health")) != 92:
		_fail("A chasing bandit in clear range should return fire for 8 damage.")
		return
	bandit.call("_move_toward_current_goal", 0.016)
	if int(player_health.get("current_health")) != 92:
		_fail("Bandit attack cooldown should prevent an immediate second hit.")
		return

	# A wall blocks bandit return fire as well.
	player_health.call("reset")
	bandit.global_position = Vector2(100.0, 110.0)
	player.global_position = Vector2(100.0, 170.0)
	bandit.set("facing_direction", Vector2.DOWN)
	bandit.set("_attack_cooldown_remaining", 0.0)
	await physics_frame
	bandit.call("_try_attack_player")
	if int(player_health.get("current_health")) != 100:
		_fail("Bandit bullets must not damage the player through a solid wall.")
		return

	# Lethal damage disables the enemy body and its collision immediately.
	if not bool(bandit.call("apply_damage", 100)):
		_fail("Bandit did not accept lethal damage.")
		return
	if int(bandit_health.get("current_health")) != 0 or bandit.is_physics_processing():
		_fail("A dead bandit must have zero health and stop processing.")
		return
	if int(bandit.get("collision_layer")) != 0:
		_fail("A dead bandit must stop blocking or receiving collisions.")
		return

	print("COMBAT_TESTS_PASSED: mobile fire control, projectile hit, wall cover, gunfire noise, bandit return fire, cooldown and death.")
	quit(0)

func _fail(message: String) -> void:
	push_error("COMBAT_TEST_FAILED: " + message)
	quit(1)
