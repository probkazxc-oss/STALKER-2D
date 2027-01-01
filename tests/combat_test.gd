extends SceneTree
## Regression checks for tap targeting, physical projectiles, ammo, cover and loot.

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
	var field_medkit := scene.get_node_or_null("FieldMedkit")
	if field_medkit == null:
		_fail("The main scene should include the test medkit pickup.")
		return
	field_medkit.queue_free()
	await physics_frame

	var player := scene.get_node_or_null("Player") as CharacterBody2D
	var bandit := scene.get_node_or_null("Bandit") as CharacterBody2D
	var reload_button := scene.get_node_or_null("HUD/ReloadButton") as Control
	var ammo_hud := scene.get_node_or_null("HUD/AmmoHUD") as Control
	if player == null or bandit == null or reload_button == null or ammo_hud == null:
		_fail("Player, bandit, reload control or ammo HUD is missing.")
		return
	if scene.get_node_or_null("HUD/AimJoystick") != null or scene.get_node_or_null("HUD/FireButton") != null:
		_fail("Legacy aim and fire controls must not exist.")
		return
	if not reload_button.has_signal("reload_requested"):
		_fail("Reload control must expose its signal.")
		return
	bandit.set_physics_process(false)
	var bandit_health := bandit.get_node_or_null("Health")
	var player_health := player.get_node_or_null("Health")
	if bandit_health == null or player_health == null:
		_fail("Combatants must both have health components.")
		return

	# Tapping a bandit selects it, aims at it and fires one physical projectile.
	player.global_position = Vector2(300.0, 300.0)
	bandit.global_position = Vector2(370.0, 300.0)
	player.set("_weapon_cooldown_remaining", 0.0)
	var starting_ammo := int(player.get("current_ammo"))
	if not bool(player.call("_select_and_fire_at", bandit.global_position)):
		_fail("A tap on a live bandit should select the target.")
		return
	if int(player.get("current_ammo")) != starting_ammo - 1:
		_fail("Selecting an enemy should fire exactly one round.")
		return
	if not bool(bandit.get("_is_targeted")):
		_fail("The selected bandit should display its target marker.")
		return
	var weapon_direction: Vector2 = player.call("get_weapon_direction")
	if not weapon_direction.is_equal_approx(Vector2.RIGHT):
		_fail("Tap targeting should point the weapon toward the selected enemy.")
		return
	if not bool(player.call("_select_and_fire_at", bandit.global_position)):
		_fail("A repeated tap should keep the target selected.")
		return
	if int(player.get("current_ammo")) != starting_ammo - 1:
		_fail("Weapon cooldown should prevent a second immediate shot.")
		return

	for _i in range(24):
		await physics_frame
	if int(bandit_health.get("current_health")) != 75:
		_fail("A tap-fired projectile should deal exactly 25 damage.")
		return
	if not bool(bandit.get("_noise_pending")):
		_fail("Gunfire should alert nearby bandits.")
		return

	# Tapping empty ground clears the target without firing.
	if bool(player.call("_select_and_fire_at", Vector2(700.0, 450.0))):
		_fail("Empty ground must not count as an enemy target.")
		return
	if player.get("_selected_target") != null or bool(bandit.get("_is_targeted")):
		_fail("Tapping empty ground should clear the target marker.")
		return

	# An empty magazine starts a timed reload and transfers only available reserve rounds.
	player.set("magazine_capacity", 4)
	player.set("current_ammo", 1)
	player.set("reserve_ammo", 5)
	player.set("weapon_cooldown", 0.0)
	player.set("_weapon_cooldown_remaining", 0.0)
	if not bool(player.call("_select_and_fire_at", bandit.global_position)):
		_fail("The bandit should remain targetable for the reload test.")
		return
	if not bool(player.call("_select_and_fire_at", bandit.global_position)):
		_fail("The selected target should remain locked while reloading.")
		return
	if float(player.get("_reload_time_remaining")) <= 0.0:
		_fail("An empty magazine should start automatic reload.")
		return
	for _i in range(100):
		await physics_frame
	if int(player.get("current_ammo")) != 4 or int(player.get("reserve_ammo")) != 1:
		_fail("Reload transfer should fill the magazine and consume only available reserve rounds.")
		return

	# A targeted projectile still collides with a solid ruin wall.
	bandit_health.call("reset")
	player.global_position = Vector2(100.0, 110.0)
	bandit.global_position = Vector2(100.0, 170.0)
	player.set("_weapon_cooldown_remaining", 0.0)
	if not bool(player.call("_select_and_fire_at", bandit.global_position)):
		_fail("The bandit should be targetable for the wall-cover test.")
		return
	for _i in range(24):
		await physics_frame
	if int(bandit_health.get("current_health")) != 100:
		_fail("A projectile must not pass through a solid ruin wall.")
		return

	# A hit flash and a nearby occluded position trigger the bandit cover state.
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

	# Defeated bandits drop ammunition that is collected by walking over it.
	player.global_position = Vector2(560.0, 410.0)
	bandit.global_position = Vector2(610.0, 410.0)
	player.set("reserve_ammo", 60)
	if not bool(bandit.call("apply_damage", 100, Vector2.RIGHT)):
		_fail("Bandit did not accept lethal damage.")
		return
	await physics_frame
	if get_nodes_in_group("item_pickups").size() != 1:
		_fail("A defeated bandit should create exactly one item pickup.")
		return
	player.global_position = Vector2(610.0, 410.0)
	for _i in range(3):
		await physics_frame
	if int(player.get("reserve_ammo")) != 72:
		_fail("Walking over a bandit ammo item drop should add 12 reserve rounds.")
		return
	if get_nodes_in_group("item_pickups").size() != 0:
		_fail("A fully collected item pickup should be removed.")
		return

	print("COMBAT_TESTS_PASSED: tap targeting, target marker, single-shot cooldown, reload, wall collision, cover seeking, enemy return fire, death and ammo loot.")
	quit(0)

func _fail(message: String) -> void:
	push_error("COMBAT_TEST_FAILED: " + message)
	quit(1)
