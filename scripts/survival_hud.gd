extends Control
## Lightweight health display. It observes the Health node and never owns gameplay state.

@onready var _health: Node = get_node_or_null("../../Player/Health")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _health == null:
		push_warning("Survival HUD could not find Player/Health.")
		return
	_health.connect("health_changed", Callable(self, "_on_health_changed"))
	queue_redraw()

func _on_health_changed(_current_health: int, _maximum_health: int) -> void:
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, 136.0, 36.0), Color(0.035, 0.045, 0.04, 0.82))
	draw_rect(Rect2(0.0, 0.0, 136.0, 36.0), Color(0.43, 0.45, 0.36, 0.85), false, 1.0)

	var current_health := 100
	var maximum_health := 100
	if _health != null:
		current_health = int(_health.get("current_health"))
		maximum_health = int(_health.get("maximum_health"))

	var ratio := clampf(float(current_health) / float(maximum_health), 0.0, 1.0)
	var bar_color := Color(0.55, 0.68, 0.35, 1.0)
	if ratio <= 0.25:
		bar_color = Color(0.72, 0.24, 0.16, 1.0)
	elif ratio <= 0.5:
		bar_color = Color(0.72, 0.52, 0.20, 1.0)

	draw_string(ThemeDB.fallback_font, Vector2(8.0, 14.0), "HP", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, Color(0.86, 0.84, 0.72, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(94.0, 14.0), "%d / %d" % [current_health, maximum_health], HORIZONTAL_ALIGNMENT_RIGHT, 34.0, 9, Color(0.91, 0.89, 0.78, 1.0))
	draw_rect(Rect2(8.0, 20.0, 120.0, 8.0), Color(0.10, 0.12, 0.10, 1.0))
	if ratio > 0.0:
		draw_rect(Rect2(8.0, 20.0, 120.0 * ratio, 8.0), bar_color)
	draw_rect(Rect2(8.0, 20.0, 120.0, 8.0), Color(0.65, 0.66, 0.56, 0.75), false, 1.0)
