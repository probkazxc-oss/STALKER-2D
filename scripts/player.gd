extends CharacterBody2D
## Player controller. Keyboard is for editor testing; joystick is used on touch screens.

@export var move_speed := 76.0

var _facing := Vector2.RIGHT
@onready var _joystick: Control = get_node_or_null("../HUD/Joystick")

func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if _joystick != null and _joystick.has_method("get_output"):
		var touch_direction: Vector2 = _joystick.get_output()
		if touch_direction.length() > 0.12:
			direction = touch_direction

	if direction.length_squared() > 0.01:
		_facing = direction.normalized()

	velocity = direction.normalized() * move_speed
	move_and_slide()
	queue_redraw()

func _draw() -> void:
	# Shadow.
	draw_rect(Rect2(-6, -2, 13, 9), Color(0.035, 0.045, 0.04, 0.55))
	# Backpack.
	draw_rect(Rect2(-6, -5, 4, 9), Color(0.24, 0.20, 0.13, 1))
	draw_rect(Rect2(-5, -4, 2, 6), Color(0.36, 0.30, 0.18, 1))
	# Legs and boots.
	draw_rect(Rect2(-4, 3, 3, 4), Color(0.13, 0.15, 0.13, 1))
	draw_rect(Rect2(1, 3, 3, 4), Color(0.13, 0.15, 0.13, 1))
	draw_rect(Rect2(-4, 6, 4, 2), Color(0.07, 0.075, 0.07, 1))
	draw_rect(Rect2(1, 6, 4, 2), Color(0.07, 0.075, 0.07, 1))
	# Body armor.
	draw_rect(Rect2(-5, -4, 10, 9), Color(0.25, 0.29, 0.22, 1))
	draw_rect(Rect2(-3, -3, 6, 7), Color(0.37, 0.34, 0.24, 1))
	draw_rect(Rect2(-4, 0, 8, 2), Color(0.12, 0.14, 0.12, 1))
	# Head and hood.
	draw_rect(Rect2(-4, -10, 8, 7), Color(0.43, 0.35, 0.25, 1))
	draw_rect(Rect2(-5, -10, 10, 3), Color(0.18, 0.21, 0.17, 1))
	draw_rect(Rect2(-3, -8, 6, 2), Color(0.09, 0.11, 0.10, 1))
	# Weapon silhouette, kept deliberately small for this movement prototype.
	var weapon_offset := _facing * 6.0
	draw_rect(Rect2(weapon_offset.x - 1.0, weapon_offset.y - 1.0, 8, 2), Color(0.075, 0.08, 0.07, 1))
