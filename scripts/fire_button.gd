extends Control
## Touch-friendly single-shot fire control.

signal fired

var _touch_index := -1
var _mouse_pressed := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1 and _inside_button(event.position):
			_touch_index = event.index
			fired.emit()
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not _mouse_pressed and _inside_button(event.position):
			_mouse_pressed = true
			fired.emit()
			accept_event()
		elif not event.pressed and _mouse_pressed:
			_mouse_pressed = false
			accept_event()

func _inside_button(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= minf(size.x, size.y) * 0.48

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.43
	draw_circle(center + Vector2(1.0, 3.0), radius, Color(0.015, 0.02, 0.018, 0.48))
	draw_circle(center, radius, Color(0.20, 0.22, 0.18, 0.82))
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.72, 0.67, 0.49, 0.9), 2.0)
	draw_circle(center, radius * 0.67, Color(0.31, 0.32, 0.25, 0.82))
	draw_line(center + Vector2(-radius * 0.36, 0.0), center + Vector2(radius * 0.36, 0.0), Color(0.88, 0.82, 0.63, 1.0), 2.0)
	draw_line(center + Vector2(0.0, -radius * 0.36), center + Vector2(0.0, radius * 0.36), Color(0.88, 0.82, 0.63, 1.0), 2.0)
	draw_circle(center, radius * 0.12, Color(0.86, 0.36, 0.20, 1.0))
	draw_string(ThemeDB.fallback_font, center + Vector2(-14.0, radius + 12.0), "FIRE", HORIZONTAL_ALIGNMENT_CENTER, 28.0, 9, Color(0.90, 0.87, 0.73, 1.0))
