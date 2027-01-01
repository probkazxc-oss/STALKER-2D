extends Area2D
## Small ammunition bundle dropped by defeated bandits.

@export_range(1, 120, 1) var ammo_amount := 12

var _remaining_ammo := 0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4
	monitoring = true
	_remaining_ammo = ammo_amount
	add_to_group("ammo_pickups")
	queue_redraw()

func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		_try_collect(body)

func _try_collect(body: Node2D) -> void:
	if _remaining_ammo <= 0 or not body.has_method("add_reserve_ammo"):
		return
	var collected := int(body.call("add_reserve_ammo", _remaining_ammo))
	if collected <= 0:
		return
	_remaining_ammo = maxi(0, _remaining_ammo - collected)
	if _remaining_ammo == 0:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	draw_circle(Vector2(0.0, 1.0), 9.0, Color(0.035, 0.045, 0.035, 0.45))
	draw_rect(Rect2(-7.0, -7.0, 14.0, 14.0), Color(0.20, 0.23, 0.17, 1.0))
	draw_rect(Rect2(-5.0, -5.0, 10.0, 10.0), Color(0.38, 0.35, 0.23, 1.0))
	draw_rect(Rect2(-3.0, -3.0, 2.0, 6.0), Color(0.88, 0.72, 0.36, 1.0))
	draw_rect(Rect2(1.0, -3.0, 2.0, 6.0), Color(0.88, 0.72, 0.36, 1.0))
	draw_rect(Rect2(-6.0, -8.0, 12.0, 2.0), Color(0.12, 0.14, 0.11, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(-5.0, 17.0), str(_remaining_ammo), HORIZONTAL_ALIGNMENT_LEFT, 22.0, 7, Color(0.93, 0.87, 0.66, 1.0))
