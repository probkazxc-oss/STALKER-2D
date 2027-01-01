extends CharacterBody2D
## Player controller. Move with the left stick and tap enemies to fire.

signal ammo_changed(magazine: int, reserve: int, reload_left: float, reload_duration: float)

const AMMO_ITEM_ID: StringName = &"9mm_ammo"

@export var move_speed := 76.0
@export_range(0.1, 1.5, 0.05) var weapon_cooldown := 0.42
@export_range(1, 60, 1) var magazine_capacity := 12
@export_range(0, 300, 1) var starting_reserve_ammo := 48
@export_range(0.3, 5.0, 0.05) var reload_duration := 1.35
@export_range(0, 300, 1) var maximum_reserve_ammo := 120
@export_range(8.0, 48.0, 1.0) var target_tap_radius := 24.0

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectile.tscn")
const COMBAT_EFFECT_SCRIPT: Script = preload("res://scripts/combat_effect.gd")
const FACING_STEP := PI / 4.0
const FOOTSTEP_INTERVAL := 0.72
const FOOTSTEP_LOUDNESS := 0.35
const SHOT_LOUDNESS := 1.0

var _facing := Vector2.RIGHT
var _aim_direction := Vector2.RIGHT
var _footstep_timer := 0.0
var _weapon_cooldown_remaining := 0.0
var current_ammo := 12
var _reserve_ammo_cache := 0
var reserve_ammo: int:
	get:
		if _inventory != null:
			return int(_inventory.call("get_item_count", AMMO_ITEM_ID))
		return _reserve_ammo_cache
	set(value):
		var desired := clampi(value, 0, maximum_reserve_ammo)
		if _inventory == null:
			_reserve_ammo_cache = desired
			return
		var current := int(_inventory.call("get_item_count", AMMO_ITEM_ID))
		if desired > current:
			_inventory.call("add_item", AMMO_ITEM_ID, desired - current)
		elif desired < current:
			_inventory.call("remove_item", AMMO_ITEM_ID, current - desired)
		_reserve_ammo_cache = int(_inventory.call("get_item_count", AMMO_ITEM_ID))
var _reload_time_remaining := 0.0
var _selected_target: Node2D

@onready var _joystick: Control = get_node_or_null("../HUD/Joystick")
@onready var _reload_button: Control = get_node_or_null("../HUD/ReloadButton")
@onready var _health: Node = get_node_or_null("Health")
@onready var _inventory: Node = get_node_or_null("Inventory")

func _ready() -> void:
	current_ammo = magazine_capacity
	if _inventory != null:
		if int(_inventory.call("get_item_count", AMMO_ITEM_ID)) == 0 and starting_reserve_ammo > 0:
			_inventory.call("add_item", AMMO_ITEM_ID, mini(starting_reserve_ammo, maximum_reserve_ammo))
		_reserve_ammo_cache = int(_inventory.call("get_item_count", AMMO_ITEM_ID))
	else:
		_reserve_ammo_cache = mini(starting_reserve_ammo, maximum_reserve_ammo)
	set_process_unhandled_input(true)
	if _health != null:
		_health.connect("died", Callable(self, "_on_health_depleted"))
	if _reload_button != null and _reload_button.has_signal("reload_requested"):
		_reload_button.connect("reload_requested", Callable(self, "start_reload"))
	_emit_ammo_changed()

func _physics_process(delta: float) -> void:
	_weapon_cooldown_remaining = maxf(0.0, _weapon_cooldown_remaining - delta)
	_update_reload(delta)
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if _joystick != null and _joystick.has_method("get_output"):
		var touch_direction: Vector2 = _joystick.get_output()
		if touch_direction.length() > 0.12:
			direction = touch_direction

	if direction.length_squared() > 0.01:
		var angle: float = roundf(direction.angle() / FACING_STEP) * FACING_STEP
		var next_facing := Vector2.RIGHT.rotated(angle)
		if not next_facing.is_equal_approx(_facing):
			_facing = next_facing
			queue_redraw()
		if _selected_target == null:
			_aim_direction = _facing

	velocity = direction.normalized() * move_speed
	move_and_slide()
	_update_selected_target()
	if direction.length() > 0.12:
		_footstep_timer += delta
		if _footstep_timer >= FOOTSTEP_INTERVAL:
			_footstep_timer = 0.0
			_emit_footstep_noise()
	else:
		_footstep_timer = 0.0

func _update_reload(delta: float) -> void:
	if _reload_time_remaining <= 0.0:
		return
	_reload_time_remaining = maxf(0.0, _reload_time_remaining - delta)
	if _reload_time_remaining == 0.0:
		var loaded := mini(magazine_capacity - current_ammo, reserve_ammo)
		current_ammo += loaded
		reserve_ammo -= loaded
	_emit_ammo_changed()

func start_reload() -> bool:
	if _reload_time_remaining > 0.0 or current_ammo >= magazine_capacity or reserve_ammo <= 0 or not is_physics_processing():
		return false
	_reload_time_remaining = reload_duration
	_emit_ammo_changed()
	return true

func add_reserve_ammo(amount: int) -> int:
	if amount <= 0 or not is_physics_processing():
		return 0
	var accepted := mini(amount, maxi(0, maximum_reserve_ammo - reserve_ammo))
	if accepted <= 0:
		return 0
	if _inventory != null:
		accepted = int(_inventory.call("add_item", AMMO_ITEM_ID, accepted))
	else:
		_reserve_ammo_cache += accepted
	_emit_ammo_changed()
	return accepted

func add_inventory_item(item_id: StringName, amount: int) -> int:
	if amount <= 0 or not is_physics_processing():
		return 0
	if item_id == AMMO_ITEM_ID:
		return add_reserve_ammo(amount)
	if _inventory == null:
		return 0
	return int(_inventory.call("add_item", item_id, amount))

func get_inventory() -> Node:
	return _inventory

func use_item(item_id: StringName) -> bool:
	if _inventory == null or _health == null or not is_physics_processing():
		return false
	var definition := _inventory.call("get_item_definition", item_id) as ItemDefinition
	if definition == null or definition.health_restore <= 0 or not bool(_health.call("is_alive")):
		return false
	if int(_health.get("current_health")) >= int(_health.get("maximum_health")):
		return false
	if not bool(_inventory.call("has_item", item_id, 1)):
		return false
	if not heal(definition.health_restore):
		return false
	if int(_inventory.call("remove_item", item_id, 1)) != 1:
		push_error("Player healed but could not consume the matching inventory item.")
		return false
	return true

func get_weapon_direction() -> Vector2:
	return _aim_direction.normalized() if _aim_direction.length_squared() > 0.001 else _facing

func _emit_ammo_changed() -> void:
	ammo_changed.emit(current_ammo, reserve_ammo, _reload_time_remaining, reload_duration)

func _emit_footstep_noise() -> void:
	_emit_noise(FOOTSTEP_LOUDNESS)

func _emit_noise(loudness: float) -> void:
	for bandit in get_tree().get_nodes_in_group("bandits"):
		if is_instance_valid(bandit) and bandit.has_method("notify_noise"):
			bandit.call("notify_noise", global_position, loudness)

func _spawn_effect(kind: String, at_position: Vector2, facing: Vector2) -> void:
	var effect := Node2D.new()
	effect.set_script(COMBAT_EFFECT_SCRIPT)
	get_parent().add_child(effect)
	effect.global_position = at_position
	effect.call("configure", kind, facing)

func _unhandled_input(event: InputEvent) -> void:
	var screen_position := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		screen_position = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		screen_position = event.position
	else:
		return

	var world_position := get_viewport().get_canvas_transform().affine_inverse() * screen_position
	if _select_and_fire_at(world_position):
		get_viewport().set_input_as_handled()

func _select_and_fire_at(world_position: Vector2) -> bool:
	var target := _find_bandit_at(world_position)
	if target == null:
		_clear_selected_target()
		return false

	_set_selected_target(target)
	fire_at_target(target)
	return true

func _find_bandit_at(world_position: Vector2) -> Node2D:
	var closest_target: Node2D
	var closest_distance_squared := target_tap_radius * target_tap_radius
	for candidate in get_tree().get_nodes_in_group("bandits"):
		var enemy := candidate as Node2D
		if enemy == null or not enemy.has_method("is_targetable") or not bool(enemy.call("is_targetable")):
			continue
		var distance_squared := enemy.global_position.distance_squared_to(world_position)
		if distance_squared <= closest_distance_squared:
			closest_distance_squared = distance_squared
			closest_target = enemy
	return closest_target

func _set_selected_target(target: Node2D) -> void:
	if is_instance_valid(_selected_target) and _selected_target == target:
		return
	_clear_selected_target()
	_selected_target = target
	if _selected_target.has_method("set_targeted"):
		_selected_target.call("set_targeted", true)

func _clear_selected_target() -> void:
	if is_instance_valid(_selected_target) and _selected_target.has_method("set_targeted"):
		_selected_target.call("set_targeted", false)
	_selected_target = null
	_aim_direction = _facing
	queue_redraw()

func _update_selected_target() -> void:
	if _selected_target == null:
		return
	if not is_instance_valid(_selected_target):
		_clear_selected_target()
		return
	if not _selected_target.has_method("is_targetable") or not bool(_selected_target.call("is_targetable")):
		_clear_selected_target()

func fire_at_target(target: Node2D) -> bool:
	if not is_instance_valid(target) or not target.has_method("is_targetable") or not bool(target.call("is_targetable")):
		return false
	var shot_direction := target.global_position - global_position
	if shot_direction.length_squared() <= 0.001:
		return false
	return _fire_in_direction(shot_direction.normalized())

func fire_weapon() -> bool:
	return _fire_in_direction(get_weapon_direction())

func _fire_in_direction(shot_direction: Vector2) -> bool:
	if not is_physics_processing() or _weapon_cooldown_remaining > 0.0 or _reload_time_remaining > 0.0:
		return false
	if current_ammo <= 0:
		start_reload()
		return false
	if shot_direction.length_squared() <= 0.001:
		return false

	_aim_direction = shot_direction.normalized()
	queue_redraw()
	var projectile := PROJECTILE_SCENE.instantiate() as Area2D
	if projectile == null:
		push_error("Player weapon could not instantiate projectile scene.")
		return false
	get_parent().add_child(projectile)
	var muzzle_position := global_position + _aim_direction * 14.0
	projectile.global_position = muzzle_position
	projectile.call("launch", _aim_direction)
	_spawn_effect("muzzle", muzzle_position, _aim_direction)
	current_ammo -= 1
	_emit_ammo_changed()
	_weapon_cooldown_remaining = weapon_cooldown
	_emit_noise(SHOT_LOUDNESS)
	return true

func apply_damage(amount: int) -> bool:
	return false if _health == null else bool(_health.call("take_damage", amount))

func heal(amount: int) -> bool:
	return false if _health == null else bool(_health.call("heal", amount))

func respawn(spawn_position: Vector2) -> void:
	_clear_selected_target()
	global_position = spawn_position
	velocity = Vector2.ZERO
	if _health != null:
		_health.call("reset")
	set_physics_process(true)

func _on_health_depleted() -> void:
	_clear_selected_target()
	velocity = Vector2.ZERO
	set_physics_process(false)

func _draw() -> void:
	draw_rect(Rect2(-7, -1, 15, 9), Color(0.035, 0.045, 0.04, 0.55))
	draw_rect(Rect2(-7, -6, 5, 10), Color(0.18, 0.20, 0.15, 1))
	draw_rect(Rect2(-6, -5, 3, 7), Color(0.38, 0.31, 0.19, 1))
	draw_rect(Rect2(-3, -5, 2, 9), Color(0.10, 0.12, 0.10, 1))
	draw_rect(Rect2(-4, 3, 3, 4), Color(0.13, 0.15, 0.13, 1))
	draw_rect(Rect2(1, 3, 3, 4), Color(0.13, 0.15, 0.13, 1))
	draw_rect(Rect2(-4, 6, 4, 2), Color(0.07, 0.075, 0.07, 1))
	draw_rect(Rect2(1, 6, 4, 2), Color(0.07, 0.075, 0.07, 1))
	draw_rect(Rect2(-5, -4, 10, 9), Color(0.19, 0.23, 0.18, 1))
	draw_rect(Rect2(-3, -3, 6, 7), Color(0.37, 0.34, 0.24, 1))
	draw_rect(Rect2(-4, 0, 8, 2), Color(0.10, 0.12, 0.10, 1))
	draw_rect(Rect2(-4, -2, 2, 3), Color(0.49, 0.39, 0.24, 1))
	draw_rect(Rect2(2, -2, 2, 3), Color(0.49, 0.39, 0.24, 1))
	draw_rect(Rect2(-5, -11, 10, 9), Color(0.16, 0.19, 0.15, 1))
	draw_rect(Rect2(-4, -10, 8, 7), Color(0.43, 0.35, 0.25, 1))
	draw_rect(Rect2(-4, -7, 8, 3), Color(0.16, 0.19, 0.17, 1))
	draw_rect(Rect2(-3, -7, 2, 2), Color(0.09, 0.12, 0.12, 1))
	draw_rect(Rect2(1, -7, 2, 2), Color(0.09, 0.12, 0.12, 1))
	var weapon_offset := get_weapon_direction() * 6.0
	draw_rect(Rect2(weapon_offset.x - 1.0, weapon_offset.y - 1.0, 8, 2), Color(0.055, 0.06, 0.055, 1))
	draw_rect(Rect2(weapon_offset.x + 4.0, weapon_offset.y - 1.0, 2, 2), Color(0.31, 0.29, 0.23, 1))
