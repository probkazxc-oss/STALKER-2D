extends Control
## One-tap reload control.

signal reload_requested

var _touch_index := -1
var _mouse_pressed := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1 and _inside(event.position):
			_touch_index = event.index
			reload_requested.emit()
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not _mouse_pressed and _inside(event.position):
			_mouse_pressed = true
			reload_requested.emit()
			accept_event()
		elif not event.pressed and _mouse_pressed:
			_mouse_pressed = false
			accept_event()

func _inside(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= minf(size.x, size.y) * 0.48

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.42
	draw_circle(center + Vector2(1.0, 2.0), radius, Color(0.015, 0.02, 0.018, 0.5))
	draw_circle(center, radius, Color(0.18, 0.20, 0.17, 0.86))
	draw_arc(center, radius, 0.0, TAU, 36, Color(0.72, 0.67, 0.49, 0.9), 2.0)
	draw_arc(center, radius * 0.56, -PI * 0.8, PI * 0.8, 24, Color(0.88, 0.82, 0.63, 0.95), 2.0)
	draw_line(center + Vector2(0.0, -radius * 0.65), center + Vector2(radius * 0.18, -radius * 0.42), Color(0.88, 0.82, 0.63, 0.95), 2.0)
	draw_string(ThemeDB.fallback_font, center + Vector2(-21.0, radius + 11.0), "RELOAD", HORIZONTAL_ALIGNMENT_CENTER, 46.0, 7, Color(0.90, 0.87, 0.73, 1.0))
