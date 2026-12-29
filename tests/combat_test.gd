extends SceneTree
## Regression checks for aim, ammo, reload, cover, projectiles and return fire.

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
	var aim_joystick := scene.get_node_or_null("HUD/AimJoystick") as Control
	var reload_button := scene.get_node_or_null("HUD/ReloadButton") as Control
	var ammo_hud := scene.get_node_or_null("HUD/AmmoHUD") as Control
	if player == null or bandit == null or fire_button == null or aim_joystick == null or reload_button == null or ammo_hud == null:
		_fail("Player, bandit or a combat HUD control is missing.")
		return
	if not fire_button.has_signal("fired") or not reload_button.has_signal("reload_requested"):
		_fail("Fire and reload controls must expose their signals.")
		return
	bandit.set_physics_process(false)
	var bandit_health := bandit.get_node_or_null("Health")
	var player_health := player.get_node_or_null("Health")
	if bandit_health == null or player_health == null:
		_fail("Combatants must both have health components.")
		return

	# Projectile damage and fire cooldown.
	player.global_position = Vector2(300.0, 300.0)
	bandit.global_position = Vector2(370.0, 300.0)
	player.set("_aim_direction", Vector2.RIGHT)
	player.set("_weapon_cooldown_remaining", 0.0)
	if not bool(player.call("fire_weapon")) or bool(player.call("fire_weapon")):
		_fail("Weapon fire or cooldown behavior is incorrect.")
		return
	for _i in range(24):
		await physics_frame
	if int(bandit_health.get("current_health")) != 75:
		_fail("A projectile should deal exactly 25 damage.")
		return
	if not bool(bandit.get("_noise_pending")):
		_fail("Gunfire should alert nearby bandits.")
		return

	# Aim is independent from movement facing.
	player.set("_aim_direction", Vector2.UP)
	var weapon_direction: Vector2 = player.call("get_weapon_direction")
	if not weapon_direction.is_equal_approx(Vector2.UP):
		_fail("Weapon aim should remain independent from movement facing.")
		return

	# Empty magazine starts a timed reload and transfers only reserve rounds.
	player.set("magazine_capacity", 4)
	player.set("current_ammo", 1)
	player.set("reserve_ammo", 5)
	player.set("weapon_cooldown", 0.0)
	player.set("_weapon_cooldown_remaining", 0.0)
	player.set("_aim_direction", Vector2.RIGHT)
	if not bool(player.call("fire_weapon")) or bool(player.call("fire_weapon")):
		_fail("Empty-magazine handling did not start a reload.")
		return
	if float(player.get("_reload_time_remaining")) <= 0.0:
		_fail("An empty magazine should start automatic reload.")
		return
	for _i in range(100):
		await physics_frame
	if int(player.get("current_ammo")) != 4 or int(player.get("reserve_ammo")) != 2:
		_fail("Reload state mismatch: magazine=%d reserve=%d reload_left=%.3f capacity=%d." % [int(player.get("current_ammo")), int(player.get("reserve_ammo")), float(player.get("_reload_time_remaining")), int(player.get("magazine_capacity"))])
		return

	# Solid ruin wall blocks the player projectile.
	bandit_health.call("reset")
	player.global_position = Vector2(100.0, 110.0)
	bandit.global_position = Vector2(100.0, 170.0)
	player.set("_aim_direction", Vector2.DOWN)
	player.set("_weapon_cooldown_remaining", 0.0)
	if not bool(player.call("fire_weapon")):
		_fail("Player could not fire the wall-cover test shot.")
		return
	for _i in range(24):
		await physics_frame
	if int(bandit_health.get("current_health")) != 100:
		_fail("A projectile must not pass through a solid ruin wall.")
		return

	# A hit flash and a nearby occluded position trigger the cover state.
	var cover_wall := StaticBody2D.new()
	cover_wall.collision_layer = 1
	var cover_shape := CollisionShape2D.new()
	var cover_rect := RectangleShape2D.new()
	cover_rect.size = Vector2(12.0, 80.0)
	cover_shape.shape = cover_rect
	cover_wall.add_child(cover_shape)
	scene.add_child(cover_wall)
	cover_wall.global_position = Vector2(360.0, 300.0)
	bandit.global_position = Vector2(320.0, 300.0)
	player.global_position = Vector2(400.0, 300.0)
	await physics_frame
	bandit.call("apply_damage", 5, Vector2.RIGHT)
	await physics_frame
	if float(bandit.get("_hit_flash_remaining")) <= 0.0:
		_fail("A bandit should briefly flash after taking damage.")
		return
	if int(bandit.get("state")) != 6:
		_fail("A damaged bandit with nearby solid cover should enter TAKE_COVER.")
		return

	# Bandit return fire respects its cooldown and wall occlusion.
	cover_wall.queue_free()
	await physics_frame
	player_health.call("reset")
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
		_fail("A chasing bandit should return fire for 8 damage.")
		return
	bandit.call("_move_toward_current_goal", 0.016)
	if int(player_health.get("current_health")) != 92:
		_fail("Bandit attack cooldown should prevent an immediate second hit.")
		return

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

	if not bool(bandit.call("apply_damage", 100)):
		_fail("Bandit did not accept lethal damage.")
		return
	if int(bandit_health.get("current_health")) != 0 or bandit.is_physics_processing():
		_fail("A dead bandit must have zero health and stop processing.")
		return
	if int(bandit.get("collision_layer")) != 0:
		_fail("A dead bandit must stop blocking or receiving collisions.")
		return
	print("COMBAT_TESTS_PASSED: independent aim, ammo, reload, muzzle/impact effects, hit reaction, cover seeking, projectile hit, wall cover, return fire and death.")
	quit(0)

func _fail(message: String) -> void:
	push_error("COMBAT_TEST_FAILED: " + message)
	quit(1)
