extends CharacterBody2D
## Player controller. Keyboard is for editor testing; joystick is used on touch screens.

@export var move_speed := 76.0
@export_range(0.1, 1.5, 0.05) var weapon_cooldown := 0.42

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectile.tscn")
const FACING_STEP := PI / 4.0
var _facing := Vector2.RIGHT
var _footstep_timer := 0.0
const FOOTSTEP_INTERVAL := 0.72
const FOOTSTEP_LOUDNESS := 0.35
const SHOT_LOUDNESS := 1.0
var _weapon_cooldown_remaining := 0.0
@onready var _joystick: Control = get_node_or_null("../HUD/Joystick")
@onready var _fire_button: Control = get_node_or_null("../HUD/FireButton")
@onready var _health: Node = get_node_or_null("Health")

func _ready() -> void:
	if _health != null:
		_health.connect("died", Callable(self, "_on_health_depleted"))
	if _fire_button != null and _fire_button.has_signal("fired"):
		_fire_button.connect("fired", Callable(self, "fire_weapon"))

func _physics_process(delta: float) -> void:
	_weapon_cooldown_remaining = maxf(0.0, _weapon_cooldown_remaining - delta)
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

	velocity = direction.normalized() * move_speed
	move_and_slide()

	if direction.length() > 0.12:
		_footstep_timer += delta
		if _footstep_timer >= FOOTSTEP_INTERVAL:
			_footstep_timer = 0.0
			_emit_footstep_noise()
	else:
		_footstep_timer = 0.0

func _emit_footstep_noise() -> void:
	_emit_noise(FOOTSTEP_LOUDNESS)

func _emit_noise(loudness: float) -> void:
	for bandit in get_tree().get_nodes_in_group("bandits"):
		if is_instance_valid(bandit) and bandit.has_method("notify_noise"):
			bandit.call("notify_noise", global_position, loudness)

func fire_weapon() -> bool:
	if not is_physics_processing() or _weapon_cooldown_remaining > 0.0:
		return false
	var projectile := PROJECTILE_SCENE.instantiate() as Area2D
	if projectile == null:
		push_error("Player weapon could not instantiate projectile scene.")
		return false
	get_parent().add_child(projectile)
	projectile.global_position = global_position + _facing * 14.0
	projectile.call("launch", _facing)
	_weapon_cooldown_remaining = weapon_cooldown
	_emit_noise(SHOT_LOUDNESS)
	return true

func apply_damage(amount: int) -> bool:
	if _health == null:
		return false
	return bool(_health.call("take_damage", amount))

func heal(amount: int) -> bool:
	if _health == null:
		return false
	return bool(_health.call("heal", amount))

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
	# Ground shadow.
	draw_rect(Rect2(-7, -1, 15, 9), Color(0.035, 0.045, 0.04, 0.55))
	# Backpack and straps.
	draw_rect(Rect2(-7, -6, 5, 10), Color(0.18, 0.20, 0.15, 1))
	draw_rect(Rect2(-6, -5, 3, 7), Color(0.38, 0.31, 0.19, 1))
	draw_rect(Rect2(-3, -5, 2, 9), Color(0.10, 0.12, 0.10, 1))
	# Legs and boots.
	draw_rect(Rect2(-4, 3, 3, 4), Color(0.13, 0.15, 0.13, 1))
	draw_rect(Rect2(1, 3, 3, 4), Color(0.13, 0.15, 0.13, 1))
	draw_rect(Rect2(-4, 6, 4, 2), Color(0.07, 0.075, 0.07, 1))
	draw_rect(Rect2(1, 6, 4, 2), Color(0.07, 0.075, 0.07, 1))
	# Jacket, tactical vest and pouches.
	draw_rect(Rect2(-5, -4, 10, 9), Color(0.19, 0.23, 0.18, 1))
	draw_rect(Rect2(-3, -3, 6, 7), Color(0.37, 0.34, 0.24, 1))
	draw_rect(Rect2(-4, 0, 8, 2), Color(0.10, 0.12, 0.10, 1))
	draw_rect(Rect2(-4, -2, 2, 3), Color(0.49, 0.39, 0.24, 1))
	draw_rect(Rect2(2, -2, 2, 3), Color(0.49, 0.39, 0.24, 1))
	# Hood, head and respirator silhouette.
	draw_rect(Rect2(-5, -11, 10, 9), Color(0.16, 0.19, 0.15, 1))
	draw_rect(Rect2(-4, -10, 8, 7), Color(0.43, 0.35, 0.25, 1))
	draw_rect(Rect2(-4, -7, 8, 3), Color(0.16, 0.19, 0.17, 1))
	draw_rect(Rect2(-3, -7, 2, 2), Color(0.09, 0.12, 0.12, 1))
	draw_rect(Rect2(1, -7, 2, 2), Color(0.09, 0.12, 0.12, 1))
	# Weapon silhouette follows one of eight directions.
	var weapon_offset := _facing * 6.0
	draw_rect(Rect2(weapon_offset.x - 1.0, weapon_offset.y - 1.0, 8, 2), Color(0.055, 0.06, 0.055, 1))
	draw_rect(Rect2(weapon_offset.x + 4.0, weapon_offset.y - 1.0, 2, 2), Color(0.31, 0.29, 0.23, 1))
