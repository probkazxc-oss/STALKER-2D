extends CharacterBody2D
## Player controller. Movement and aiming are independent touch inputs.

signal ammo_changed(magazine: int, reserve: int, reload_left: float, reload_duration: float)

@export var move_speed := 76.0
@export_range(0.1, 1.5, 0.05) var weapon_cooldown := 0.42
@export_range(1, 60, 1) var magazine_capacity := 12
@export_range(0, 300, 1) var starting_reserve_ammo := 48
@export_range(0.3, 5.0, 0.05) var reload_duration := 1.35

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
var reserve_ammo := 48
var _reload_time_remaining := 0.0

@onready var _joystick: Control = get_node_or_null("../HUD/Joystick")
@onready var _aim_joystick: Control = get_node_or_null("../HUD/AimJoystick")
@onready var _fire_button: Control = get_node_or_null("../HUD/FireButton")
@onready var _reload_button: Control = get_node_or_null("../HUD/ReloadButton")
@onready var _health: Node = get_node_or_null("Health")

func _ready() -> void:
	current_ammo = magazine_capacity
	reserve_ammo = starting_reserve_ammo
	if _health != null:
		_health.connect("died", Callable(self, "_on_health_depleted"))
	if _fire_button != null and _fire_button.has_signal("fired"):
		_fire_button.connect("fired", Callable(self, "fire_weapon"))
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
		if _aim_joystick == null or not _aim_joystick.has_method("get_output") or _aim_joystick.get_output().length() <= 0.12:
			_aim_direction = _facing

	if _aim_joystick != null and _aim_joystick.has_method("get_output"):
		var aim_input: Vector2 = _aim_joystick.get_output()
		if aim_input.length() > 0.12:
			_aim_direction = aim_input.normalized()

	velocity = direction.normalized() * move_speed
	move_and_slide()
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

func fire_weapon() -> bool:
	if not is_physics_processing() or _weapon_cooldown_remaining > 0.0 or _reload_time_remaining > 0.0:
		return false
	if current_ammo <= 0:
		start_reload()
		return false
	var shot_direction := get_weapon_direction()
	var projectile := PROJECTILE_SCENE.instantiate() as Area2D
	if projectile == null:
		push_error("Player weapon could not instantiate projectile scene.")
		return false
	get_parent().add_child(projectile)
	var muzzle_position := global_position + shot_direction * 14.0
	projectile.global_position = muzzle_position
	projectile.call("launch", shot_direction)
	_spawn_effect("muzzle", muzzle_position, shot_direction)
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
	global_position = spawn_position
	velocity = Vector2.ZERO
	if _health != null:
		_health.call("reset")
	set_physics_process(true)

func _on_health_depleted() -> void:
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
