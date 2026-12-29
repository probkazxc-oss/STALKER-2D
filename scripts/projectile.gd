extends Area2D
## Physical bullet with collision-safe impact feedback.

const COMBAT_EFFECT_SCRIPT: Script = preload("res://scripts/combat_effect.gd")

@export var speed := 360.0
@export var damage := 25
@export var lifetime := 1.25

var direction := Vector2.RIGHT
var _remaining_lifetime := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 3
	monitoring = true
	_remaining_lifetime = lifetime
	body_entered.connect(_on_body_entered)
	queue_redraw()

func launch(fire_direction: Vector2) -> void:
	if fire_direction.length_squared() > 0.001:
		direction = fire_direction.normalized()
	rotation = direction.angle()

func _physics_process(delta: float) -> void:
	_remaining_lifetime -= delta
	if _remaining_lifetime <= 0.0:
		queue_free()
		return
	global_position += direction * speed * delta

func _on_body_entered(body: Node2D) -> void:
	var effect := Node2D.new()
	effect.set_script(COMBAT_EFFECT_SCRIPT)
	get_parent().add_child(effect)
	effect.global_position = global_position
	effect.call("configure", "impact", direction)
	if body.is_in_group("bandits") and body.has_method("apply_damage"):
		body.call("apply_damage", damage, direction)
	queue_free()

func _draw() -> void:
	draw_line(Vector2(-4.0, 0.0), Vector2(4.0, 0.0), Color(1.0, 0.78, 0.37, 1.0), 2.0)
	draw_rect(Rect2(-1.0, -1.0, 3.0, 2.0), Color(1.0, 0.94, 0.68, 1.0))
